package cli_test

import (
	"path/filepath"
	"strings"
	"testing"
)

// wantVersionLine ist die Zeile eines Baus ohne gesetzte Version; die Go-Suite
// baut ohne `-X`. Eine gesetzte Version hält tools/image-test.sh gegen das
// Image-Label.
const wantVersionLine = "d-check 0.0.0-dev\n"

// DC-FA-CLI-001: `--version` hinter dem Pfad-Argument (Aufruf des Images)
// liest die Scan-Wurzel nicht — sie fehlt oder trägt eine ungültige Config.
func TestCLI001_VersionOhneScan(t *testing.T) {
	broken := t.TempDir()
	write(t, broken, ".d-check.yml", "unbekannt: 1\n")
	if code, _, stderr := run(t, broken); code != 2 {
		t.Fatalf("Vorbedingung: Exit %d ohne --version, want 2 (stderr: %q)", code, stderr)
	}
	for name, root := range map[string]string{
		"Wurzel fehlt":     filepath.Join(t.TempDir(), "fehlt"),
		"Config ungültig": broken,
	} {
		code, stdout, stderr := run(t, root, "--version")
		if code != 0 || stdout != wantVersionLine || stderr != "" {
			t.Errorf("%s: Exit %d, stdout %q, stderr %q", name, code, stdout, stderr)
		}
	}
}

// DC-FA-CLI-001: `--version` geht den anderen repo-freien Modi vor und
// übergeht, was erst nach dem Lesen der Optionen auffiele.
func TestCLI001_VersionVorrang(t *testing.T) {
	for name, args := range map[string][]string{
		"--manual":              {"--manual", "planning", "--version"},
		"--print-config":        {"--print-config", "--version"},
		"--print-mk":            {"--print-mk", "--version"},
		"unbekanntes Modul":     {"--version", "--enable", "gibtsnicht"},
		"fehlende Config-Datei": {"--version", "--config", "nein.yml"},
	} {
		code, stdout, stderr := run(t, args...)
		if code != 0 || stdout != wantVersionLine || stderr != "" {
			t.Errorf("%s: Exit %d, stderr %q, stdout beginnt %.60q", name, code, stderr, stdout)
		}
	}
}

// DC-FA-CLI-001: ein Fehler, den das Lesen der Optionen erkennt, bleibt
// Exit 2 ohne Versions-Zeile.
func TestCLI001_VersionNutzungsfehler(t *testing.T) {
	for name, args := range map[string][]string{
		"unbekannte Option":        {"--version", "--gibt-es-nicht"},
		"falsch geschrieben":       {"--version", "---x"},
		"Option ohne Wert":         {"--version", "--enable"},
		"ungültiger Schalter-Wert": {"--version", "--json=ja"},
		"zweiter Pfad":             {"a", "b", "--version"},
		"leeres --config":          {"--version", "--config", ""},
		"leerer --manual-Begriff":  {"--version", "--manual", ""},
		"--json --yaml":            {"--version", "--json", "--yaml"},
	} {
		code, stdout, stderr := run(t, args...)
		if code != 2 || stdout != "" || !strings.HasPrefix(stderr, "d-check: error: ") {
			t.Errorf("%s: Exit %d, stdout %q, stderr %q", name, code, stdout, stderr)
		}
	}
}

// DC-FA-CLI-001: die Hilfe führt `-version`, und `--help` geht `--version` vor.
func TestCLI001_HilfeFuehrtVersion(t *testing.T) {
	code, stdout, stderr := run(t, "--version", "--help")
	if code != 0 || stdout != "" {
		t.Fatalf("Exit %d, stdout %q — die Hilfe geht vor", code, stdout)
	}
	if !strings.Contains(stderr, "\n  -version\n") {
		t.Fatalf("Hilfe ohne -version:\n%s", stderr)
	}
}
