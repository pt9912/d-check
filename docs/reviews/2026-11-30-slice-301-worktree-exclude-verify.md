# Verifikations-Report: slice-301 — 2026-11-30

**Rolle:** Verifier (Modul 11), frischer Kontext. Geprüft gegen die DoD und den Plan von slice-301.

**Gegenstand:** Diff `f44fcdf9..5bc56ef2`. Der letzte Commit (`5bc56ef2`, Einarbeitung von F-1 und F-2) hat kein Review
gesehen; seine Aussagen sind hier am Image gemessen.

**Aufbau:** `make gates` im Arbeitsbaum des Repos. Die Ausschlüsse in einem frischen Klon mit echtem `git worktree`
unter `.claude/worktrees/` und eigenem Image-Namen. Die Wellen-Aussagen an Wegwerf-Verzeichnissen mit dem aus
`5bc56ef2` gebauten `d-check:latest`, `--network none`. Im Repo selbst wurde kein Arbeitsbaum angelegt.

## DoD

| Punkt | Urteil |
|---|---|
| 5b: Ausschlüsse | erfüllt |
| B1: Handbuch-Absatz | erfüllt |
| B2: Beispiel-Pfade | erfüllt |
| `make gates` grün | erfüllt (Exit 0) |
| Review-Report liegt vor | erfüllt; Datei noch nicht committet |
| Closure-Notiz, Register, Risiko-Ausgänge | offen (Closure) |
| Drei Paarungen | Sache der Welle-Closure |

## `make gates`

Exit 0, Schlusszeile `[gates] … green` mit allen zehn Gliedern. `doc-check` 1392 Dateien, 0 Befunde; `lint` 0 issues;
Coverage 94,90 % (Schwelle 93 %); `semgrep` 55 Regeln auf 75 Dateien, 0 findings; `a-check` 0 Befunde.

Über `f44fcdf9..HEAD`: `make trace-check` und `make adr-check` je 0 Befunde. `make review-coverage` 0 Befunde.

## 5b: Ausschlüsse (frischer Klon, `.git/info/exclude` dort ohne Eintrag)

| Stand mit Arbeitsbaum | Ergebnis |
|---|---|
| `5bc56ef2` | `make gates` Exit 0 |
| die drei Dateien auf `f44fcdf9` | `make -k gates` Exit 2: `doc-check` 4076 Befunde, `a-check` 110 |
| nur ohne den Eintrag in `scan.ignore` | `doc-check` rot, 3976 Befunde |
| nur ohne den Eintrag in `citations.scope.ignore` | `doc-check` rot, 100 Befunde (`citation-out-of-range`) |
| nur ohne den Eintrag in `.a-check.yml` | `a-check` rot, 110 Befunde |
| nur ohne die Zeile in `.gitignore` | `semgrep` Exit 0, aber 150 statt 75 Dateien |

- `semgrep` nennt ohne Arbeitsbaum, mit Arbeitsbaum und allen Zeilen je 75 Dateien.
- Die `.gitignore`-Zeile macht kein Gate rot. Ihr Beleg ist die Dateizahl; ohne sie bietet auch `git add -A` den
  Arbeitsbaum als eingebettetes Repository an.
- Das Muster ist an allen vier Stellen das aus dem Architect-Verdikt. In `.a-check.yml` ist es an der Wurzel verankert:
  eine Probe-Datei in einem tiefer liegenden Verzeichnis gleichen Namens wird gemeldet (im Review nicht geprüft).
- Die zwei Kommentare in `.d-check.yml` sind nachgezogen.
- Zusätzlich mit Arbeitsbaum, je Exit 0: `make verify-closure-notes`, `make completeness-check`,
  `make review-coverage`, `make mention-coverage`.

## B1: Handbuch-Absatz „Namen mit `wave-<NN>`“

Der Absatz fehlt am Stand `f44fcdf9`. Gemessen mit `waves.dir` und erfüllter Slice-Invariante:

| Satz | Messung | Urteil |
|---|---|---|
| Defaults erwarten `welle-<NN>` | am Code gelesen (`EffectiveGlob`, `EffectiveResultsGlob`) | stimmt |
| ohne Glob keine `wave-`-Dateien und -Registerzeilen, `welle-` weiter geprüft | `wave-`- und `welle-`-Verstöße gemischt: gemeldet wird nur `welle-` (`one` und `many`) | stimmt |
| ohne `welle-`-Bestand 0 Befunde, unter `one` nur mit Ruhe-Marker | `many`: 0 mit und ohne Marker; `one`: 0 mit Marker, `wave-drift` ohne; gleich bei nur geschlossener `welle-`-Historie | stimmt |
| `one` mit genau einem offenen `welle-`-Dokument umgekehrt | mit Marker `wave-drift`, ohne 0 Befunde | stimmt |
| nur ein Glob gibt Exit 2 (Präfixe) | `glob` allein und `results-glob` allein, beide Modi: Exit 2 mit Präfix-Meldung | stimmt |
| beide Globs prüfen `wave-`, Exit 1 | `wave-drift`, `wave-preview-exists`, `wave-unregistered`, `wave-results-missing` | stimmt |
| dann `welle-` nicht mehr | nur `welle-`-Verstöße: keine Aussage zu `welle-`; gemischt: 4 Befunde, alle zu `wave-` | stimmt |
| Kennung braucht Ziffern | `wave-cache-warmup` als Datei, Notiz und Zeile wird nicht erkannt (mit Marker 0 Befunde) | stimmt |

Unter `one` ohne Marker meldet die Prüfung bei „nur `welle-`-Bestand, beide Globs“ ein `wave-drift` („kein flaches
Wellendokument“). Das folgt aus dem Satz und widerspricht ihm nicht.

Nicht gesagt, aber auch nicht falsch behauptet: mit **zwei** offenen `welle-`-Dokumenten unter `one` gilt wieder der
erste Fall (Marker: 0 Befunde; ohne: `wave-drift`).

Die Tabellen der zwei Plan-Änderungen stimmen in den hier nachgefahrenen Zeilen.

## B2: Beispiel-Pfade

- `git grep -c 'spec/spezifikation\.md'` über die vier Dateien: am Stand `f44fcdf9` je 2, am Stand `5bc56ef2` leer.
- `make test` grün.
- `--print-config` und `--suggest-config ai-harness`: Image aus `f44fcdf9` nennt den alten, Image aus `5bc56ef2` den
  neuen Namen.
- Wirkung des neuen Vorschlags, an zwei Mini-Repos mit einem Abwärtsverweis Lastenheft → Spezifikation:

| Dateiname im Repo | Image `f44fcdf9` | Image `5bc56ef2` |
|---|---|---|
| `specification.md` | 0 Befunde | `matrix-downward`, Exit 1 |
| `spezifikation.md` | `matrix-downward`, Exit 1 | 0 Befunde |

- **Kein Test hält B2:** Mit den vier Dateien auf `f44fcdf9` bleibt `make test` grün. Der DoD-Beleg ist der `git grep`;
  ein Rückfall auf den alten Namen fiele keinem Sensor auf.

## Plan-Konformität

Geändert sind genau die Dateien aus §3 und der Plan selbst. Die Abgrenzung aus §1 ist eingehalten (Default-Globs,
keine Erkennung des Dateinamens, Code-Kommentare, `.dockerignore`, kein Absatz zu parallelen Läufen).

## Für die Closure

1. Review-Report und diesen Report committen. `5bc56ef2` ist ohne Review; die Messung oben deckt seine Aussagen.
2. Risiko 1 (ungemessene Targets): mit Arbeitsbaum hier gefahren: `gates`, `verify-closure-notes`,
   `completeness-check`, `review-coverage`, `mention-coverage`. Weiter nicht gefahren: `image-test`, `bench`,
   `trace-check`, `adr-check`, `blackbox-probe`, `selbstpruefung`.
3. Risiko 2 (Konsument mit altem Namen): jetzt gemessen, siehe B2. Nennung für die Release-Prep (`CHANGELOG.md`:
   `--print-config` und `--suggest-config` nennen einen anderen Pfad).
4. Risiko 3 (Ausschluss ohne Träger): die Bedingung für *entfallen* ist erfüllt.
5. Register, Entscheidung beim Planner: Anlass für je einen Beleg bei `BEO-ALL/grenz-aussage-ohne-ihre-bedingung`
   (Plan-Änderung vor dem Code und Review F-2) und bei `BEO-ALL/grenzen-liste-wird-als-vollstaendig-gelesen` (Review
   F-1).
6. Welle-Closure: Trigger (b) verlangt den Klon-Lauf mit Arbeitsbaum erneut am Endstand; Trigger (c) nennt die
   B2-Abweichung der Black-Box-Probe schon.
7. Nennungen ohne Auftrag: `.dockerignore` nimmt die Arbeitsbäume nicht aus; eine per `git add -f` getrackte Datei
   dort prüfen `d-check` und a-check nicht (Verdikt, angenommen).
