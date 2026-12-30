//go:build !windows

package main

import (
	"errors"
	"os"
)

func makeShortcuts(exe string) error {
	return errors.New("raccourci disponible uniquement sur Windows")
}
func installSelf() (string, bool) {
	me, _ := os.Executable()
	return me, false
}
func gameFlags() []string { return nil }
