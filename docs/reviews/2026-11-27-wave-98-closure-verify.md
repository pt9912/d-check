# Verifikation — Closure-Trigger von wave-98 am Endstand

- **Rolle:** Verifier (Modul 11), Closure-Schritt 1 (repo-weiter Beleg)
- **Gegenstand:** [wave-98](../plan/planning/done/wave-98/wave-98-baseline-v700.md) §3, Kriterien (a) bis (g) samt Plan-Änderung zu
  (b) und (f); (e) nur auf die Deckung durch das
  [Architect-Verdikt](2026-11-27-wave-98-trigger-audit.md); nebenbei Schritt 19 aus `300164b0`
- **Stand:** HEAD `9426498b`, Arbeitsbaum vor diesem Report sauber. Vor-Bump `738d2bca` (so benennt ihn MR-081; der
  Eltern-Commit des ersten Bump-Commits ist `214a980f`, er weicht nur in einem Slice-Plan ab; (d1) und die Dateiliste
  zu (g) sind für beide gleich)
- **Modell-ID:** claude-sonnet-5-5
- **Datum:** 2026-11-27
- **Wegwerf:** Klon, alter Baseline-Baum und Zwischendateien im Scratchpad, danach entfernt; das dabei entstandene
  Image `d-check:probe-vorher` ebenfalls. Die schweren Läufe liefen nacheinander; fremde Container blieben unberührt

## Verdikt

**Die Welle kann in diesem Stand nicht schließen.** (a), (b), (c), (d), (f) und die erste Hälfte von (g) sind selbst
gemessen und halten. Offen sind: die **zweite Hälfte von (g)**, die nach Wortlaut scheitert (V-1, Entscheidung des
Auftraggebers), **(e)**, das das Verdikt nur teilweise abdeckt und für das `wave-98-results.md` noch fehlt (V-2), und
die Closure-Notiz selbst. `make fullbuild` habe ich nicht selbst bestätigt (V-6).

| Kriterium | Ergebnis |
|---|---|
| Alle vier Slices in `done/` | erfüllt |
| `make fullbuild` grün auf dem Endstand | behauptet, nicht von mir bestätigt (V-6) |
| (a) Pin und Bestand | erfüllt |
| (b) kein lebender Verweis auf den alten Pin | erfüllt, in der Fassung der Plan-Änderung |
| (c) Zitate und Verweise | erfüllt (Hinweis V-7) |
| (d) Produkt nur an den benannten Stellen | erfüllt; der CHANGELOG-Hinweis aus (d4) gehört noch in die Closure-Notiz |
| (e) Trigger-Audit | **noch nicht erfüllt** (V-2) |
| (f) Entscheidungsvorlage | erfüllt |
| (g) neue Namen gesehen | erste Hälfte erfüllt |
| (g) Bestand bleibt (`git diff --stat -M`) | **scheitert nach Wortlaut** (V-1) |
| Closure-Notiz `wave-98-results.md` | fehlt noch |

## Befunde

| ID | Schwere | Gegenstand | Befund |
|---|---|---|---|
| V-1 | MEDIUM | (g), zweite Hälfte | Das Kommando nennt 27 Dateien; vier davon sind die Slices dieser Welle als Zugänge und kein Nachzug. Der Wortlaut scheitert allein daran, und er widerspricht dem ersten Closure-Trigger, der genau diese vier in `done/` verlangt. Die übrigen 23 ändern nur Link-Ziele aus Frage 5 (Tabelle unten). |
| V-2 | MEDIUM | (e) | Das Verdikt nennt selbst *Nicht Gegenstand: Carveouts, die Adaptions-Trigger*. Damit deckt es den Wortlaut nicht ab: Der namentlich verlangte Trigger von MR-080 und die Klasse Carveout fehlen, und der Beleg in `wave-98-results.md` existiert nicht. |
| V-3 | LOW | Erweiterung zu (g) | „Zusätzlich genau `slice-295` bis `slice-298` als Zugänge“ reicht für `9426498b`. Die Closure schreibt aber weiter nach `done/` (Welle-Plan, `wave-98-results.md`, Archivierung nach `done/wave-98/`); danach nennt dasselbe Kommando mehr. Die Entscheidung sollte den Messstand mitnennen (vor dem ersten Closure-Move). |
| V-4 | LOW | `implement-slice.md` Schritt 18 | Schritt 18 führt weiter „die dieses Repo führt — z. B. ein Mutations-Sensor“. Einen solchen Sensor gibt es nicht (`git grep -i` nach Mutations-Sensor, Mutationstest und einem Target `mutat…` über Makefiles, `.claude`, `harness`, `AGENTS.md`, Skills und `tools`: allein diese Zeile). `300164b0` hat den Verweis nur in Schritt 19 entfernt; die Zeile in 18 ist älter. |
| V-5 | LOW | `implement-slice.md` Schritt 19 | „Bleibt er grün, erreicht seine Eingabe die Regel nicht oder seine Zusicherung prüft sie nicht“ ist als Aufzählung nicht vollständig. Grün bleibt ein Test auch, wenn die zurückgenommene Regel an zweiter Stelle gehalten wird, die Mutation verhaltensgleich ist oder gar nicht im geprüften Bau ankommt. Dann passt keine der beiden genannten Abhilfen. Aus der Logik des Satzes gelesen, an keinem Fall des Repos gemessen. |
| V-6 | INFO | `make fullbuild` | Laut Planner auf `afa8828f` grün; eine Ausgabe habe ich nicht gesehen. `git diff --name-only afa8828f..HEAD` nennt drei Markdown-Dateien (`implement-slice.md`, ein `state.md`, das Trigger-Audit), die Angabe „seither nur Dokumente“ stimmt; ich habe den Lauf deshalb nicht wiederholt. Selbst gefahren sind seine Anteile `gates`, `completeness-check` und `verify-closure-notes`, **nicht** `image-test` und `bench`. |
| V-7 | INFO | (c) | Die acht `d-check:cite`-Spannen der vier Slices liegen am Endstand unter `done/` und damit außerhalb des `citations`-Scopes; `make doc-check` erreicht sie nicht mehr. Gesondert geprüft (Kopie in einen gescannten Pfad): 0 `citation-*`-Befunde, eine absichtlich verschobene Spanne meldet `citation-mismatch`. |
| V-8 | INFO | Register | Zwei `state.md` nennen jetzt „Schritt 19“ für zwei verschiedene Regeln: `testfall-faehrt-seine-regel-nicht` (Mutation) und `erkennungs-regex-nur-gegen-positivfaelle-getestet` (Negativliste, die heute unnummeriert nach Schritt 16 steht). Die zweite Angabe ist seit der Umnummerierung `f7944d05` überholt, nicht durch diese Welle. |

Sonst habe ich an Schritt 19 nichts gefunden, was nicht stimmt: Die Beschreibung der alten Fassung im Verdikt deckt
sich mit dem Diff, und die drei Belege der Beobachtung tragen, was dort über sie gesagt wird. Die Paarung zu
`seit wave-98` ist erst prüfbar, wenn `wave-98-results.md` den Eintrag mit `liegt in` führt.

## Messungen je Kriterium

### (a)

`make baseline-verify`: Exit 0, 55 Dateien. `make baseline-freshness`: Exit 0, „Pin v7.0.0 ist der neueste
Release-Tag“ und „gepinnter Tag v7.0.0 upstream unverändert“.

### (b)

Das Kommando des Kriteriums nennt **9** Dateien: `.d-check.yml`, die ADRs 0112 bis 0116, die Welle,
`baseline-v700-neuerungen.md`, MR-081. Das ist die erwartete Menge der Plan-Änderung. Die Vorlage: **3** Zeilen,
**0** Link-Ziele. Symlinks unter `.claude/rules/`: 0 mit altem Pin, keiner hängt. Über das Kriterium hinaus:
`.harness/baseline/` führt nur `v7.0.0`; eine Suche nach den Schreibweisen ohne `v` und mit Bindestrich trifft in
lebenden Dateien nur Datei- und Ankernamen von MR-080 und `slice-277`.

### (c)

- `make doc-check` ohne Befund (1354 Dateien).
- Spannen auf den Baum, am Stand `738d2bca` ohne Planning, Reviews und aufgelöste Adaptionen: **15**; derselbe
  Zeilenbereich in beiden Bäumen verglichen: **7** verschoben. Am Endstand kommen die Spanne in MR-083 und 44 in der
  Vorlage hinzu; die Welle-Datei führt keine.
- `ignore-refs`: im Diff `738d2bca..HEAD` genau die fünf datei-skopierten Einträge und der eine
  `codepaths`-Eintrag.
- `make adr-check RANGE=738d2bca..HEAD`: Exit 0, 75 Commits, 0 Befunde. `make trace-check` über dieselbe Spanne: Exit 0.
- Bewusst gebrochen, im Klon: alter Zeilenbereich im Reviewer-Skill ergibt `citation-mismatch`; ohne die fünf Einträge
  5 × `target-missing` in den ADRs; ohne den `codepaths`-Eintrag 121 × `codepath-missing` in 81 Dateien.

### (d)

- **(d1)** Das Kommando nennt genau `manual.go`, `cli_manual_test.go`, `diagnose_test.go` (je Pfad-Konstante,
  `go:embed`, Testerwartung); keine Kommentarprosa, kein Standardwert, kein Grund-Code.
- **(d2)** `make blackbox-probe REF=738d2bca`: Exit 0, byte-identisch über **20** Vergleiche.
- **(d3)** `--manual`, Vorher-Image aus `738d2bca` gegen `d-check:latest`, alle abweichenden Zeilen klassifiziert:

  | Begriff | (i) | (ii) | (iii) | (iv) | (v) | sonst |
  |---|---|---|---|---|---|---|
  | `planning` | 1 | 0 | 0 | 0 | 0 | 0 |
  | `Spezifikation` | 1 | 158 | 1 | 0 | 1 | 0 |
  | `manual` | 1 | 0 | 0 | 0 | 1 | 0 |

  Die Handbuch-Zeile (iv) liegt in keinem der drei Ausschnitte; im Quell-Diff des Handbuchs ist sie die einzige
  Änderung. Die Spezifikation weicht nach Normalisierung von (ii) und (iii) nur in Zeile 920 ab.
- **(d4)** Der Abschnitt zu `DC-FA-CLI-013` im Lastenheft ist vorher und nachher byte-gleich.

### (e)

Gedeckt vom Verdikt: ADR, Reifestufe, Hard Rule, dazu der Lese-Schritt des Registers. Nicht gedeckt: Carveout,
MR-080, Beleg in `wave-98-results.md`. Zur Sache selbst gemessen, damit der Planner es belegen kann: Das
Carveout-Verzeichnis führt unter *Aktive Carveouts* „Keine“; MR-080 liegt unter `harness/conventions/done/`, die
Zeile unter den aufgelösten Adaptionen nennt MR-081, und MR-081 führt „Löst auf: MR-080“. Die Zahlen und Urteile im
Verdikt habe ich auftragsgemäß nicht nachgemessen.

### (f)

Das Zählkommando ergibt **40**. Aus beiden Bäumen neu gerechnet: 54 und 55 Dateien, 47 gleichnamig, 38
byte-verschieden, 31 inhaltlich verschieden (19 Regelwerk, 12 Vorlagen), 7 nur Stempel, 7 umbenannt, 1 neu. Die
Nummern 1 bis 39 decken die 39 Dateien mit Bewegung, Nummer 40 nennt die sieben Stempel-Dateien. Jede nummerierte
Zeile trägt Klasse und Empfehlung. Ob die Klassen stimmen, ist hier nicht neu geprüft.

### (g), erste Hälfte

Im Wegwerf-Klon von `9426498b`; in der Gegenprobe ist der betroffene Teil auf die Fassung vor der Welle zurückgenommen:

| Probe | Ergebnis | Gegenprobe ohne die Arbeit der Welle |
|---|---|---|
| `wave-99-probe.md` ohne Zeiger, `make planning-check` | Exit 2, `wave-drift` | Globs auf `welle-*`: Exit 0, 0 Befunde |
| dieselbe Datei mit Zeiger | Exit 0 | — |
| `make archive-wave WELLE=wave-99`, Slice mit `**Welle:** wave-99` | Exit 0, 1 Slice, nichts geschrieben | alter `tools/archive-wave`: Exit 2, fail-closed |
| `make archive-wave WELLE=welle-97` | Exit 0, `slice-293` und `slice-294` | — |
| `wave-99-results.md` ohne den Abschnitt, `make verify-closure-notes` | Exit 2, `section-missing` | altes Closure-Profil: Exit 0 |
| `wave-99` im Körper von Lastenheft, Spezifikation, Sicht, ADR-0117 | 4 × `matrix-forbidden` | Klasse `wave` entfernt: 0 Befunde |

Zusatz für Closure-Schritt 4: `make archive-wave WELLE=wave-98` findet im Trockenlauf 4 Slices und 9 Reports.

### (g), zweite Hälfte

`git diff --stat -M 738d2bca..HEAD -- docs/plan/planning/done`: 27 Dateien. Vier Zugänge (`slice-295` bis
`slice-298`; über die Pfad-Grenze sieht Git keine Umbenennung) und 23 Änderungen mit zusammen 54 Zeilen. Je Datei:
den alten Stand genommen, **nur innerhalb von Link-Zielen** die zwei Ersetzungen aus Frage 5 angewandt
(`spezifikation.md` zu `specification.md`; bei `slice-274` zusätzlich der Baum `v6.18.1` zu `v7.0.0`) und byte-weise
mit dem neuen Stand verglichen. **Alle 23 sind identisch.** Keine Löschung, keine Umbenennung innerhalb von `done/`.

| Datei unter `done/` | geänderte Zeilen |
|---|---|
| `slice-229`, `slice-234`, `slice-237`, `welle-94-results`, `welle-96-results` | je 1 |
| `slice-232`, `slice-233` | je 2 |
| `welle-95-results` | 3 |
| `wellenlos/`: `slice-247`, `slice-270`, `slice-281` | je 1 |
| `wellenlos/`: `slice-250`, `slice-251`, `slice-262`, `slice-275` | je 2 |
| `wellenlos/`: `slice-249`, `slice-252`, `slice-256`, `slice-264` | je 3 |
| `wellenlos/slice-274` | 2 (davon 1 Baum-Link) |
| `wellenlos/slice-259` | 5 |
| `wellenlos/`: `slice-260`, `slice-276` | je 6 |

Der Zweck („Bestand bleibt“) hält auch über `done/` hinaus: Außerhalb des Baseline-Baums sind die Umbenennungen und
Löschungen seit `738d2bca` nur die Spezifikation, die Welle-Datei, MR-080 und die Lifecycle-Wege der Slices;
`archiv.zip` 188 zu 188 und unverändert, Register-Zeilen `welle-` 38 zu 38, die `seit welle-`-Anker außerhalb von
Planning und Reviews je Datei gleich.

## Weitere Sensoren auf `9426498b`

| Lauf | Ergebnis |
|---|---|
| `make gates` | Exit 0; Lint 0 Befunde, Coverage 94,90 % (Schwelle 93 %), Semgrep 0 Funde |
| `make verify-closure-notes` | Exit 0, 1206 Dateien |
| `make completeness-check` | Exit 0, 58 Anforderungen, 0 Waisen |
| `make archive-wave-test` (in keinem Sammel-Target, die Welle ändert das Werkzeug) | Exit 0 |
| `make mention-coverage` | Exit 0, 117 von 117 |
| `make baseline-probe` | Exit 0, 9 Proben |

## Grenzen dieses Belegs

Er gilt für `9426498b`. Die Closure schreibt danach weiter (Notiz, Roadmap, Moves, Archiv); (b), (c), die zweite
Hälfte von (g), `make gates` und `make verify-closure-notes` gehören nach diesen Commits erneut gelesen. CI-Läufe,
die Image-Prüfungen und der Benchmark sind nicht geprüft.
