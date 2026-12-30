//go:build !windows

package main

// Hors Windows, pas de fenêtre WebView2 : le launcher utilise Chrome/Edge en mode application.
func runWindow(o winOpts) int { return 3 }
