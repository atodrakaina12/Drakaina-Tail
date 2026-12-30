//go:build windows

package main

// Fenêtres du launcher et du jeu dans une vraie fenêtre d'application (WebView2,
// fourni avec Windows 10/11) : aucune barre de navigateur, aucune page d'accueil,
// aucune pub ni suggestion. Si WebView2 manque, le launcher revient à Edge/Chrome.

import (
	"fmt"
	"os"
	"strings"
	"syscall"
	"unsafe"

	webview2 "github.com/jchv/go-webview2"
	"golang.org/x/sys/windows"
)

var (
	u32               = windows.NewLazySystemDLL("user32.dll")
	sh32              = windows.NewLazySystemDLL("shell32.dll")
	pGetWindowLongPtr = u32.NewProc("GetWindowLongPtrW")
	pSetWindowLongPtr = u32.NewProc("SetWindowLongPtrW")
	pSetWindowPos     = u32.NewProc("SetWindowPos")
	pMonitorFromWin   = u32.NewProc("MonitorFromWindow")
	pGetMonitorInfo   = u32.NewProc("GetMonitorInfoW")
	pGetWindowPlace   = u32.NewProc("GetWindowPlacement")
	pSetWindowPlace   = u32.NewProc("SetWindowPlacement")
	pShowWindow       = u32.NewProc("ShowWindow")
	pSendMessage      = u32.NewProc("SendMessageW")
	pSetForeground    = u32.NewProc("SetForegroundWindow")
	pExtractIcon      = sh32.NewProc("ExtractIconW")
	pSetDpiCtx        = u32.NewProc("SetProcessDpiAwarenessContext")
	pSetDpiAware      = u32.NewProc("SetProcessDPIAware")
	pGetDpiForSystem  = u32.NewProc("GetDpiForSystem")
	pGetSysMetrics    = u32.NewProc("GetSystemMetrics")
)

// netteté sur les écrans à mise à l'échelle (125 %, 150 %…) : sans cela Windows
// agrandit une image floue de la fenêtre, et le jeu serait rendu en basse résolution.
func dpiScale() float64 {
	if pSetDpiCtx.Find() == nil {
		pSetDpiCtx.Call(^uintptr(3)) // DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2 (-4)
	} else if pSetDpiAware.Find() == nil {
		pSetDpiAware.Call()
	}
	if pGetDpiForSystem.Find() == nil {
		if d, _, _ := pGetDpiForSystem.Call(); d >= 96 {
			return float64(d) / 96
		}
	}
	return 1
}

type rect struct{ L, T, R, B int32 }
type monInfo struct {
	Size          uint32
	Monitor, Work rect
	Flags         uint32
}
type winPlace struct {
	Length, Flags, ShowCmd uint32
	MinPos, MaxPos         [2]int32
	Normal                 rect
	Device                 rect
}

const (
	gwlStyle           = ^uintptr(15) // -16
	wsOverlappedWindow = 0x00CF0000
	swMaximize         = 3
)

type fsState struct {
	on    bool
	style uintptr
	place winPlace
}

func setFullscreen(hwnd uintptr, st *fsState, on bool) {
	if on == st.on {
		return
	}
	if on {
		st.style, _, _ = pGetWindowLongPtr.Call(hwnd, gwlStyle)
		st.place.Length = uint32(unsafe.Sizeof(st.place))
		pGetWindowPlace.Call(hwnd, uintptr(unsafe.Pointer(&st.place)))
		mon, _, _ := pMonitorFromWin.Call(hwnd, 2)
		mi := monInfo{Size: uint32(unsafe.Sizeof(monInfo{}))}
		pGetMonitorInfo.Call(mon, uintptr(unsafe.Pointer(&mi)))
		pSetWindowLongPtr.Call(hwnd, gwlStyle, st.style&^wsOverlappedWindow)
		r := mi.Monitor
		// HWND_TOP, SWP_NOOWNERZORDER | SWP_FRAMECHANGED
		pSetWindowPos.Call(hwnd, 0, uintptr(r.L), uintptr(r.T), uintptr(r.R-r.L), uintptr(r.B-r.T), 0x0200|0x0020)
	} else {
		pSetWindowLongPtr.Call(hwnd, gwlStyle, st.style|wsOverlappedWindow)
		pSetWindowPlace.Call(hwnd, uintptr(unsafe.Pointer(&st.place)))
		// SWP_NOMOVE|SWP_NOSIZE|SWP_NOZORDER|SWP_NOOWNERZORDER|SWP_FRAMECHANGED
		pSetWindowPos.Call(hwnd, 0, 0, 0, 0, 0, 0x0002|0x0001|0x0004|0x0200|0x0020)
	}
	st.on = on
}

// runWindow ouvre une fenêtre WebView2 et rend la main quand elle est fermée.
// Code de sortie 3 : WebView2 indisponible (le launcher utilisera Edge/Chrome).
func runWindow(o winOpts) int {
	args := []string{"--autoplay-policy=no-user-gesture-required", "--ignore-gpu-blocklist", "--enable-gpu-rasterization", "--enable-zero-copy",
		"--disable-features=Translate,msEdgeTranslate", "--no-first-run"}
	args = append(args, o.Extra...)
	os.Setenv("WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS", strings.Join(args, " "))
	os.MkdirAll(o.Data, 0o755)
	if k := dpiScale(); k > 1 {
		o.W, o.H = int(float64(o.W)*k), int(float64(o.H)*k)
	}
	if sw, _, _ := pGetSysMetrics.Call(0); sw > 0 && o.W > int(sw)*92/100 {
		o.W = int(sw) * 92 / 100
	}
	if sh, _, _ := pGetSysMetrics.Call(1); sh > 0 && o.H > int(sh)*88/100 {
		o.H = int(sh) * 88 / 100
	}
	w := webview2.NewWithOptions(webview2.WebViewOptions{
		Debug:     false,
		AutoFocus: true,
		DataPath:  o.Data,
		WindowOptions: webview2.WindowOptions{
			Title:  o.Title,
			Width:  uint(o.W),
			Height: uint(o.H),
			Center: true,
		},
	})
	if w == nil {
		return 3
	}
	defer w.Destroy()
	hwnd := uintptr(w.Window())
	// icône du launcher sur la fenêtre et dans la barre des tâches
	if me, err := os.Executable(); err == nil {
		p, _ := syscall.UTF16PtrFromString(me)
		if ic, _, _ := pExtractIcon.Call(0, uintptr(unsafe.Pointer(p)), 0); ic > 1 {
			pSendMessage.Call(hwnd, 0x0080, 1, ic) // WM_SETICON, ICON_BIG
			pSendMessage.Call(hwnd, 0x0080, 0, ic) // ICON_SMALL
		}
	}
	st := &fsState{}
	if o.Max {
		pShowWindow.Call(hwnd, swMaximize)
	}
	if o.Full {
		setFullscreen(hwnd, st, true)
	}
	pSetForeground.Call(hwnd)
	// plein écran demandé par la page (touche plein écran, F11 du jeu…)
	w.Bind("drkFS", func(on bool) { w.Dispatch(func() { setFullscreen(hwnd, st, on) }) })
	w.Bind("drkFSToggle", func() { w.Dispatch(func() { setFullscreen(hwnd, st, !st.on) }) })
	w.Bind("drkQuit", func() { w.Dispatch(func() { w.Terminate() }) })
	// liens externes : dans le navigateur habituel du joueur, pas dans une fenêtre du launcher
	w.Bind("drkOpen", func(u string) {
		if strings.HasPrefix(u, "https://") || strings.HasPrefix(u, "http://") {
			openDefault(u)
		}
	})
	w.Init(`(function(){window.DRK_WV=1;
function ext(u){try{var x=new URL(u,location.href);return x.origin!==location.origin&&/^https?:$/.test(x.protocol)?x.href:null}catch(e){return null}}
document.addEventListener("fullscreenchange",function(){try{window.drkFS&&window.drkFS(!!document.fullscreenElement)}catch(e){}});
addEventListener("keydown",function(e){if(e.key==="F11"){e.preventDefault();e.stopPropagation();if(document.fullscreenElement)document.exitFullscreen();else if(window.drkFSToggle)window.drkFSToggle()}},true);
document.addEventListener("click",function(e){var a=e.target&&e.target.closest&&e.target.closest("a[href]");if(!a)return;var u=ext(a.href);if(u&&(a.target==="_blank"||a.target==="")){e.preventDefault();window.drkOpen&&window.drkOpen(u)}},true);
var wo=window.open;window.open=function(u){var x=ext(u||"");if(x){window.drkOpen&&window.drkOpen(x);return null}return wo.apply(window,arguments)};
window.close=function(){try{window.drkQuit&&window.drkQuit()}catch(e){}};})();`)
	w.Navigate(o.URL)
	fmt.Println("OK")
	w.Run()
	return 0
}
