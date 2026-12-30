package main

import (
	"archive/zip"
	"bufio"
	"embed"
	"encoding/base64"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"io/fs"
	"net"
	"net/http"
	"os"
	"os/exec"
	"path/filepath"
	"runtime"
	"sort"
	"strings"
	"sync"
	"sync/atomic"
	"time"
)

//go:embed ui
var uiFS embed.FS

// Dépôt GitHub par défaut (rempli à la compilation, modifiable dans les réglages)
var defaultRepo = ""
var defaultRepo2 = ""

const launcherVersion = "1.8.0"

type Release struct {
	Tag   string `json:"tag"`
	Name  string `json:"name"`
	Notes string `json:"notes"`
	Date  string `json:"date"`
	Asset string `json:"asset"`
	URL   string `json:"-"`
	Size  int64  `json:"size"`
}

type Game struct {
	ID        string    `json:"id"`
	Title     string    `json:"title"`
	Repo      string    `json:"repo"`
	Installed string    `json:"installed"`
	Kind      string    `json:"kind"` // web | exe
	Exe       string    `json:"exe"`
	Status    string    `json:"status"`
	Err       string    `json:"err"`
	Done      int64     `json:"done"`
	Total     int64     `json:"total"`
	Latest    *Release  `json:"latest"`
	Releases  []Release `json:"releases"`
	Checked   int64     `json:"checked"`
	Running   bool      `json:"running"`
	Desc      string    `json:"desc"`
	Image     string    `json:"image"`
}

type Config struct {
	Games      map[string]*Game `json:"games"`
	CloseOnRun bool             `json:"closeOnRun"`
	Fullscreen bool             `json:"fullscreen"`
	UnlockFPS  *bool            `json:"unlockFps,omitempty"`
	Shortcut   bool             `json:"shortcut"`
	Migre18    bool             `json:"migre18,omitempty"`
}

var (
	mu       sync.Mutex
	cfg      Config
	uiPing   atomic.Int64
	gamePing atomic.Int64
	busyN    atomic.Int32
	gameSrv  *http.Server
	gameDir  string
	// suivi des fenêtres : processus du navigateur lancé pour le jeu et pour le launcher
	gameProc  *os.Process
	gameAlive atomic.Bool // vrai tant que la fenêtre du jeu (processus suivi) est ouverte
	gameHand  atomic.Bool // le navigateur a délégué la fenêtre à un processus déjà ouvert : on se fie aux pings
	gameBye   atomic.Int64
	uiAlive   atomic.Bool
	uiHand    atomic.Bool
	uiBye     atomic.Int64
)

// gameRunning : le jeu est-il ouvert ?
func gameRunning() bool {
	now := time.Now().Unix()
	if gameAlive.Load() {
		return true
	}
	if !gameHand.Load() {
		return false
	}
	// fenêtre déléguée : pings (ralentis par le navigateur quand la fenêtre est en arrière-plan)
	lp := gamePing.Load()
	if gameBye.Load() >= lp && now-gameBye.Load() > 4 {
		return false
	}
	return now-lp < 75
}

func baseDir() string {
	b, err := os.UserConfigDir()
	if err != nil {
		b = os.TempDir()
	}
	d := filepath.Join(b, "DrakainaTail")
	os.MkdirAll(d, 0o755)
	return d
}
func gamesDir(id string) string { return filepath.Join(baseDir(), "jeux", id) }
func cfgPath() string           { return filepath.Join(baseDir(), "launcher.json") }

func loadCfg() {
	cfg = Config{Games: map[string]*Game{}, CloseOnRun: false, Fullscreen: false}
	if b, err := os.ReadFile(cfgPath()); err == nil {
		json.Unmarshal(b, &cfg)
	}
	if cfg.Games == nil {
		cfg.Games = map[string]*Game{}
	}
	// Drakaina Tail passe sous Godot : le jeu s'installe désormais depuis la branche « godot »
	if t := cfg.Games["tail"]; t != nil && (t.Repo == "" || cleanRepo(t.Repo) == cleanRepo(defaultRepo)) {
		if _, br := splitRepo(t.Repo); br == "main" {
			t.Repo = defaultRepo + "@godot"
			// l'aperçu Godot déjà installé devient le jeu (pas besoin de retélécharger)
			if gg := cfg.Games["godot"]; gg != nil && gg.Installed != "" && exists(gamesDir("godot")) {
				os.RemoveAll(gamesDir("tail") + ".ancien")
				os.Rename(gamesDir("tail"), gamesDir("tail")+".ancien")
				if os.Rename(gamesDir("godot"), gamesDir("tail")) == nil {
					t.Installed, t.Kind, t.Exe = gg.Installed, gg.Kind, gg.Exe
					os.RemoveAll(gamesDir("tail") + ".ancien")
				} else {
					os.Rename(gamesDir("tail")+".ancien", gamesDir("tail"))
				}
			}
		}
	}
	delete(cfg.Games, "godot")
	// Lanceur 1.8.0 : la Refonte devient Drakaina Tail (branche « refonte ») ; la 2.2.1 (branche « godot ») reste
	// jouable sous « tail221 ». Ce qui est déjà installé change de place sans rien retélécharger.
	if !cfg.Migre18 {
		ok := true
		// seulement la carte d'origine (dépôt par défaut, pas déjà sur la branche « refonte ») : jamais deux fois
		if t := cfg.Games["tail"]; t != nil && (t.Repo == "" || cleanRepo(t.Repo) == cleanRepo(defaultRepo)) && !strings.HasSuffix(t.Repo, "@refonte") {
			if t.Installed != "" && exists(gamesDir("tail")) {
				os.RemoveAll(gamesDir("tail221"))
				if os.Rename(gamesDir("tail"), gamesDir("tail221")) == nil {
					cfg.Games["tail221"] = &Game{ID: "tail221", Installed: t.Installed, Kind: t.Kind, Exe: t.Exe, Repo: defaultRepo + "@godot"}
				} else {
					ok = false // le jeu est peut-être ouvert : on réessaiera au prochain lancement
				}
			}
			if ok {
				t.Installed, t.Kind, t.Exe = "", "", ""
				t.Repo = defaultRepo + "@refonte"
				t.Latest, t.Releases, t.Checked, t.Desc, t.Image = nil, nil, 0, "", ""
			}
		}
		// la Refonte déjà installée devient le jeu, sans rien retélécharger
		if r := cfg.Games["refonte"]; ok && r != nil && r.Installed != "" && exists(gamesDir("refonte")) {
			t := cfg.Games["tail"]
			if t == nil {
				t = &Game{ID: "tail", Repo: defaultRepo + "@refonte"}
				cfg.Games["tail"] = t
			}
			if strings.HasSuffix(t.Repo, "@refonte") && (t.Installed == "" || !exists(gamesDir("tail"))) {
				os.RemoveAll(gamesDir("tail"))
				if os.Rename(gamesDir("refonte"), gamesDir("tail")) == nil {
					t.Installed, t.Kind, t.Exe = r.Installed, r.Kind, r.Exe
					t.Latest, t.Releases, t.Checked, t.Desc, t.Image = r.Latest, r.Releases, r.Checked, r.Desc, r.Image
				} else {
					ok = false // la Refonte est peut-être ouverte : on réessaiera au prochain lancement
				}
			}
		}
		if ok {
			delete(cfg.Games, "refonte")
		}
		cfg.Migre18 = ok
	}
	def := []struct{ id, title, repo string }{{"tail", "Drakaina Tail", defaultRepo + "@refonte"}, {"tail221", "Drakaina Tail 2.2.1 (ancienne version)", defaultRepo + "@godot"}, {"abyss", "Drakaina Eternal Abyss", defaultRepo2}}
	for _, d := range def {
		g := cfg.Games[d.id]
		if g == nil {
			g = &Game{ID: d.id}
			cfg.Games[d.id] = g
		}
		g.Title = d.title
		if g.Repo == "" {
			g.Repo = d.repo
		}
		g.Status = "idle"
		g.Err = ""
		g.Running = false
		if g.Installed != "" && !exists(gamesDir(d.id)) {
			g.Installed = ""
		}
	}
}
func saveCfg() {
	b, _ := json.MarshalIndent(cfg, "", "  ")
	os.WriteFile(cfgPath(), b, 0o644)
}
func exists(p string) bool { _, err := os.Stat(p); return err == nil }

/* ---------- GitHub ---------- */
var hc = &http.Client{Timeout: 25 * time.Second}

func ghRel(repo string) ([]Release, error) {
	repo = strings.Trim(strings.TrimSpace(strings.TrimPrefix(strings.TrimPrefix(repo, "https://github.com/"), "github.com/")), "/")
	if strings.Count(repo, "/") != 1 {
		return nil, errors.New("dépôt GitHub invalide (format attendu : pseudo/nom-du-depot)")
	}
	api := "https://api.github.com"
	if v := os.Getenv("DRK_GH_API"); v != "" {
		api = v
	}
	req, _ := http.NewRequest("GET", api+"/repos/"+repo+"/releases?per_page=8", nil)
	req.Header.Set("User-Agent", "DrakainaLauncher/"+launcherVersion)
	req.Header.Set("Accept", "application/vnd.github+json")
	r, err := hc.Do(req)
	if err != nil {
		return nil, errors.New("impossible de joindre GitHub (vérifie ta connexion)")
	}
	defer r.Body.Close()
	if r.StatusCode == 404 {
		return nil, errors.New("dépôt introuvable : vérifie qu'il existe et qu'il est public")
	}
	if r.StatusCode == 403 {
		return nil, errors.New("GitHub limite les vérifications : réessaie dans quelques minutes")
	}
	if r.StatusCode != 200 {
		return nil, fmt.Errorf("réponse GitHub inattendue (%d)", r.StatusCode)
	}
	var raw []struct {
		Tag    string `json:"tag_name"`
		Name   string `json:"name"`
		Body   string `json:"body"`
		Date   string `json:"published_at"`
		Draft  bool   `json:"draft"`
		Pre    bool   `json:"prerelease"`
		Zip    string `json:"zipball_url"`
		Assets []struct {
			Name string `json:"name"`
			URL  string `json:"browser_download_url"`
			Size int64  `json:"size"`
		} `json:"assets"`
	}
	if err := json.NewDecoder(r.Body).Decode(&raw); err != nil {
		return nil, errors.New("réponse GitHub illisible")
	}
	var out []Release
	for _, x := range raw {
		if x.Draft {
			continue
		}
		rel := Release{Tag: x.Tag, Name: x.Name, Notes: x.Body, Date: x.Date}
		best := -1
		for i, a := range x.Assets {
			n := strings.ToLower(a.Name)
			if strings.Contains(n, "launcher") {
				continue
			}
			score := 0
			if strings.HasSuffix(n, ".zip") {
				score = 2
				if strings.Contains(n, "jeu") || strings.Contains(n, "game") || strings.Contains(n, "web") {
					score = 3
				}
			} else if strings.HasSuffix(n, ".exe") {
				score = 1
			}
			if score > 0 && (best < 0 || score > scoreOf(x.Assets[best].Name)) {
				best = i
			}
		}
		if best >= 0 {
			rel.Asset = x.Assets[best].Name
			rel.URL = x.Assets[best].URL
			rel.Size = x.Assets[best].Size
		} else if x.Zip != "" {
			// pas de fichier joint : on prend le code source du dépôt (dossier jeu/)
			rel.Asset = "jeu-" + x.Tag + ".zip"
			rel.URL = x.Zip
		}
		out = append(out, rel)
	}
	return out, nil
}
func scoreOf(n string) int {
	n = strings.ToLower(n)
	if strings.HasSuffix(n, ".zip") {
		if strings.Contains(n, "jeu") || strings.Contains(n, "game") || strings.Contains(n, "web") {
			return 3
		}
		return 2
	}
	if strings.HasSuffix(n, ".exe") {
		return 1
	}
	return 0
}

func check(g *Game) {
	mu.Lock()
	repo := g.Repo
	if repo == "" {
		mu.Unlock()
		return
	}
	if g.Status == "idle" || g.Status == "error" {
		g.Status = "checking"
	}
	mu.Unlock()
	rels, err := ghReleases(repo)
	mu.Lock()
	defer mu.Unlock()
	if g.Status == "checking" {
		g.Status = "idle"
	}
	g.Checked = time.Now().Unix()
	if err != nil {
		g.Err = err.Error()
		return
	}
	g.Err = ""
	g.Releases = rels
	rp, br := splitRepo(repo)
	if m, ok := repoMeta.Load(rp + "@" + br); ok {
		mm := m.([2]string)
		g.Desc, g.Image = mm[0], mm[1]
	}
	g.Latest = nil
	for i := range rels {
		if rels[i].URL != "" {
			g.Latest = &rels[i]
			break
		}
	}
	if g.Latest == nil && len(rels) > 0 {
		g.Err = "la dernière version publiée ne contient pas de fichier .zip à télécharger"
	}
}

/* ---------- versions publiées par le fichier jeu/version.json du dépôt ---------- */
// description et image du jeu publiées dans version.json (« desc », « image »)
var repoMeta sync.Map
type verEntry struct {
	Version string `json:"version"`
	Name    string `json:"name"`
	Date    string `json:"date"`
	Notes   string `json:"notes"`
}

func cleanRepo(repo string) string {
	r, _ := splitRepo(repo)
	return r
}

// splitRepo sépare « pseudo/depot@branche » (branche « main » par défaut).
func splitRepo(repo string) (string, string) {
	r := strings.Trim(strings.TrimSpace(strings.TrimPrefix(strings.TrimPrefix(repo, "https://github.com/"), "github.com/")), "/")
	br := "main"
	if i := strings.LastIndex(r, "@"); i > 0 {
		br = strings.TrimSpace(r[i+1:])
		r = strings.Trim(r[:i], "/")
	}
	if br == "" {
		br = "main"
	}
	return r, br
}

func verNums(t string) [4]int {
	var v [4]int
	t = strings.TrimPrefix(strings.ToLower(strings.TrimSpace(t)), "v")
	for i, p := range strings.SplitN(t, ".", 4) {
		n := 0
		for _, c := range p {
			if c < '0' || c > '9' {
				break
			}
			n = n*10 + int(c-'0')
		}
		v[i] = n
	}
	return v
}
func verLess(a, b string) bool {
	x, y := verNums(a), verNums(b)
	for i := 0; i < 4; i++ {
		if x[i] != y[i] {
			return x[i] < y[i]
		}
	}
	return false
}

func repoVersions(repo string) ([]verEntry, string, error) {
	repo, branch := splitRepo(repo)
	raw := "https://raw.githubusercontent.com"
	if v := os.Getenv("DRK_GH_RAW"); v != "" {
		raw = v
	}
	web := "https://github.com"
	if v := os.Getenv("DRK_GH_WEB"); v != "" {
		web = v
	}
	req, _ := http.NewRequest("GET", raw+"/"+repo+"/"+branch+"/jeu/version.json?t="+fmt.Sprint(time.Now().Unix()/120), nil)
	req.Header.Set("User-Agent", "DrakainaLauncher/"+launcherVersion)
	r, err := hc.Do(req)
	if err != nil {
		return nil, "", err
	}
	defer r.Body.Close()
	if r.StatusCode != 200 {
		return nil, "", fmt.Errorf("version.json %d", r.StatusCode)
	}
	var vf struct {
		History []verEntry `json:"history"`
		Desc    string     `json:"desc"`
		Image   string     `json:"image"`
	}
	if err := json.NewDecoder(r.Body).Decode(&vf); err != nil {
		return nil, "", err
	}
	img := vf.Image
	if img != "" && !strings.HasPrefix(img, "http") {
		img = raw + "/" + repo + "/" + branch + "/" + strings.TrimPrefix(img, "/")
	}
	repoMeta.Store(repo+"@"+branch, [2]string{vf.Desc, img})
	return vf.History, web + "/" + repo + "/archive/refs/heads/" + branch + ".zip", nil
}

func ghReleases(repo string) ([]Release, error) {
	var rels []Release
	var err error
	if _, br := splitRepo(repo); br == "main" {
		rels, err = ghRel(repo)
	} else {
		err = errors.New("pas de versions publiées pour une branche")
	}
	vs, zipURL, verr := repoVersions(repo)
	if err != nil && verr != nil {
		return nil, err
	}
	seen := map[string]bool{}
	for _, r := range rels {
		seen[strings.TrimPrefix(strings.ToLower(r.Tag), "v")] = true
	}
	for _, v := range vs {
		k := strings.TrimPrefix(strings.ToLower(v.Version), "v")
		if k == "" || seen[k] {
			continue
		}
		seen[k] = true
		rels = append(rels, Release{Tag: "v" + k, Name: v.Name, Notes: v.Notes, Date: v.Date})
	}
	sort.SliceStable(rels, func(i, j int) bool { return verLess(rels[j].Tag, rels[i].Tag) })
	if len(rels) > 0 && rels[0].URL == "" && zipURL != "" {
		rels[0].URL = zipURL
		rels[0].Asset = "jeu-" + rels[0].Tag + ".zip"
	}
	return rels, nil
}

/* ---------- téléchargement et installation ---------- */
type counter struct {
	r io.Reader
	g *Game
}

func (c *counter) Read(p []byte) (int, error) {
	n, err := c.r.Read(p)
	if n > 0 {
		mu.Lock()
		c.g.Done += int64(n)
		mu.Unlock()
	}
	return n, err
}

func install(g *Game) {
	busyN.Add(1)
	defer busyN.Add(-1)
	fail := func(msg string) {
		mu.Lock()
		g.Status = "error"
		g.Err = msg
		mu.Unlock()
	}
	mu.Lock()
	rel := g.Latest
	g.Status = "downloading"
	g.Err = ""
	g.Done = 0
	g.Total = 0
	mu.Unlock()
	if rel == nil || rel.URL == "" {
		check(g)
		mu.Lock()
		rel = g.Latest
		g.Status = "downloading"
		mu.Unlock()
		if rel == nil || rel.URL == "" {
			fail("aucune version à télécharger pour l'instant")
			return
		}
	}
	tmp := filepath.Join(baseDir(), "telechargements")
	os.MkdirAll(tmp, 0o755)
	file := filepath.Join(tmp, g.ID+"-"+safe(rel.Tag)+filepath.Ext(rel.Asset))
	req, _ := http.NewRequest("GET", rel.URL, nil)
	req.Header.Set("User-Agent", "DrakainaLauncher/"+launcherVersion)
	cl := &http.Client{Timeout: 0}
	r, err := cl.Do(req)
	if err != nil {
		fail("téléchargement impossible : vérifie ta connexion")
		return
	}
	defer r.Body.Close()
	if r.StatusCode != 200 {
		fail(fmt.Sprintf("téléchargement refusé (%d)", r.StatusCode))
		return
	}
	mu.Lock()
	g.Total = r.ContentLength
	if g.Total <= 0 {
		g.Total = rel.Size
	}
	mu.Unlock()
	f, err := os.Create(file)
	if err != nil {
		fail("impossible d'écrire sur le disque")
		return
	}
	_, err = io.Copy(f, &counter{r.Body, g})
	f.Close()
	if err != nil {
		os.Remove(file)
		fail("le téléchargement a été interrompu, réessaie")
		return
	}
	mu.Lock()
	g.Status = "extracting"
	mu.Unlock()
	dest := gamesDir(g.ID)
	newDir := dest + ".nouveau"
	os.RemoveAll(newDir)
	os.MkdirAll(newDir, 0o755)
	kind, exe := "", ""
	if strings.HasSuffix(strings.ToLower(file), ".zip") {
		if err := unzip(file, newDir); err != nil {
			os.RemoveAll(newDir)
			fail("archive abîmée : " + err.Error())
			return
		}
		root := findRoot(newDir)
		if root != newDir {
			// remonte le contenu d'un dossier unique
			tmp2 := newDir + ".r"
			os.RemoveAll(tmp2)
			if os.Rename(root, tmp2) == nil {
				os.RemoveAll(newDir)
				os.Rename(tmp2, newDir)
			}
		}
		if err := joinParts(newDir); err != nil {
			os.RemoveAll(newDir)
			fail("archive du jeu abîmée : " + err.Error())
			return
		}
		if exists(filepath.Join(newDir, "index.html")) {
			kind = "web"
		} else if e := findExe(newDir); e != "" {
			kind, exe = "exe", e
		} else {
			os.RemoveAll(newDir)
			fail("l'archive ne contient ni index.html ni programme .exe")
			return
		}
	} else {
		dst := filepath.Join(newDir, filepath.Base(rel.Asset))
		if err := os.Rename(file, dst); err != nil {
			copyFile(file, dst)
		}
		kind, exe = "exe", filepath.Base(rel.Asset)
	}
	old := dest + ".ancien"
	os.RemoveAll(old)
	if exists(dest) {
		if err := os.Rename(dest, old); err != nil {
			os.RemoveAll(newDir)
			fail("le jeu est encore ouvert : ferme-le puis réessaie")
			return
		}
	}
	if err := os.Rename(newDir, dest); err != nil {
		os.Rename(old, dest)
		fail("installation impossible : " + err.Error())
		return
	}
	os.RemoveAll(old)
	os.Remove(file)
	mu.Lock()
	g.Installed = rel.Tag
	g.Kind = kind
	g.Exe = exe
	g.Status = "idle"
	g.Done, g.Total = 0, 0
	saveCfg()
	mu.Unlock()
}
// joinParts recolle les archives découpées (fichier.zip.001, .002…) puis les décompresse sur place.
func joinParts(root string) error {
	var firsts []string
	filepath.WalkDir(root, func(p string, e fs.DirEntry, err error) error {
		if err == nil && !e.IsDir() && strings.HasSuffix(strings.ToLower(e.Name()), ".zip.001") {
			firsts = append(firsts, p)
		}
		return nil
	})
	for _, f := range firsts {
		base := f[:len(f)-4]
		out, err := os.Create(base)
		if err != nil {
			return err
		}
		for i := 1; ; i++ {
			part := fmt.Sprintf("%s.%03d", base, i)
			in, err := os.Open(part)
			if err != nil {
				break
			}
			_, err = io.Copy(out, in)
			in.Close()
			os.Remove(part)
			if err != nil {
				out.Close()
				return err
			}
		}
		out.Close()
		if err := unzip(base, filepath.Dir(base)); err != nil {
			return err
		}
		os.Remove(base)
	}
	return nil
}

func safe(s string) string {
	return strings.Map(func(r rune) rune {
		if r == '/' || r == '\\' || r == ':' || r == '*' || r == '?' || r == '"' || r == '<' || r == '>' || r == '|' {
			return '_'
		}
		return r
	}, s)
}
func copyFile(a, b string) error {
	s, err := os.Open(a)
	if err != nil {
		return err
	}
	defer s.Close()
	d, err := os.Create(b)
	if err != nil {
		return err
	}
	defer d.Close()
	_, err = io.Copy(d, s)
	return err
}
func unzip(src, dst string) error {
	z, err := zip.OpenReader(src)
	if err != nil {
		return err
	}
	defer z.Close()
	cleanDst, _ := filepath.Abs(dst)
	for _, f := range z.File {
		p := filepath.Join(dst, filepath.FromSlash(f.Name))
		ap, _ := filepath.Abs(p)
		if ap != cleanDst && !strings.HasPrefix(ap, cleanDst+string(os.PathSeparator)) {
			return errors.New("chemin interdit dans l'archive")
		}
		if f.FileInfo().IsDir() {
			os.MkdirAll(p, 0o755)
			continue
		}
		os.MkdirAll(filepath.Dir(p), 0o755)
		rc, err := f.Open()
		if err != nil {
			return err
		}
		out, err := os.Create(p)
		if err != nil {
			rc.Close()
			return err
		}
		_, err = io.Copy(out, rc)
		out.Close()
		rc.Close()
		if err != nil {
			return err
		}
	}
	return nil
}
func findRoot(d string) string {
	if exists(filepath.Join(d, "jeu", "index.html")) {
		return filepath.Join(d, "jeu")
	}
	if exists(filepath.Join(d, "index.html")) {
		return d
	}
	ents, _ := os.ReadDir(d)
	var dirs []os.DirEntry
	files := 0
	for _, e := range ents {
		if e.IsDir() {
			dirs = append(dirs, e)
		} else {
			files++
		}
	}
	if len(dirs) == 1 && files == 0 {
		return findRoot(filepath.Join(d, dirs[0].Name()))
	}
	for _, e := range dirs {
		if exists(filepath.Join(d, e.Name(), "index.html")) {
			return filepath.Join(d, e.Name())
		}
	}
	return d
}
func findExe(d string) string {
	var found []string
	filepath.WalkDir(d, func(p string, e fs.DirEntry, err error) error {
		if err == nil && !e.IsDir() && strings.HasSuffix(strings.ToLower(e.Name()), ".exe") {
			rel, _ := filepath.Rel(d, p)
			found = append(found, rel)
		}
		return nil
	})
	sort.Slice(found, func(i, j int) bool { return len(found[i]) < len(found[j]) })
	if len(found) > 0 {
		return found[0]
	}
	return ""
}

/* ---------- lancement ---------- */
const inject = `<script>window.DRK_LAUNCHER=1;setInterval(function(){fetch('/__ping').catch(function(){})},3000);fetch('/__ping').catch(function(){});addEventListener('pagehide',function(){try{navigator.sendBeacon('/__bye')}catch(e){}});</script>`

func mimeOf(p string) string {
	switch strings.ToLower(filepath.Ext(p)) {
	case ".html":
		return "text/html; charset=utf-8"
	case ".js":
		return "application/javascript; charset=utf-8"
	case ".mp3":
		return "audio/mpeg"
	case ".ogg":
		return "audio/ogg"
	case ".wav":
		return "audio/wav"
	case ".jpg", ".jpeg":
		return "image/jpeg"
	case ".png":
		return "image/png"
	case ".webp":
		return "image/webp"
	case ".svg":
		return "image/svg+xml"
	case ".ico":
		return "image/x-icon"
	case ".css":
		return "text/css; charset=utf-8"
	case ".json":
		return "application/json"
	case ".glb":
		return "model/gltf-binary"
	case ".wasm":
		return "application/wasm"
	}
	return "application/octet-stream"
}
func gameHandler(w http.ResponseWriter, r *http.Request) {
	p := strings.TrimPrefix(r.URL.Path, "/")
	if p == "__ping" {
		gamePing.Store(time.Now().Unix())
		w.WriteHeader(204)
		return
	}
	if p == "__bye" {
		gameBye.Store(time.Now().Unix())
		w.WriteHeader(204)
		return
	}
	if p == "__quit" {
		// le joueur a cliqué sur « Quitter le jeu » : on ferme la fenêtre du jeu
		gameBye.Store(time.Now().Unix())
		gamePing.Store(0)
		w.WriteHeader(204)
		if pr := gameProc; pr != nil && gameAlive.Load() {
			go func() { time.Sleep(400 * time.Millisecond); pr.Kill() }()
		}
		return
	}
	if p == "" {
		p = "index.html"
	}
	full := filepath.Join(gameDir, filepath.FromSlash(p))
	ad, _ := filepath.Abs(gameDir)
	af, _ := filepath.Abs(full)
	if !strings.HasPrefix(af, ad) {
		http.NotFound(w, r)
		return
	}
	b, err := os.ReadFile(full)
	if err != nil {
		http.NotFound(w, r)
		return
	}
	if p == "index.html" {
		b = []byte(strings.Replace(string(b), "</body>", inject+"</body>", 1))
	}
	w.Header().Set("Content-Type", mimeOf(p))
	w.Header().Set("Cache-Control", "no-cache")
	w.Write(b)
}

func browsers() []string {
	var l []string
	if runtime.GOOS == "windows" {
		for _, base := range []string{os.Getenv("ProgramFiles(x86)"), os.Getenv("ProgramFiles"), os.Getenv("LOCALAPPDATA")} {
			if base == "" {
				continue
			}
			l = append(l, filepath.Join(base, "Microsoft", "Edge", "Application", "msedge.exe"), filepath.Join(base, "Google", "Chrome", "Application", "chrome.exe"))
		}
	} else if runtime.GOOS == "darwin" {
		l = append(l, "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome", "/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge")
	} else {
		for _, n := range []string{"google-chrome", "google-chrome-stable", "chromium", "chromium-browser", "microsoft-edge"} {
			if p, err := exec.LookPath(n); err == nil {
				l = append(l, p)
			}
		}
	}
	return l
}
func openDefault(url string) {
	switch runtime.GOOS {
	case "windows":
		exec.Command("rundll32", "url.dll,FileProtocolHandler", url).Start()
	case "darwin":
		exec.Command("open", url).Start()
	default:
		exec.Command("xdg-open", url).Start()
	}
}
// Options d'une fenêtre d'application (WebView2) lancée dans un sous-processus.
type winOpts struct {
	URL, Title, Data string
	W, H             int
	Max, Full        bool
	Extra            []string
}

// win : une fenêtre ouverte par appWindow (sous-processus WebView2 ou navigateur).
type win struct {
	p     *os.Process
	done  chan struct{}
	owned bool // fenêtre WebView2 : le processus vit exactement aussi longtemps que la fenêtre
}

func cmdWin(c *exec.Cmd, owned bool) *win {
	w := &win{p: c.Process, done: make(chan struct{}), owned: owned}
	go func() { c.Wait(); close(w.done) }()
	return w
}

// copie récursive (reprise des sauvegardes de l'ancien profil Edge/Chrome)
func copyTree(src, dst string) {
	filepath.WalkDir(src, func(p string, d fs.DirEntry, err error) error {
		if err != nil {
			return nil
		}
		rel, _ := filepath.Rel(src, p)
		t := filepath.Join(dst, rel)
		if d.IsDir() {
			os.MkdirAll(t, 0o755)
			return nil
		}
		if b, e := os.ReadFile(p); e == nil {
			os.WriteFile(t, b, 0o644)
		}
		return nil
	})
}

// migrateProfile reprend les données locales (sauvegardes, connexion) de l'ancien
// profil navigateur la première fois que la fenêtre WebView2 est utilisée.
func migrateProfile(old, data string) {
	ev := filepath.Join(data, "EBWebView")
	if exists(ev) {
		return
	}
	for _, n := range []string{"Local Storage", "IndexedDB"} {
		if src := filepath.Join(old, "Default", n); exists(src) {
			copyTree(src, filepath.Join(ev, "Default", n))
		}
	}
}

// wvWindow ouvre la page dans une fenêtre d'application Windows (WebView2) :
// ni barre d'adresse, ni écran d'accueil du navigateur, ni pub.
func wvWindow(url, profile string, extra []string) *win {
	if runtime.GOOS != "windows" || os.Getenv("DRK_NAVIGATEUR") != "" {
		return nil
	}
	me, err := os.Executable()
	if err != nil {
		return nil
	}
	o := winOpts{URL: url, Data: filepath.Join(baseDir(), profile+"-app"), W: 1240, H: 760, Title: "Drakaina Launcher"}
	if profile != "launcher" {
		o.Title = "Drakaina Tail"
	}
	for _, a := range extra {
		switch {
		case strings.HasPrefix(a, "--window-size="):
			fmt.Sscanf(a[len("--window-size="):], "%d,%d", &o.W, &o.H)
		case a == "--start-maximized":
			o.Max = true
		case a == "--start-fullscreen":
			o.Full = true
		case strings.Contains(a, "crash"):
			// propre au navigateur
		default:
			o.Extra = append(o.Extra, a)
		}
	}
	migrateProfile(filepath.Join(baseDir(), profile), o.Data)
	j, _ := json.Marshal(o)
	c := exec.Command(me, "--fenetre", base64.StdEncoding.EncodeToString(j))
	out, err := c.StdoutPipe()
	if err != nil || c.Start() != nil {
		return nil
	}
	ok := make(chan bool, 1)
	go func() {
		r := bufio.NewReader(out)
		l, _ := r.ReadString('\n')
		ok <- strings.TrimSpace(l) == "OK"
		io.Copy(io.Discard, r)
	}()
	w := cmdWin(c, true)
	select {
	case good := <-ok:
		if good {
			return w
		}
	case <-time.After(40 * time.Second):
		return w // lent à démarrer, mais vivant
	}
	c.Process.Kill()
	return nil
}

// Réglages qui coupent les écrans de bienvenue, suggestions et promotions d'Edge/Chrome
// (utilisés seulement si la fenêtre d'application n'est pas disponible).
const browserQuiet = "--disable-features=Translate,msEdgeTranslate,msEdgeSidebarV2,msHubApps,msEdgeShoppingUI,msShoppingExp,EdgeCollections,msEdgeCollections," +
	"msUndersideButton,msEdgeWelcomePage,msImplicitSignin,msEdgeRewards,msPersonalizationExperience,msEdgeDiscover,msEdgeCopilot,msWebAssist,MediaRouter,OptimizationHints"

func appWindow(url, profile string, extra ...string) *win {
	if w := wvWindow(url, profile, extra); w != nil {
		return w
	}
	pd := filepath.Join(baseDir(), profile)
	os.MkdirAll(pd, 0o755)
	// marque le profil comme déjà configuré : pas d'écran « Bienvenue dans Edge »
	if fr := filepath.Join(pd, "First Run"); !exists(fr) {
		os.WriteFile(fr, nil, 0o644)
	}
	for _, b := range browsers() {
		if !exists(b) {
			continue
		}
		args := append([]string{"--app=" + url, "--user-data-dir=" + pd, "--no-first-run", "--no-default-browser-check",
			"--disable-sync", "--no-pings", "--disable-default-apps", "--disable-background-networking", "--no-service-autorun",
			"--disable-component-update", "--disable-domain-reliability", "--disable-search-engine-choice-screen",
			"--ignore-gpu-blocklist", "--enable-gpu-rasterization", "--enable-zero-copy", "--autoplay-policy=no-user-gesture-required", browserQuiet}, extra...)
		c := exec.Command(b, args...)
		if c.Start() == nil {
			return cmdWin(c, false)
		}
	}
	openDefault(url)
	return nil
}

// watch suit la fermeture d'une fenêtre lancée par appWindow.
// Fenêtre d'application : sa fin = fermeture. Navigateur : si le processus se termine
// en moins de 6 s, il a confié la fenêtre à un processus déjà ouvert et on bascule
// alors sur les signaux de la page (pings).
func watch(w *win, alive, hand *atomic.Bool, onEnd func()) {
	if w == nil {
		hand.Store(true)
		return
	}
	alive.Store(true)
	hand.Store(false)
	t0 := time.Now()
	go func() {
		<-w.done
		alive.Store(false)
		if !w.owned && time.Since(t0) < 6*time.Second {
			hand.Store(true)
			return
		}
		if onEnd != nil {
			onEnd()
		}
	}()
}

func play(g *Game) error {
	mu.Lock()
	kind, exe, installed := g.Kind, g.Exe, g.Installed
	mu.Unlock()
	if installed == "" {
		return errors.New("le jeu n'est pas installé")
	}
	dir := gamesDir(g.ID)
	if kind == "exe" {
		p := filepath.Join(dir, exe)
		cmd := exec.Command(p)
		cmd.Dir = filepath.Dir(p)
		if err := cmd.Start(); err != nil {
			return errors.New("impossible de lancer " + exe)
		}
		return nil
	}
	gameDir = dir
	if gameSrv == nil {
		var ln net.Listener
		var err error
		for _, p := range []string{"47811", "47812", "47813", "47814"} {
			if ln, err = net.Listen("tcp", "127.0.0.1:"+p); err == nil {
				break
			}
		}
		if ln == nil {
			return errors.New("port du jeu occupé : ferme l'ancien Drakaina Tail.exe puis réessaie")
		}
		gameSrv = &http.Server{Handler: http.HandlerFunc(gameHandler)}
		go gameSrv.Serve(ln)
		gameAddr = "http://" + ln.Addr().String() + "/"
	}
	gamePing.Store(time.Now().Unix() + 40)
	ex := []string{"--start-maximized"}
	if cfg.UnlockFPS == nil || *cfg.UnlockFPS {
		ex = append(ex, "--disable-frame-rate-limit", "--disable-gpu-vsync")
	}
	ex = append(ex, gameFlags()...)
	if cfg.Fullscreen {
		ex = append(ex, "--start-fullscreen")
	}
	if gameRunning() && gameProc != nil {
		return nil // déjà ouvert
	}
	ex = append(ex, "--disable-session-crashed-bubble", "--hide-crash-restore-bubble")
	c := appWindow(gameAddr, "profil", ex...)
	if c != nil {
		gameProc = c.p
	}
	gameBye.Store(0)
	watch(c, &gameAlive, &gameHand, func() { gamePing.Store(0); gameProc = nil })
	return nil
}

var gameAddr string

/* ---------- API ---------- */
func jsonOut(w http.ResponseWriter, v any) {
	w.Header().Set("Content-Type", "application/json; charset=utf-8")
	w.Header().Set("Cache-Control", "no-store")
	json.NewEncoder(w).Encode(v)
}
func state() any {
	mu.Lock()
	defer mu.Unlock()
	ids := []string{"tail", "tail221", "abyss"}
	var gs []*Game
	for _, id := range ids {
		g := cfg.Games[id]
		g.Running = id == "tail" && gameRunning()
		cp := *g
		gs = append(gs, &cp)
	}
	return map[string]any{"games": gs, "closeOnRun": cfg.CloseOnRun, "fullscreen": cfg.Fullscreen, "unlockFps": cfg.UnlockFPS == nil || *cfg.UnlockFPS, "shortcut": cfg.Shortcut, "version": launcherVersion, "launcherUpdate": launcherUpd.Load(), "dir": filepath.Join(baseDir(), "jeux"), "os": runtime.GOOS}
}

func api(w http.ResponseWriter, r *http.Request) {
	uiPing.Store(time.Now().Unix())
	p := strings.TrimPrefix(r.URL.Path, "/api/")
	id := r.URL.Query().Get("g")
	mu.Lock()
	g := cfg.Games[id]
	mu.Unlock()
	switch p {
	case "ping":
		w.WriteHeader(204)
	case "reopen":
		if !uiAlive.Load() {
			watch(appWindow("http://"+r.Host+"/", "launcher", "--window-size=1240,760"), &uiAlive, &uiHand, nil)
		}
		w.WriteHeader(204)
	case "selfupdate":
		if err := selfUpdate(); err != nil {
			jsonOut(w, map[string]any{"ok": false, "err": err.Error()})
			return
		}
		jsonOut(w, map[string]any{"ok": true})
	case "bye":
		uiBye.Store(time.Now().Unix())
		w.WriteHeader(204)
	case "state":
		jsonOut(w, state())
	case "check":
		if g != nil {
			go check(g)
		}
		jsonOut(w, map[string]bool{"ok": true})
	case "install":
		if g == nil {
			http.Error(w, "jeu inconnu", 400)
			return
		}
		mu.Lock()
		st := g.Status
		mu.Unlock()
		if st != "downloading" && st != "extracting" {
			go install(g)
		}
		jsonOut(w, map[string]bool{"ok": true})
	case "play":
		if g == nil {
			http.Error(w, "jeu inconnu", 400)
			return
		}
		if err := play(g); err != nil {
			jsonOut(w, map[string]string{"err": err.Error()})
			return
		}
		jsonOut(w, map[string]any{"ok": true, "close": cfg.CloseOnRun})
	case "uninstall":
		if g == nil {
			return
		}
		os.RemoveAll(gamesDir(g.ID))
		mu.Lock()
		g.Installed, g.Kind, g.Exe = "", "", ""
		saveCfg()
		mu.Unlock()
		jsonOut(w, map[string]bool{"ok": true})
	case "repo":
		if g == nil {
			return
		}
		mu.Lock()
		g.Repo = strings.TrimSpace(r.URL.Query().Get("v"))
		g.Releases, g.Latest, g.Err = nil, nil, ""
		saveCfg()
		mu.Unlock()
		go check(g)
		jsonOut(w, map[string]bool{"ok": true})
	case "opt":
		mu.Lock()
		cfg.CloseOnRun = r.URL.Query().Get("close") == "1"
		cfg.Fullscreen = r.URL.Query().Get("full") == "1"
		if v := r.URL.Query().Get("unlock"); v != "" {
			b := v == "1"
			cfg.UnlockFPS = &b
		}
		saveCfg()
		mu.Unlock()
		jsonOut(w, map[string]bool{"ok": true})
	case "shortcut":
		exe, _ := installSelf()
		if err := makeShortcuts(exe); err != nil {
			jsonOut(w, map[string]any{"err": "Impossible de créer le raccourci : " + err.Error()})
			return
		}
		mu.Lock()
		cfg.Shortcut = true
		saveCfg()
		mu.Unlock()
		jsonOut(w, map[string]any{"ok": true})
	case "folder":
		d := filepath.Join(baseDir(), "jeux")
		if g != nil {
			d = gamesDir(g.ID)
		}
		os.MkdirAll(d, 0o755)
		switch runtime.GOOS {
		case "windows":
			exec.Command("explorer", d).Start()
		case "darwin":
			exec.Command("open", d).Start()
		default:
			exec.Command("xdg-open", d).Start()
		}
		jsonOut(w, map[string]bool{"ok": true})
	case "link":
		u := r.URL.Query().Get("u")
		if strings.HasPrefix(u, "https://") {
			openDefault(u)
		}
		jsonOut(w, map[string]bool{"ok": true})
	case "quit":
		jsonOut(w, map[string]bool{"ok": true})
		go func() { time.Sleep(300 * time.Millisecond); os.Exit(0) }()
	default:
		http.NotFound(w, r)
	}
}

func uiHandler() http.Handler {
	sub, _ := fs.Sub(uiFS, "ui")
	fsrv := http.FileServer(http.FS(sub))
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if strings.HasPrefix(r.URL.Path, "/api/") {
			api(w, r)
			return
		}
		w.Header().Set("Cache-Control", "no-cache")
		fsrv.ServeHTTP(w, r)
	})
}

/* ---------- mise à jour automatique du launcher ---------- */
var launcherUpd atomic.Value // string : version disponible

func verNewer(a, b string) bool { // a > b ?
	pa, pb := strings.Split(strings.TrimPrefix(a, "v"), "."), strings.Split(strings.TrimPrefix(b, "v"), ".")
	for i := 0; i < 3; i++ {
		var x, y int
		if i < len(pa) {
			fmt.Sscan(pa[i], &x)
		}
		if i < len(pb) {
			fmt.Sscan(pb[i], &y)
		}
		if x != y {
			return x > y
		}
	}
	return false
}
func rawBase() string {
	if v := os.Getenv("DRK_GH_RAW"); v != "" {
		return v
	}
	return "https://raw.githubusercontent.com"
}
func checkLauncher() {
	req, _ := http.NewRequest("GET", rawBase()+"/"+cleanRepo(defaultRepo)+"/main/jeu/version.json?t="+fmt.Sprint(time.Now().Unix()/120), nil)
	req.Header.Set("User-Agent", "DrakainaLauncher/"+launcherVersion)
	r, err := hc.Do(req)
	if err != nil {
		return
	}
	defer r.Body.Close()
	var vf struct {
		Launcher struct {
			Version string `json:"version"`
		} `json:"launcher"`
	}
	if json.NewDecoder(r.Body).Decode(&vf) == nil && vf.Launcher.Version != "" && verNewer(vf.Launcher.Version, launcherVersion) {
		launcherUpd.Store(vf.Launcher.Version)
	}
}
func selfUpdate() error {
	me, err := os.Executable()
	if err != nil {
		return err
	}
	cl := &http.Client{Timeout: 5 * time.Minute}
	req, _ := http.NewRequest("GET", rawBase()+"/"+cleanRepo(defaultRepo)+"/main/Drakaina-Launcher.exe?t="+fmt.Sprint(time.Now().Unix()), nil)
	req.Header.Set("User-Agent", "DrakainaLauncher/"+launcherVersion)
	r, err := cl.Do(req)
	if err != nil {
		return errors.New("téléchargement impossible")
	}
	defer r.Body.Close()
	if r.StatusCode != 200 {
		return fmt.Errorf("téléchargement impossible (%d)", r.StatusCode)
	}
	b, err := io.ReadAll(r.Body)
	if err != nil || len(b) < 1<<20 || b[0] != 'M' || b[1] != 'Z' {
		return errors.New("fichier reçu invalide")
	}
	nw := me + ".new"
	if err := os.WriteFile(nw, b, 0o755); err != nil {
		return errors.New("écriture impossible")
	}
	old := me + ".old"
	os.Remove(old)
	if err := os.Rename(me, old); err != nil {
		os.Remove(nw)
		return errors.New("remplacement impossible")
	}
	if err := os.Rename(nw, me); err != nil {
		os.Rename(old, me)
		return errors.New("remplacement impossible")
	}
	c := exec.Command(me, "--apres-maj")
	c.Dir = filepath.Dir(me)
	if err := c.Start(); err != nil {
		return errors.New("redémarrage impossible")
	}
	go func() { time.Sleep(300 * time.Millisecond); os.Exit(0) }()
	return nil
}

func main() {
	if len(os.Args) > 2 && os.Args[1] == "--fenetre" {
		var o winOpts
		if b, err := base64.StdEncoding.DecodeString(os.Args[2]); err == nil && json.Unmarshal(b, &o) == nil {
			os.Exit(runWindow(o))
		}
		os.Exit(3)
	}
	for _, a := range os.Args[1:] {
		if a == "--apres-maj" {
			time.Sleep(1500 * time.Millisecond) // laisse l'ancienne version se fermer
		}
	}
	if me, err := os.Executable(); err == nil {
		go func() {
			for i := 0; i < 5; i++ {
				if os.Remove(me+".old") == nil || !exists(me+".old") {
					return
				}
				time.Sleep(2 * time.Second)
			}
		}()
	}
	var ln net.Listener
	var err error
	for _, p := range []string{"47830", "47831", "47832"} {
		ln, err = net.Listen("tcp", "127.0.0.1:"+p)
		if err == nil {
			break
		}
		// un launcher tourne déjà : on rouvre simplement sa fenêtre
		if r, e := hc.Get("http://127.0.0.1:" + p + "/api/ping"); e == nil && r.StatusCode == 204 {
			// c'est lui qui rouvre (et surveille) sa fenêtre
			if r2, e2 := hc.Get("http://127.0.0.1:" + p + "/api/reopen"); e2 != nil || r2.StatusCode != 204 {
				appWindow("http://127.0.0.1:"+p+"/", "launcher", "--window-size=1240,760")
			}
			return
		}
	}
	if ln == nil {
		return
	}
	loadCfg()
	if exe, copied := installSelf(); copied || !cfg.Shortcut {
		go func() {
			if makeShortcuts(exe) == nil {
				mu.Lock()
				cfg.Shortcut = true
				saveCfg()
				mu.Unlock()
			}
		}()
	}
	saveCfg()
	for _, g := range cfg.Games {
		go check(g)
	}
	go func() {
		for {
			checkLauncher()
			time.Sleep(20 * time.Minute)
		}
	}()
	go http.Serve(ln, uiHandler())
	url := "http://" + ln.Addr().String() + "/"
	uiPing.Store(time.Now().Unix() + 40)
	watch(appWindow(url, "launcher", "--window-size=1240,760"), &uiAlive, &uiHand, nil)
	for {
		time.Sleep(2 * time.Second)
		now := time.Now().Unix()
		// fenêtre du launcher fermée ?
		uiClosed := false
		if uiAlive.Load() {
			uiClosed = false
		} else if !uiHand.Load() {
			uiClosed = true
		} else {
			b, lp := uiBye.Load(), uiPing.Load()
			// fermée si elle a dit au revoir sans reprendre ses pings, ou silence très long
			// (une fenêtre en arrière-plan est ralentie par le navigateur, d'où la grande marge)
			uiClosed = (b > 0 && b >= lp && now-b > 5) || now-lp > 1800
		}
		if uiClosed && !gameRunning() && busyN.Load() == 0 {
			return
		}
	}
}
