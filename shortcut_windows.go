//go:build windows

package main

import (
	"io"
	"os"
	"os/exec"
	"path/filepath"
	"strings"
	"syscall"
)

func psq(s string) string { return "'" + strings.ReplaceAll(s, "'", "''") + "'" }

// makeShortcuts crée « Drakaina Tail » sur le bureau et dans le menu Démarrer.
func makeShortcuts(exe string) error {
	script := "$w=New-Object -ComObject WScript.Shell;" +
		"foreach($d in @([Environment]::GetFolderPath('Desktop'),[Environment]::GetFolderPath('Programs'))){" +
		"if($d){$s=$w.CreateShortcut((Join-Path $d 'Drakaina Tail.lnk'));$s.TargetPath=" + psq(exe) +
		";$s.WorkingDirectory=" + psq(filepath.Dir(exe)) + ";$s.IconLocation=" + psq(exe+",0") +
		";$s.Description='Drakaina Tail : launcher';$s.Save()}}"
	c := exec.Command("powershell", "-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass", "-WindowStyle", "Hidden", "-Command", script)
	c.SysProcAttr = &syscall.SysProcAttr{HideWindow: true, CreationFlags: 0x08000000}
	return c.Run()
}

// installSelf copie le launcher dans le dossier du jeu pour que le raccourci reste valable
// même si le fichier téléchargé est supprimé.
func installSelf() (string, bool) {
	me, err := os.Executable()
	if err != nil {
		return "", false
	}
	dst := filepath.Join(baseDir(), "Drakaina Launcher.exe")
	if strings.EqualFold(filepath.Clean(me), filepath.Clean(dst)) {
		return dst, false
	}
	os.MkdirAll(baseDir(), 0o755)
	in, err := os.Open(me)
	if err != nil {
		return me, false
	}
	defer in.Close()
	tmp := dst + ".tmp"
	out, err := os.Create(tmp)
	if err != nil {
		return me, false
	}
	if _, err = io.Copy(out, in); err != nil {
		out.Close()
		os.Remove(tmp)
		return me, false
	}
	out.Close()
	os.Remove(dst)
	if os.Rename(tmp, dst) != nil {
		os.Remove(tmp)
		return me, false
	}
	return dst, true
}

func gameFlags() []string {
	return []string{"--force_high_performance_gpu"}
}
