# `make image-test` — prüft die Distributions-Akzeptanzkriterien gegen das lokal gebaute Image

## Vertrag

Die Akzeptanzkriterien von
[`DC-FA-DIST-001`](../../spec/lastenheft.md#dc-fa-dist-001--docker-image) gegen
das lokal gebaute Image (`tools/image-test.sh`):

- Befund-Ausgabe und Exit-Code **nativ vs. Container byte-identisch** — das ist
  die Determinismus-Zusage an der Distributionsgrenze;
- der read-only-Mount ist vollständig;
- ein **fehlender** Mount endet mit Exit 2 und einem Hinweis, nicht mit einer
  stillen Leermenge.
- das Modul `pinsync` im Container unter `:ro`, mit fremdem Benutzer und ohne Netz:
  gleiche Werte Exit 0, ungleiche Exit 1 mit `pinsync-mismatch`, dieselbe Ausgabe wie
  gegen ein beschreibbares Repo, eine Symlink-Quelle Exit 2
  ([`DC-FA-PSYNC-001`](../../spec/lastenheft.md#dc-fa-psync-001--gleichheit-eines-wertes-an-mehreren-stellen-modul-pinsync-opt-in)).
- das Modul `linelength` im Container unter `:ro`, mit fremdem Benutzer und ohne Netz,
  bei `max-chars: 40`: Zeilen mit 39 und 40 Zeichen befundfrei, mit 41 ein Befund
  `line-chars-exceeded`; eine Mehrbyte-Zeile zählt Codepunkte, nicht Bytes; Fenced-Code,
  eine Tabellenzeile und eine Zeile mit einem Wort über der Grenze sind im Default
  ausgenommen, und jeder der drei Schalter aus macht genau seine Zeile zum Befund; die
  Bezugsmengen-Zeile auf stderr nennt geprüfte und ausgenommene Zeilen
  ([`DC-FA-LLEN-001`](../../spec/lastenheft.md#dc-fa-llen-001--zeilenlänge-in-markdown-dateien-modul-linelength-opt-in)).
- dazu zwei Modi über dieselbe Grenze: `--doctor`/`--repair` nativ vs. Container
  byte-identisch
  ([`DC-FA-CLI-007`](../../spec/lastenheft.md#dc-fa-cli-007--diagnose-modus),
  [`DC-FA-CLI-008`](../../spec/lastenheft.md#dc-fa-cli-008--reparatur-patch)), und
  `--manual` ohne Netz und ohne Mount, mit Abschnitten aus Handbuch und
  Spezifikation
  ([`DC-FA-CLI-013`](../../spec/lastenheft.md#dc-fa-cli-013--handbuch-und-spezifikation-aus-dem-werkzeug-lesen)).
- `--version` ohne Netz und ohne Mount: Exit 0, stderr leer, stdout genau `d-check <v>`,
  `<v>` aus dem Image-Label `org.opencontainers.image.version`
  ([`DC-FA-CLI-001`](../../spec/lastenheft.md#dc-fa-cli-001--aufruf-und-scan-wurzel)).

`make image-test` prüft die Variante der Host-Plattform (`$(IMAGE):latest`),
`make image-test-arm64` dieselben Kriterien gegen die `linux/arm64`-Variante
(`$(IMAGE):arm64`), Binary und Container auf dieser Plattform. Vor dem Vergleich
wird die ELF-Maschine des extrahierten Binaries gegen die verlangte Plattform
geprüft — ein Bild, das still die Host-Variante liefert, prüfte sonst die
falsche ([ADR-0102](../../docs/plan/adr/0102-multi-arch-index-und-spiegel-per-index-digest.md)).

## Grenze — was das Grün nicht abdeckt

1. **Geprüft wird das lokal gebaute Image, nicht das publizierte** — was
   Anwender ziehen, ist Gegenstand von [`image-scan`](image-scan.md), und das
   ist eine andere Frage mit anderem Bindepunkt. Dass das publizierte Binary
   das geprüfte ist, belegt im Release-Pfad `make image-publish` (Binary je
   Plattform aus dem gepushten Index gegen das geprüfte).
2. **`make image-test-arm64` braucht binfmt/QEMU für `arm64` auf dem Host.**
   Fehlt es, bricht der Lauf mit Hinweis ab (Exit 1), statt still zu
   überspringen. Die Release-Pipeline richtet es ein; lokal ist es Sache des
   Hosts.
3. **`make image-test-arm64` belegt die arm64-Variante, nicht einen
   arm64-Host.** Auf dem amd64-Runner laufen Binary und Container unter
   **demselben** QEMU, und die Plattform ist per `--platform` erzwungen. Dass
   ein echter arm64-Host die Variante **selbst** wählt (Kriterium „Boundary
   (Plattform)" von
   [`DC-FA-DIST-001`](../../spec/lastenheft.md#dc-fa-dist-001--docker-image)),
   ist die Index-Auflösung der Container-Laufzeit; belegt ist davon nur die
   Vorbedingung — der gepushte Index trägt ein `linux/arm64`-Manifest
   (`make image-publish`). Ein Fehler, der nur auf echter arm64-Hardware
   auftritt und unter QEMU nicht, bleibt unentdeckt.
4. **Der `--version`-Vergleich belegt eine gesetzte Version nur in einem Bau mit
   gesetzter `VERSION`.** Zeile und Label stammen aus demselben Bau-Argument;
   ohne `VERSION` tragen beide `0.0.0-dev`, und ein Bau, bei dem der Wert das
   Binary nicht erreicht, bleibt dann grün.

## Ausgabe und Ausgänge

| Exit | Bedeutung |
|---|---|
| 0 | Kriterien erfüllt |
| 1 | ein Kriterium verfehlt, die Binary-Plattform falsch oder das Binary auf dem Host nicht ausführbar — die Meldung nennt, welches |

## Bindung

`make image-test`: Bestandteil von `make ci` und `make fullbuild`.
`make image-test-arm64`: Schritt in `release.yml`, nicht in `ci`.
[`DC-FA-DIST-001`](../../spec/lastenheft.md#dc-fa-dist-001--docker-image) ·
[`DC-FA-CLI-001`](../../spec/lastenheft.md#dc-fa-cli-001--aufruf-und-scan-wurzel) ·
[`DC-QA-02`](../../spec/lastenheft.md#dc-qa-02--determinismus) ·
[`DC-FA-CLI-007`](../../spec/lastenheft.md#dc-fa-cli-007--diagnose-modus) ·
[`DC-FA-CLI-008`](../../spec/lastenheft.md#dc-fa-cli-008--reparatur-patch) ·
[`DC-FA-CLI-013`](../../spec/lastenheft.md#dc-fa-cli-013--handbuch-und-spezifikation-aus-dem-werkzeug-lesen) ·
[`DC-FA-MET-001`](../../spec/lastenheft.md#dc-fa-met-001--kennzahl-eines-planungsdokuments-gegen-messung-aus-git-modul-metrics-opt-in) ·
[`DC-FA-PSYNC-001`](../../spec/lastenheft.md#dc-fa-psync-001--gleichheit-eines-wertes-an-mehreren-stellen-modul-pinsync-opt-in) ·
[`DC-FA-LLEN-001`](../../spec/lastenheft.md#dc-fa-llen-001--zeilenlänge-in-markdown-dateien-modul-linelength-opt-in) ·
[ADR-0102](../../docs/plan/adr/0102-multi-arch-index-und-spiegel-per-index-digest.md)
