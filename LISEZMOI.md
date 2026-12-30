# Drakaina Launcher : le code source

Le lanceur de Drakaina Tail (Windows), en Go avec WebView2.

Compiler (Go 1.24) :

```
GOOS=windows GOARCH=amd64 CGO_ENABLED=0 go build -ldflags="-H windowsgui -s -w -X main.defaultRepo=atodrakaina12/Drakaina-Tail" -o Drakaina-Launcher.exe .
```

Puis publier `Drakaina-Launcher.exe` à la racine de la branche `main`, et le numéro de version (`launcherVersion` dans `main.go`) dans `jeu/version.json` → `launcher.version` de la branche `main` : les lanceurs déjà installés proposent alors la mise à jour.

Les cartes du lanceur :
- `tail` : Drakaina Tail (branche `refonte`, version 3 et suivantes)
- `tail221` : Drakaina Tail 2.2.1, l'ancienne version (branche `godot`)
- `abyss` : Drakaina Eternal Abyss (dépôt à choisir dans les réglages)
