# Changelog

Alle nennenswerten Änderungen an diesem Projekt werden in dieser Datei
dokumentiert. Das Format folgt [Keep a Changelog](https://keepachangelog.com/de/1.1.0/),
die Versionierung folgt [SemVer](https://semver.org/lang/de/).

## [0.94.0] — 2026-11-30

### Added

- **`d-check --version`** gibt eine Zeile `d-check <version>` aus und endet mit Exit 0, ohne zu scannen
  ([`DC-FA-CLI-001`](spec/lastenheft.md#dc-fa-cli-001--aufruf-und-scan-wurzel), Lastenheft 0.116.2). Exit 2 bleiben
  Fehler, die schon das Lesen der Optionen erkennt; `--help` geht vor.

### Changed

- **`--print-config` und `--suggest-config` schlagen `spec/specification.md` vor** statt `spec/spezifikation.md`. Wer
  den neuen Vorschlag in ein Repo übernimmt, dessen Datei noch `spezifikation.md` heißt, bekommt für sie keinen
  `matrix`-Befund mehr und auch keinen Hinweis; der Pfad ist anzupassen.
- **`--manual` gibt die Spezifikation unter dem neuen Namen aus:** Die Kopfzeile lautet
  `==> spec/specification.md:<n>`. Wer auf `==> spec/spezifikation.md:` filtert, muss das anpassen.
- Handbuch: was die Wellen-Prüfung bei `wave-<NN>`-Namen sieht, und ein Hinweis zu Repositorys, denen man nicht
  traut ([ADR-0119](docs/plan/adr/0119-checked-repository-is-trusted.md): `d-check` traut dem geprüften Repository).

### Changed (Repo-intern)

- Go-Basis-Image neu gebaut, Dockerfile-Frontend 1.29, `moby/buildkit` 0.35.1; Digests an Frontend und `make tidy`;
  meldende Frische-Achsen für Digest-Pins ohne Leser ([ADR-0011](docs/plan/adr/0011-digest-pins-build-gate-images.md)).
- Baseline `v7.0.0`; die Spezifikation heißt [`spec/specification.md`](spec/specification.md); neue Wellen heißen
  `wave-<NN>` ([ADR-0117](docs/plan/adr/0117-wellen-namen-ueber-die-konfiguration.md)).

## [0.93.0] — 2026-11-24

### Added

- **`vcs.follow-renames`: ein Link-Nachzug auf die umbenannte Datei ist keine Drift**
  ([`DC-FA-VCS-001`](spec/lastenheft.md#dc-fa-vcs-001--git-diff-immutabilität-des-core-über-eine-commit-range-modul-vcs-opt-in),
  Lastenheft 0.114.3, [ADR-0115](docs/plan/adr/0115-vcs-folgt-umbenennung.md); Anlass: GitHub-Issue 18).
  Bisher meldete `vcs` einen Nachzug nur dann nicht als `core-drift-vcs`, wenn die Datei mit
  demselben Namen umzog (`ignore-link-targets`); zieht eine `Accepted`-ADR einen Link auf eine
  umbenannte Datei nach, war das Drift. Mit dem neuen opt-in-Schlüssel `vcs.follow-renames: true`
  (Default aus) folgt das Modul einer Umbenennung der Range. Eine Umbenennung führt einen Pfad aus
  BASE mit gleichem Inhalt (Blob-Kennung und Art; das Ausführbar-Bit zählt nicht) auf einen neuen Pfad,
  der in HEAD liegt und in BASE nicht lag — gelesen je Commit der Range, Ketten laufen entlang der
  Abstammung. Mehrdeutige Fälle bleiben Drift (zwei Quellen auf ein Ende, ein Tausch, ein Pfad,
  der in der Kette gelöscht und neu belegt wird), ebenso die Umbenennung der immutablen Datei selbst,
  ein Anker, ein Linktext und jedes Umbiegen auf eine andere Datei. Ist die Basis kein Vorfahr von
  HEAD, trägt die Range keine Umbenennung, und das Modul urteilt wie ohne den Schlüssel; ein
  unlesbares Objekt ist Exit 2. Mit `ignore-link-targets` zusammen gilt: ein Ziel, das an einer
  Umbenennung teilnimmt, gleicht nur einem Ziel mit demselben Ende. Ohne den Schlüssel
  byte-identisch zu v0.92.0 für `--range` (60 Vergleiche, eine Ausnahme siehe Changed); die Laufzeit
  über 100 Commits liegt beim 1,37-Fachen. Handbuch, Abschnitt zu `vcs`.

### Changed

- **`linelength.exempt-tables` nimmt auch eine eingerückte Tabellenzeile aus** (geänderte Zusage;
  [`DC-FA-LLEN-001`](spec/lastenheft.md#dc-fa-llen-001--zeilenlänge-in-markdown-dateien-modul-linelength-opt-in),
  Lastenheft 0.115.1, [ADR-0116](docs/plan/adr/0116-linelength-eingerueckte-tabellenzeilen.md);
  Anlass: GitHub-Issue 20). Eine Zeile, vor deren erstem `|` höchstens drei Leerzeichen (U+0020)
  stehen, gilt jetzt als Tabellenzeile — etwa eine Tabelle in einem Listenpunkt. **Ein Bestand mit
  solchen Zeilen wird dadurch grüner.** Vier und mehr Leerzeichen, ein Tab, U+00A0, `> |` und
  eine Tabelle unter einer längeren Listenmarke wie `10. ` bleiben ein Befund; ohne
  Listen-Erkennung in der geteilten Lexik trägt die Ausnahme keinen Listenkontext. Kein neuer
  Schlüssel; mit `exempt-tables: false` wird jede `|`-Zeile wieder gemessen. Die übrigen Module,
  die eine Tabellenzeile lesen (`targets`, `planning.waves`, `structure`), ändern sich nicht. Vorher-
  und Nachher-Image über 1176 Vergleiche: 180 Abweichungen, alle in den Fällen mit einer
  eingerückten Zeile und aktiver Ausnahme. Handbuch §4.28.
- **`vcs --staged`: Im Index zählen nur Datei, ausführbare Datei und Symlink**, wie im Baum.
  Ersetzt ein Gitlink eine immutable Datei an ihrem Pfad, endete der Lauf bisher mit Exit 2
  (`object not found`) und meldet jetzt `core-drift-vcs`, wie im `--range`-Modus. Das ist die einzige
  Abweichung gegenüber v0.92.0 ohne den neuen Schlüssel.

### Changed (Repo-intern)

- Das eigene Profil schaltet `vcs.follow-renames` ein
  ([ADR-0115](docs/plan/adr/0115-vcs-folgt-umbenennung.md) Entscheidung 7); `make adr-check` lässt damit
  den Nachzug auf eine umbenannte Spec-Datei durch.
- Neue Dokumentations-Regel 18 (eine Festlegung im Slice-Plan zitiert die Stelle, die sie trägt) und
  eine Erweiterung der Regel 13 (eine wiedergegebene Grenze nimmt ihre Bedingung mit) in `AGENTS.md` §5.

## [0.92.0] — 2026-11-23

### Added

- **Neues Modul `linelength`: Zeichen je Zeile in Markdown-Dateien begrenzen**
  ([`DC-FA-LLEN-001`](spec/lastenheft.md#dc-fa-llen-001--zeilenlänge-in-markdown-dateien-modul-linelength-opt-in),
  Lastenheft 0.113.2, [ADR-0114](docs/plan/adr/0114-linelength-modul.md), opt-in über
  `--enable linelength`). Eine Zeile einer `.md`-Datei der Scan-Menge mit mehr Unicode-Codepunkten
  als `linelength.max-chars` ist ein Befund `line-chars-exceeded`; die Meldung nennt gemessene Länge
  und Grenze. Gezählt wird die rohe Zeile samt Einrückung, Inline-Code, Link-Zielen und HTML; ein
  `\r` am Zeilenende zählt nicht, eine Zeile genau auf der Grenze ist befundfrei. Drei Ausnahmen,
  jede im Default an und einzeln abschaltbar: Fenced-Code samt Zäunen (`exempt-code-blocks`), Zeilen
  außerhalb von Fenced-Code, die mit `|` beginnen (`exempt-tables`), und Zeilen mit einem Wort, das
  allein länger als die Grenze ist, etwa eine lange URL (`exempt-unbreakable`). Fenced-Code und
  Tabellenzeile erkennt das Modul wie die übrigen Module. Kein Zeilen-Marker: `d-check:ignore` wirkt
  nicht. Eingabefehler sind Exit 2: `max-chars` fehlt, ist keine ganze Zahl oder kleiner als 1, ein
  Schalter ist nicht `true`/`false`, einer der vier eigenen Werte steht ohne Wert da, ein Schlüssel
  ist unbekannt — auch ohne aktives Modul. Eine leere Menge ist kein Fehler. Die Bezugsmenge auf
  stderr nennt Dateien, Zeilen und die über ein Wort ausgenommenen Zeilen. Neue Schlüssel
  `linelength.*`; `--print-config` führt sie. Ohne `linelength`-Konfiguration ist der Lauf
  byte-identisch zu v0.91.0 (`make blackbox-probe`, 20 Vergleiche). Lastenheft §5 nimmt die
  Zeilenlänge vom Ausschluss der Markdown-Lint-Prüfungen aus. Handbuch §4.28.

### Security

- Abhängigkeiten gehoben ([ADR-0067](docs/plan/adr/0067-dependabot-als-hebender-kanal.md),
  Dependabot-PR #19): `golang.org/x/net` v0.62.0 behebt CVE-2026-78661 (HIGH), die der Nachtlauf
  `image-scan` im Image v0.91.0 meldete; dazu `golang.org/x/crypto` v0.59.0, `golang.org/x/sys`
  v0.50.0, `github.com/sergi/go-diff` v1.4.5. Compiler-Toolchain im Image auf Go 1.27.4
  ([ADR-0011](docs/plan/adr/0011-digest-pins-build-gate-images.md)). Keine Änderung der
  Konfiguration, der Grund-Codes oder der Ausgabe des Werkzeugs.

### Changed (Repo-intern)

- **`make image-test` fährt eine Phase für `linelength`:** Grenze, Zähleinheit und die drei
  Ausnahmen unter `:ro`, mit fremdem Benutzer und ohne Netz.
- Dependabot-PR #16: `docker/login-action` 4.8.0 in der Release-Pipeline
  ([ADR-0067](docs/plan/adr/0067-dependabot-als-hebender-kanal.md)).
- Gate-Werkzeuge gehoben: `semgrep` 1.186.0
  ([ADR-0010](docs/plan/adr/0010-semgrep-hermetisches-gate.md)) und `a-check` v0.24.0
  ([ADR-0029](docs/plan/adr/0029-arch-check-via-a-check.md)), je mit unveränderten Befunden.

## [0.91.0] — 2026-10-31

### Added

- **Neues Modul `pinsync`: gleiche Werte an mehreren Dateistellen gegeneinander prüfen**
  ([`DC-FA-PSYNC-001`](spec/lastenheft.md#dc-fa-psync-001--gleichheit-eines-wertes-an-mehreren-stellen-modul-pinsync-opt-in),
  Lastenheft 0.111.1, opt-in über `--enable pinsync`). Ein benannter Pin hat mindestens zwei
  Quellen, je eine Datei und einen RE2-Ausdruck mit genau einer Fanggruppe. Das Modul liest zeilenweise
  (`\n`, ein `\r` am Zeilenende gehört nicht zur Zeile); eine Zeile trifft, wenn die erste Passung des
  Ausdrucks eine nicht leere Gruppe hat. Je Quelle muss genau eine Zeile treffen; verglichen wird gegen
  die erste Quelle mit genau einem Treffer, byte-genau. Drei Grund-Codes: `pinsync-mismatch`
  (ungleiche Werte, die Meldung nennt alle), `pinsync-no-match` (Zeile 1) und `pinsync-ambiguous`
  (erste Treffer-Zeile, die Meldung nennt alle). Eingabefehler sind Exit 2: kein oder doppelter Pin,
  fehlender Name, weniger als zwei Quellen, ein Pfad mit `..`, absolut, Glob oder abschließendem `/`,
  ein Ausdruck, der nicht kompiliert oder nicht genau eine Gruppe hat, dieselbe Stelle zweimal in
  einem Pin, eine Quelle, die fehlt, ein Verzeichnis oder nicht lesbar ist, und ein **Symlink als
  Quelle** (auch als Verzeichnis-Segment). Die Quellen liegen außerhalb der Scan-Menge; das Modul
  schreibt nie, braucht kein Netz und kein git. Die Zusammenfassung nennt Pins und gelesene Quellen
  (`pinsync: <P> Pin(s) geprüft, <S> Quelle(n) gelesen`). Gleichheit, keine Aktualität; es gibt keinen
  Schalter für ein führendes `v` (der Ausdruck trägt `v?` vor der Gruppe). Neue Schlüssel
  `pinsync.*`; `--print-config` führt sie. Ohne `pinsync`-Konfiguration ist der Lauf byte-identisch zu
  v0.90.0 (`make blackbox-probe`, 20 Vergleiche). Grenzen (Hardlink, Bind-Mount, FIFO als Quelle,
  zwei gleichwertige Ausdrücke derselben Datei, `?=` im Makefile) stehen in der Anforderung und im
  Handbuch. Anlass: GitHub-Issue 14. Handbuch §4.27.

### Changed

- **Das eigene Gate `make doc-check` prüft `GO_VERSION` und `GOLANGCI_LINT_VERSION`** in `Dockerfile`
  und `Makefile` mit `pinsync`; ein Wert, in nur einer Datei gehoben, färbt den Lauf rot
  (`pinsync-mismatch` mit Fundstelle).
- **`make image-test` fährt eine Phase für `pinsync`:** Wertvergleich unter `:ro`, mit fremdem Benutzer
  und ohne Netz, dieselbe Ausgabe wie gegen ein beschreibbares Repo.

## [0.90.0] — 2026-10-30

### Added

- **Neues Modul `metrics`: Kennzahl eines Planungsdokuments gegen Messung aus git**
  ([`DC-FA-MET-001`](spec/lastenheft.md#dc-fa-met-001--kennzahl-eines-planungsdokuments-gegen-messung-aus-git-modul-metrics-opt-in),
  Lastenheft 0.110.3, opt-in über `--enable metrics`). Ein Plan trägt einen umzäunten Block
  (`schluessel: wert`, kein YAML) mit Pfaden, Basis, Schätzung und Marke und eine Tabelle; das
  Modul hält die Marke gegen die konfigurierte, ganzzahlige Formel
  (`rounding · ⌈numerator · Schätzung / denominator⌉`, Schwellenregel für ein Pflichtfeld), die
  Zeilen-Summe aus git (Einfügungen plus Löschungen wie `git diff --numstat --no-renames`, ohne
  git-Binary, lesend, netzlos) gegen die Marke und jeden Ausnahme-Eintrag `<N> | <Grund>` auf
  einen nicht leeren Grund; die Schätzung zählt es aus der Tabelle des Plans (Zeilen je Klasse,
  konfigurierbarer Kopf). Fünf Grund-Codes: `metrics-limit-mismatch`, `metrics-estimate-mismatch`,
  `metrics-over-limit`, `metrics-reason-empty`, `metrics-cut-reason-missing`. Ein
  Eingabefehler eines Plans (Block, Zahl, Tabelle, Basis) und ein fehlendes `.git` sind Exit 2;
  Hinweise (kein Block, Marke ausstehend mit berechneten Zahlen, nicht gezählte Dateien, Pfade ohne
  Vorkommen) tragen den Exit nicht. Der VCS-Port erhält dafür die Methode `LineChanges`. Neue
  Schlüssel `metrics.*` (Pflicht: `plans-dir`, `block`, `surcharge`, `rounding`, `table`);
  `--print-config` führt sie. Ohne `metrics`-Konfiguration ist der Lauf byte-identisch zu v0.89.0
  (`make blackbox-probe`). Grenzen der Gleichheit mit `numstat` (Diff-Heuristik der Bibliothek bei
  verschobenen Blöcken, `.gitattributes`, Submodule, flache Klone) stehen in der Anforderung.
  Anlass: GitHub-Issue 13. Handbuch §4.26.

## [0.89.0] — 2026-10-30

### Added

- **`--print-mk` trägt ein vierzehntes Target: `doc-manual`**
  ([`DC-FA-CLI-010`](spec/lastenheft.md#dc-fa-cli-010--makefile-fragment-ausgeben),
  [`DC-FA-CLI-013`](spec/lastenheft.md#dc-fa-cli-013--handbuch-und-spezifikation-aus-dem-werkzeug-lesen),
  Lastenheft 0.109.0). `make doc-manual MANUAL=<begriff>` ruft das gepinnte Image mit
  `--manual "<begriff>"` und gibt die Abschnitte von Benutzerhandbuch und Spezifikation auf
  stdout aus (Recipe-Echo unterdrückt, ohne `--enable`/`--disable`). `MANUAL` ist nicht
  vorbelegt: ohne Wert endet das Target mit dem Exit 2 des Werkzeugs. Ein Begriff mit
  Leerzeichen bleibt einer; `"`, `$` und Backtick im Begriff gehören dem Shell-Quoting von
  `make` und sind nicht zugesagt. Wer `d-check.mk` eingebunden hat, erzeugt es mit
  `d-check --print-mk > d-check.mk` neu, um das Target zu bekommen. Anlass: Frage des
  Auftraggebers.

### Changed (Doku)

- Benutzerhandbuch und READMEs korrigiert, ohne Software-Änderung: der Widerspruch zu
  mehreren Spalten der Bedingung `table.column` (eine Liste unter einem Selektor), die
  Aufzählung der Module mit `exempt-paths`, der Marker im Modul `diagrams`, der Grund-Code
  `closure-note-ambiguous` in §4.17, die Beschreibung des Moduls `versions`, die Modulzahl
  im Dogfooding-Absatz der READMEs (zwölf statt elf) und einige Tippfehler. Chronik und
  Repo-Messwerte stehen nicht mehr im Fließtext des Handbuchs; die Beispiele pinnen die
  Version statt `:latest`.

## [0.88.0] — 2026-10-30

### Changed

- **`--trace` erkennt Slices mit Namens-Kennung ohne Konfiguration**
  ([`DC-FA-CLI-009`](spec/lastenheft.md#dc-fa-cli-009--requirements-traceability-matrix),
  [ADR-0110](docs/plan/adr/0110-trace-default-erkennt-namens-slices.md), Lastenheft 0.107.0).
  Ohne `trace.slices.file-pattern` gilt der Ziffern-Fall `slice-NNN-…md` wie bisher
  (Kennung `slice-NNN`), sonst der Namens-Fall `slice-<name>.md` (Kennung = Basisname
  ohne `.md`, nur `[a-z0-9-]`). Namens-Dateien unter einem Pfadsegment `observations`
  unterhalb von `trace.slices.dir` — die Belege des Beobachtungs-Registers — sind keine
  Slices; ein gesetztes `file-pattern` gilt unverändert und ohne diesen Ausschluss.
  **Nicht rein additiv:** ein Repo mit Namens-Slices und ohne `trace`-Block bekommt eine
  andere RTM — Anforderungen, die bisher als `WAISE` standen, weil ihr Slice übersehen
  wurde, gelten nun als gedeckt, und `--trace --require-complete` endet dafür mit Exit 0.
  Die RTM eines Repos mit Slices der Ziffern-Form ist gegen v0.87.1 byte-identisch
  (Text, `--json`, `--yaml`). Anlass: GitHub-Issue 11.

### Added

- **`hostpaths.variables`: `$HOME/…`, `${HOME}/…` und `"$HOME"/…` als Home-Verweis, opt-in**
  ([`DC-FA-HOST-001`](spec/lastenheft.md#dc-fa-host-001--host-lokale-absolute-pfade-modul-hostpaths-opt-in),
  [ADR-0111](docs/plan/adr/0111-hostpaths-variablen-home-opt-in.md), Lastenheft 0.108.0).
  Eine Liste von Shell-Variablen-Namen (ohne `$`); mit der Punkt-Segment-Regel der Tilde
  (`$HOME/.config/x` bleibt still). `hostpaths.exempt-targets` akzeptiert `$`-Globs, die
  mit einer genannten Variablen beginnen; ein `$`-Glob ohne passende Variable und ein
  Eintrag, der kein Shell-Variablen-Name ist, sind Exit 2. Ohne den Schlüssel ist der
  Befundsatz byte-identisch zu v0.87.1 (Text, `--json`, `--yaml`). Mit dem Schlüssel
  meldet ein Fund hinter einer gelisteten Variablen unter dem Variablen-Pfad
  (`${HOME}/<Präfix>/x`, nicht mehr als Unix-Fund); ein `exempt-targets`-Glob auf den
  Unix-Teil trifft dann nicht mehr. Überlappende Treffer melden genau einmal, der früher
  beginnende gewinnt. Anlass: GitHub-Issue 12.

### Changed (Repo-intern)

- Dependabot-PR #10: `docker/login-action` 4.7.0 in der Release-Pipeline
  ([ADR-0067](docs/plan/adr/0067-dependabot-als-hebender-kanal.md)).
- Build-Toolchain gehoben ([ADR-0011](docs/plan/adr/0011-digest-pins-build-gate-images.md)):
  Compiler-Toolchain 1.27.3 im Image, dazu `golangci-lint` v2.15.0
  ([ADR-0006](docs/plan/adr/0006-lint-profil-solid.md)), `semgrep` 1.182.0
  ([ADR-0010](docs/plan/adr/0010-semgrep-hermetisches-gate.md)) und `a-check` v0.23.2
  ([ADR-0029](docs/plan/adr/0029-arch-check-via-a-check.md)) als Gate-Werkzeuge.
- Baseline-Pin auf v6.18.1 ([MR-080](harness/conventions.md#mr-080)), Stop-Hook mit
  HEAD-Stempel ([MR-079](harness/conventions.md#mr-079)), `reviews`-`require-promises`
  in der Repo-Konfiguration ([ADR-0081](docs/plan/adr/0081-reviews-modul.md)).

## [0.87.1] — 2026-10-20

### Security

- Abhängigkeiten gehoben ([ADR-0067](docs/plan/adr/0067-dependabot-als-hebender-kanal.md),
  Dependabot-PR #9): `github.com/go-git/go-git/v5` v5.19.3,
  `github.com/Microsoft/go-winio` v0.6.4, `golang.org/x/crypto` v0.58.0,
  `golang.org/x/net` v0.61.0, `golang.org/x/sys` v0.49.0. Keine Änderung der
  Konfiguration, der Grund-Codes oder der Ausgabe des Werkzeugs; `make ci` ist grün.

### Changed

- slice-275 — **CI: der Push-Lauf fällt bei nicht auflösbarer Basis auf die
  Default-Branch-Range zurück**
  ([ADR-0109](docs/plan/adr/0109-ci-push-range-faellt-bei-force-push-zurueck.md)).
  Ein Force-Push (etwa ein Dependabot-Rebase) färbt den Push-Lauf nicht mehr
  rot; auf dem Default-Branch bleibt die nicht auflösbare Basis ein Fehler.
  Betrifft die Repo-CI, nicht das Image.

## [0.87.0] — 2026-10-20

### Added

- slice-274 — **`trace.requirements` als Liste von Quellen: Überschriften und
  Tabellenzeilen einer Datei in einer RTM**
  ([`DC-FA-REQ-001`](spec/lastenheft.md#dc-fa-req-001--anforderungsquellen-als-headings-oder-tabellen),
  [ADR-0108](docs/plan/adr/0108-trace-requirements-als-liste-von-quellen.md)).
  Statt eines Objekts darf `trace.requirements` eine nichtleere Liste solcher
  Objekte sein; jeder Eintrag trägt dieselben Felder (`source`, `id-pattern`,
  `format`, bei `table` die `table.*`-Felder, `modality`) mit derselben
  Bedeutung, dieselbe `source` darf in mehreren Einträgen stehen. Die RTM führt
  die Vereinigung in Listenreihenfolge, die Summenzeile zählt über alle
  Einträge, `--require-complete` wertet die Vereinigung aus.
  - Eine Kennung, die zwei Einträge erkennen, ist ein Konfigurationsfehler
    (Exit 2) mit Kennung und beiden Einträgen; eine `first`/`last`-Politik über
    Einträge gibt es nicht. Eine leere Liste ist ebenfalls Exit 2.
  - Der Nullmengen-Guard gilt je Eintrag, fehlerhafte Einträge nennen ihren
    Index (`trace.requirements[1]: …`).
  - `modality` gilt je Eintrag und wird nicht vererbt; ein Eintrag ohne
    `modality` klassifiziert nicht, seine Waisen gatet `--require-complete`
    alle.
  - Referenzscan, Range-Validierung von `trace.coverage` und
    `trace.cross-consistency` erkennen eine Kennung, wenn sie auf das
    `id-pattern` mindestens eines Eintrags passt.
  - Die Objekt-Form und ein fehlender `trace`-Block bleiben gültig und liefern
    byte-identische Ausgabe (gemessen gegen den Stand vor der Änderung);
    `--print-config` und `--suggest-config` erzeugen weiter die Objekt-Form.
  - Strikte Konfiguration bleibt strikt: unbekannte Schlüssel in einem Eintrag
    sind Fehler, auch hinter YAML-Ankern und Merge-Keys (`<<: *anker`).
  Handbuch §4.25 und §5. Anlass: CR eines Adopters (Lastenheft mit
  Überschriften und Tabelle in einer Datei).

## [0.86.1] — 2026-10-10

### Security

- slice-273 — `golang.org/x/net` v0.60.0: behebt vier HTTP/2-Befunde im
  publizierten Image (CVE-2026-78663, CVE-2026-78659, CVE-2026-78660,
  CVE-2026-78669; ein Fremd-Scanner stuft sie als CRITICAL bzw. HIGH ein) und
  CVE-2026-97032 (MEDIUM). Keine Verhaltensänderung des Werkzeugs.

## [0.86.0] — 2026-10-09

### Added

- slice-266 — **`--manual <begriff>`: Handbuch und Spezifikation ohne Netz aus
  dem Werkzeug**
  ([`DC-FA-CLI-013`](spec/lastenheft.md#dc-fa-cli-013--handbuch-und-spezifikation-aus-dem-werkzeug-lesen),
  [ADR-0107](docs/plan/adr/0107-mitgelieferte-dokumente-im-modul-root.md)).
  Gibt die Abschnitte beider Dokumente aus, deren Überschrift den Begriff
  nennt, samt Unterabschnitten, je mit Kopfzeile `==> <datei>:<zeile>`. Die
  Dokumente sind ins Binary eingebettet, byte-gleich zum Build-Stand; kein
  Scan, kein Netz, kein Mount nötig. Die Spezifikation führt jede Anforderung
  unter ihrer Kennung als Überschrift — `--manual DC-FA-RVW-001` liefert etwa
  die Erkennungsregel von `reviews`.
- slice-271 — **`skip-allows-empty`: der Ruhezustand eines archivierenden
  Repos**
  ([`DC-FA-RVW-001`](spec/lastenheft.md#dc-fa-rvw-001--review-report-deckung-modul-reviews-opt-in),
  [`DC-FA-PLAN-001`](spec/lastenheft.md#dc-fa-plan-001--planning-lifecycle-konsistenz-modul-planning-opt-in),
  [`DC-FA-STRUCT-001`](spec/lastenheft.md#dc-fa-struct-001--struktur-invarianten-innerhalb-eines-dokuments-modul-structure-opt-in),
  [ADR-0106](docs/plan/adr/0106-skip-allows-empty-erklaert-den-ruhezustand.md)).
  Neben `skip-pattern` in `reviews`, `planning.closure` und je
  `structure`-Regel erklärt der Schlüssel eine Kandidatenmenge, die erst
  `skip-pattern` leert, zum Ruhezustand — dann kein Befund. Ohne ihn bleibt die
  Leere fail-closed, ohne `skip-pattern` ist er Exit 2. Ein Repo, dessen
  Slices alle archiviert sind, setzt `skip-pattern` **und**
  `skip-allows-empty: true`, mit Wellen dazu `recursive: true`.
- slice-261 — `--suggest-config ai-harness` (und `ai-harness-init`) schlägt
  für `matrix.exclude-sections` zusätzlich `"8. Historie"` vor, den Ort der
  Historie einer Spezifikation nach der Baseline-Vorlage
  ([`DC-FA-CLI-006`](spec/lastenheft.md#dc-fa-cli-006--konfigurations-vorschlag-aus-autoritäts-dokumenten)).

### Changed

- slice-272 — **`reviews.match: name` deckt nur den längsten passenden
  Slice-Namen**
  ([`DC-FA-RVW-001`](spec/lastenheft.md#dc-fa-rvw-001--review-report-deckung-modul-reviews-opt-in)).
  **Nicht rein additiv:** Trägt ein Report-Name auch einen längeren
  Slice-Basisnamen, der den kürzeren enthält, deckt er nur den längeren — der
  Report zu `slice-cache-warmup` deckt `slice-cache` nicht mehr. Gezählt
  werden alle Slice-Dateien, die das Modul sieht, auch archivierte Stubs. Ein
  Slice, den bisher nur der Report eines längeren Namens deckte, wird rot.
- Harness dieses Repos, **nicht** das Prüf-Verhalten des Werkzeugs: der
  Übergangs-Wächter `make verify-closure-notes` und `make review-coverage`
  prüfen die Slices in den Unterverzeichnissen von `done/` (slice-264,
  [ADR-0105](docs/plan/adr/0105-reviews-liest-done-unterverzeichnisse.md));
  die Spezifikation legt die Netz- und Nachtlauf-Werkzeuge fest (slice-262).

## [0.85.0] — 2026-10-09

### Changed

- slice-265 — **`reviews` erkennt die Zusage der Slice-Vorlage und ordnet
  Slug-Kennungen zu**
  ([`DC-FA-RVW-001`](spec/lastenheft.md#dc-fa-rvw-001--review-report-deckung-modul-reviews-opt-in)).
  **Nicht rein additiv — zwei Defaults ändern sich:** Die Zusage erkennt
  zusätzlich die Vorlagen-Form „Review durchgeführt" am Anfang eines
  Punkt-Teils, und eine Zusage, deren `slice-<NNN>`-Kennung unter `match: id`
  nicht lesbar ist, wird als `review-missing` gemeldet statt übersprungen. Ein
  Repo, das der Vorlage folgt und zu einem Slice keinen Report hat, wird damit
  rot. Neue Schlüssel: `promise-pattern` (eigene Zusage-Form), `match: name`
  (Zuordnung über den Basisnamen — **nötig für Slug-Kennungen**),
  `require-promises` (Kandidaten ohne Zusage sind ein Befund), `recursive` und
  `skip-pattern` (Unterverzeichnisse ohne archivierte Stubs).
- Die Releasing-Doku liegt jetzt unter
  [`docs/maintainer/releasing.md`](docs/maintainer/releasing.md) (slice-268,
  slice-269; [`MR-077`](harness/conventions.md#mr-077)) — Links von außen auf
  `docs/user/releasing.md` zeigen ins Leere.
- Harness dieses Repos, **nicht** das Prüf-Verhalten des Werkzeugs:
  `image-scan` prüft jede Plattform des Index (slice-257), neues Werkzeug
  `make blackbox-probe` (slice-258), Festlegungen der Harness-Werkzeuge in der
  Spezifikation (slice-259, slice-260).

### Added

- slice-267 — **`vcs.ignore-link-targets`: ein reiner Pfad-Nachzug ist keine
  Drift**
  ([`DC-FA-VCS-001`](spec/lastenheft.md#dc-fa-vcs-001--git-diff-immutabilität-des-core-über-eine-commit-range-modul-vcs-opt-in),
  [ADR-0103](docs/plan/adr/0103-adr-gate-laesst-pfad-nachzug-durch.md)). Zieht
  eine verlinkte Datei um, darf eine immutable Datei ihr folgen: ein Link-Ziel,
  das in BASE oder HEAD auflöst, wird vor dem Vergleich auf Dateiname und Anker
  normiert. Ein Ziel auf eine Datei mit anderem Namen oder auf keine
  existierende und jede Änderung am Linktext bleiben Drift. Opt-in, ohne den
  Schlüssel byte-identisch.
- slice-263 — **Closure-Prüfung über Unterverzeichnisse**
  ([`DC-FA-PLAN-001`](spec/lastenheft.md#dc-fa-plan-001--planning-lifecycle-konsistenz-modul-planning-opt-in),
  [`DC-FA-STRUCT-001`](spec/lastenheft.md#dc-fa-struct-001--struktur-invarianten-innerhalb-eines-dokuments-modul-structure-opt-in)):
  `planning.closure.recursive` und `planning.closure.skip-pattern` lesen
  abgeschlossene Slices auch aus Unterverzeichnissen und lassen archivierte
  Stubs aus; `structure[].skip-pattern` nimmt eine Datei je Regel nach ihrem
  Inhalt aus. Opt-in, ohne die Schlüssel byte-identisch.

### Security

- Image mit Go 1.27.2: behebt zwei HIGH-Befunde der Standardbibliothek im
  publizierten Image (CVE-2026-78667, CVE-2026-97031). Gate-Images:
  semgrep 1.180.0, a-check v0.23.1.

## [0.84.0] — 2026-10-07

### Added

- slice-256 — **Multi-Plattform-Image `linux/amd64` + `linux/arm64`**
  ([`DC-FA-DIST-001`](spec/lastenheft.md#dc-fa-dist-001--docker-image),
  [ADR-0102](docs/plan/adr/0102-multi-arch-index-und-spiegel-per-index-digest.md)).
  Jeder Tag ist ein OCI-Index beider Plattformen; `docker pull` wählt die
  Variante des Rechners selbst — auf Apple Silicon und arm64-Linux ohne
  Emulation. Gebaut wird per Cross-Compile; jede Variante wird **vor** der
  Veröffentlichung gegen die native Ausführung desselben Binaries geprüft
  (neues Target `make image-test-arm64`), der Index wird erst ohne Tag
  gepusht, gegengeprüft (Binary je Plattform gleich dem geprüften) und erst
  dann getaggt (`make image-publish`). Belegt im Lauf der Vorabversion
  `v0.84.0-rc.1`.

### Changed

- slice-256 — **Der Docker-Hub-Spiegel trägt denselben Index-Digest wie GHCR**
  ([`DC-FA-DIST-002`](spec/lastenheft.md#dc-fa-dist-002--docker-hub-spiegel)).
  Der Spiegel kopiert den Index samt Blobs, statt ein Bild neu zu pushen;
  geprüft wird der Index-Digest aus beiden Registries. Ein Digest-Pin gilt
  damit für beide — bis `v0.83.0` war der Manifest-Digest registry-lokal.
- Abhängigkeiten: `go-git/go-billy` 5.9.2, `ProtonMail/go-crypto` 1.5.2,
  `pjbgf/sha1cd` 0.7.0 (Dependabot,
  [ADR-0067](docs/plan/adr/0067-dependabot-als-hebender-kanal.md)); Basis- und
  Gate-Images: `golang:1.27.1`-Digest neu, semgrep 1.179.0, a-check v0.22.0.
- Harness und Release-Prozess dieses Repos, **nicht** das Prüf-Verhalten des
  Werkzeugs: Baseline-Pin auf `v6.17.0` (slice-253), das a-check-Target im
  Gate-Index (slice-254), Reviewer-Regeln der Baseline in den Reviewer-Skills
  (slice-255); `docs/user/releasing.md` regelt die Vorabversion (slice-256).

## [0.84.0-rc.1] — 2026-10-07

Vorabversion: sie trägt den neuen Release-Pfad erstmals gegen GHCR und Docker
Hub; `:latest` bleibt auf `v0.83.0`.

### Added

- slice-256 — **Multi-Plattform-Image `linux/amd64` + `linux/arm64`**
  ([`DC-FA-DIST-001`](spec/lastenheft.md#dc-fa-dist-001--docker-image),
  [ADR-0102](docs/plan/adr/0102-multi-arch-index-und-spiegel-per-index-digest.md)).
  Jeder Tag ist ein OCI-Index beider Plattformen; `docker pull` wählt die
  Variante des Rechners selbst — auf Apple Silicon und arm64-Linux ohne
  Emulation. Gebaut wird per Cross-Compile; jede Variante wird **vor** der
  Veröffentlichung gegen die native Ausführung desselben Binaries geprüft
  (neues Target `make image-test-arm64`), der Index wird erst ohne Tag
  gepusht, gegengeprüft (Binary je Plattform gleich dem geprüften) und erst
  dann getaggt (`make image-publish`).

### Changed

- slice-256 — **Der Docker-Hub-Spiegel trägt denselben Index-Digest wie GHCR**
  ([`DC-FA-DIST-002`](spec/lastenheft.md#dc-fa-dist-002--docker-hub-spiegel)).
  Der Spiegel kopiert den Index samt Blobs, statt ein Bild neu zu pushen;
  geprüft wird der Index-Digest aus beiden Registries. Ein Digest-Pin gilt
  damit für beide — bis `v0.83.0` war der Manifest-Digest registry-lokal.
- Abhängigkeiten: `go-git/go-billy` 5.9.2, `ProtonMail/go-crypto` 1.5.2,
  `pjbgf/sha1cd` 0.7.0 (Dependabot,
  [ADR-0067](docs/plan/adr/0067-dependabot-als-hebender-kanal.md)); Basis- und
  Gate-Images: `golang:1.27.1`-Digest neu, semgrep 1.179.0, a-check v0.22.0.
- Harness dieses Repos, **nicht** das Prüf-Verhalten des Werkzeugs:
  Baseline-Pin auf `v6.17.0` (slice-253), das a-check-Target im Gate-Index
  (slice-254), Reviewer-Regeln der Baseline in den Reviewer-Skills
  (slice-255).

## [0.83.0] — 2026-10-07

### Added

- slice-252 — **`targets` prüft opt-in die Disjunktheit der
  Autoritäts-Dateien** ([`DC-FA-TGT-001`](spec/lastenheft.md#dc-fa-tgt-001--deklarations-konsistenz-zwischen-doku-und-build-targets-modul-targets-opt-in),
  [ADR-0101](docs/plan/adr/0101-targets-authority-disjunkt.md)). Mit
  `targets.authority-disjoint: true` meldet ein Target, das mehr als eine
  `targets.authority`-Datei in der **ersten Zelle** einer Tabellenzeile
  führt, den neuen Grund-Code `gate-declared-twice` — an jeder führenden Zeile
  in einer späteren Datei, die Meldung nennt die Datei der ersten Nennung.
  Erwähnungen in anderen Zellen (etwa „eingehängt in `make gates`" in der
  Vertrag-Spalte) zählen nicht; `exempt-targets` nimmt nicht aus; die Prüfung
  läuft auch ohne `targets.makefiles`. Eine Doppelung innerhalb einer Datei
  ist kein Fall; ein symbolischer Link auf eine andere Autoritäts-Datei zählt
  als zweite Datei. Ohne den Schalter ist die Ausgabe byte-identisch. Anlass:
  die Baseline-Konvention (`ai-harness-course` `v6.16.0`) führt, dass kein
  Target in zwei Teilen des Gate-Index steht.

## [0.82.0] — 2026-10-06

### Added

- slice-251 — **`targets.authority` nimmt eine Liste an**
  ([`DC-FA-TGT-001`](spec/lastenheft.md#dc-fa-tgt-001--deklarations-konsistenz-zwischen-doku-und-build-targets-modul-targets-opt-in),
  [ADR-0100](docs/plan/adr/0100-targets-authority-liste.md)). Neben einem Pfad
  eine Liste wörtlicher Pfade; `gate-undocumented` misst gegen die Vereinigung
  der dort dokumentierten Targets. Eine Regel gilt als dokumentiert, wenn sie
  in mindestens einer Datei steht; eine Doppelnennung ist kein Befund. Eine
  fehlende Datei ist Exit 2, ebenso ein leerer, Null- oder Nicht-Skalar-
  Listeneintrag; eine leere Liste lässt die Prüfung entfallen wie
  `doc-tables: []`. Einträge bleiben wörtliche Pfade, auch mit
  Glob-Zeichen. Mit einer Datei — als String oder einelementige Liste — ist
  die Ausgabe byte-identisch, auch im Meldungstext und mit `--json` und
  `--doctor`; mit mehreren nennt die Meldung alle Dateien. Anlass ist ein
  Change Request des Adopters `ai-harness-init`.

## [0.81.0] — 2026-10-06

### Added

- slice-250 — **`targets.makefiles` nimmt Glob-Muster an**
  ([`DC-FA-TGT-001`](spec/lastenheft.md#dc-fa-tgt-001--deklarations-konsistenz-zwischen-doku-und-build-targets-modul-targets-opt-in),
  [ADR-0099](docs/plan/adr/0099-targets-makefiles-glob.md)). Ein Eintrag mit
  `*`, `?` oder `[` expandiert gegen die Repo-Wurzel, mit derselben
  segmentweisen Semantik wie die übrigen Glob-Schlüssel (`**` für beliebig
  viele Verzeichnisse). Jede Treffer-Datei wird wie ein wörtlicher Eintrag
  gelesen, Befunde nennen die echte Fragment-Datei. Ein Glob **ohne Treffer
  ist Exit 2**, wie eine fehlende wörtliche Datei; eine mehrfach erfasste
  Datei zählt einmal (verglichen über den bereinigten Pfad); ein ungültiges
  Muster ist beim Laden ein Konfigurationsfehler. Grenzen: unabhängig von
  `scan.roots`/`scan.ignore`; gesucht wird nur, wenn jede Komponente des
  festen Muster-Präfixes ein echtes Verzeichnis ist; ein symbolischer Link,
  den das Muster trifft, ist Exit 2 (wörtlich eintragen); fest übersprungene
  Verzeichnisse wie `build` und `vendor` werden unterhalb des Präfixes nicht
  betreten. `doc-tables` und `authority` bleiben wörtliche Pfade. Ohne
  Glob-Eintrag ist der Befundsatz byte-identisch — bis auf eine wörtlich
  doppelt, in zwei Schreibweisen genannte Datei, die jetzt einmal zählt.
  Anlass ist ein Change Request des Adopters `ai-harness-init`.

## [0.80.0] — 2026-10-05

### Added

- slice-249 — **Ventil `hostpaths.exempt-targets`**: Globs über den
  gemeldeten Pfad nehmen Unix- und Home-relative Funde aus; Windows- und
  UNC-Funde bleiben fest. Ein Glob muss mit `/` oder `~` beginnen, ein
  `hostpaths.prefixes`-Eintrag darf keine Tilde enthalten — beides sonst
  Exit 2. Ohne den Schlüssel ist der Befundsatz byte-identisch.

### Changed

- slice-249 — **`hostpaths` erkennt Home-relative Pfade — eine Schärfung**
  ([`DC-FA-HOST-001`](spec/lastenheft.md#dc-fa-host-001--host-lokale-absolute-pfade-modul-hostpaths-opt-in),
  [ADR-0098](docs/plan/adr/0098-hostpaths-home-relativ-und-ziel-ventil.md)).
  Tilde, Schrägstrich und ein erstes Segment ohne führenden Punkt werden als
  `hostpath-forbidden` gemeldet, in voller Form und genau einmal.
  Werkzeug-Konventionen wie `~/.config` bleiben still, ebenso die nackte
  Tilde, die Tilde mit Benutzername, eine Tilde in einem URL-Pfad und alles in
  Fences. Bisher traf das Modul eine solche Angabe nur, wenn ihr erstes
  Segment ein Präfix-Name war, und meldete dann den Rest ohne Tilde. **Ein
  bisher grüner Lauf kann rot werden**, wenn Prosa oder Inline-Code ein
  persönliches Verzeichnis-Layout unter dem Home-Verzeichnis nennt.
  Absolute Pfade hinter einer Tilde, die selbst kein Home-Verweis ist
  (durchgestrichen, am Wort klebend), werden weiter gemeldet wie bisher.
- slice-247 — **`vcs` bricht bei einer leeren Commit-Range mit Exit 2 ab**
  ([`DC-FA-VCS-002`](spec/lastenheft.md#dc-fa-vcs-002--leere-commit-range-im-modul-vcs-ist-laut-zu-melden-opt-in)).
  Eine Range, die auflöst, aber keinen Commit enthält (Basis = Spitze oder
  Spitze schon erreichbar, typisch `HEAD..HEAD` in einem shallow-Klon),
  meldete bisher `0 Befund(e)`, Exit 0. Die Erreichbarkeits-Prüfung braucht
  die volle Historie: ein shallow-Klon bricht auch bei nicht-leerer Range ab.
  Abhilfe im CI: `fetch-depth: 0`. `commits` und `--staged` sind unverändert.
- Abhängigkeiten: `github.com/ProtonMail/go-crypto` gehoben (Dependabot,
  [ADR-0067](docs/plan/adr/0067-dependabot-als-hebender-kanal.md)); die
  Sprachversion in `go.mod` folgt der Toolchain auf 1.27.1.
- Harness dieses Repos, **nicht** das Prüf-Verhalten des Werkzeugs:
  Baseline-Pin auf `v6.13.0` (slice-240), `AGENTS.md` auf unter 400 Zeilen
  mit Auslagerung nach `harness/rules/` (slice-239), Werkzeuge und Rollen aus
  `ai-harness-init` adoptiert (welle-91), Referenz-Richtung der Spec-Straten
  um Verweise nach außen und in den Konventionsspeicher verschärft
  (slice-248).

## [0.79.0] — 2026-09-27

### Added

- slice-232 — **`links` erkennt eine Zieladresse hinter einem einzigen
  Zeilenumbruch nach `](`, standardmäßig an**
  ([`DC-FA-LINK-001`](spec/lastenheft.md#dc-fa-link-001--lokale-link--und-bildreferenzen-modul-links),
  [ADR-0092](docs/plan/adr/0092-links-zeilenumbruch-begrenzter-lookahead.md),
  supersedet [ADR-0091](docs/plan/adr/0091-links-absatzweise-zeilenumbruch-extraktion.md)).
  Nur die **Adress-Klammer** darf um die unmittelbare Folgezeile im selben
  Absatz verlängert werden; die **Linktext-Klammer** bleibt strikt
  zeilenlokal, damit ein unbalanciertes `[` in gewöhnlicher Prosa nicht mit
  einer späteren, unabhängigen `](…)`-Sequenz zu einem erfundenen Link
  verschmilzt. Der Fund wird der öffnenden Zeile des Links zugeschrieben.
  Gilt für dieselben sechs Module wie die gemeinsame Link-Extraktion
  (`links`, `links.resolve-from`, `anchors`, `matrix`, `external`,
  `tracked`); Bilder teilen den Parser und werden mitgezogen. Anlass ist
  ein Change Request eines Konsumenten.
- slice-233 — **`links` prüft Link-Referenz-Definitionen (`[label]: ziel
  "titel"`) unabhängig von ihrer Verwendung, standardmäßig an**
  ([`DC-FA-LINK-001`](spec/lastenheft.md#dc-fa-link-001--lokale-link--und-bildreferenzen-modul-links),
  [ADR-0095](docs/plan/adr/0095-links-referenz-definitionen-titel-delimiter-pflicht.md),
  supersedet [ADR-0094](docs/plan/adr/0094-links-referenz-definitionen-backslash-grenze-korrigiert.md)
  und [ADR-0093](docs/plan/adr/0093-links-referenz-definitionen-gemeinsame-extraktion.md)).
  Ein totes Ziel meldet `target-missing` auf der Definitions-Zeile, mit
  derselben Auflösung, Escape-/Symlink-Prüfung und demselben
  `ignore-refs`-Ventil wie ein Inline-Link — unabhängig davon, ob die
  Definition im Dokument verwendet wird. Gilt für fünf der sechs Module der
  gemeinsamen Extraktion; das Modul `anchors` behandelt Definitionen nicht
  (neuer Out-of-Scope-Satz). Drei benannte Grenzen: kein Blockquote-/
  Listen-Präfix, keine Backslash-Escapes im Label, kein Zeilenumbruch vor
  Ziel oder Titel — und der Rest der Zeile hinter dem Ziel-Token muss ein
  korrekt delimitierter Titel (`"…"`, `'…'`, `(…)`) sein, sonst bleibt die
  ganze Zeile unerkannt. Anlass ist ein Change Request eines Konsumenten.

## [0.78.0] — 2026-09-27

### Added

- slice-236 — **Neues Modul `file`: Zeilen-/Byte-Obergrenzen einer ganzen
  Datei**
  ([`DC-FA-FILE-001`](spec/lastenheft.md#dc-fa-file-001--zeilen--und-byte-obergrenzen-einer-ganzen-datei-modul-file-opt-in),
  [ADR-0088](docs/plan/adr/0088-file-modul-groessengrenzen.md)). Eine
  Regel begrenzt `max-lines` (roh, wie `wc -l` plus eine unvollständige
  Schlusszeile) und/oder `max-bytes` (roh, Fenced-/Inline-Code zählt mit)
  einer **ganzen** Datei jeder Art, unabhängig von `scan.roots`/
  `scan.ignore` — eigenes Modul statt einer Erweiterung von `structure`,
  weil jenes den bereinigten Abschnittstext einer Markdown-Datei zählt.
  Mindestens eine der beiden Schwellen ist Pflicht. Anlass:
  Auftraggeber-Auftrag, den Umfang von `AGENTS.md` sichtbar zu machen
  (noch keine Schwelle für eine konkrete Datei aktiviert).
- slice-237 — **`structure` bekommt eine zwölfte Bedingung `max-lines`
  (Zeilenbudget eines Abschnitts)**
  ([`DC-FA-STRUCT-001`](spec/lastenheft.md#dc-fa-struct-001--struktur-invarianten-innerhalb-eines-dokuments-modul-structure-opt-in),
  [ADR-0089](docs/plan/adr/0089-structure-max-lines-zwoelfte-bedingung.md)).
  Obergrenze der Zeilenumbrüche im **bereinigten** Abschnittstext —
  dieselbe Grundmenge wie `min-sentences`, Fenced-Code zählt also nicht
  mit — sonst Grund-Code `section-lines-exceeded` auf der
  Überschriftszeile. Untergrenze `1`, nicht `0` (ein Abschnitt hat so gut
  wie nie null bereinigte Zeilen; `0` wäre faktisch ein Verbot). Abgrenzung
  zu `file.max-lines`: gleicher Schlüsselname, verschiedene Grundmenge (roh/
  ganze Datei vs. bereinigt/Abschnitt). Anlass ist ein eingehender Change
  Request des Adopters `ai-harness-course`. Ohne den Schlüssel
  byte-identisches Verhalten.
- slice-234 — **`--suggest-config ai-harness` erkennt die
  Randbedingungs-Reihe `RB`**
  ([`DC-FA-CLI-006`](spec/lastenheft.md#dc-fa-cli-006--konfigurations-vorschlag-aus-autoritäts-dokumenten),
  [ADR-0090](docs/plan/adr/0090-suggest-config-rb-bedingt.md)). Die
  Präfix-Ableitung im Modus `ai-harness` (ohne `--id-prefix`) erkennt jetzt
  `<PREFIX>-RB-<NN>`-Kennungen gleichrangig zu `FA`/`QA`; das erzeugte
  Anforderungs-`ids`-Muster nimmt `RB` aber **nur** auf, wenn derselbe
  Ableitungs-Durchlauf mindestens eine `-RB-`-Überschrift sah — anders als
  `FA`/`QA` (feste Konvention, unabhängig vom Repo-Inhalt), sonst wäre die
  Ausgabe für **jedes** Repo ohne `-RB-`-Heading nicht mehr byte-gleich.
  `--id-prefix` und `ai-harness-init` lesen das Lastenheft dafür nicht und
  bleiben unverändert. Anlass ist ein Change Request des Konsumenten
  `ai-harness-course`.

## [0.77.0] — 2026-09-18

### Added

- slice-229 — **`matrix` bekommt eine Instanz-Identitäts-Ausnahme für die
  Token-Form (`matrix.rules[].allow-if-same-id`)**
  ([`DC-FA-MTX-003`](spec/lastenheft.md#dc-fa-mtx-003--token-basierte-referenz-richtung-mit-provenance-marker-modul-matrix),
  [ADR-0087](docs/plan/adr/0087-matrix-instanz-identitaets-ausnahme.md)).
  Bisher behandelte `matrix` jede verbotene Token-Referenz gleich, ob eine
  Quelldatei die **eigene** Instanz des Ziels zitiert (harmlos, z. B. ein
  Slice, der seinen eigenen Review-Report nennt) oder eine **fremde**
  (ein reales Risiko für Archivierungs-Werkzeuge). Mit `allow-if-same-id:
  true` auf einer Regel wird das bereits vorhandene `token`-Regex der
  beteiligten Klassen zusätzlich gegen den repo-wurzel-relativen Pfad der
  Quelldatei angewandt; trägt es genau eine Capture-Gruppe und stimmen
  Quell- und Ziel-ID überein (getrimmt, case-sensitiv), wird der Fund
  ausgenommen. Wirkt ausschließlich auf die Token-Form von
  `matrix-forbidden`; Link-Referenzen und `matrix-inactive` sind
  unberührt. Fail-closed am Config-Rand: `allow-if-same-id: true` auf
  einer Regel, deren beteiligte Klassen kein `token` mit genau einer
  Capture-Gruppe tragen, ist Exit 2. Anlass ist ein eingehender Change
  Request des Adopters `pg-change-feed`. Ohne den Schlüssel
  byte-identisches Verhalten.

## [0.76.3] — 2026-09-17

### Fixed

- slice-227 — **`vcs` und `commits` lösen eine angegebene Range jetzt
  immer auf, auch ohne eigenen Klassen-Config-Block**
  ([`DC-FA-VCS-001`](spec/lastenheft.md#dc-fa-vcs-001--git-diff-immutabilität-des-core-über-eine-commit-range-modul-vcs-opt-in),
  [`DC-FA-COMMITS-001`](spec/lastenheft.md#dc-fa-commits-001--traceability-kennung-in-commit-messages-über-eine-commit-range-modul-commits-opt-in)).
  War `vcs.paths` bzw. `commits.id-patterns` leer (kein `vcs:`- bzw.
  `commits:`-Block in der Konfiguration), übersprang der Lauf die
  Range-Auflösung ganz, bevor er sie je versuchte — eine syntaktisch
  gültige, aber unauflösbare Range (`--range deadbeef..cafebabe`, auch
  `--staged`) meldete `0 Befund(e)`, Exit 0, statt fail-closed
  abzubrechen. Ein `--enable vcs`/`--enable commits` ohne passenden
  Config-Block war damit ein Gate, das jede Range unbesehen passieren
  ließ. Jetzt wird die Range immer zuerst über die Objektdatenbank
  aufgelöst; ist sie nicht auflösbar, bricht der Lauf mit Exit 2 ab,
  unabhängig davon, ob es eine geschützte Datei bzw. ein ID-Muster gibt.
  Eine auflösbare Range mit leerer Klassen-Config bleibt weiterhin
  befundfrei (die dokumentierte Opt-in-Trägheit ist unverändert). Anlass
  ist [GitHub Issue #4](https://github.com/pt9912/d-check/issues/4)
  Punkt 1. Kein Konfigurations-Bruch, kein neuer Grund-Code.

## [0.76.2] — 2026-09-17

### Fixed

- slice-226 — **`vcs` (und jedes Modul, das denselben git-Port liest)
  erkennt jetzt Packs unter einem anderen Namens-Präfix als `pack-`**
  ([`DC-FA-VCS-001`](spec/lastenheft.md#dc-fa-vcs-001--git-diff-immutabilität-des-core-über-eine-commit-range-modul-vcs-opt-in),
  [ADR-0086](docs/plan/adr/0086-pack-alias-fs-os-kapsel-erweiterung.md)).
  go-gits Objekt-Storage fand einen Pack bislang ausschließlich unter dem
  rekonstruierten kanonischen Namen `pack-<Hash>.{idx,pack}` — ein Pack
  unter anderem Präfix (z. B. `loose-<Hash>.pack`, wie
  `git maintenance run --task=loose-objects` es schreibt) war unsichtbar
  und brach den Lauf mit Exit 2 ab, obwohl seine Objekte gültig waren und
  `git` selbst sie anstandslos las. Ein read-only `billy.Filesystem`-
  Dekorator löst jetzt zusätzlich jeden Pack auf, dessen Datei einen
  gültigen SHA1/SHA256-Hash als Namens-Suffix trägt **und** eine passende
  `.idx`-Datei hat, unabhängig vom Präfix. Ein Pack ohne gültiges
  Hash-Suffix oder ohne passenden Index bleibt weiterhin unsichtbar, der
  fail-closed-Abbruch für eine wirklich unauflösbare Objekt-Menge ist
  unverändert. Anlass ist ein eingehender Change Request
  (`ai-harness-init`); siehe auch
  [GitHub Issue #4](https://github.com/pt9912/d-check/issues/4) Punkt 2.
  Kein Konfigurations-Bruch, kein neuer Grund-Code.

## [0.76.1] — 2026-09-17

### Fixed

- slice-220 — **`vcs` löst die geschützte Pfad-Menge jetzt direkt gegen
  beide git-Tree-Stände auf, statt einem Diff zu vertrauen**
  ([`DC-FA-VCS-001`](spec/lastenheft.md#dc-fa-vcs-001--git-diff-immutabilität-des-core-über-eine-commit-range-modul-vcs-opt-in),
  [`CO-001`](docs/plan/carveouts/CO-001-vcs-range-stiller-skip.md)).
  Ein Unterbaum, dessen Objekt in der Objektdatenbank nicht lesbar ist
  (z. B. durch `git maintenance run --task=loose-objects` mit unkanonisch
  benannten Packs), bricht den Lauf jetzt **fail-closed** ab (Exit 2),
  statt stillschweigend übersprungen zu werden. Das schließt eine **dritte**
  Ausprägung des in `v0.75.0`/`v0.76.0` teilweise behobenen Defekts
  (ein geschütztes Verzeichnis wird gelöscht, ohne Pendant auf der
  Gegenseite — bisher `0 Befund(e)`, Exit 0) und behebt eine **vierte**,
  bisher fehldiagnostizierte (ein unlesbarer HEAD-Tree meldete fälschlich
  `core-drift-vcs` „gelöscht oder umbenannt", Exit 1, statt eines
  Umgebungsfehlers). Kein Konfigurations-Bruch, keine Änderung am
  Grund-Code; betroffen ist ausschließlich, **wann** der Lauf abbricht statt
  fälschlich grün oder falsch-diagnostiziert zu melden.

## [0.76.0] — 2026-09-17

### Added

- slice-225 — **Eine bedingte Pflicht-Marke koppelt `max-open-tasks` an
  eine Marke** ([`DC-FA-STRUCT-001`](spec/lastenheft.md#dc-fa-struct-001--struktur-invarianten-innerhalb-eines-dokuments-modul-structure-opt-in),
  [ADR-0085](docs/plan/adr/0085-bedingte-pflicht-marke-open-tasks.md)).
  Neue, elfte `structure`-Bedingung `open-tasks-require-marker`: Trägt der
  geprüfte Abschnitt Überschuss-Task-Items gegen `max-open-tasks`, tilgt
  eine vorhandene Marke (`hasMarker`-Form wie bei `require-all`) **alle**
  `section-tasks-open`-Einzelbefunde des Abschnitts (Erlaubnis); fehlt sie,
  ersetzt **ein** neuer Grund-Code `section-open-tasks-marker-missing`
  dieselben Einzelbefunde (Pflicht) — nie beide zugleich für denselben
  Abschnitt. `open-tasks-require-marker-section` verlegt die Marken-Suche
  wahlweise in einen **anderen**, benannten Abschnitt derselben Datei (RE2
  gegen dieselbe rohe Überschriften-Zeile wie `section-pattern`) statt im
  gezählten Abschnitt selbst zu suchen; trifft das Muster keinen Abschnitt,
  gilt die Marke als fehlend. Anlass ist ein eingehender Change Request
  eines Adopters, der eine Pflichtzeile für Baseline-konforme
  Stilllegungs-Slices bittet. Opt-in, ohne die Schlüssel byte-identisches
  Verhalten.

## [0.75.0] — 2026-09-08

### Added

- slice-205/206 — **Neues Modul `mentions`: Erwähnungs-Deckung einer
  Artefakt-Menge** ([`DC-FA-MENT-001`](spec/lastenheft.md#dc-fa-ment-001--erwähnungs-deckung-einer-artefakt-menge-modul-mentions-opt-in),
  [ADR-0084](docs/plan/adr/0084-mentions-eigenes-modul.md)). Eine über
  Pfad-Globs konfigurierte **Soll-Menge** (`mentions.artifacts`) wird gegen
  eine ebenso konfigurierte **Ist-Menge** von Dokumenten
  (`mentions.documents`) gehalten; jedes Mitglied, das in **keinem** Dokument
  vorkommt, meldet `artifact-unmentioned`. **Andere Achse als die
  Referenzmatrix:** jene misst *verfolgt* über Kennungen, diese misst
  *erwähnt* über Pfade — schema-frei, für Artefakte ohne
  Kennungs-Konvention. Gesucht wird eine **eigenständige** Nennung, keine
  Teilzeichenkette; die Soll-Artefakte werden **nie geöffnet**, die
  Ist-Dokumente als Text gelesen. **Ein Block ist EIN Paar:** die Ist-Menge
  ist eine Vereinigung — zwei unabhängige Invarianten in einem Block halten
  keine von beiden. Aufgesammelt wird aus dem ganzen Baum unter
  `scan.ignore`, **nicht** aus `scan.roots`. **Fail-closed** bei fehlender
  oder leerer Menge und bei unlesbarem Verzeichnis (Exit 2, nicht
  „0 Befunde"). Hermetisch (kein git, kein Netz), opt-in — nicht Teil von
  `make gates`/`ci`.
- slice-206 — **Die Lauf-Zusammenfassung trägt Notiz-Zeilen einzelner
  Module** (`summary.notes`, auch in `--json` und `--yaml`). `mentions` nennt
  darüber seine **Bezugsmenge** (`N von M`).
  [`DC-FA-CLI-004`](spec/lastenheft.md#dc-fa-cli-004--ausgabeformate)
  lässt weitere Felder neben `filesChecked` und `findingCount` ausdrücklich
  zu; der Reporter bleibt modul-unkundig. **Wer `summary` strikt gegen genau
  zwei Felder validiert, sieht ab jetzt ein zusätzliches** — das ist die
  einzige Stelle, an der dieses Release eine bestehende Ausgabe verändert.

### Changed

- slice-207 — **Baseline-Pin auf `v6.5.0` gehoben** (von `v6.3.1`,
  [`MR-067`](harness/conventions.md#mr-067)). Betrifft ausschließlich den
  Harness dieses Repos, **nicht** das Prüf-Verhalten des Werkzeugs:
  Modulsatz, Grund-Codes und Konfigurations-Fläche sind davon unberührt.
- slice-217 — **`harness/README.md`: Tabellen-Padding entfernt.** Die zwei
  ausgerichteten Tabellen tragen jetzt dieselbe schlanke Form wie die drei
  übrigen und wie die Baseline-Vorlage. Reine Whitespace-Operation, 233
  Zeilen unverändert; kein Inhalt, kein Prüf-Verhalten berührt.

## [0.74.1] — 2026-09-04

### Security

- slice-201 — **`golang.org/x/crypto` v0.55.0 auf v0.56.0 gehoben** — behebt
  zwei behebbare CVEs im ausgelieferten Image, `CVE-2026-56855` und
  `CVE-2026-78662` (DoS über eine deadlocked/undecided SSH-Channel-Race,
  `GO-2026-6355`/`GO-2026-6354`), beide laut `vuln.go.dev`/`osv.dev` mit Fix
  in `v0.56.0`. **Keine Software-Änderung am Prüf-Verhalten:** Modulsatz,
  Grund-Codes und Konfigurations-Fläche sind unverändert, der Befundsatz
  bleibt byte-identisch. `go.mod`s eigene `go`-Zeile wurde als notwendige
  Nebenwirkung von `1.25.0` auf `1.26.0` gehoben (Mindestanforderung von
  `x/crypto v0.56.0` selbst) — keine Toolchain-Änderung, `GO_VERSION` im
  Makefile bleibt unverändert und lag schon vorher darüber. Gefunden über
  einen Fremd-Scanner (Docker Scout), **bevor** Trivys eigene Vuln-DB die
  Severity nachzog — der Nachtlauf `make image-scan` blieb deshalb zunächst
  grün, obwohl der Fund im Vollbericht stand (Severity `UNKNOWN`); als
  Beobachtung festgehalten (`BEO-ALL/scanner-vendor-severity-lag`).

## [0.74.0] — 2026-09-04

### Added

- slice-194 — **Fünfte `planning`-Fähigkeit, additiv: Verzeichnis-Register
  für die Register-Deckung**
  ([`DC-FA-PLAN-001`](spec/lastenheft.md#dc-fa-plan-001--planning-lifecycle-konsistenz-modul-planning-opt-in),
  Lastenheft 0.85.0, [ADR-0083](docs/plan/adr/0083-beobachtungsregister-verzeichnis-modus.md)).
  Statt einer Tabellen-Datei (`observations.register`) kann die
  Register-Deckung jetzt gegen eine **Verzeichnis-Ablage** prüfen
  (`observations.dir`): eine zitierte Kennung `<pfad>` gilt als
  nachgewiesen, wenn `<observations.dir>/<pfad>/observation.md` existiert.
  Beide Schlüssel schließen sich aus — sind beide gesetzt, bricht der Lauf
  mit Exit 2, bevor eine Datei geöffnet wird. Kein neuer Grund-Code —
  derselbe `observation-unregistered` wie im Tabellen-Modus. `.register`
  bleibt für Rückwärtskompatibilität unverändert bestehen. **Anlass:** die
  adoptierte Harness-Baseline gestaltet ihr eigenes Beobachtungs-Register
  neu (Tabelle → Verzeichnis, Kennung wird Pfad, abgeleiteter statt
  gepflegter Zähler). Opt-in, keine Breaking Changes.

## [0.73.0] — 2026-09-03

### Added

- slice-173 — **Neues Modul `reviews`: Review-Report-Deckung für
  `done/`-Slices**
  ([`DC-FA-RVW-001`](spec/lastenheft.md#dc-fa-rvw-001--review-report-deckung-modul-reviews-opt-in),
  Lastenheft 0.84.0, [ADR-0081](docs/plan/adr/0081-reviews-modul.md)). Ein
  `done/`-Slice mit einer Review-Zusage (ein DoD-Haken, dessen Zeile
  „unabhängiger Review" nennt, jede Bullet-Form, Haken-Zustand egal) braucht
  mindestens einen Report unter einem konfigurierten Verzeichnis
  (`reviews-dir`) mit derselben `slice-<NNN>`-Kennung im Dateinamen —
  Substring-Match, 1:N zulässig; Grund-Code `review-missing`. **Fail-closed
  bei leerer Kandidatenmenge oder unlesbarem `reviews-dir`**, **nicht** bei
  null gefundenen Zusagen unter vorhandenen Kandidaten (ein junger Bestand
  ohne jede Zusage ist legitim). Beide Verzeichnisse (`done-dir`,
  `reviews-dir`) werden **nicht rekursiv** gescannt. **Anlass ist eine
  ausdrücklich benannte Lücke eines vorherigen `structure`-Wächters**, der
  nur den offenen DoD-Haken deckt, nicht die Deckung zweier Mengen zwischen
  zwei Verzeichnissen. **Am eigenen Bestand gemessen:** fünf reale Funde,
  davon zwei mit geschlossenem Haken — für den Haken-Wächter unsichtbar.
  Opt-in, keine Breaking Changes.

## [0.72.0] — 2026-09-02

### Added

- slice-174 — **Vierte Fähigkeit des Moduls `planning`: die Register-Deckung
  bekommt ihren Wächter**
  ([`DC-FA-PLAN-001`](spec/lastenheft.md#dc-fa-plan-001--planning-lifecycle-konsistenz-modul-planning-opt-in),
  Lastenheft 0.81.0). Opt-in über `planning.observations.register`: eine
  **zitierte** Beobachtungs-Kennung (`BEO-<NNN>` oder eigenes Muster) ohne
  Zeile im Register meldet `observation-unregistered`. Die Umkehrung
  (jede Zeile ist zitiert) bleibt bewusst ausgeschlossen — die meisten Zeilen
  stehen unter der Verkörperungs-Schwelle und sind nirgends zitiert. **Gezählt
  werden Prosa und Linktext, ein reines Inline-Code-Span nicht** — dieselbe
  Trennlinie wie bei der Platzhalter-Prüfung, hier in der Gegenrichtung: eine
  Kennung in Backticks ist ein Beispiel, keine Behauptung. Ohne den Schlüssel
  `register` ist der Befundsatz byte-identisch.
- slice-187 — **Handbuch-Zeiger nennen jetzt beide URL-Formen**
  ([`DC-FA-CLI-001`](spec/lastenheft.md#dc-fa-cli-001--aufruf-und-scan-wurzel),
  [`DC-FA-CLI-010`](spec/lastenheft.md#dc-fa-cli-010--makefile-fragment-ausgeben),
  Lastenheft 0.82.0). `--help` und das per `--print-mk` erzeugte Fragment
  zeigen zusätzlich zur gerenderten GitHub-Seite die rohe
  `raw.githubusercontent.com`-Form. **Anlass:** der Hauptleser beider
  Ausgaben ist ein Code-Agent, kein Mensch im Terminal — für ihn ist die
  gerenderte Seite die schlechtere Quelle (siebenfache Nutzlast bei
  identischem Inhalt, verlorene Markdown-Linkziele). Beide URLs zeigen
  weiterhin auf den Hauptzweig, ohne Versionsangabe.
- slice-184 — **Dritter Grund-Code der Pin-Familie im Modul `workflows`:
  `uses-pin-tag-conflict`**
  ([`DC-FA-WF-001`](spec/lastenheft.md#dc-fa-wf-001--deklarations-konsistenz-von-workflow-referenzen-modul-workflows-opt-in),
  Lastenheft 0.83.0, [ADR-0080](docs/plan/adr/0080-uses-pin-tag-conflict.md)).
  Trägt derselbe SHA innerhalb der Scan-Menge — **dateiübergreifend**, die
  erste Bedingung des Moduls, die nicht je Datei urteilt — mehr als einen
  distinkten Tag-Kommentar, meldet jede beteiligte Zeile mit den
  widersprüchlichen Werten in der Nachricht. Wiederholung (identischer
  Kommentar über beliebig viele Zeilen) bleibt befundfrei; welcher Wert
  stimmt, ist Netz und bleibt außerhalb. **Benannte Grenze:** zwei legitime
  Tags auf demselben Commit (ein Major-Tag neben seinem Patch-Release) melden
  wie ein echter Widerspruch. Kein neues Konfigurationsfeld — dieselbe
  Aktivierungsschranke wie `uses-pin-untagged`.

## [0.71.1] — 2026-08-31

### Fixed

- slice-186 — **Das Modul `vcs` meldet den reinen Rename einer immutablen Datei
  jetzt auch über `--range`**
  ([`DC-FA-VCS-001`](spec/lastenheft.md#dc-fa-vcs-001--git-diff-immutabilität-des-core-über-eine-commit-range-modul-vcs-opt-in)).
  **Die Zusage war modus-abhängig, und das stand nirgends:** über `--staged`
  entstand der Befund `core-drift-vcs`, über `--range` **nicht** — ein reiner
  Rename (Inhalt unverändert) kam durch die Rename-Erkennung der verwendeten
  git-Bibliothek als **eine** Änderung auf dem **neuen** Pfad an, der alte Pfad
  verschwand aus dem Diff, und die Pfad-Stabilitäts-Prüfung lief ins Leere.
  Erst wenn der Inhalt zusätzlich stark abwich, zerfiel die Änderung wieder und
  der Befund erschien. Der Range-Pfad difft jetzt **ohne** Rename-Erkennung.
  **Für Konsumenten heißt das: ein Lauf, der bisher grün war, kann jetzt einen
  Befund melden** — genau dann, wenn eine immutable Datei umbenannt oder
  verschoben wurde, ohne dass jemand ihren Inhalt anfasste. Das ist der Fall,
  den die Anforderung immer schon meinte. **Der stille Modus war der
  CI-Pfad**; wer `doc-immutable` mit `RANGE=` in der Pipeline fährt, war
  betroffen, der lokale `--staged`-Hook nicht. Gemeldet von einem Adopter als
  Werkzeug-Befund. Keine neue Fähigkeit, kein neuer Grund-Code, keine
  Vertrags-Änderung — die Anforderung war nicht falsch, sie war nicht
  eingelöst. **Der Preis ist benannt:** der Range-Pfad misst keine
  Inhalts-Ähnlichkeit (Out-of-Scope der Anforderung).

## [0.71.0] — 2026-08-31

### Added

- slice-185 — **`--print-mk` trägt ein dreizehntes Target: `doc-usage`**
  ([`DC-FA-CLI-010`](spec/lastenheft.md#dc-fa-cli-010--makefile-fragment-ausgeben),
  Lastenheft 0.80.0). Es macht die Hilfe des Werkzeugs selbst zu einem Target
  des Fragments: Konsumenten erreichen die Oberfläche des gepinnten Image, ohne
  sich den `docker run`-Aufruf zusammenzusetzen. Dieselbe Bauform wie
  `doc-doctor`/`doc-repair` — ein **bestehender** Modus bekommt eine
  Oberfläche, kein neues Verhalten; das Target wählt deshalb **kein** Modul ab.
  Das Recipe ist wie bei `doc-repair` und `doc-help` **echo-unterdrückt**, weil
  die Ausgabe die Nutzlast ist. **Und die Hilfe erscheint auf `stderr`, nicht
  auf stdout** — gemessen: 0 Byte stdout, 2488 Byte stderr, Exit 0; ein
  `make doc-usage > datei` fängt nichts ein und meldet trotzdem Erfolg. Der
  Name grenzt bewusst gegen das vorhandene `doc-help` ab: das ist die
  Make-Ebene (die Liste der Targets), `doc-usage` die Werkzeug-Ebene.

### Fixed

- **Die Operations-Referenz nannte drei Targets von zwölf.** Die
  `--print-mk`-Zeile in [`operations.md`](docs/user/operations.md) zählte
  `doc-check`, `doc-trace` und `doc-complete` auf, als wären es alle, und
  verschwieg zugleich die Variable `DCHECK_DIGEST`. Sie zählt jetzt nicht mehr
  auf, sondern verweist auf das erzeugte Fragment — eine Aufzählung weniger,
  die altern kann.

## [0.70.0] — 2026-08-30

### Added

- slice-178 — **Eine Bedingung zählt offene Task-Items auf dem rohen Abschnitt**
  ([ADR-0074](docs/plan/adr/0074-offene-tasks-auf-rohen-zeilen.md),
  Lastenheft 0.79.0). Neu ist **`max-open-tasks`** (int ≥ 0, opt-in): die
  Obergrenze der **offenen** Task-Items eines Abschnitts, gezählt auf den
  **rohen** Zeilen, mit dem eigenen Grund-Code **`section-tasks-open`** — ein
  Befund **je Item auf seiner Zeile**, nicht einer je Abschnitt.
  **Der Grund ist die absatzweise Inline-Code-Paarung:** `max-tasks` und
  `forbid-pattern` lesen den bereinigten Text, und ein **einzelner**
  überzähliger Backtick irgendwo im Absatz macht den Rest unsichtbar —
  gemessen fällt dieselbe Eingabe von einem Befund auf **null**. Für Prosa ist
  dieser Preis richtig; für eine Zusage, die eine **Vorbedingung** trägt, ist er
  es nicht: ein Wächter, den ein Tippfehler abschaltet, meldet grün, wo er
  nichts gesehen hat. **Gezählt wird über die Lexik des Moduls**, nicht über ein
  Muster aus der Konfiguration — alle vier Listen-Marker (`-`, `*`, `+`,
  geordnete Liste), eingerückt und mit Tabulator, verengt auf die leere Box; ein
  selbst geschriebenes `forbid-pattern: '- \[ \]'` deckt nur die Form, an die
  sein Autor gedacht hat. Die ersten `max-open-tasks` Items in
  Dokument-Reihenfolge sind erlaubt und melden nicht.
  **Vier Grenzen sind gemessen benannt statt zugesagt:** der Fence bleibt außen
  vor (ein Dokument, das über Task-Items schreibt, darf sie im Codeblock
  zeigen — ein Haken **im** wohlgeformten Fence ist damit unsichtbar); eine
  **einzeilige** Inline-Code-Spanne meldet **nicht**, eine **mehrzeilige** zählt
  mit; ein Haken im **Blockquote** oder mit Tabulator in der Box zählt für
  **keine** der beiden Bedingungen; und ein **vergessener Schluss-Fence** macht
  die Bedingung blind — dort meldet `fence-unclosed`
  ([`DC-FA-SPAN-001`](spec/lastenheft.md#dc-fa-span-001--markdown-span-artefakte-modul-spans-opt-in)),
  wer die Bedingung als Vorbedingung fährt, schaltet `spans` im selben Profil
  dazu. Ein negativer Wert ⇒ Exit 2. **Ohne den Schlüssel ist der Befundsatz
  byte-identisch** — gemessen gegen ein aus dem Vor-Commit gebautes Image,
  über dieselbe Prüfmenge beidseits gefahren, `diff` leer. Eine absolute
  Befundzahl steht hier bewusst **nicht**: sie hängt am Korpus, und der wächst
  mit jedem Slice — im eingefrorenen Release-Protokoll wäre sie nach einer
  Woche nicht mehr reproduzierbar
  ([`DC-FA-STRUCT-001`](spec/lastenheft.md#dc-fa-struct-001--struktur-invarianten-innerhalb-eines-dokuments-modul-structure-opt-in)).

### Changed

- slice-172 — **Der offene DoD-Haken eines geschlossenen Slice wird
  gewächtert.** Das betrifft **nicht** das Werkzeug, sondern das Prüf-Profil
  dieses Repos: `make verify-closure-notes` hält jetzt `max-open-tasks: 0` über
  den `## N. Definition of Done`-Abschnitt der Slices in `done/`, mit
  Bestands-Ausnahme für den Altbestand. Gemessen: ohne die Ausnahme **144
  Befunde in 37 Dateien**, mit ihr **null**. Modulsatz, Grund-Codes und
  Konfigurations-Fläche des Produkts sind unberührt, der Befundsatz bleibt
  byte-identisch. Aufgenommen hier, weil dieselbe Datei die Regel bisher
  ausdrücklich als **verworfen** führte — die Ablösung gehört sichtbar
  dokumentiert, nicht stillschweigend ersetzt.

## [0.69.0] — 2026-08-30

### Added

- slice-182 — **Eine erklärte Teilmenge darf die geprüfte Menge leeren — wenn
  sie sagt, wie viele**
  ([ADR-0078](docs/plan/adr/0078-erklaerte-leermenge-mit-zahl.md),
  Lastenheft 0.78.0; Anlass ist ein eingehender CR **desselben** Adopters, aus
  der Anwendung des vorigen). Seit `v0.68.0` meldet eine Regel
  `section-missing`, wenn `exempt-section-pattern` **alle** Treffer abzieht.
  Das warf **zwei** Zustände in einen Grund-Code: den **Konfigurationsdefekt**
  (der Selektor trifft nichts) und den **Bestandszustand** (die Ausnahme nimmt
  alle — *„noch nichts Neues zu prüfen"*). Der Adopter grandfathert 19
  Anforderungen in einer Datei mit genau 19 passenden Abschnitten und bekam
  rot, wo sein abgelöstes Skript `0 neue, 19 grandfathered` mit Exit 0 meldete.
  Neu ist deshalb der optionale Schlüssel **`exempt-expect-count`** (int ≥ 0,
  nur mit `exempt-section-pattern`): er **deklariert**, wie viele Abschnitte die
  Ausnahme nehmen soll. Stimmt die Zahl, ist die geleerte Menge **kein** Befund;
  weicht sie ab, meldet der neue Grund-Code **`section-exempt-mismatch`** mit
  beiden Zahlen. **Der Konfigurationsdefekt bleibt `section-missing`** — auch
  mit gesetzter Zahl; genau diese Trennung ist der ganze Gegenstand.
  **Die Prüfung läuft in beide Richtungen und immer**, nicht nur bei geleerter
  Restmenge: eine erweiterte Aufzählung ohne nachgezogene Zahl ist dieselbe
  Lücke wie eine veraltete, und eine einseitige Prüfung wäre ein halber Wächter.
  **`0` ist erlaubt und bedeutet etwas** (*„das Muster soll heute noch nichts
  treffen"* — ein Bestand, der erst wächst) und bleibt von einem abwesenden
  Schlüssel unterscheidbar. **Zwei Eigenschaften, die überraschen und deshalb in
  Handbuch, Lastenheft und Spezifikation stehen:** die Zahl gilt **je Datei**,
  nicht je Regel — ein Glob über zehn Dateien hält sie gegen jede einzeln —, und
  der Befund **bricht die Datei ab**, verdeckt also den Rest, bis die Zahl
  stimmt. Zwei neue Config-Ränder, beide Exit 2: der Schlüssel **ohne**
  `exempt-section-pattern` und ein Wert **< 0**. **Ohne den Schlüssel ist der
  Befundsatz byte-identisch** — gemessen gegen ein aus dem Vorgänger-Commit
  gebautes Image: 169 Befunde beidseits (86 `section-missing` + 83
  `section-oversized`), `diff` leer, dazu in drei weiteren Prüfmengen und vier
  Ausgabeformen. **Und die ehrliche Zeile:** eine erklärte Menge zu verkleinern
  bleibt eine **Lockerung**, jetzt eine mit Zahl. Wer die Zahl mitzieht, ohne
  die Aufzählung zu prüfen, hat einen Wächter, der nur noch sich selbst
  bestätigt; der Schlüssel verschiebt die Pflege, er nimmt sie nicht ab
  ([`DC-FA-STRUCT-001`](spec/lastenheft.md#dc-fa-struct-001--struktur-invarianten-innerhalb-eines-dokuments-modul-structure-opt-in)).
- slice-181 — **Das Benutzerhandbuch ist aus dem Werkzeug heraus auffindbar**
  (Lastenheft 0.77.0). `--help` nennt am Ende die URL des Handbuchs, und das per
  `--print-mk` erzeugte Makefile-Fragment trägt sie in seinem **Kopfkommentar**.
  Das Fragment reist in ein **fremdes** Repo, und sein Kopf ist der einzige Ort,
  an dem ein Zeiger dorthin dauerhaft mitfährt. **Die URL zeigt auf den
  Hauptzweig, ohne Versionsangabe** — sie kann damit nicht veralten, zeigt aber
  auch nie auf den Stand, den ein gepinntes Image fährt; wer die passende
  Fassung braucht, liest den Software-Versions-Stempel im Kopf des Handbuchs
  ([`DC-FA-CLI-001`](spec/lastenheft.md#dc-fa-cli-001--aufruf-und-scan-wurzel),
  [`DC-FA-CLI-010`](spec/lastenheft.md#dc-fa-cli-010--makefile-fragment-ausgeben)).

### Changed

- slice-180 — **Der Closure-Bindepunkt dieses Repos fährt `spans` mit**
  ([ADR-0077](docs/plan/adr/0077-spans-am-bindepunkt-die-begruendung-traegt-anders.md),
  supersedes [ADR-0076](docs/plan/adr/0076-spans-am-closure-bindepunkt.md)).
  `make verify-closure-notes` prüft die Closure-Notizen über `planning` und
  `structure`; beide urteilen über **bereinigten** Text, und ein vergessener
  Schluss-Fence verschluckt alles dahinter — die Zusage würde wahr, ohne etwas
  gesehen zu haben. Das dritte Modul meldet genau diese Artefakte. **Es findet
  dabei nichts, was `make gates` nicht schon fände** — gemessen: derselbe
  `fence-unclosed` erscheint dort beim Commit, und die Scan-Menge des
  Bindepunkts ist eine **Teilmenge**. Der Gewinn ist die **Unabhängigkeit** von
  einem fremden Profil, nicht neue Deckung; ADR-0076 hatte das Gegenteil
  behauptet und ist deshalb abgelöst. **Kein Produkt-Verhalten ändert sich** —
  Modulsatz, Grund-Codes und Konfigurations-Fläche sind unberührt, der
  Befundsatz bleibt byte-identisch
  ([`DC-FA-SPAN-001`](spec/lastenheft.md#dc-fa-span-001--markdown-span-artefakte-modul-spans-opt-in)).

## [0.68.0] — 2026-08-30

### Added

- slice-177 — **Die Erläuterung eines Befunds erreicht den Menschen**
  ([ADR-0073](docs/plan/adr/0073-befund-erlaeuterung-fuer-menschen.md),
  Lastenheft 0.75.0). Das Befund-Feld `message` gab es seit jeher und **21 von
  23** Regel-Einstiegs-Dateien setzen es — gerendert wurde es aber nur in
  `--json`/`--yaml`. Es steht jetzt als **vierte** tab-getrennte Spalte der
  Befund-Zeile und als eigene `Hinweis:`-Zeile in `--doctor`. **Der Befund
  bleibt EINE Zeile**, und ein Befund **ohne** Erläuterung ist byte-identisch zu
  vorher — die Zusage „ein Befund pro Zeile" und das zählende
  Akzeptanzkriterium sind unberührt. Neu ist außerdem `structure[].hint`: eine
  Regel **verfasst** ihre Erläuterung selbst und sagt damit, welche **Zusage**
  sie hütet, während der Grund-Code die **Art** des Defekts sagt; sie gewinnt
  gegen die modul-eigene Meldung — **außer** bei den drei Befunden, die keine
  Bedingung verletzen (unlesbarer Dateibaum, leer laufende Regel, unlesbare
  Einzeldatei), denn dort hat die Regel nicht gemessen. **Gegen fremden Text
  abgesichert:** ein `hint` mit Tab oder Zeilenumbruch wird **abgewiesen**
  (Exit 2), und der Reporter saniert beides im modul-eigenen Weg — sonst wäre
  die Zeilen-Zusage über einen Text brechbar, den das Werkzeug nicht
  kontrolliert. **Abgegrenzt gegen den Fix-Kandidaten:** der ist **abgeleitet**
  und speist `--repair`, der Hinweis ist **verfasst** und wird nie angewendet.
- slice-179 — **Eine `structure`-Regel darf ihre Grundmenge erklären**
  ([ADR-0075](docs/plan/adr/0075-erklaerte-teilmenge-in-structure.md),
  Lastenheft 0.76.0; Anlass ist ein eingehender CR eines Adopters). Zwei neue
  optionale Schlüssel, beide **verkleinern** nur die geprüfte Menge, beide ohne
  eigenen Grund-Code: `tasks-ignore-pattern` nimmt Task-Items aus der
  `max-tasks`-Zählung, `exempt-section-pattern` nimmt **Abschnitte** aus der
  Regel — das Geschwister von `exempt-paths` eine Granularitätsstufe tiefer,
  für Bestände **innerhalb einer Datei**. **Ohne beide Schlüssel ist der
  Befundsatz byte-identisch** (gemessen gegen das Vorgänger-Image: 166 Befunde,
  `diff` leer, in fünf Ausgabeformen). **Die beiden Muster sehen verschiedene
  Zeichenketten, und das ist die Entscheidung:** das Abschnitts-Muster
  dieselbe **rohe** Überschriften-Zeile wie `section-pattern` (samt `#`-Folge —
  ein analog geschriebenes Muster soll nicht still danebengreifen), das
  Item-Muster den **Item-Text hinter der Checkbox** auf dem **bereinigten**
  Text, damit `^` „das Item beginnt so" bedeuten kann. **Zwei Fallen sind
  gemessen und dokumentiert:** ein freies Substring-Muster nimmt Punkte mit,
  die die Wendung nur **erwähnen**, und ein Muster auf einen Ausdruck in
  **Backticks** trifft Leerzeichen — die Zählung liest den bereinigten Text.
  Die Diagnose steht in der Meldung selbst: bei gesetztem Muster nennt sie die
  Zahl der ignorierten Items, **auch bei null**. Leert die Abschnitts-Ausnahme
  die Menge ⇒ `section-missing` mit Schlüssel und Zahl, kein stilles Grün; sie
  läuft **vor** der Kardinalitäts-Prüfung, und ein **gesetztes** Muster gehört
  zur Regel-Identität. Zwei neue Config-Ränder: nicht kompilierendes RE2 je
  Schlüssel und `tasks-ignore-pattern` **ohne** `max-tasks` (halbe Aktivierung).

### Changed

- **Die Docker-Hub-Darstellung ist englisch.** Kurztext und Overview-Seite von
  [`pt9912/d-check`](https://hub.docker.com/r/pt9912/d-check) kommen aus
  `packaging/dockerhub/` und folgen jetzt `README.md` (englisch) statt
  `README.de.md`; die Hub-Seite ist Außensicht. Dabei korrigiert: die
  Modul-Liste dort nannte **20** Module und war seit `v0.67.0` eine Version alt
  — es sind **21**, `workflows` fehlte.

## [0.67.0] — 2026-08-29

### Added

- slice-170 — **Neues Modul `workflows`: Deklarations-Konsistenz von
  Workflow-Referenzen** ([ADR-0072](docs/plan/adr/0072-workflows-modul.md),
  Lastenheft 0.74.0). Es prüft die `uses:`-Referenzen von CI-Workflows
  unterhalb eines **konfigurierten** Verzeichnisses (`workflows.dir` — der Ort
  ist nicht verdrahtet, weil er CI-System-spezifisch ist). Eine **fremde**
  Referenz nennt einen vollen 40-stelligen Commit-SHA (`uses-pin-missing`) mit
  Tag-Kommentar dahinter (`uses-pin-untagged`); geprüft wird die **Form**, nicht
  die Gültigkeit des SHA (das wäre Netz). Eine **lokale** Referenz (`./…`)
  braucht keinen Pin — sie löst auf denselben Commit auf wie ihr Aufrufer —,
  dafür zwei andere Zusagen: das Ziel existiert (`uses-local-missing`), **und**
  der aufrufende **Job** führt die Rechte, die es verlangt
  (`uses-local-perms-undeclared`, `uses-local-perms-narrow`). Ein Job ohne
  eigenes `permissions:` erbt zwar den Workflow-Kopf, kann aber nichts
  weitergeben, was er nicht deklariert — **das ist der Fehler, der ein Release
  dieses Repos vor dem ersten Job abbrechen ließ, bei grünem Gate.** Stufen:
  `none` < `read` < `write`; ein nicht genannter Scope ist `none`,
  `read-all`/`write-all` setzen jeden. Unlesbares YAML meldet
  (`workflow-unparsable`), statt übersprungen zu werden. **Hermetisch** (kein
  git, kein Netz, kein Ausführen), opt-in, fail-closed bei leerer Prüfmenge.

### Changed

- slice-170 — **`make workflow-pins` läuft über das Modul statt über ein
  Skript.** Das frühere Harness-Skript ist entfallen; seine Zusagen sind
  vollständig im Modul aufgegangen — die sechste Skript-zu-Modul-Bewegung dieses
  Repos nach [ADR-0024](docs/plan/adr/0024-vcs-immutable-gate.md),
  [ADR-0026](docs/plan/adr/0026-completeness-in-product-gate.md),
  [ADR-0027](docs/plan/adr/0027-commits-traceability-modul.md),
  [ADR-0028](docs/plan/adr/0028-planning-lifecycle-modul.md) und
  [ADR-0031](docs/plan/adr/0031-targets-deklarations-konsistenz-modul.md).
  **Parität gemessen, nicht behauptet:** auf dem heutigen Bestand melden Modul
  und Skript beide null Befunde; gegen den Stand vor dem Rechte-Fix melden
  **beide** `uses-local-perms-undeclared` auf `release.yml:268` — gleicher Code,
  gleiche Datei, gleiche Zeile. **Ein Grund-Code entfällt ersatzlos:**
  `uses-local-perms-unreadable` gab es nur, weil die `awk`-Zerlegung des Skripts
  `read-all`, Flow-Mappings und Anker nicht lesen konnte. Der echte
  YAML-Parser liest sie; an seine Stelle tritt `workflow-unparsable` für das,
  was wirklich unlesbar ist. **Für Konsumenten:** wer `--enable workflows` setzt,
  bekommt die Prüfung über `d-check.mk` mit — vorher gab es sie nur in diesem
  Repo.

## [0.66.1] — 2026-08-29

### Added

- slice-168 — **Neunte `structure`-Bedingung: Zellenlänge einer benannten
  Tabellenspalte**
  ([ADR-0069](docs/plan/adr/0069-zellenlaenge-als-strukturbedingung.md),
  [ADR-0070](docs/plan/adr/0070-tabellen-klammer-und-spaltenliste.md),
  Lastenheft 0.73.0). `table.column[].name` benennt die Spalte über ihren
  **Kopfzeilen-Namen** — nicht über eine Position: eine eingefügte Spalte
  verschöbe eine Positions-Angabe **still** auf die falsche, ein umbenannter
  Kopf meldet **laut**. `cell-max-chars` und `cell-min-chars` begrenzen sie in
  **Zeichen** (Unicode-Runen, nicht Bytes); mindestens eine der beiden ist
  Pflicht. **Eine Obergrenze allein lässt die leere Zelle passieren** — null
  Zeichen liegen unter jeder Schwelle —, deshalb tragen die Grenzen eigene
  Grund-Codes: `section-cell-oversized` (kürzen) und `section-cell-undersized`
  (ausfüllen), beide auf **der Zeile der Zelle**. `section-column-missing`
  meldet die nicht adressierbare Spalte: kein Kopf trägt den Namen, er kommt
  mehrfach vor, oder eine Datenzeile reicht nicht bis zu ihr.
- slice-168 — **Mehrere Spalten je Abschnitt unter einem Selektor.**
  `table.column` ist eine **Liste**; jeder Eintrag ist eine eigene Zusage über
  eine Spalte. Vier Spalten desselben Abschnitts kosten damit **eine** Regel
  statt vier mit wortgleichem `files`/`section`. Getrennt werden die Befunde
  über das Ziel `… :: Spalte <name>` — zwei zu lange Zellen **derselben Zeile**
  fielen sonst unter die Deduplikation zusammen. **Derselbe Spaltenname zweimal
  in einer Liste ist Exit 2**, kein doppeltes Gate. Damit entfällt zugleich die
  bis 0.71.0 benannte Grenze *„zwei Chronologie-Zusagen über denselben
  Abschnitt"*: die Regel-Identität trägt jetzt ein **explizit** gesetztes
  `table.order-column`.

### Changed

- **Breaking:** slice-168 — **die tabellenbezogenen `structure`-Schlüssel stehen
  unter einer Klammer `table`**
  ([ADR-0070](docs/plan/adr/0070-tabellen-klammer-und-spaltenliste.md)).
  `table-order` → `table.order`, `table-column` → `table.order-column`; die
  Zellengrenzen leben in `table.column[]` mit `name`, `cell-max-chars` und
  `cell-min-chars`. Beide Bedingungen sprechen über dieselbe Tabelle — das
  trugen vorher nur ihre Namenspräfixe. **Der alte Name `cell-max-column` war
  zudem unwahr:** er benannte die Spalte und schaltete scharf, auch wo
  ausschließlich eine Untergrenze stand. **Migration:** jeder der fünf
  Vorgänger-Schlüssel bricht mit **Exit 2 und dem neuen Ort in der Meldung**
  (`table-order ist entfallen — der Schlüssel heißt jetzt table.order`); still
  ignoriert wird keiner. Neu sind zwei Config-Ränder, die erst die Liste
  möglich macht: eine leere `table`-Klammer und der doppelte Spaltenname.
  **Kein Grund-Code, keine Zeilen-Zuordnung und keine Ziel-Form ändert sich.**

- slice-168 — **Das Produkt hat eine Zell-Antwort statt zwei.** Die
  Tabellenzeilen-Zerlegung des Kerns (`structure`, `planning.waves`) ist jetzt
  **escape- und backtick-bewusst**: `\|` ist ein Zeichen der Zelle und **kein**
  Zelltrenner. Damit entfällt die in
  [ADR-0057](docs/plan/adr/0057-structure-tabellen-monotonie.md) §Konsequenzen
  benannte Grenze, statt an die neue Bedingung vererbt zu werden — auf dem
  naiven Zerleger hätte sie genau das Loch gehabt, gegen das sie gebaut ist
  (gemessen: eine Zelle aus zwei Läufen à 105 Zeichen mit `\|` dazwischen
  entkommt einem Längen-Muster und wird von der Bedingung gemeldet). Kein
  Grund-Code und keine Befund-Form der bestehenden Bedingungen ändert sich.
- slice-168 — Die **Befund-Form** von `structure` sagt jetzt aus, dass die drei
  zeilen-gebundenen Bedingungen (`table.order`, `headings-match`,
  `table.column`) auf **der Zeile melden, an der repariert wird**, und nur
  im Leerlauf auf die Abschnitts-Überschrift zurückfallen. Das galt seit der
  siebten Bedingung und stand so nicht im Vertrag.

## [0.65.0] — 2026-08-28

### Security

- slice-166 — **Vierzehn behebbare HIGH-CVEs im ausgelieferten Image behoben**
  ([ADR-0066](docs/plan/adr/0066-cve-scan-gegen-das-publizierte-image.md)).
  `ghcr.io/pt9912/d-check:latest` trug bis hierher neun CVEs in
  `golang.org/x/crypto`, vier in `golang.org/x/net` und eine in
  `github.com/go-git/go-git/v5` — **kein Gate dieses Repos hätte sie je
  gemeldet**, weil alle an einem Commit hängen und CVEs ohne Commit auftauchen.
  Gehoben auf `x/crypto` v0.53.0, `x/net` v0.56.0, `x/sys` v0.46.0 und
  `go-git` v5.19.2; das neu gebaute Image trägt **null** behebbare
  CRITICAL/HIGH (gemessen gegen das Image-Tarball, nicht gegen `go.mod`).
- slice-166 — **Neuer Sensor `make image-scan`** gegen die **publizierten**
  Images, im eigenen Nachtlauf und **außerhalb** von `gates`. Netz ist hier der
  Zweck: der Scanner ist digest-gepinnt, die Vuln-DB bewusst nicht. Rot macht
  nur der Entscheidungslauf (`CRITICAL`/`HIGH` **mit verfügbarem Fix**); ein
  gescheiterter Scan meldet Exit 2 und **nicht** grün. `make nightly-state`
  liest ab jetzt **beide** Nachtläufe.

### Added

- slice-165 — **Docker-Hub-Spiegel als zugesagte Distribution**
  ([`DC-FA-DIST-002`](spec/lastenheft.md#dc-fa-dist-002--docker-hub-spiegel),
  Lastenheft 0.70.0/0.71.0, [ADR-0065](docs/plan/adr/0065-spiegel-gleichheit-ist-der-config-digest.md)).
  Jedes nach GHCR veröffentlichte Image liegt zusätzlich als
  `docker.io/pt9912/d-check` — **dasselbe Bild unter denselben Tags, kein
  zweiter Bau**. GHCR bleibt die Quelle; `:latest` bewegt sich weiterhin nur für
  stabile Releases.
  **Die zugesagte Gleichheit ist der Config-Digest, nicht der Manifest-Digest**,
  und die Pipeline **misst** sie nach dem Push — aus beiden Registries gelesen,
  nicht aus dem lokalen Daemon. Die erste Fassung sagte den *Manifest*-Digest zu;
  das war **am Bestand widerlegt** (drei von drei geprüften Tag-Paaren tragen
  verschiedene Manifest-Digests bei identischem Config-Digest — der zweite Push
  komprimiert die Layer neu) und hätte jedes Release gebrochen.
  **Für Konsumenten heißt das:** wer per Digest pinnt, nimmt den Digest **der
  Registry, aus der er zieht**. Ein von GHCR kopierter Digest löst auf Docker
  Hub nicht auf; das ist eine Eigenschaft von Registry-Digests, keine des
  Spiegels.
  **Fail-closed, und das ist die Entscheidung:** schlägt die Spiegelung fehl,
  ist das Release fehlgeschlagen, auch wenn GHCR bereits trägt — die Meldung
  nennt dann den veröffentlichten GHCR-Stand, damit der Teil-Zustand nicht
  geraten werden muss. **Betriebliche Vorbedingung:** Repository und die zwei
  Secrets `DOCKERHUB_USERNAME`/`DOCKERHUB_TOKEN`; ohne sie schlägt **jedes**
  Release fehl ([`releasing.md`](docs/maintainer/releasing.md) §Vorbedingungen).
  Die Hub-Beschreibungsseite kommt aus `packaging/dockerhub/` und ist
  **nicht** fail-closed — das Bild ist die Zusage, der Beschreibungstext ist
  Präsentation.

## [0.64.0] — 2026-08-27

### Changed

- slice-159 — **Der Zeilen-Marker `d-check:ignore` braucht bei `codepaths` und
  `ids` die HTML-Kommentar-Form** (Lastenheft 0.69.0, ADR-0063). Eine **blanke**
  Erwähnung in Prosa wirkt dort nicht mehr; die in Backticks trug schon
  slice-162 über die **Lage**. **Die Form folgt der Kommentar-Lexik der
  Eingabe** und ist deshalb je Modul verschieden: bei `versions` und `diagrams`
  bleibt der Marker ein **Token** — im `mermaid`-Fence bildet die
  Diagramm-Sprache den Kommentar (`%% d-check:ignore`), und eine Lexik je
  Fence-Sprache wäre ein Grammatik-Parser.
  **Im Bestand kostenlos, und der Grund ist eng:** von **66** wirksamen Markern
  über 558 Dateien tragen **65** die Form bereits; der 66. ist eine Erwähnung in
  Backticks, die nur durch ein Paritäts-Leck wirkt und in einem für beide
  Konsumenten datei-weit ausgenommenen Verzeichnis liegt. Der Repo-Lauf
  **konnte** also nichts finden — der einzige Zähne-Beleg ist die konstruierte
  Gegenprobe. Einen **baren** wirksamen Marker gibt es im Bestand nicht.
  **Zwei Grenzen der Form-Bedingung sind benannt:** geprüft wird **zeilenweise**
  (ein Marker, dessen Kommentar früher öffnet, gilt nicht — Falsch-Rot), und
  gefordert ist nur der **Öffner**, nicht der Abschluss (ein nie geschlossener
  Kommentar wirkt — die leise Richtung). Die Änderung ist **monoton verengend**:
  sie kann keinen neuen stillen Grün-Pfad erzeugen. **Der Preis:** wer den
  Marker setzt, muss wissen, für welches Modul.
- slice-162 — **Der Zeilen-Marker `d-check:ignore` wirkt bei `codepaths` und `ids`
  nur noch außerhalb von Inline-Code** (Lastenheft 0.68.0, ADR-0061 in der
  Fassung von ADR-0062). In Backticks ist er eine **Erwähnung**, keine
  Direktive — bisher nahm eine Zeile, die das Ventil *beschreibt*, sich selbst
  aus der Prüfung. Gemessen über **553** getrackte Dateien: von **249**
  Marker-Prosa-Zeilen tragen **183** ihn nur in Inline-Code, **66** wirken.
  **Der Ertrag im Bestand ist null gefundene Doku-Defekte:** der Angleich legt
  fünf Befunde frei, und alle fünf brauchen die Ausnahme wirklich — ihre
  Kennungen und Pfade sind Beispiele. Was sich ändert, ist dass die Ausnahme
  **gesetzt** ist statt aus der eigenen Prosa zu folgen; die Begründung des
  Angleichs liegt im künftigen Fall.
  **Bei `versions` und `diagrams` ändert sich nichts.** Für `diagrams` ist das
  strukturell (es liest Zeilen **innerhalb** eines Fence und die Öffnungszeile —
  dort ist ein Backtick literaler Inhalt). Für `versions` ist es eine **benannte
  Grenze**: es liest **alle** Zeilen, also auch Prosa-Zeilen, und auf einer
  solchen antwortet das Produkt damit **zweifach** — `codepaths` meldet, wo
  `versions` schweigt. Die Divergenz ist dort verschoben, nicht behoben.
  **Zwei Ränder des Strippens sind benannt:** eine Code-Spanne desselben
  Absatzes verschluckt auch einen **gesetzten** Marker (Falsch-Rot), und ein
  **unpaariger** Backtick weiter oben kippt die Parität, sodass eine Erwähnung
  doch als Direktive wirkt (stilles Grün) — die Zusage gilt nur bei gerader
  Parität. **Die Form** des Markers bleibt ungeregelt; unter den 66 wirksamen
  trägt genau **einer** die bare Schreibweise. Ein Quelltext-Wächter im
  Regel-Paket meldet künftig Roh-Lesungen ohne begründeten Eintrag — er fängt
  **zwei von sechs** konstruierten Umgehungen und ist datei-granular; beides
  steht als seine Grenze bei ihm.

- slice-161 — **Sechs gepinnte Fremd-Bestände gehoben**, nachdem der Nachtlauf
  sie gemeldet hatte. **Nutzersichtbar ist einer, und er ist nicht kosmetisch:**
  das Runtime-Basis-Image (`distroless/static-debian12:nonroot`) trägt einen
  neuen Bau desselben Tags, und mit ihm einen **anderen CA-Trust-Store** — das
  Wurzel-Zertifikats-Bündel des ausgelieferten Images wächst von 142 auf **150**
  Zertifikate (216 591 → 224 449 Byte). Wer `d-check` mit dem Modul `external`
  gegen HTTPS-Ziele fährt, vertraut ab diesem Image einer anderen Menge von
  Wurzeln. Von libc ist dagegen nichts betroffen: `distroless/static` bringt
  keine mit, und das Binary ist `CGO_ENABLED=0`.
  Die übrigen fünf sind Bau- und Gate-Bestände ohne Auslieferung: das Go-Image,
  `semgrep` 1.167.0 → 1.175.0 samt seinem Image, das Schwester-Tool `a-check`
  v0.8.0 → v0.17.0 und die zwei Action-Pins der Workflows
  (`actions/checkout` v6.0.2 → v7.0.1, `docker/login-action` v4.2.0 → v4.6.0).
  **Je Pin entschieden, vier davon gemessen:** `a-check` v0.17.0 meldet über
  dieses Repo 0 Befunde **und** dieselben Befundzeilen wie v0.8.0 über eine
  Proben-Matrix aus sieben Verbotszweigen und drei Allow-Gegenproben — das Grün
  kommt aus dem Bestand, nicht aus einer Fassung, die weniger prüft; `semgrep`
  1.175.0 fährt denselben Umfang (55 Regeln, 50 Dateien), weil das Regelset
  eigen gepinnt ist; `actions/checkout` v7 bricht nur Workflows, die Fork-PRs in
  `pull_request_target`/`workflow_run` auschecken — keiner unserer drei tut das;
  und `docker/login-action` v4.3.0–v4.6.0 sind additiv plus eine Härtung, ohne
  Bruch. Alle zwölf Frische-Achsen melden danach `ok`.

- slice-158 — **Das Modul `citations` erkennt die Direktive nur noch außerhalb
  von Inline-Code** (Lastenheft 0.67.0, ADR-0060). Bisher las der Marker-Scan
  die **rohen** Zeilen: die Syntax in Backticks zu schreiben erzeugte einen
  malformten Marker, und weil das fail-closed ist, brach der ganze Lauf ab. Das
  Modul war damit **nicht aktivierbar** — gemessen über 544 getrackte Dateien
  tragen **25** Zeilen einen geöffneten Marker, **24** davon in Inline-Code
  (20 malformt, weil sie die Syntax dokumentieren), **keine** frei; **null** ist
  eine produktive Direktive. Der Lauf endete an `CHANGELOG.md:592` und meldet
  jetzt 546 Dateien, 0 Befunde, Exit 0. Marker-Suche **und** Direktiven-Parse
  laufen auf dem fence-bewussten, inline-code-gestrippten Text — dieselbe
  Antwort, die jedes andere prosa-lesende Modul auf die Frage *„ist das Prosa"*
  gibt; der **Zitattext** bleibt ausdrücklich **roh**, dort werden Bytes
  verglichen. **Drei Grenzen sind benannt:** die Erkennung wirkt **absatzweit**
  (eine freie Direktive wird auch verschluckt, wenn eine Backtick-Spanne des
  Absatzes sie umschließt), ein **Pfad** in Backticks fällt fail-closed statt zu
  einem Befund mit leerem Ziel, und eine Spanne zwischen `<!--` und dem Marker
  verschwindet — kann eine Direktive also auch **erzeugen**. **Nicht** geändert
  ist die Ventil-Direktive `d-check:ignore`: sie wird weiterhin roh erkannt und
  wirkt auch aus Backticks heraus. Fail-closed bleibt als **Regel** unverändert;
  nur die Menge, die sie trifft, fällt von 25 auf null. Ohne aktives Modul ist
  jeder Befundsatz byte-identisch.

- slice-126 — **Doku-Korrektur ohne Software-Änderung** (Handbuch 1.57), zwei
  Befunde. **(a) Ventil-Lage bei `citations` ausgesprochen:**
  `citation-out-of-range` und `citation-inverted-range` entstehen in **zwei**
  Fähigkeiten, und der Grund-Code sagt nicht, in welcher — aus
  `codepaths.check-lines` sind sie über `exempt-paths`, das geteilte
  `ignore-refs` und den Zeilen-Marker `d-check:ignore` stummschaltbar, aus dem
  Modul `citations` **nicht**. Die **groben** Achsen (`scan.ignore`,
  modul-lokaler `citations.scope`) wirken dagegen für beide. Handbuch und
  §6-Tabelle stellen die Achsen jetzt gegenüber; ausdrücklich benannt ist, dass
  dieser Unterschied eine Eigenschaft des heutigen Stands ist und **keine**
  zugesagte Semantik — weder Lastenheft noch Spezifikation begründen ihn.
  **(b) §5-Abschnitt geschnitten:** *„Zitate und Zeilen-Referenzen gegen ihre
  Quelle prüfen"* trug **183 Zeilen** und **sechs** Module — `vcs`, `commits`,
  `planning` (drei Fähigkeiten) und `tracked` standen nicht in seiner
  Überschrift und waren dort nicht auffindbar. Jetzt fünf Abschnitte, jede
  Überschrift nennt ihren Inhalt; der Text ist **unverändert bewegt**, nicht
  umgeschrieben. Dazu die Aufzählung der marker-losen Module in beiden READMEs,
  `operations.md`, Lastenheft und Spezifikation um `citations` ergänzt, und die
  Anti-Anlagerungs-Regel der Release-Prozedur auf ihre **Klasse** gezogen
  (jeder gegliederte Fließtext, nicht zwei benannte Kapitel).

## [0.63.0] — 2026-08-23

### Added

- slice-122 — **`versions.patterns`: mehrere Muster-Quellen-Paare statt genau
  eines** (`DC-FA-VER-001`, Lastenheft 0.63.0;
  [ADR-0058](docs/plan/adr/0058-konfigurations-flaechen-additiv-weiten.md)
  Entscheidung 1). Ein Repo führt oft mehrere unabhängige Versions-Reihen — das
  eigene Image gegen das Release-Register **und** einen fremden gepinnten Stand
  gegen den Konventionsspeicher; mit genau einem `pin-pattern` war das nicht
  konfigurierbar. **Die Kurzform ist die einelementige Liste:**
  `pin-pattern`/`current-from`/`exempt-paths` werden am Config-Rand in ein Paar
  übersetzt, es gibt genau **einen** Auswertungspfad, und ohne den neuen
  Schlüssel ist der Befundsatz **byte-identisch**. Das **Paar** ist die Einheit
  — `exempt-paths` und die Selbst-Ausnahme der Quell-Datei gelten **paar-lokal**,
  der Zeilen-Marker `d-check:ignore` dagegen paar-übergreifend. Kurzform und
  Liste **zugleich** ⇒ Exit 2 (entschieden an der **Anwesenheit** des
  Schlüssels, nicht an seinem Wert), ebenso leere Liste, fehlendes
  `pin-pattern` und eine nicht auflösende Quelle. Weil die Befund-Adresse
  (Datei, Zeile, Regel, Ziel, Grund) zwei Paare an derselben Stelle **nicht**
  unterscheidet und die geteilte Nachrunde den zweiten Befund verwürfe, nennt
  **eine** Meldung alle Erwartungen mit ihrer Quelle, in Deklarationsreihenfolge;
  der Wortlaut hängt an der Paar-Zahl (ein Paar ⇒ Kurzform-Schlüssel wie bisher,
  ab zwei ⇒ `versions.patterns[i]`). Kein neuer Grund-Code.

- slice-123 — **`structure.headings-match`/`headings-level`: jede Überschrift
  des Abschnitts, positiv geprüft** — achte Bedingung des Moduls `structure`
  (`DC-FA-STRUCT-001`, Lastenheft 0.64.0;
  [ADR-0058](docs/plan/adr/0058-konfigurations-flaechen-additiv-weiten.md)
  Entscheidung 2), neuer Grund-Code `section-heading-mismatch`. Dieselbe Aussage
  war vorher nur als **Negation** über den Abschnitts-Text formulierbar (RE2
  kennt keinen Lookahead) — und diese Ersatz-Konstruktion hatte einen gemessenen
  Preis: sie baute die Heading-Lexik des Moduls nach (Zeilenanfang, genau ein
  Leerzeichen), während das Modul beliebigen Weißraum trimmt und Tab akzeptiert;
  eine **eingerückte** Sektion entkam still, und der Wächter behauptete eine
  Deckung, die er nicht hatte. Die Bedingung liest die Überschriften jetzt mit
  **derselben** Erkennung, mit der das Modul den Abschnitt findet — als **zweite**
  Bedingung nach `table-order` nicht auf dem bereinigten Abschnitts-Text.
  Verglichen wird der Überschriften-**Text** (ohne `#`-Folge, getrimmt), gemeldet
  wird **je** verletzender Überschrift auf **ihrer** Zeile, nicht am
  Abschnittskopf. `headings-level` wählt genau eine Ebene, Default ist
  Abschnitts-Ebene + 1. Bewusst **nicht** `heading-pattern` genannt: unter
  `planning.closure` trägt dieser Name bereits einen **Selektor**, hier wäre es
  eine **Bedingung** — und beide Blöcke leben in diesem Repo im selben Profil.
  Nicht kompilierendes Muster oder `headings-level` außerhalb 1–6 ⇒ Exit 2,
  `headings-level` ohne `headings-match` ⇒ Exit 2. Ohne den Schlüssel
  byte-identisch. Zwei Grenzen sind benannt statt zugesagt: ohne Überschrift der
  geprüften Ebene ist die Bedingung wirkungslos wahr, und eine Ebene flacher als
  der Abschnitt kann in ihm nicht vorkommen.

- slice-124 — **`diagrams` bekommt beide Ventile** (`DC-FA-DIAG-001`,
  Lastenheft 0.65.0;
  [ADR-0058](docs/plan/adr/0058-konfigurations-flaechen-additiv-weiten.md)
  Entscheidung 3): die Glob-Liste `diagrams.exempt-paths` (datei-weit) und den
  Zeilen-Marker `d-check:ignore`. `diagrams` war das einzige Modul, das Befunde
  an Zeilen hängt und **kein** Ventil trug — wer es aktivierte, konnte ein
  Beispiel-Diagramm mit erfundener Kennung nur loswerden, indem er ganze
  Dateibäume aus dem Scan nahm. Das ist eine Vermeidung, keine Ausnahme.
  **Der Marker ist hier ein Token, kein HTML-Kommentar:** in einem `mermaid`-Fence
  ist `<!-- … -->` kein Kommentar, sondern Diagramm-Text; das Modul sucht die
  Zeichenfolge auf der Zeile, und wie der Autor sie vor dem Renderer versteckt,
  ist Sache der Diagramm-Sprache (in Mermaid `%%`). Er wirkt an **zwei** Orten:
  auf einer Diagramm-Zeile nimmt er diese Zeile aus, auf der **Öffnungszeile**
  des Fence den **ganzen** Block — ohne die zweite Stelle wäre die intuitive
  Platzierung wirkungslos. Nachgetragen sind zugleich die `diagrams`-Zeilen im
  §2-Konfigurations-Schema, die dem Modul als einzigem fehlten. Kein neuer
  Grund-Code. **Reichweite bewusst eng:** `hostpaths`, `pins`, `spans`, `matrix`
  und `structure` hängen Befunde ebenfalls an Zeilen und tragen weiterhin kein
  Ventil. Welche Module den Marker honorieren, ist eine **benannte Liste**, kein
  ableitbares Kriterium; die übrigen sind als offene Fläche mit eigenem
  Re-Evaluierungs-Trigger benannt.

### Changed

- slice-125 — **Doku-Korrektur: die Reichweite des Zeilen-Markers war zu eng
  angegeben — bis hinauf in die Vertrags-Straten.** Benutzerhandbuch (§5
  Ventil-Überblick, §6, §8), `docs/user/operations.md` und beide READMEs
  behaupteten, `d-check:ignore` wirke ausschließlich für `codepaths` und `ids`;
  Lastenheft (0.65.1) und Spezifikation führten denselben Satz in der
  Achsen-Abgrenzung des geteilten Referenz-Ventils bzw. in der
  `matrix`-Klassenauflösung. Tatsächlich honorieren ihn **vier** Module —
  `versions` seit v0.30.0, `diagrams` neu seit dieser Version —, und
  `exempt-paths` gibt es in **sechs** statt in fünf Modulen. Welche Module den
  Marker tragen, ist überall als **benannte Liste** ausgewiesen und
  ausdrücklich **kein** ableitbares Kriterium: `matrix` und `structure`
  konfigurieren ebenfalls eigene Muster und melden ebenfalls auf Zeilen, tragen
  ihn aber nicht. Betroffen ist nur die Dokumentation; Befundsatz, Grund-Codes
  und Schema sind unverändert.

- slice-112 — **Doku-Präzisierung ohne Verhaltensänderung** (Lastenheft
  0.62.1, Handbuch 1.54): `DC-FA-PLAN-001` §Wellen-Invariante nennt in
  **beiden** Modi die **Kennungs-Menge** der flachen Wellendokumente als
  Vergleichsgröße — zwei Dateien derselben Kennung sind ein Element, auch für
  das Singleton unter `one` (so zählt die Fähigkeit seit v0.59.0, die
  Spezifikation W2 sagte es bereits). Neues Akzeptanzkriterium samt
  Pinning-Test in beiden Modi; Befundsatz und Klartexte unverändert, kein Tag.
  Ob ein Doppel-Dokument selbst meldepflichtig sein sollte, bleibt offen.

## [0.62.0] — 2026-08-21

### Added

- slice-111 — **`planning.waves.mode: one | many`** — Kardinalitäts-Modell
  der ersten Wellen-Aussage als opt-in (`DC-FA-PLAN-001` §Wellen-Invariante,
  Lastenheft 0.62.0;
  [ADR-0055](docs/plan/adr/0055-wellen-invariante-artefakt-und-grund-codes.md)
  Entscheidung 6 — Fortschreibung auf **formalen Konsumenten-CR** von
  ai-harness-course, „planning.waves: Bijektion statt Singleton", mit
  team-sim-Messung s04a–s04d). **`one` (Default):** unverändertes
  Singleton-Prädikat — ohne den Schlüssel ist der Befundsatz
  **byte-identisch**. **`many`:** `wave-drift` vergleicht **Kennungs-Mengen**
  statt Marker gegen Anzahl — die im `planning.heading`-Block genannten
  Wellen-Kennungen (Prosa-Zeilen, Fences zählen nicht, Mehrfachnennung
  einmal, layout-agnostisch) gegen die flachen Wellendokumente, beide
  Richtungen, jede Kardinalität; das Befund-`target` ist die betroffene
  **Kennung**. Der Ruhe-Marker geht **nicht** ein — seine Aussage liegt
  vollständig bei `planning-drift`. Damit werden drei unter `one` rote,
  im Offene-Wellen-Modell der Baseline **legitime** Zustände unter `many`
  grün: das Eröffnungs-Fenster (Welle offen, nichts beansprucht, Marker
  neben dem Zeiger), der wellenlose Slice und der Mehr-Wellen-Betrieb.
  fail-closed: unbekannter oder **explizit leerer** Modus ⇒ Exit 2 mit
  Schlüssel-Nennung; die Verzeichnis-/Überschrift-Wächter melden
  modus-unabhängig weiter.

## [0.61.0] — 2026-08-21

### Added

- slice-105 — **Chronologie-Monotonie** als siebte Bedingung des Moduls
  `structure` (`table-order`/`table-column`, opt-in je Regel;
  `DC-FA-STRUCT-001` §Chronologie-Monotonie,
  [ADR-0057](docs/plan/adr/0057-structure-tabellen-monotonie.md); Anlass
  BEO-ALL/chronological-table-silently-reverses aus dem eigenen Beobachtungs-Register). Eine chronologische Tabelle
  kippt still ihre Richtung — aus „unten anhängen" wird irgendwann „oben
  einfügen", und danach führt dieselbe Tabelle zwei gegenläufige Blöcke; kein
  Gate liest Reihenfolge. Jetzt wird die Schlüsselspalte jeder
  zusammenhängenden Tabelle des Abschnitts **typisiert** verglichen
  (ISO-Datum, Punkt-Version segmentweise numerisch — ein zeichenweiser
  Vergleich meldet gemessen drei **korrekt** sortierte Tabellen rot:
  `0.10.0 → 0.9.0`, `v0.10.0 → v0.9.0`, `1.9 → 1.10`), **nicht-strikt** und
  in der je Regel konfigurierten Richtung. Zwei neue Grund-Codes:
  `section-unordered` (die brechende Datenzeile; auch der Leerlauf ohne
  Datenzeile) und `section-cell-untyped` (untypisierbare Zelle, Zeile mit zu
  wenigen Zellen, Typ-Mischung — Befund statt stillem Übersprung; der
  Vergleichs-Anker setzt nach jedem Befund neu auf). Die Schlüsselzellen
  werden **roh** gelesen — die einzige, vertraglich benannte Ausnahme von der
  Abschnitts-Bereinigung, weil reale Release-Register ihre Schlüssel in
  Inline-Code führen. Drei neue fail-closed Config-Ränder (Exit 2). Ohne
  `table-order` byte-identisch.
  **Der Beleg lief mit dem Produkt:** der heutige Bestand der sechs eigenen
  chronologischen Tabellen ist grün; der Retro-Lauf am Stand vor der
  welle-73-Heilung meldet **27** Befunde — 14 · 6 · 7 über die drei damals
  gekippten Tabellen, exakt die Skript-Messung des Register-Eintrags.

### Changed

- Die Tabellen-Lexik ist vollständig geteilt: Trennzeilen-/Kopfzeilen-
  Erkennung und Zell-Splitting wohnen beim gemeinsamen Tabellenzeilen-Prädikat
  (Konsumenten: `targets`, `planning.waves`, `structure`), gebunden durch
  einen Kopplungs-Test statt Einzel-Assertionen
  ([ADR-0054](docs/plan/adr/0054-geteilte-lexik-bindet-ihre-konsumenten.md)-Form)
  — verhaltensgleich für die Bestands-Konsumenten.

## [0.60.0] — 2026-08-16

### Added

- slice-095 — **Ortsfeste Verweise** (`links.resolve-from`, opt-in;
  `DC-FA-LINK-001` §Ortsfeste Verweise,
  [ADR-0056](docs/plan/adr/0056-resolve-from-wandernde-quellorte.md); Change
  Request des Konsumenten a-check). Wo Dateien per `git mv` zwischen
  Geschwister-Verzeichnissen **wandern** — der Planning-Lifecycle ist der
  Anlassfall —, muss ein relativer Verweis von **jedem** Ort der Gruppe
  auflösen, und überall auf **dasselbe** Ziel. Sonst
  `link-position-dependent`: die Reparatur ist das **Präfixieren des Pfads**,
  nicht das Anlegen des Ziels — am Ist-Ort ist nichts kaputt. Dateien in
  `fixed-dirs` (etwa dem Ruheort) sind hypothetische Ziele, aber keine
  Quellen; ein Ziel, das schon am Ist-Ort fehlt, meldet weiter nur
  `target-missing` (kein Doppelbefund). Ohne den Block byte-identisch.
  **Der Beleg lief mit dem Produkt:** der heutige Bestand ist grün (die Null
  ist von einer Woche Hand-Nachzügen gekauft — allein am Vortag 10, 15 und 14
  nachgezogene Verweise je Move), und der Retro-Lauf gegen den Stand vor der
  welle-69-Eröffnung meldet **19** Befunde — 15 davon Teil des realen
  19-Link-Bruchs; dessen übrige vier waren **Ziel**-Wanderungen
  (Review-Report auf verschobenen Slice), eine als Grenze benannte Klasse.
  Laufzeit unverändert (im Rauschen, `DC-QA-01`).

## [0.59.0] — 2026-08-16

### Added

- slice-102 — **Wellen-Invariante: die Roadmap-Aussage gegen das Verzeichnis**
  (`DC-FA-PLAN-001` §Wellen-Invariante,
  [ADR-0055](docs/plan/adr/0055-wellen-invariante-artefakt-und-grund-codes.md)).
  Dieselbe Lifecycle-Invariante, die `planning` auf der Slice-Ebene prüft, eine
  Ebene höher: der Aktiv-Status-Abschnitt nennt eine Welle genau dann, wenn
  **genau ein** flaches Wellendokument existiert (`wave-drift`); eine
  Vorschau-Zeile nennt keine Welle, die schon eine Datei hat
  (`wave-preview-exists`); jede Zeile des Abschluss-Registers hat ihre
  **Ergebnisnotiz** (`wave-results-missing`) — **und jede Ergebnisnotiz ihre
  Zeile** (`wave-unregistered`). Vier Grund-Codes für vier Reparaturen.
  **Opt-in innerhalb** des opt-in Moduls über `planning.waves.dir`; ohne den
  Schlüssel wird kein Wellendokument geöffnet und der Befundsatz ist
  byte-identisch.
  **Zwei Festlegungen sind gemessen, nicht gesetzt:** das verpflichtende
  Artefakt einer geschlossenen Welle ist die **Ergebnisnotiz** — gegen das
  Plan-Dokument geprüft meldet die Aussage über zwei reale Planungs-Bäume
  19-mal, weil ältere Wellen vor dieser Konvention geschlossen wurden. Und die
  Vorschau-Aussage liest die **erste Spalte** und überspringt Zeilen ohne
  Kennung: geplante Wellen tragen Namen, und die Trigger-Spalte darf andere
  Wellen nennen. **Beim Einführen mit Rückständen rechnen** — im eigenen Baum
  0 Befunde, im Schwester-Repo elf echte (fehlende Ergebnisnotizen); ein
  konsument-gerechter `planning.marker` gehört zur Einführung dazu, sonst
  kommt ein Artefakt-Befund hinzu.

## [0.58.0] — 2026-08-16

### Fixed

- slice-103 — **Geteilte Lexik: drei Konsumenten beantworteten eine Lexik-Frage
  selbst.** `citations` bildete seinen Absatz allein an Leerzeilen — ein
  Fenced-Block zwischen Direktive und Zitat trennte dort **nicht**, und dieselbe
  Datei lieferte je nach Trennzeichen zwei entgegengesetzte Ergebnisse: mit
  Block **Exit 0** (oder ein falsches `citation-mismatch`), ohne Block den
  zugesagten fail-closed-Abbruch. Die Anker-Auflösung von `versions.current-from`
  und `pins` erkannte HTML-Anker **auch innerhalb** von Fences, während `anchors`
  denselben Anker im selben Lauf für nicht existent hielt. Beides folgt jetzt der
  geteilten Antwort. **Die Änderung wirkt in beide Richtungen.** Sie **findet
  mehr**: eine bisher grüne Direktive hinter einem Code-Block bricht fail-closed
  ab (Exit 2), und eine Zeichenfolge, die nur wie ein Anker aussieht — in
  Inline-Code, als `data-id`, als `name` an einem beliebigen Element oder ganz
  ohne Tag —, löst nicht mehr auf. Sie **findet weniger**, unter anderem hier: ein
  von einem Fenced-Block unterbrochenes `>`-Zitat wird gekürzt gelesen und meldet
  sein `citation-mismatch` nicht mehr; ein `dpin`, dessen Ziel-Anker nur in einem
  Fence steht, verliert seinen Drift-Schutz **kommentarlos** (`pins` schweigt zu
  unauflösbaren Zielen); ein **anders geschriebener** Anker trifft nicht mehr, weil
  die Auflösung jetzt case-sensitiv ist wie in `anchors` (`#aktuell` findet
  `id="Aktuell"` nicht mehr — bei `versions` als Exit 2, bei `pins` wieder still);
  und ein `-1`-Anker adressiert bei konkurrierenden Kennungen einen **anderen
  Span**. **Diese Aufzählung ist offen** — sie nennt die gemessenen Fälle, nicht
  alle möglichen; in drei Review-Runden ist sie dreimal unvollständig gewesen. Am
  eigenen Bestand gemessen ist **kein** heutiger Fall betroffen. Der rohe Ziel-Span von `pins` und die Fence-Ausnahme von `versions`
  bleiben unberührt — das sind andere **Fragen**, keine anderen **Antworten**.
- slice-103 — **Die Anker-Frage hat jetzt EINE Antwort, auch in der
  Slug-Hälfte:** `versions.current-from` und `pins` lösen Duplikat-Slugs
  (`#alt-1`) und prozent-kodierte Fragmente (`#a%20b`) jetzt so auf wie
  `anchors` — vorher brach derselbe Lauf mit Exit 2 ab, während `anchors`
  denselben Anker für gültig hielt. **Findet mehr.**
- slice-103 — **Modul `planning`: zwei Falsch-Rot weniger.** Der
  Aktiv-Status-Guard las Rohzeilen: eine Roadmap, die ihren eigenen Abschnitt in
  einem Beispiel-Block zeigt, galt als „Überschrift mehrfach vorhanden“, und eine
  Raute-Zeile in einem Beispiel-Block beendete den Aktiv-Block vorzeitig. Beides
  meldete `planning-drift`, wo nichts driftete. **Findet weniger** — und zwar
  Fehlmessungen. In der Gegenrichtung **findet es mehr**: der Aktiv-Block endet
  jetzt an der geteilten Abschnittsgrenze statt an einer rohen `## `-Prüfung —
  eine eingerückte H2, eine tab-getrennte H2 und eine H1 beenden ihn ebenfalls,
  ein Ruhe-Marker dahinter zählt nicht mehr zum Block, und `planning-drift`
  entfiel dort bisher **still**.
- slice-103 — **Modul `vcs`: der Immutabilitäts-Kopf wird nicht mehr aus einem
  Code-Beispiel gelesen.** Status-Zeile und `immutable-when` liefen über die
  **rohen** Zeilen, während die Abschnitts-Maske derselben Funktion
  fence-bewusst ist. Eine Datei, die ihren eigenen Kopf als Beispiel zeigt —
  Vorlagen und Konventionsdateien tun das —, galt dadurch als immutabel oder
  verschob die gestrippte Status-Zeile, und eine reale Core-Änderung passierte
  das Gate **mit Exit 0 und ohne Ausgabe**. **Findet mehr**, und schließt ein
  stilles Grün in einem Gate. Gemessen: 0 von 54 eigenen ADRs betroffen.
- slice-103 — **Modul `targets`: eine Tabellenzeile im Code-Block dokumentiert
  nichts mehr.** Ein Doku-Beispiel, das eine Ziel-Tabelle zeigt, ließ ein
  undokumentiertes Target als dokumentiert gelten; `gate-undocumented` entfiel
  still. **Findet mehr.**
- slice-103 — **Benannte Grenze statt zweitem Wächter:** die Abschnitts-Maske
  des Moduls `vcs` wird auf git-Blobs gerechnet, die kein scannendes Modul sieht;
  ein unbalancierter Fence in einer Revision verschiebt sie, und für bereits
  existierende Commits ist die Sicht rückwirkend blind. **Die gefährliche
  Richtung ist das stille Grün:** liegt die Öffnung im ausgenommenen Abschnitt,
  läuft die Ausnahme bis zum Dateiende und eine reale Core-Änderung passiert mit
  Exit 0 ohne Ausgabe. Gemessen: **0 von 152** immutablen Revisions-Blobs. Die
  Grenze steht jetzt im Vertrag statt in einem Review-Report, mit einem Trigger,
  der sich beobachten lässt (`fence-unclosed` in einer `vcs.paths`-Datei).

- slice-099 (Closure) — **Modul `structure`, unlesbarer Dateibaum:** scheiterte
  der Baum-Aufbau, meldete das Modul **nichts** — ununterscheidbar von „alle
  Regeln erfüllt", und das als einziger stiller Pfad eines Moduls, dessen
  sämtliche anderen Randbedingungen fail-closed melden. Jetzt meldet **jede**
  Regel `section-missing` mit ihrer Identität. Der Zweig ist über die CLI heute
  nicht erreichbar (der Scanner öffnet die Wurzel vorher); er wird es, sobald
  ein Filesystem-Port Teil-Lesefehler durchreicht.

### Documentation

- slice-099 (Closure) — vier Vertragsflächen nachgezogen: die **Symlink-Grenze**
  gilt ausdrücklich auch für **Datei**-Symlinks (bisher stand nur der
  Verzeichnis-Symlink in §1), der Wort-Begriff der **Marke** ist als
  unicode-weit ausgewiesen und gegen die ASCII-Wortgrenze der Floskel
  abgegrenzt, die Schema-Zeile zu `structure[].min-sentences` trägt die
  Zähl-Semantik (Inline-Code geleert, Satzende nur vor Whitespace/Zeilenende),
  und die Modul-Tabelle des Handbuchs führt `closure-note-ambiguous`.

## [0.57.0] — 2026-08-15

### Added

- slice-099 — **Modul `structure`**, das 20. Regelmodul (`DC-FA-STRUCT-001`,
  [ADR-0049](docs/plan/adr/0049-structure-modul-schnitt-und-preset.md)):
  Struktur-Invarianten **innerhalb** eines Dokuments. Je Regel eine
  Dokumentklasse über **eigene** Globs (unabhängig von `scan.roots`/`scan.ignore`
  — deshalb kein `<modul>.scope`), ein Abschnitt (Klartext **oder** RE2) und bis
  zu sechs Bedingungen mit **je eigenem** Grund-Code: `section-empty`,
  `section-thin`, `section-oversized`, `section-forbidden`,
  `section-pattern-missing`, `section-marker-missing`. Dazu zwei Struktur-Codes:
  `section-missing` (kein passender Abschnitt — **oder** die Regel trifft keine
  Datei, auch nach Abzug von `exempt-paths`) und `section-ambiguous` (mehrere
  Treffer bei `sections: one`). `sections: each` prüft jeden Treffer einzeln.
  Hermetisch, diagnose-only, opt-in; ohne Regeln wird keine Datei geöffnet.
- slice-099 — **`closure-note-ambiguous`**: mehrere Closure-Notiz-Überschriften
  in einem Dokument. Die Spezifikation sagte die Härte seit v0.51.0 zu, ohne dass
  sie implementiert war — ohne eindeutigen Abschnitt wird jetzt **nicht**
  gemessen, statt still den ersten zu nehmen. **Verhaltensänderung für
  Konsumenten:** ein Dokument mit zwei passenden Überschriften meldete bisher
  `closure-note-thin`/`-boilerplate`/`-placeholder` über den **ersten**
  Abschnitt; jetzt meldet es `closure-note-ambiguous` an der Zeile des
  **zweiten** und wird nicht gemessen. **Die Richtung schließt „vorher grün,
  jetzt rot" ein:** war der erste Abschnitt substanzhaltig, meldete der Lauf
  bisher **nichts** — jetzt meldet er die Mehrdeutigkeit. Wer zwei passende
  Überschriften in einem Dokument führt (etwa einen stehengebliebenen
  Vorlagen-Abschnitt), bekommt beim Update einen neuen Befund.
- slice-099 — **zwölftes `--print-mk`-Target `doc-structure`**
  (`DC-FA-CLI-010`, 11 → 12).

### Changed

- slice-099 — die **Abschnitts-Mechanik ist geteilt**: die Closure-Note-Struktur
  des Moduls `planning` ist ein **Preset** derselben Semantik und nutzt dieselbe
  Abschnitts-Findung, Kardinalitäts-Behandlung und Bereinigung. Für Konsumenten
  ändert sich daran nichts — ein Kopplungs-Test fährt dieselbe Eingabe durch
  beide Oberflächen und vergleicht Zeile **und** gemessene Zahl.

## [0.56.0] — 2026-08-10

### Changed

**Diese Version ändert die Semantik eines ausgelieferten Gates in drei
Richtungen.** Wer `planning.closure` nutzt, sollte alle drei lesen; ohne
`closure.dir` ist nichts davon aktiv.

- slice-094 — **`closure-note-thin` findet mehr.** Der Closure-Abschnitt wird
  jetzt **einmal** bereinigt (Fenced-Code **und** Inline-Code), und ein
  Satzende-Zeichen zählt nur, wenn ihm Whitespace oder das Zeilenende folgt
  (`DC-FA-PLAN-001`,
  [ADR-0053](docs/plan/adr/0053-eine-bereinigung-fuer-alle-closure-bedingungen.md)).
  Anlass ist die **Parität** zum handgeschriebenen Prüfskript, das dieses Modul
  ablösen soll: eine Notiz, die dessen Sensor als zu dünn meldete, lief bei
  d-check durch. Gemessen an einem realen Bestand tragen mehr als die Hälfte
  aller Satzende-Vorkommen keinen Satz — Punkte aus Link-Pfaden und
  Versionsnummern. **Ein grüner Lauf kann rot werden.** Belegt: über die 84
  Closure-Notizen des Schwester-Repos zählen Skript und Modul identisch.
- slice-094 — **`closure-note-boilerplate` findet weniger.** Beide Bedingungen
  lesen denselben bereinigten Text; eine Floskel **in Backticks** trifft damit
  nicht mehr. Das ist beabsichtigt — eine *zitierte* Floskel ist keine benutzte
  —, aber es ist eine **Lockerung**: wer eine Floskel zitiert stehen hat,
  verliert einen bestehenden Befund. Sie reicht weiter als der Wortlaut nahelegt:
  geleert wird **jeder** Inline-Code-Span nach CommonMark-Paarung, auch ein
  unbeabsichtigter aus zwei einzelnen Backticks im selben Absatz.
- slice-104 — **`closure-note-boilerplate` vergleicht an Wortgrenzen** statt als
  Teilstring. Kurze Phrasen waren sonst unbrauchbar: `ok` traf auch in
  *dokumentiert* und *Protokoll* (gemessen: 68 Treffer, davon einer echt).
  Mehrwortige Phrasen sind verhaltensgleich; kurze werden erst dadurch
  benutzbar. Als Wortzeichen gilt die **ASCII**-Menge — ein Umlaut ist keines,
  eine Phrase mit angrenzendem Umlaut gilt also als grenzständig und trifft.
  **Auch das findet weniger.**

### Fixed

- slice-104 — **CRLF:** die Satzzählung akzeptierte das `\r` vor dem
  Zeilenumbruch nicht. In einer CRLF-Arbeitskopie zählte damit kein
  zeilenschließendes Satzende, und eine Notiz mit vier sauberen Sätzen meldete
  `closure-note-thin`. Nur in dieser Version relevant, weil die Zählung vorher
  jedes `.` nahm.

## [0.55.0] — 2026-08-10

### Added

- slice-098 — **`closure-note-placeholder`** als vierte, **opt-in** Bedingung der
  Closure-Note-Struktur (`DC-FA-PLAN-001`,
  [ADR-0052](docs/plan/adr/0052-platzhalter-erkennung-inline-code.md)):
  `planning.closure.placeholder: true` meldet den **unausgefüllten Rumpf** einer
  Vorlage. Anlass: ein Template-Rumpf ist syntaktisch vollständig und passiert
  alle drei bestehenden Bedingungen — Abschnitt vorhanden, Schwelle erreicht,
  keine Floskel. Erkannt wird die Auszeichnungs-Form (öffnende Winkelklammer
  ohne vorausgehendes Wortzeichen, Inneres **ohne Whitespace** — ein Feldname,
  kein Satz). Drei Nachfilter im Code statt im Muster: Autolink/Adresse,
  HTML-Tag-Namen und Markdown-Linkziele in Winkelklammern. **Inline-Code zählt
  nicht** — dort wird Syntax gezeigt; am eigenen Bestand gemessen liegen alle
  zwölf Treffer dort und keiner außerhalb. Gemeldet wird der **erste** Treffer je
  Kandidat, an seiner Zeile. Ohne den Schalter ist der Befundsatz
  byte-identisch.
  **Zwei Grenzen sind benannt:** ein **eingerückter** Code-Block (vier
  Leerzeichen) ist in d-check nirgends modelliert, und eine ungerade
  Backtick-Zahl im Absatz verschiebt die Inline-Code-Paarung — beides
  Eigenschaften der geteilten Markdown-Lexik, nicht dieser Bedingung.
  **Nicht** mit geändert: die Substanz-Zählung sieht Inline-Code weiterhin.

## [0.54.0] — 2026-08-10

### Added

- slice-097 — **`planning.closure.glob`** als eigener Kandidaten-Filter der
  Closure-Fähigkeit (`DC-FA-PLAN-001`,
  [ADR-0051](docs/plan/adr/0051-eigener-kandidaten-filter-closure.md)). Der
  Default ist ein **Verweis** auf `planning.slice-glob`, kein kopiertes Literal:
  ohne den Schlüssel ist der **Befundsatz** byte-identisch, und es gibt genau ein
  Muster zu pflegen. Anlass: die beiden `planning`-Fähigkeiten stellen
  verschiedene Fragen („liegt hier noch Arbeit?" gegen „ist jedes abgeschlossene
  Paket dokumentiert?") mit verschiedenen Grundmengen und teilten sich einen
  Schlüssel, solange beide zufällig dasselbe trafen; wer die eine Menge weitet,
  verbiegt die andere — im Grenzfall matcht die Roadmap-Datei selbst und der
  Ruhe-Marker meldet dauerhaft falsch-rot. Ein **explizit** leerer oder
  ungültiger Glob bricht mit Exit 2 ab statt still auf den Default
  zurückzufallen; ein YAML-`null` gilt als abwesend. Kein neuer Grund-Code — es
  ändert sich die Kandidaten-Menge, nicht die Aussage über einen Kandidaten.

### Changed

- slice-097 — zwei **Begleit-Texte** haben sich geändert; beide sind auch **ohne**
  den neuen Schlüssel erreichbar und ausdrücklich nicht stabilitätsgarantiert,
  aber wer auf Text greppt, sieht sie: die `message` der Nullmengen-Meldung führt
  den Glob jetzt in Anführungszeichen (sichtbar in `--json`), und der
  `--doctor`-Klartext zu `closure-note-missing` sagt **„Kandidat" statt „Slice"**
  — die Kandidaten-Menge muss seit diesem Release nicht mehr aus Slice-Dateien
  bestehen. Der Befundsatz (Datei, Zeile, Regel, Ziel, Grund) ist unverändert.

## [0.53.0] — 2026-08-10

### Added

- slice-101 — **`fence-unclosed`** als dritte Artefakt-Klasse des Moduls `spans`
  (`DC-FA-SPAN-001`,
  [ADR-0050](docs/plan/adr/0050-fence-unclosed-in-spans.md)): eine Fence-Öffnung
  ohne Schluss bis zum **Dateiende**. Anlass war ein **ausgelieferter stiller
  Grün-Pfad** — hinter einem offenen Fence übersprang die Vorverarbeitung den
  Rest, und Gates meldeten grün, ohne geprüft zu haben (reproduziert gegen das
  veröffentlichte Image v0.52.0). Ausgewertet werden **beide** Schluss-Lesarten
  des Produkts (naiver Toggle und längenabgeglichener CommonMark-Schluss); ein
  Befund entsteht, sobald **eine** von beiden am Dateiende offen endet — genau
  dann überspringt mindestens ein Modul den Rest. Dateiweit statt absatzweise
  (ein Fence *ist* eine Absatzgrenze), genau **ein** Befund je Datei, an der
  Öffnungszeile — eine **Fundstelle**, nicht zwingend die Reparaturstelle: welche
  von mehreren Öffnungen fehlt, ist grundsätzlich nicht entscheidbar. Kein neuer
  Config-Schlüssel; `spans` ist als Ganzes opt-in. Die Fence-**Paarung** selbst
  bleibt unverändert ([ADR-0042](docs/plan/adr/0042-markdown-lexik-folgt-commonmark.md))
  — sie löst den Fall nicht: ein nie geschlossener Fence ist unter jeder
  Paarungsregel offen.
  **Grenze:** die Prüfung greift nur auf Dateien im Scan-Scope. Post-Pässe über
  selbst benannte Verzeichnisse und Zieldateien außerhalb der Scan-Wurzeln, aus
  denen Module lesen (`matrix`, `anchors`, `codepaths`, `diagrams`, `versions`,
  `pins`), bleiben unerfasst; bei `pins` ist die Folge still. Der eingerückte
  Code-Block ist in keiner Lesart modelliert.

### Changed

- slice-101 — die Fence-Lexik trimmt an **allen** fünf Konsumenten identisch
  (Space und Tab, nicht unicode-weit). Das betrifft auch das mit 0.52.0
  ausgelieferte Closure-Gate des Moduls `planning`: hinter einer mit
  Unicode-Whitespace eingerückten Fence-Zeile verstummen `closure-note-thin` und
  `closure-note-missing`, während `closure-note-boilerplate` neu meldet.
  Fachlich war das immer die zugesagte Lexik (Spezifikation Schritt C4);
  gemessen wurde bis dahin eine andere. **Wer hier Befunde verliert, verliert
  Fehlmessungen.**
- slice-101 — der `--doctor`-Klartext zu `fence-unclosed` nennt die geltende
  Reichweite („mindestens ein Modul überspringt alles dahinter" statt „jedes
  Modul"). Nur Meldungstext, kein Grund-Code- oder Verhaltens-Delta.

## [0.52.0] — 2026-08-09

### Added

- slice-093 — **Closure-Note-Struktur** als zweite Fähigkeit des Moduls
  `planning` (`DC-FA-PLAN-001`,
  [ADR-0048](docs/plan/adr/0048-closure-note-struktur-im-planning-modul.md)):
  opt-in über `planning.closure.dir` prüft d-check je abgeschlossenem Slice den
  Closure-Notiz-Abschnitt — vorhanden (`closure-note-missing`), genug
  Satzende-Zeichen **außerhalb** der Fenced-Code-Blöcke
  (`closure-note-thin`, Schwelle `planning.closure.min-sentences`, Default 4),
  keine der literalen `planning.closure.boilerplate`-Phrasen
  (`closure-note-boilerplate`, Liste **leer** per Default). Der Abschnitt ist der
  erste Treffer auf `planning.closure.heading-pattern` (Default
  `^#{2,3} .*Closure-Notiz`) bis zur nächsten gleich-/höherrangigen Überschrift.
  Hermetisch, diagnose-only, fail-closed bei fehlendem Verzeichnis, ungültigem
  Muster, `min-sentences` < 1 und leerem Floskel-Eintrag. **Kein neues Modul**;
  ohne `closure.dir` wird keine Slice-Datei geöffnet und der Befundsatz ist
  byte-identisch. Zugesagt ist **Struktur, nicht Bedeutung** — die semantische
  Schicht ist der neue Skill `.harness/skills/closure-note-reviewer.md`.
- slice-093 — neue CLI-Option **`--config <datei>`** (`DC-FA-CLI-012`): sie
  ersetzt für den Lauf die konventionelle `.d-check.yml` der Scan-Wurzel durch
  die genannte Datei (Pfad relativ zur Wurzel, muss **innerhalb** liegen).
  Gleiche strikte Validierung; fehlende Datei, Verzeichnis oder ein Pfad
  außerhalb der Wurzel ⇒ **Exit 2 ohne Rückfall** auf Defaults oder auf die
  konventionelle Datei. Sie **ersetzt**, sie ergänzt nicht — damit fährt ein Repo
  zwei disjunkte Prüf-Profile (Inner-Loop vs. Closure), ohne die Modulwahl auf
  der Kommandozeile nachzubauen. Ohne die Option unverändert byte-identisch.

### Fixed

- Befunde, die die Konfiguration als Herkunft nennen (Config-Pins des Moduls
  `sources`), tragen jetzt die **tatsächlich geladene** Datei statt hart
  `.d-check.yml` — unter `--config` zeigte die Meldung sonst auf eine Datei, die
  der Lauf nie gelesen hat.

## [0.51.1] — 2026-07-19

### Changed

- slice-081 — Modul `pins` (dpin): der `link-stale`-Befund führt den errechneten
  Ziel-Span-Hash jetzt **vollständig** (64 Hex) statt gekürzt (`shortHash`), damit
  ein Content-Pin praktisch anlegbar ist („einmal `--enable pins` laufen,
  gemeldeten Hash in den `<!-- dpin: sha256:… -->`-Marker kopieren"). Neue
  Handbuch-Aufgaben-Sektion §5 „Einen repo-internen Link-Inhalt gegen Drift
  pinnen". Nur die (nicht stabilitätsgarantierte) Befund-Meldung — kein
  Verhaltens-, Grund-Code- oder Vertragsdelta (`DC-FA-PIN-001` unverändert).

## [0.51.0] — 2026-07-19

### Added

- slice-080 — neues opt-in Regelmodul `sources` (19. Modul, **Netz**,
  `DC-FA-SRC-001`, [ADR-0046](docs/plan/adr/0046-sources-upstream-content-drift.md)):
  Upstream-Content-Drift externer Quellen. Eine auf einen `sha256` **gepinnte
  externe `http(s)`-Quelle** — per Marker `<!-- source-pin: [zip] sha256:… -->` am
  unmittelbar vorausgehenden Link **oder** per Config-Block `sources:` mit Einträgen
  `{url, sha256, unpack: none|zip}` — wird geholt, gehasht und verglichen. Abweichung
  → `source-drift` (die Meldung führt den **vollen Ist-`sha256`** als Re-Pin-Vorlage);
  Netzfehler, HTTP-Status ≥ 400, Timeout, Größenlimit **oder** kein gültiges Zip →
  `source-unreachable` (getrennt von `source-drift`). Zwei Quelltypen: Einzeldatei
  (Hash der rohen Antwort-Bytes) und Archiv (`unpack: zip` bzw. Marker-Keyword `zip`
  → pfad-sortiertes, gegen die Zip-Eintrags-Reihenfolge invariantes Content-Manifest).
  `sources` prüft nur absolute `http`/`https`-Ziele (kein Doppelbefund; repo-intern
  bleibt `pins`/`links`-Domäne); Content-Hash-Geschwister von `pins` (in-repo) und
  `external` (Netz-Erreichbarkeit).
- **Zweite Netz-Tür.** Neben `external` ist `sources` das einzige weitere Netz-Modul;
  beide sind strikt opt-in und nie im Default-Lauf — `DC-QA-03` (Seiteneffektfreiheit
  und Netz-Sparsamkeit) ist um `sources` erweitert. Der `sha256` wird case-insensitiv
  geführt; der Fetch ist größenbegrenzt (Body ≤ 64 MiB, Entpack ≤ 256 MiB bzw.
  ≤ 10 000 Einträge, Zip-Bomben-Schutz, Redirects ≤ 5); diagnose-only, kein
  `--repair`-Hunk. Ohne aktives `sources` ist der Befundsatz byte-identisch. Eine
  malformte Direktive (kein `sha256:<hex>`) oder ein ungültiger Config-Eintrag
  (fehlende `url`/`sha256`, unbekanntes `unpack`) bricht fail-closed mit Exit 2 ab
  (`DC-FA-SRC-001`, ADR-0046).

## [0.50.0] — 2026-07-18

### Added

- **Zitat-Verifikation** (`DC-FA-CODE-001`/`DC-FA-CITE-001`, §5/§6): d-check prüft
  `datei:zeile`-**Zitate**, die bisher still ins Leere zeigen konnten.
  - `codepaths.check-lines` (opt-in): verifiziert die Zeilen-Referenz eines
    Inline-Code-Pfads (`datei:<von>-<bis>`) — existierendes Ziel mit ≥ `bis` Zeilen
    (sonst `citation-out-of-range`) und `von ≤ bis` (sonst `citation-inverted-range`).
    Default aus **byte-identisch** (das Zeilen-Suffix wird wie bisher verworfen).
  - Neues, direktiven-getriebenes **18. Modul `citations`** (opt-in): die Direktive
    `<!-- d-check:cite <pfad>:<von>-<bis> -->` markiert das folgende Zitat
    (`>`-Blockquote **oder** inline `„…"`/`"…"`); Quell-Spanne und Zitattext werden
    whitespace-normalisiert, das Zitat muss ein zusammenhängender **Teilstring** der
    Quelle sein (sonst `citation-mismatch`). So besteht ein re-wrapped inline-Zitat,
    jede echte Wort-Abweichung bricht. Mindestlänge 16 Zeichen (schwache
    Kurz-Teilstring-Diskriminierung ausgenommen); Repo-Escape des Ziels ist ein
    Befund; eine malformte Direktive bzw. ein fehlendes Zitat ist fail-closed (Exit 2).

## [0.49.0] — 2026-07-18

### Added

- **Geteiltes Referenz-Ventil `ignore-refs` mit Quell-Skopus** (`DC-FA-REF-001`, §5):
  das bisher modul-lokale `codepaths.ignore-refs` wird zur **querschnittlichen**
  Top-Level-Fähigkeit, die `links`, `anchors` und `codepaths` gemeinsam honorieren.
  Neue Felder je Eintrag: `in` (Glob auf die **Quelldatei** — Quell-Skopus), `refs`
  (Globs auf das **aufgelöste Ziel**) und `keep` (Ausnahmen; ein von `refs`
  getroffenes Ziel bleibt geprüft, wenn `keep` es trifft — **reihenfolge-unabhängig**,
  kein gitignore-Last-Match). Das Ziel-Achsen-Pendant zu `scan.ignore`: es löst die
  **Template-Verzeichnis-Falle** — Ziel-Repo-Platzhalter, die im Quell-Repo massenhaft
  `target-missing` erzeugen, ohne die echten (Kurs-/Template-internen) Verweise blind
  zu machen. Der modul-lokale Schlüssel `codepaths.ignore-refs` bleibt als **Alias**
  gültig (kein Config-Bruch); ohne Block ist der Befundsatz byte-identisch. Ungültige
  `in`/`refs`/`keep`-Globs ⇒ Exit 2 (fail-closed). Die vier Ventil-Achsen (`scan.ignore`
  · `d-check:ignore` · `exempt-paths` · `ignore-refs`) sind im Handbuch gegeneinander
  erklärt.

## [0.48.1] — 2026-07-18

### Fixed

- **Direktiven-Toleranz in Tabellenzeilen** (`trace.requirements.format: table`,
  `trace.cross-consistency`): d-checks eigene Ignore-Direktive
  `<!-- d-check:ignore … -->` hinter der letzten Pipe einer Tabellenzeile brach den
  header-gebundenen Reader mit **Exit 2** ab — die eigene Konvention machte den
  eigenen Reader blind. Eine Datenzeile mit **genau einer** überzähligen,
  ganzzelligen HTML-Kommentar-Zelle wird jetzt auf Header-Breite gelesen; zwei
  überzählige Zellen oder eine Nicht-Kommentar-Zelle bleiben Exit 2. Sicher auf der
  Tabellengrenze aus v0.48.0 — eine relevante Folgetabelle wird nicht verschluckt
  (der zuvor fünffach reproduzierte stille Übersprung ist strukturell zu). Richtung
  **rot→grün** (ein spuriorer Abbruch wird lesbar): kein grüner Lauf wird rot, daher
  SemVer-**Patch** ([ADR-0040](docs/plan/adr/0040-kommentar-suffix-in-tabellenzeilen.md),
  Spezifikation §DC-FA-REQ-001.a Schritt 5).

## [0.48.0] — 2026-07-18

### Changed

- **Tabellengrenze am relevanten Header** (`trace.requirements.format: table` und
  `trace.cross-consistency`): eine irrelevante Tabelle (ihr Header bindet keine
  konfigurierte Rolle) verschluckt die unmittelbar folgende **relevante** Tabelle
  nicht mehr **still**. Ein Header, der eine Rolle bindet, beendet die laufende
  Tabelle — damit wird jede relevante Tabelle erkannt, und ihre Anforderungen bzw.
  Rück-Kanten können nicht mehr lautlos in einer vorangehenden verschwinden. Ein
  rollenloser Header (z. B. eine `| - | - |`-Datenzeile) beendet **nicht** — die
  Gegenprobe, an der fünf rein strukturelle Fassungen scheiterten.

  **Wirkung auf bestehende Läufe:** d-check **findet mehr** — eine bisher
  verschluckte relevante Tabelle liefert nun Anforderungen (neue Waisen möglich);
  ein mehrdeutig-relevanter Header (doppelte Rollen-Spalte) hinter einer
  irrelevanten Tabelle bricht jetzt laut mit **Exit 2** ab, statt still verschluckt
  zu werden. Ein heute grüner Konsumentenlauf kann danach rot sein — laut und in
  der sicheren Richtung. **Defekt-Fix, kein Lastenheft-Change** (die Regel ist
  Spezifikations-Sache), aber SemVer-**Minor**
  ([ADR-0043](docs/plan/adr/0043-tabellengrenze-am-relevanten-header.md),
  Spezifikation §DC-FA-REQ-001.a Schritt 5).

## [0.47.0] — 2026-07-18

### Changed

- **Markdown-Lexik an CommonMark/GFM angeglichen** — zwei belegte, still
  ausgelieferte Blindstellen geschlossen (Differential-Spike gegen goldmark
  v1.8.4 über 522 reale Dateien: 8 Abweichungen, alle „d-check sieht eine
  Tabelle nicht, die jeder Renderer zeigt"):
  - **Trennzelle folgt GFM:** eine Tabellen-Trennzeile braucht nur **einen**
    Bindestrich (`| - |`), nicht drei. Jede reale Tabelle mit `| -- |` war zuvor
    für d-check keine Tabelle — ihre Anforderungen, Links und IDs existierten
    nicht.
  - **Fence-Infozeilen-Regel (CommonMark):** öffnet eine Backtick-Fence-Zeile
    ihren Block mit einer Infozeile, die selbst noch einen Backtick enthält, ist
    sie kein Fence-Öffner, sondern Fließtext. Zuvor blendete ein erklärender Satz
    *über* einem Codeblock den **gesamten Rest der Datei für alle Module** aus —
    ein kaputter Link dahinter verschwand lautlos (Exit 1 ⇒ Exit 0, gemessen).
    Für `~~~`-Blöcke gilt die Regel nicht.

  **Wirkung auf bestehende Läufe:** d-check **findet mehr** — bisher unsichtbare
  Tabellen liefern Anforderungen (neue Waisen möglich), bisher unsichtbare Prosa
  liefert Links und IDs (neue Befunde möglich). Ein heute grüner Konsumentenlauf
  kann danach rot sein — laut, nicht still, und in der sicheren Richtung. Beide
  Regeln sind per Mutation gepinnt. **Defekt-Fix, kein Lastenheft-Change** (die
  Regeln sind Spezifikations-Sache), aber SemVer-**Minor**, weil d-check danach
  mehr findet ([ADR-0042](docs/plan/adr/0042-markdown-lexik-folgt-commonmark.md),
  Spezifikation §DC-FA-REQ-001.a Schritt 3 / §DC-FA-LINK-001.a Schritt 1).

## [0.46.0] — 2026-07-17

### Added

- **Komma-Kurzform in Coverage-Quellen ist fail-closed** (`trace.coverage`,
  `trace.cross-consistency`). Folgt einer Kennung — oder ihrer Range/Enum-Notation
  — ein Komma und **unmittelbar Ziffern** (`GG-SCN-001, 007`, ebenso
  `GG-SCN-001..005, 007, 008`), bricht d-check mit **Exit 2** und einem Hinweis auf
  die zugesagten Notationen ab, statt die Kurzform still fallen zu lassen. Bis
  v0.45.1 verschwand `007` lautlos und erzeugte in `trace.coverage` eine falsche
  Waise — bei einem produktiv verdrahteten Konsumenten. Die Kurzform war nie eine
  zugesagte Notation; der Defekt war das fehlende Signal. Ein Komma **vor** einer
  vollständigen Kennung (`GG-SCN-001, GG-SCN-007`, auch hinter einer Range) bleibt
  unberührt ([ADR-0041](docs/plan/adr/0041-komma-kurzform-fail-closed.md),
  Lastenheft 0.46.0).

  **Wirkung auf bestehende Läufe:** eine Quelle mit Komma-Kurzform **oder** einer
  Prosa-Zahl direkt hinter einer Kennung (`GG-QA-001, 2026`) läuft künftig auf
  Exit 2 — laut und in Sekunden behebbar. Das ist ein **Vertrags-Zuwachs** (neues
  Akzeptanzkriterium), daher SemVer-**Minor**. Wer nur `..`/`/`-Notation oder
  komma-getrennte volle Kennungen nutzt, ist nicht betroffen.

## [0.45.1] — 2026-07-17

### Fixed

- **Keine Falsch-Expansion mehr bei Klammern im Linkziel** (`trace.coverage`,
  `trace.cross-consistency`). Die Link-Transparenz aus v0.44.1 grenzte das Linkziel
  per Regex an der **ersten** `)` ab — eine zweite Link-Definition neben dem
  kanonischen Reader, der klammer-**balanciert** liest. Enthielt ein Ziel eine
  Klammer, landete der URL-Rest im Range-Parser: `` [`GG-QA-001`](…/Rev(2)/002/003.md) ``
  expandierte die Pfadsegmente `/002/003` als Enum — in einer Zelle **ohne jede
  Range-Notation**. Folge: **falsche Deckung, die Waisen versteckt**
  (`--require-complete` Exit 1 → Exit 0).

  **Betroffen: v0.44.1 und v0.45.0.** Wer ein Linkziel mit Klammern in einer
  `trace.coverage`-Quelle führt, sollte aktualisieren — der Defekt macht Läufe
  fälschlich **grün**, ist also still. Alle anderen Formen sind unverändert.

- **Klammern im Linkziel brechen die Range-Fortsetzung nicht mehr.** Umgekehrte
  Richtung derselben Wurzel: `` [`GG-QA-001`](https://x.org/A_(b))..003 `` expandiert
  jetzt. Damit ist die strukturelle Kollision zwischen Range-Notation und
  Linkpflicht auch für Ziele mit Klammern aufgelöst — `ids` sah den Link als
  erfüllt, der Range-Parser nicht.

### Changed

- Die Link-Abgrenzung des Range-Parsers kommt jetzt aus `rules.LinkSuffixEnd` —
  **eine** Link-Definition im Repo statt zwei
  ([ADR-0039](docs/plan/adr/0039-link-transparente-range-fortsetzung.md)).

## [0.45.0] — 2026-07-17

### Added

- **`trace.cross-consistency.forward.req-pattern`** (RE2, Default
  `trace.requirements.id-pattern`) — symmetrisch zum vorhandenen
  `backward.req-pattern`. Er erkennt die Anforderungs-IDs der Vorwärts-ID-Spalte
  und trennt damit den **Vergleichs-Scope vom RTM-Scope**: welche Anforderungen
  der Abgleich vergleicht, entscheidet das Muster — **nicht**, ob eine Anforderung
  in der RTM steht. `--print-config` führt den Schlüssel samt Warnung.

### Fixed

- **Kein Falschbefund mehr bei bewusst gescopter RTM.** Bis v0.44.1 las die
  Vorwärts-Sicht ihre IDs **still** über `trace.requirements.id-pattern`, während
  die Rück-Sicht ihr eigenes Muster nutzte — die Kopplung stand weder im Vertrag
  noch in der Config-Oberfläche. Schließt ein Repo eine Familie bewusst aus der
  RTM aus (etwa Architektur-Meta, das keine Anforderung ist), war `F(R)` für sie
  leer: **jede** Rück-Kante wurde als „Rück-Kante, ohne RTM-Eintrag" gemeldet, und
  die eigentliche `F \ B`-Differenz **verschwand**. Der Lauf sah aus wie ein
  Treffer, war aber ein Nebeneffekt der leeren Sicht. Wer bisher keine gescopte RTM
  fährt, ist nicht betroffen (byte-identisch).

### Changed

- `DC-FA-XREF-001` (Lastenheft 0.45.0) hält nun ausdrücklich fest: **die
  Vergleichs-Schlüsselmenge ist nicht die RTM-Anforderungsmenge**, und der
  Default-Rückfall auf `requirements.id-pattern` ist eine sichtbare
  Konfigurationsentscheidung, keine Ableitung.

## [0.44.1] — 2026-07-17

### Fixed

- **Verlinkte Range-/Enum-Fortsetzungen expandieren wieder** (`trace.coverage`,
  `trace.cross-consistency`): Der geteilte Range-Parser überspringt hinter einer
  Kennung **genau ein** Markdown-Link-Suffix und liest die Fortsetzung dahinter.
  Bis v0.44.0 lieferte `` [`GG-UI-001`](…)..003 `` nur `GG-UI-001`, während das
  unverlinkte `GG-UI-001..003` korrekt expandierte — die Range-Zusage kollidierte
  strukturell mit d-checks eigener Linkpflicht (`ids` mit `link-policy: always`).
  Der Defekt bestand in `trace.coverage` **seit v0.41.0** und erzeugte dort
  **falsche Waisen**, die unter `--require-complete` fälschlich gateten
  ([ADR-0039](docs/plan/adr/0039-link-transparente-range-fortsetzung.md)).

  **Wirkung auf bestehende Läufe:** Wer verlinkte Ranges führt, sieht **weniger**
  Waisen bzw. Differenzen — ein fälschlich roter Lauf wird grün.

  **Richtigstellung (0.45.1):** Die ursprüngliche Zusage „Wer keine verlinkten
  Ranges nutzt, ist nicht betroffen (byte-identisch)" war **falsch** — bei
  Klammern im Linkziel expandierte auch eine Zelle ohne Range-Notation und
  versteckte Waisen. Behoben in 0.45.1; die Zusage gilt erst ab dort.

  Bewusst eng gefasst: übersprungen wird **nur** ein Link-Suffix — nicht
  Whitespace, Emphasis, ein zweites Suffix oder Text zwischen `)` und der
  Fortsetzung. Jede weitere Toleranz würde die Autor-Absicht raten. Die
  Fail-closed-Fälle (`AAA>BBB`, abweichende Ziffern-Breite) gelten unverändert
  auch hinter einem Link. (Die hier ursprünglich behauptete Aussage „Enthält das
  Linkziel selbst eine Klammer, greift die Regel nicht" traf **nicht** zu — siehe
  0.45.1.)

## [0.44.0] — 2026-07-17

### Added

- **Kreuzverweis-Konsistenz zweier Traceability-Sichten** (`trace.cross-consistency`,
  opt-in): Der `--trace`-Lauf vergleicht zusätzlich eine **Vorwärts**-RTM-Tabelle
  (Anforderung → Design-Artefaktmenge) gegen die **Rückwärts**-`Bezug`-Kanten
  (Design → Anforderung, die Quelle der Wahrheit) und meldet je Anforderung beide
  Mengendifferenzen mit Richtungslabel und `Datei:Zeile`. Modi `equal` (beide
  Richtungen gaten) und `superset` (nur „Rück-Kante ohne RTM-Eintrag"); Ventil
  `exclude-req` für Ableitungssprünge in Mittelschichten; `artifact-id-column: first`
  nimmt die erste Spalte, wenn die ID-Header über die Tabellen heterogen sind.
  Beide Sichten laufen über den vorhandenen header-gebundenen Tabellen-Reader und
  die range-aware Span-Semantik — kein neuer Parser.
- Der Abgleich ist **advisory** (`--trace` bleibt Exit 0) und gatet allein über das
  globale `--require-complete` (≥ 1 Differenz ⇒ Exit 1) — kein block-lokaler
  Schalter. `--print-config` führt den neuen Block.
- **Fail-closed** (Exit 2): fehlendes `forward`/`backward`, unbekannter `mode`,
  nicht kompilierbares Regex, leeres Pflichtfeld, fehlende Sicht-Quelle, keine
  Tabelle mit den konfigurierten Headern, mehrfacher Rollen-Header, Sektionsname
  ohne Heading-Treffer, Zellenzahl-Bruch — sowie ein **vakuumer Abgleich**: greifen
  die Muster am Inhalt vorbei oder verschluckt `exclude-req` jede Anforderung, kann
  der Lauf konstruktionsbedingt nie eine Differenz melden; ein `0 Differenz(en)`
  behauptete dann eine nie geprüfte Konsistenz.

### Unchanged

- Ohne `trace.cross-consistency`-Block ist die RTM in allen drei Formaten
  **byte-identisch** (Markdown, `--json`, `--yaml`); es wird nichts geschrieben und
  kein Netz berührt. Eine einseitig leere **Vorwärts**-Sicht bei gepflegten
  Rück-Kanten ist **kein** Fehler, sondern meldet jede Rück-Kante laut — der
  erwartete Zustand, solange die RTM-Tabelle noch nicht auf konkrete IDs
  restrukturiert ist.

## [0.43.1] — 2026-07-15

### Fixed

- `--trace` Tabellen-Parser: ein ungeschlossener Backtick-Span bleibt literal,
  die folgende Pipe trennt wieder Zellen — verhindert falsche Zeilenbreiten-Fehler.
- `trace.requirements.table`: die Exklusivität von `text-column`/`text-columns`
  ist präsenz- statt inhaltsbasiert (auch `text-column: ''` bzw. `text-columns: []`
  neben der anderen Form ist fail-closed).
- Fehlerpräzedenz: die Header-Prüfung (unbenutzte `text-columns`-Alternative) greift
  vor der Duplicate-ID-Meldung (DC-FA-REQ-001.a „Header → Duplicate-ID“).

## [0.43.0] — 2026-07-14

### Added

- [`slice-070`](docs/plan/planning/done/welle-59/slice-070-trace-tabellenquellen-nullmengen-guard.md)
  ergänzt für `--trace` native Markdown-Pipe-Tabellen als Anforderungsquelle
  ([`DC-FA-REQ-001`](spec/lastenheft.md#dc-fa-req-001--anforderungsquellen-als-headings-oder-tabellen),
  [ADR-0037](docs/plan/adr/0037-trace-tabellenquellen-nullmengen-guard.md)).
  `trace.requirements.format: table` bindet ID-, einen oder mehrere alternative
  Text-Header und eine optionale Modalitätsspalte über exakte Namen;
  `duplicate-ids` bietet die expliziten Brownfield-Politiken `first`/`last`
  neben dem sicheren Default `error`. Escaped Pipes und Pipes in einzeiligen
  Code-Spans bleiben Teil der Zelle.

### Changed

- Eine nichtleer explizite `trace.requirements.source` oder der Tabellenmodus
  bricht bei fehlender Quelle beziehungsweise null erkannten Anforderungen nun
  mit Exit 2 ab. `source: ""` und der unkonfigurierte Heading-Default behalten
  das bisherige Verhalten byte-identisch; mehrdeutige Tabellen-Header,
  fehlerhafte Zeilenbreiten und doppelte IDs werden fail-closed abgewiesen.

### Fixed

- [`slice-069`](docs/plan/planning/done/welle-58/slice-069-trace-handbuch-parsergrenzen.md)
  präzisiert die Dokumentation von `--trace` für v0.42.0: Anforderungen
  werden nur aus ATX-Überschriften mit der ID als erstem vollständigem Token
  definiert; Tabellen-/Listen-/Fließtext, Body-only-Modalität, die exakte
  Waisen- und Referenzscan-Semantik sowie die leere RTM mit Exit 0 sind nun
  ausdrücklich beschrieben. Eine Brownfield-Anleitung zeigt die Migration
  tabellarischer Lastenhefte, ohne native Tabellenunterstützung zu behaupten.

## [0.42.0] — 2026-07-11

### Added

- slice-068 — neue opt-in **Modalitäts-Klassifikation `trace.requirements.modality`**
  ([`DC-FA-MOD-001`](spec/lastenheft.md#dc-fa-mod-001--modalitäts-klassifikation-der-anforderungen-tracerequirementsmodality-opt-in),
  [ADR-0036](docs/plan/adr/0036-trace-modality-klassifikation.md)) für die
  Requirements Traceability Matrix. d-check klassifiziert jede Anforderung nach
  RFC-2119-Stufe (MUSS/SOLLTE/KANN) anhand **konfigurierbarer Modal-Verb-
  Schlüsselwörter** (Built-in DE+EN-Defaults; `levels` Stufe→Keywords,
  `require-levels` welche Stufen gaten, Default `[must]`) über den ersten/
  längsten Treffer im **normalisierten** Anforderungs-Body (`MUSS NICHT`=may vor
  `MUSS`=must, `DARF NICHT`=must; whitespace-/emphasis-normalisiert, wortgrenzen-
  genau); kein Treffer ⇒ Stufe `unknown`. Neue konditionale **Modality**-Spalte;
  `--require-complete`
  ([`DC-FA-CLI-011`](spec/lastenheft.md#dc-fa-cli-011--vollständigkeits-prüfung-als-opt-in-exit-code))
  bricht dann **nur** bei Waisen der `require-levels`-Stufen — SOLLTE/KANN/`unknown`
  advisory. Fail-closed (leeres Keyword / gleiches Keyword in zwei Stufen /
  reservierter Name `unknown` / ungültiges `require-levels` ⇒ Exit 2). **Ohne
  `modality` byte-identisch** (keine Spalte, kein Feld, alle Waisen gaten;
  `DC-QA-02`). Anlass: grid-gyms 10 Coverage-Rest-„Waisen" sind 5× KANN + 4×
  Nicht-Ziele + 1× DARF NICHT; an den Realdaten gaten mit `modality` nur noch die
  2 echten MUSS-Lücken (`GG-MVP-004` `DARF NICHT`, `GG-NONGOAL-005` „muessen").

## [0.41.0] — 2026-07-11

### Added

- slice-067 — neue opt-in **Coverage-Referenzklasse `trace.coverage`**
  ([`DC-FA-COV-001`](spec/lastenheft.md#dc-fa-cov-001--kuratierte-coverage-quellen-der-rtm-tracecoverage-opt-in),
  [ADR-0035](docs/plan/adr/0035-trace-coverage-quellen.md)) für die Requirements
  Traceability Matrix. Eine **Liste** kuratierter Quellen liest Deckungs-Matrizen
  (z. B. eine ausgelagerte Traceability-Datei) als **eigene Coverage-Dimension**
  ein — je Quelle `files` (explizite Pfade, keine `dir`/`file-pattern` → keine
  ADR-Kontamination), `label` (Owner-Kennung in einer eigenen **Coverage**-Spalte),
  `ranges` (Default true; expandiert `<FAM>-AAA..BBB` und `<FAM>-AAA/BBB/CCC`
  breiten-erhaltend, gegen `requirements.id-pattern` validiert) sowie `sections`
  (Whitelist) / `exclude-sections` (Blacklist) über die
  `matrix.exclude-sections`-Span-Semantik (voller Heading-Klartext). Eine
  Anforderung ist damit **Waise** nur ohne Slice **und** ohne Coverage
  ([`DC-FA-CLI-011`](spec/lastenheft.md#dc-fa-cli-011--vollständigkeits-prüfung-als-opt-in-exit-code)
  angepasst); `--json`/`--yaml` tragen ein `coverage`-Feld. Fail-closed (fehlende
  Datei / leeres `label` / Sektionsname ohne Heading-Treffer / ungültige Range
  ⇒ Exit 2). **Ohne `trace.coverage` ist die RTM byte-identisch** (keine
  Coverage-Spalte, kein Feld; `DC-QA-02`). Anlass: Konsument grid-gym — 171
  „Waisen" waren zu ≥122 anderswo (ADR/Traceability-Matrix/Wellen) belegt; mit
  `trace.coverage` (Range + `exclude-sections`) sinken sie an den realen Daten
  von 113 auf 10.

## [0.40.0] — 2026-07-11

### Changed

- slice-066 — die **Requirements Traceability Matrix** (`--trace`,
  [`DC-FA-CLI-009`](spec/lastenheft.md#dc-fa-cli-009--requirements-traceability-matrix),
  [ADR-0034](docs/plan/adr/0034-trace-konfigurierbare-quellen.md)) ist über einen
  opt-in **`trace`-Config-Block** in `.d-check.yml` quell- und
  kennungs-konfigurierbar. Bislang waren die vier RTM-Annahmen hart an d-checks
  eigene Konvention gebunden — Anforderungs-Quelldatei + Kennungs-Gestalt
  (`-FA-`/`-QA-`) sowie die Slice-/ADR-Dateinamen (`slice-NNN-…`/`NNNN-…`). Neu
  überschreibt `trace.requirements.source`/`.id-pattern`,
  `trace.adrs.dir`/`.file-pattern`/`.id-prefix` und
  `trace.slices.dir`/`.file-pattern`/`.id-prefix` diese Achsen (Capture-Gruppe 1
  der `file-pattern` = Owner-Kennung). **Jedes Feld ist optional; ohne
  `trace`-Block ist die RTM byte-identisch** zum bisherigen Verhalten
  ([`DC-QA-02`](spec/lastenheft.md#dc-qa-02--determinismus)); fail-closed bei
  ungültiger Regex oder `file-pattern` ohne Capture-Gruppe (Exit 2). Damit bildet
  die RTM auch Konsumenten-Repos mit abweichender Kennungs-/Datei-Konvention
  vollständig ab (Anlass: grid-gym sah 6 von 243 Anforderungen).
  `--require-complete`
  ([`DC-FA-CLI-011`](spec/lastenheft.md#dc-fa-cli-011--vollständigkeits-prüfung-als-opt-in-exit-code))
  erbt die konfigurierten Quellen. `--print-config` führt einen kommentierten
  `trace`-Block.

## [0.39.0] — 2026-07-06

### Changed

- slice-065 — `--suggest-config ai-harness[-init]` gleicht das vorgeschlagene
  Modulset an die **gelebte** Dogfood-Konvention an
  ([`DC-FA-CLI-006`](spec/lastenheft.md#dc-fa-cli-006--konfigurations-vorschlag-aus-autoritäts-dokumenten),
  [ADR-0033](docs/plan/adr/0033-ai-harness-template-modulset.md)): `spans` und
  `hostpaths` gehören jetzt zur **fixen** Aktiv-Menge, dazu ein **repo-bewusster
  `planning`-Block** (aktiv bei vorhandener Roadmap bzw. im Voll-Kanon
  `ai-harness-init`, sonst auskommentiert). `vcs`/`commits` (die eine
  Commit-Range brauchen) werden auf `--print-mk` verwiesen statt ins statische
  `modules` gelegt; `versions`/`targets` bleiben bewusst vertagt
  (repo-spezifische `pin-pattern`/`authority`). Ein Eignungs-Kriterium K1–K4
  macht die Modul-Aufnahme explizit; die kanonische Vorlage der Spezifikation
  (`DC-FA-CLI-006.a`) deckt die emittierte Ausgabe nun **1:1**. Betrifft nur die
  `ai-harness`-Vorlage — nicht den generischen Quellen-Modus und nicht die eigene
  `.d-check.yml`.

## [0.38.0] — 2026-07-05

### Added

- slice-063 — neues opt-in Regelmodul `targets` (17.), das die
  Deklarations-Konsistenz zwischen Doku und Build-Targets prüft
  ([`DC-FA-TGT-001`](spec/lastenheft.md#dc-fa-tgt-001--deklarations-konsistenz-zwischen-doku-und-build-targets-modul-targets-opt-in),
  [ADR-0031](docs/plan/adr/0031-targets-deklarations-konsistenz-modul.md)):
  ein in einer Doku-**Tabellenzeile** als `` `make X` `` behauptetes Target
  ohne Makefile-Regel ⇒ `gate-phantom` (Richtung 1); jede Makefile-Regel
  (minus `exempt-targets`) ohne Eintrag in der Autoritäts-Doku ⇒
  `gate-undocumented` (Richtung 2). **Hermetisch** (nur der Filesystem-Port,
  kein git/Netz/Makefile-Ausführen), fail-closed bei fehlender Datei,
  default-aus byte-identisch.
- `--print-mk` trägt das elfte Target `doc-targets`, `--print-config`/
  `--suggest-config` führen `targets`
  ([`DC-FA-CLI-010`](spec/lastenheft.md#dc-fa-cli-010--makefile-fragment-ausgeben)).

### Changed

- Das Meta-Gate `make gate-consistency` dogfoodet nun das Modul `targets`
  für den Doku-↔-Makefile-Kern (via Image); `tools/gate-consistency.sh` ist
  auf die repo-spezifische DC-QA-03-Modullisten-Prüfung reduziert — der
  cross-repo-driftende Skript-Kern ist mechanisiert und verteilbar
  ([ADR-0031](docs/plan/adr/0031-targets-deklarations-konsistenz-modul.md)).

## [0.37.1] — 2026-07-04

### Fixed

- slice-060 — `--doctor`-Klartext-Vollständigkeit
  ([`DC-FA-CLI-007`](spec/lastenheft.md#dc-fa-cli-007--diagnose-modus)):
  die Diagnose zeigte für sieben seit v0.25 hinzugekommene Grund-Codes
  (`diagram-id-undefined`, `version-stale`, `link-stale`, `core-drift`,
  `core-drift-vcs`, `commit-untraceable`, `planning-drift`) den rohen Code
  statt des Klartexts; `--doctor --json`/`--yaml` trug ihn im
  `reasonText`-Feld. Die sieben Klartexte sind ergänzt; ein neuer Test
  verriegelt die kanonische Grund-Code-Liste beidseitig gegen die
  §4-Grund-Code-Tabelle der Spezifikation (fail-closed) — die Lücke kann
  nicht wieder still wachsen.

## [0.37.0] — 2026-07-03

### Added

- slice-059 — neues opt-in Modul `tracked` (16. Regelmodul,
  [`DC-FA-TRK-001`](spec/lastenheft.md#dc-fa-trk-001--getrackt-status-auflösbarer-referenz-ziele-modul-tracked-opt-in)):
  prüft jedes **auflösbare, existierende** Link-/Bild-Ziel gegen den
  **git-Index** — ein untracktes/gitignoriertes Ziel wäre auf jedem frischen
  Klon `target-missing`; Befund `target-untracked` fängt die Umgebungs-Drift
  am Entstehungsort. Index-Wahrheit (gestagt = getrackt, keine
  `.gitignore`-Interpretation), kein Doppelbefund (fehlende Ziele bleiben
  `links`), Ventil `tracked.exempt-targets` (referenz-weit); liest `.git`
  read-only über den VCS-Port (reine-Go, **ohne** Range), fail-closed ohne
  `.git` (Exit 2), strikt opt-in/default-aus byte-identisch, diagnose-only.
- `--print-mk`: das Fragment trägt zusätzlich **`doc-tracked`**
  (`--enable tracked` + fokussierte `--disable`-Liste, ohne Range;
  [`DC-FA-CLI-010`](spec/lastenheft.md#dc-fa-cli-010--makefile-fragment-ausgeben)
  9→10 Targets); `--print-config`/`--suggest-config` führen `tracked`.

## [0.36.0] — 2026-07-01

### Added

- slice-057 — neues opt-in Modul `planning` (15. Regelmodul,
  [`DC-FA-PLAN-001`](spec/lastenheft.md#dc-fa-plan-001--planning-lifecycle-konsistenz-modul-planning-opt-in)):
  prüft **hermetisch** (nur Roadmap-Datei + Verzeichnis-Listing, **kein** git,
  **kein** Netz) die Planning-Lifecycle-Invariante — die Roadmap trägt den
  Ruhe-Marker (`planning.marker`, „Keine aktive Welle") in ihrem
  `planning.heading`-Abschnitt genau dann, wenn kein `slice-*` (`planning.slice-glob`)
  im Roadmap-Verzeichnis liegt (`hasActive == hasSlices`), sonst `planning-drift`.
  Fail-closed bei fehlender kanonischer Überschrift/Roadmap-Datei (Heading-Guard);
  strikt opt-in, diagnose-only, default-aus byte-identisch; `heading`/`marker`/
  `slice-glob` überschreibbar (parametrierbar für Adopter)
  ([ADR-0028](docs/plan/adr/0028-planning-lifecycle-modul.md), Lastenheft 0.36.0).
  Das **Gate `make planning-check`** läuft dogfood auf das Modul um (Image,
  `--enable planning`); `--print-config`/`--suggest-config` führen `planning`, und
  `--print-mk` trägt ein `doc-planning`-Target (hermetisch, ohne Range;
  [`DC-FA-CLI-010`](spec/lastenheft.md#dc-fa-cli-010--makefile-fragment-ausgeben)
  8→9). Benutzerhandbuch §5/§6 dokumentiert das Modul.

### Removed

- slice-057 — `tools/planning-consistency.sh` entfernt (das **letzte** Gate-Skript
  des `tools/*.sh`-Audits), abgelöst durch das Modul `planning`. Die immutable
  [slice-040](docs/plan/planning/done/welle-29/slice-040-planning-consistency-gate.md)-Inline-Referenz
  ist über `codepaths.ignore-refs` als Tombstone deklariert (vierter Fall nach
  `adr-immutable-check.sh`/`completeness-check.sh`/`trace-check.sh`); der
  3-Richtungs-Negativ-Selbsttest lebt als Modul-Akzeptanztest (`make test`) weiter.

## [0.35.0] — 2026-07-01

### Added

- slice-056 — neues opt-in Modul `commits` (14. Regelmodul,
  [`DC-FA-COMMITS-001`](spec/lastenheft.md#dc-fa-commits-001--traceability-kennung-in-commit-messages-über-eine-commit-range-modul-commits-opt-in)):
  prüft, dass jede geprüfte **Commit-Message** eine Traceability-Kennung nach
  `commits.id-patterns` (`ADR-`/`MR-`/`DC-`/`slice-`) auf einer Inhalts-Zeile
  trägt, sonst `commit-untraceable`. Liest die Commit-Messages über **denselben
  reine-Go-VCS-Port** wie `vcs` (erweitert um `CommitMessages`; **ohne**
  git-Binary → distroless bleibt, **ohne** Netz); zwei Quellen, eine Prüfung:
  `--range <base>..<head>` (CI/Push, Nicht-Merge-Commits) und
  `--commit-msg <datei|->` (commit-msg-Hook, einzelne Pending-Message via stdin).
  Uniforme `#`-/scissors-Bereinigung (Kennung auf Inhalts-Zeile, nicht im
  Kommentar), Betreff-Ausnahme `commits.exempt-pattern` (Selbstkonfig
  `^(Merge |Revert )`). Strikt opt-in (nie Default, wie `external`/`vcs`),
  fail-closed ohne `.git`/Range/Message, diagnose-only; default-aus byte-identisch
  ([ADR-0027](docs/plan/adr/0027-commits-traceability-modul.md), Lastenheft 0.35.0).
  Das **Gate `make trace-check`** läuft dogfood auf das Modul um (Image,
  `--enable commits` bzw. `--commit-msg -`). Config-Surface vollständig nachgezogen:
  `--print-config`/`--suggest-config` führen `commits` in der Verfügbar-/opt-in-Liste,
  und `--print-mk` trägt ein `doc-commits`-Target (verteilte Commit-Traceability,
  parallel zu `doc-immutable`; [`DC-FA-CLI-010`](spec/lastenheft.md#dc-fa-cli-010--makefile-fragment-ausgeben)
  7→8 Targets). Benutzerhandbuch §5/§6 dokumentiert das Modul.

### Removed

- slice-056 — `tools/trace-check.sh` entfernt (das **letzte** Gate-Skript der
  Familie), abgelöst durch das Modul `commits`. Die immutable
  [ADR-0013](docs/plan/adr/0013-pr-ci-und-traceability-gate.md)-Inline-Referenz
  ist über `codepaths.ignore-refs` als Tombstone deklariert (dritter Fall nach
  `adr-immutable-check.sh`/`completeness-check.sh`);
  [ADR-0027](docs/plan/adr/0027-commits-traceability-modul.md) supersedet die
  Skript-Mechanik von [ADR-0013](docs/plan/adr/0013-pr-ci-und-traceability-gate.md)
  (Policy, Bindepunkt und CI-Topologie unverändert). Der Negativ-Selbsttest lebt
  als Modul-Akzeptanztest (`make test`) weiter.

## [0.34.0] — 2026-06-29

### Added

- slice-054 — Modul `codepaths`
  ([`DC-FA-CODE-001`](spec/lastenheft.md#dc-fa-code-001--explizite-pfade-in-inline-code-modul-codepaths-opt-in))
  um `codepaths.ignore-refs` erweitert: eine Glob-Liste nimmt **bestimmte
  aufgelöste Ziel-Pfade** referenz-weit (datei-/zeilen-unabhängig) von der
  Existenz-/Escape-/Anker-Prüfung aus — ein **Tombstone-Register** bewusst
  entfernter Artefakte, die immutable oder historische Doku noch in Inline-Code
  zitiert. Löst die Frozen-Doc-Refactoring-Falle (eingefrorene Verweise auf
  refaktorierten/gelöschten Code dangeln sonst als `codepath-missing` an
  uneditierbarer Doku) — ohne Edit an immutabler Doku, ohne ganze Doc-Klassen aus
  dem Check zu nehmen. Bewusster Akt mit Gate (ohne Eintrag bleibt
  `codepath-missing`); Default leer → byte-identisch
  ([ADR-0025](docs/plan/adr/0025-codepaths-ignore-refs.md), Lastenheft 0.34.0).
  Dritte Ventil-Achse neben `d-check:ignore` (Zeile) und `exempt-paths` (Datei).

### Removed

- slice-054 — `tools/adr-immutable-check.sh` entfernt (in v0.33.0 durch das Modul
  `vcs` abgelöst und nur noch als „pfad-stabiler Fallback" gehalten). Die
  immutablen [ADR-0016](docs/plan/adr/0016-adr-immutable-gate.md)/[ADR-0024](docs/plan/adr/0024-vcs-immutable-gate.md)-Inline-Referenzen
  sind über `codepaths.ignore-refs` als Tombstones deklariert;
  [ADR-0025](docs/plan/adr/0025-codepaths-ignore-refs.md) nimmt die
  „Skript-behalten"-Teilentscheidung von ADR-0024 zurück (deren VCS-Port/Modul-
  `vcs`-Kern bleibt gültig).

## [0.33.0] — 2026-06-29

### Added

- slice-053 — Neues opt-in-Regelmodul `vcs` (13. Modul,
  [`DC-FA-VCS-001`](spec/lastenheft.md#dc-fa-vcs-001--git-diff-immutabilität-des-core-über-eine-commit-range-modul-vcs-opt-in)):
  git-historienbasierte Immutabilität des **Core** über eine Commit-Range
  (`core(BASE)` vs. `core(HEAD)`), geliefert über `--range <base>..<head>`
  (CI/Push) oder `--staged` (pre-commit). Liest das read-only `.git` über einen
  eigenen, **reine-Go-VCS-Port** (go-git; **ohne git-Binary** → das
  distroless-Image bleibt unangetastet, **ohne Netz**); erweiterter Eingabe-Scope
  (git + Range), aber lokal/lesend/deterministisch (`DC-QA-02`/`DC-QA-03`
  unberührt). Geprüft wird jede in der Range geänderte Datei der Klasse
  `vcs.paths` mit immutabler BASE (`vcs.immutable-when`): Körper-Drift,
  unzulässiger Status-Übergang (`vcs.head-allow`) oder Löschung/Umbenennung →
  `core-drift-vcs`. Core-Semantik in Parität zum bisherigen
  `adr-immutable-check.sh` (nur Kopf-Status-Zeile gestrippt, `exclude-sections`).
  Strikt opt-in, fail-closed ohne `.git`/Range, diagnose-only. **Die volle
  git-Garantie, die der hermetische `immutable`-Pin (v0.32.0) bewusst der
  VCS-Stufe überließ** — beide koexistieren als Defense-in-Depth
  ([ADR-0024](docs/plan/adr/0024-vcs-immutable-gate.md), Lastenheft 0.33.0).
- slice-053 — `--print-mk` (`DC-FA-CLI-010`) trägt ein `doc-immutable`-Target:
  Schwester-Repos beziehen die git-Immutabilität über das gepinnte Image, ohne
  ein Skript zu kopieren (RANGE/STAGED-getrieben, auf `vcs` fokussiert) — der
  Verteilungs-Kern hinter dem Modul.

### Changed

- slice-053 — Das `adr-check`-Gate (Accepted-ADR-Immutabilität) läuft jetzt über
  das Modul `vcs` (Dogfood, im Image verteilt) statt über
  `tools/adr-immutable-check.sh` (bleibt pfad-stabiler Fallback); `pre-commit`-Hook
  und CI rufen `make adr-check` ([ADR-0024](docs/plan/adr/0024-vcs-immutable-gate.md)
  löst die Skript-Mechanik von [ADR-0016](docs/plan/adr/0016-adr-immutable-gate.md)
  ab). Neues `make tidy` (go.mod/go.sum-Pflege in Docker).
- slice-053 — Config-Surface-Bereinigung: `--print-config` (`DC-FA-CLI-005`) führt
  jetzt alle Module (`pins`/`immutable`/`vcs` ergänzt) und `--suggest-config
  ai-harness` (`DC-FA-CLI-006`) nennt die situativen opt-in-Module vollständig
  (`versions`/`pins`/`immutable`/`vcs` nachgezogen).

## [0.32.0] — 2026-06-28

### Added

- slice-052 — Neues opt-in-Regelmodul `immutable` (12. Modul, `DC-FA-IMM-001`):
  Immutabilitäts-Pin gegen Core-Drift. Eine Datei mit dem Inline-Marker
  `<!-- immutable: sha256:<hex> -->` wird gegen den whitespace-normalisierten
  **Core** gehasst — den Datei-Inhalt **ohne** die Marker-Zeile und ohne die per
  `immutable.exclude-sections` benannten Abschnitte (für ADRs typisch
  `Geschichte`); Abweichung → Grund-Code `core-drift`. **Hermetisch** (kein git,
  rein im read-only gescannten Arbeitsbaum); die git-historienbasierte
  `core(BASE)`-vs-`core(HEAD)`-Form bleibt einem späteren opt-in VCS-Adapter
  vorbehalten. Mechanik erbt die `pins`-Normalisierung; Marker auf der
  vorverarbeiteten Zeile (in Fenced-/Inline-Code inert), erster Marker je Datei.
  Diagnose-only, opt-in pro Datei, default-off byte-identisch
  ([`DC-FA-IMM-001`](spec/lastenheft.md#dc-fa-imm-001--immutabilitäts-pin-gegen-core-drift-modul-immutable-opt-in),
  [ADR-0023](docs/plan/adr/0023-immutable-core-pin.md), Lastenheft 0.32.0).

## [0.31.0] — 2026-06-28

### Added

- slice-051 — Modul `matrix` um die **token-basierte** Referenz-Richtung erweitert
  (`DC-FA-MTX-003`): eine Klasse kann zusätzlich zu `paths` ein `token`-Regex
  tragen, mit dem `matrix` verbotene Referenzen auch als **bare ID-Token** im
  Prosa-Körper fängt (nicht nur als Link) — `matrix-forbidden` in Token-Form. Ein
  **Provenance-Marker** `<!-- d-check:status-provenance -->` auf derselben Zeile
  nimmt eine verbotene Token-Referenz aus (deklarierte Provenance/Verifikations-
  Zeiger statt Entscheidungsgrundlage) — `matrix`' erster Zeilen-Marker, eng
  begrenzte Umkehr der „nur strukturelle Ausnahmen"-Haltung. Neues
  `matrix.exempt-paths` überspringt ganze Dateien (Grandfathering immutabler,
  vor Einführung `Accepted`-ADRs). Token in Markdown-Links und Fenced-Code zählen
  nicht; ohne `token`/`exempt-paths` byte-identisch
  ([`DC-FA-MTX-003`](spec/lastenheft.md#dc-fa-mtx-003--token-basierte-referenz-richtung-mit-provenance-marker-modul-matrix),
  [ADR-0022](docs/plan/adr/0022-matrix-token-richtung-provenance-marker.md),
  Lastenheft 0.31.0).

## [0.30.0] — 2026-06-28

### Added

- slice-050 — Modul `matrix` um die **klasseninterne Verweisrichtung** erweitert
  (`DC-FA-MTX-002`): eine Dokumentklasse kann zusätzlich zu `paths` ein `order`
  (Liste von Pfad-Globs, autoritativste Schicht zuerst; Rang = Index des ersten
  Treffers) und `direction: no-downward` tragen. Ein **klasseninterner** Verweis
  von einer höher- auf eine niederrangige Schicht (auch transitiv) erzeugt den
  neuen Befund `matrix-downward`. Damit ist die Source-Precedence-Schichtung
  *innerhalb* eines Stratums (`architecture → spezifikation → lastenheft`)
  prüfbar, additiv zu den Klassen-Paar-Regeln (`DC-FA-MTX-001`); Globs
  generalisieren auf Spec-Verzeichnisse mit vielen Dateien. Fehlkonfiguration ist
  fail-closed (`order`/`direction` nur gemeinsam, unbekannter `direction`-Wert ⇒
  Konfigurationsfehler); ohne beide Felder ist der Befundsatz byte-identisch
  ([`DC-FA-MTX-002`](spec/lastenheft.md#dc-fa-mtx-002--verweisrichtung-innerhalb-einer-geordneten-dokumentklasse-modul-matrix),
  [ADR-0021](docs/plan/adr/0021-matrix-klasseninterne-verweisrichtung.md),
  Lastenheft 0.30.0).

## [0.29.0] — 2026-06-24

### Added

- slice-049 — neues opt-in Regelmodul `pins` (11. Modul): Content-Pin gegen
  inhaltlichen Drift. Ein Link mit Inline-Marker `<!-- dpin: sha256:<hex> -->`
  (gebunden an den unmittelbar vorausgehenden Link derselben Zeile) wird gegen den
  whitespace-normalisierten **rohen** Ziel-Span (ganze Datei oder Heading-Section,
  inkl. Fenced-Code) gehasht; Drift → Befund `link-stale`. Nur auflösbare,
  repo-interne Ziele (struktureller Befund bleibt `links`/`anchors`, kein
  Doppelbefund); diagnose-only
  ([`DC-FA-PIN-001`](spec/lastenheft.md#dc-fa-pin-001--content-pin-gegen-inhaltlichen-drift-modul-pins-opt-in),
  [ADR-0020](docs/plan/adr/0020-content-pin-fence-ausnahme.md), Lastenheft 0.29.0).

## [0.28.0] — 2026-06-24

### Added

- slice-048 — neues opt-in Regelmodul `versions` (zehntes Modul): prüft, dass alle
  gepinnten `ghcr`-Image-Verweise die aktuelle Version aus `version.md#aktuell`
  tragen, sonst Befund `version-stale`; liest die Pins **auch in Fenced-Code**
  (gescopte Fence-Ausnahme), Ventile `exempt-paths`/`d-check:ignore`, fail-closed
  bei unauflösbarer Quelle, diagnose-only
  ([`DC-FA-VER-001`](spec/lastenheft.md#dc-fa-ver-001--versions-pin-konsistenz-modul-versions-opt-in),
  [ADR-0019](docs/plan/adr/0019-versions-pin-fence-ausnahme.md), Lastenheft 0.28.0).
- Release-Register `version.md` (only-current-anchor): kanonische Quelle der
  aktuellen Version; `--print-config` führt den `versions:`-Block.

### Changed

- Dogfooding: `.d-check.yml` aktiviert `versions` — die `ghcr`-Image-Pins in
  README und Benutzerhandbuch sind ab jetzt gateguarded.

## [0.27.0] — 2026-06-23

### Added

- slice-047 — `--print-mk`-Fragment um drei Targets + eine Variable erweitert:
  `doc-doctor` (`--doctor`-Diagnose), `doc-repair` (`--repair`-Patch, Recipe-Echo
  unterdrückt für `git apply`-reine stdout), `doc-help` (namespaced Self-Doku der
  `doc-*`-Targets via `##`-Annotationen) sowie `DCHECK_DIGEST` (Digest-Override per
  `ifeq`, sticht den Tag von `DCHECK_IMAGE`). Alle Targets `##`-annotiert
  ([`DC-FA-CLI-010`](spec/lastenheft.md#dc-fa-cli-010--makefile-fragment-ausgeben)
  Change Request, Lastenheft 0.27.0).

## [0.26.0] — 2026-06-23

### Changed

- slice-046 — `--suggest-config ai-harness[-init]`: die Ausgabe nennt die nicht
  aktivierten situativen opt-in-Module (`external`, `spans`, `hostpaths`,
  `diagrams`) jetzt in einem Kommentar mit Verweis auf `d-check --print-config`
  (Auffindbarkeit ohne Aktivieren eines inerten Moduls — `diagrams` braucht
  repo-spezifische `patterns`/`defined-in`). Schärfung
  ([`DC-FA-CLI-006`](spec/lastenheft.md#dc-fa-cli-006--konfigurations-vorschlag-aus-autoritäts-dokumenten),
  Lastenheft 0.26.0).

## [0.25.0] — 2026-06-23

### Added

- slice-045 — Modul `diagrams` (opt-in): öffnet gezielt benannte
  Diagramm-Fences (Default `mermaid`) und prüft die darin gefundenen Kennungen
  auf **Existenz** in ihrer `defined-in`-Quelle (Befund `diagram-id-undefined`).
  Reine Token-Extraktion ohne Mermaid-Parser, **Existenz statt Link-Policy** (in
  Fences kein Markdown-Link möglich), read-only/netzlos (`DC-QA-03`),
  deterministisch (`DC-QA-02`), Default aus (byte-identisch). Fängt Drift/Typos
  in Diagramm-Kennungen (z. B. Architektur-IDs in `mermaid`), die bei opaken
  Fences heute unsichtbar bleiben
  ([`DC-FA-DIAG-001`](spec/lastenheft.md#dc-fa-diag-001--kennungs-konsistenz-in-diagramm-fences-modul-diagrams-opt-in),
  [ADR-0018](docs/plan/adr/0018-diagram-fence-ausnahme.md)).

## [0.24.0] — 2026-06-23

### Added

- slice-044 — Option `--require-complete` (nur mit `--trace`): bindet die
  RTM-Waisen-Markierung an den Exit-Code — ≥1 Requirements-Waise ⇒ **Exit 1**
  statt 0, sonst 0; die RTM bleibt unverändert auf stdout, der Default-`--trace`
  bleibt advisory (Exit 0). Erlaubt Konsumenten ein Vollständigkeits-Gate im
  eigenen Makefile, ohne Parsing-Logik zu kopieren. read-only (`DC-QA-03`),
  deterministisch (`DC-QA-02`)
  ([`DC-FA-CLI-011`](spec/lastenheft.md#dc-fa-cli-011--vollständigkeits-prüfung-als-opt-in-exit-code)).

### Changed

- slice-044 — `--print-mk`-Fragment: zusätzlich die Targets `doc-trace`
  (advisory RTM) und `doc-complete` (`--trace --require-complete`, das
  Vollständigkeits-Gate) plus eine überschreibbare `TRACE_FLAGS`-Variable
  ([`DC-FA-CLI-010`](spec/lastenheft.md#dc-fa-cli-010--makefile-fragment-ausgeben)
  Change Request 0.24.0).

## [0.23.0] — 2026-06-22

### Changed

- slice-043 — Modul `codepaths`: neues Ventil `exempt-paths` (Glob-Liste,
  Syntax wie `scan.ignore`) nimmt **ganze Dateien** von der codepath-Prüfung
  aus — Parität zum gleichnamigen `ids`-Ventil; datei-weit, komplementär zum
  `d-check:ignore`-Marker. Abwärtskompatibel: ohne `exempt-paths`
  byte-identisch ([`DC-QA-02`](spec/lastenheft.md#dc-qa-02--determinismus)).
  Dogfooding: die eigene `.d-check.yml` nimmt `docs/reviews/**` aus
  ([`DC-FA-CODE-001`](spec/lastenheft.md#dc-fa-code-001--explizite-pfade-in-inline-code-modul-codepaths-opt-in)
  Change Request 0.23.0).

## [0.22.0] — 2026-06-22

### Added

- slice-038 — Option `--print-mk`: gibt ein include-bares `d-check.mk`
  (überschreibbare `DCHECK_IMAGE`-Variable mit version-gepinntem Image +
  `doc-check`-Target) auf stdout aus — Konsumenten `include`-n statt
  Recipe/Skript zu kopieren; der Image-Ref ist die ins Binary eingebettete
  Release-Version (Digest via `DCHECK_IMAGE`-Override). read-only
  (`DC-QA-03`), deterministisch (`DC-QA-02`)
  ([`DC-FA-CLI-010`](spec/lastenheft.md#dc-fa-cli-010--makefile-fragment-ausgeben)).
- slice-036 — Option `--trace`: gibt eine **Requirements Traceability
  Matrix** (je Anforderung die referenzierenden ADRs/Slices + Waisen-
  Markierung) auf stdout aus — Default Markdown-Tabelle, mit `--json`/`--yaml`
  maschinenlesbar; read-only (`DC-QA-03`), deterministisch (`DC-QA-02`),
  kein Dokument erzeugt; Doku-Domäne (Lastenheft/ADR/Planning)
  ([`DC-FA-CLI-009`](spec/lastenheft.md#dc-fa-cli-009--requirements-traceability-matrix)).

### Changed

- slice-037 — `--suggest-config ai-harness[-init]`: das Anforderungs-`ids`-
  Muster ist nicht mehr fix `DC-`. Neues Flag `--id-prefix <PREFIX>` setzt
  das Präfix explizit; der Modus `ai-harness` leitet es aus
  `spec/lastenheft.md` ab (mehrere verschiedene Präfixe ⇒ Fehler).
  **Breaking:** ohne Präfix/Ableitung (typisch `ai-harness-init` im leeren
  Repo) erscheint ein markierter Platzhalter `<PREFIX>` + `# TODO` statt
  eines stillen `DC-`
  ([`DC-FA-CLI-006`](spec/lastenheft.md#dc-fa-cli-006--konfigurations-vorschlag-aus-autoritäts-dokumenten),
  `ADR-0015`).
- slice-034 — Distribution: der `:latest`-Tag zeigt explizit auf das
  **neueste stabile** Release; Vorabversionen (Prereleases) erhalten kein
  `:latest`. `:latest` ist Komfort-Einstieg — für reproduzierbare Läufe
  weiterhin auf eine feste Version oder den `@sha256:`-Digest pinnen
  (ratifiziert `ADR-0002` §4; `ADR-0014`).

## [0.19.0] — 2026-06-20

### Added

- slice-031 — YAML-Ausgabeformat `--yaml`: gibt die Befunde strukturgleich
  zu `--json` als YAML auf stdout aus (`findings`/`summary`/`exitCode`);
  `--doctor --yaml` analog `--doctor --json`. Deterministisch (`DC-QA-02`),
  read-only (`DC-QA-03`)
  ([`DC-FA-CLI-004`](spec/lastenheft.md#dc-fa-cli-004--ausgabeformate)).

### Changed

- slice-032 — semgrep als hermetisches Security-/Static-Analysis-Gate in
  `make gates`: gepinntes Image (`semgrep/semgrep:1.167.0`) + gepinntes,
  lokal außerhalb des Repos gecachtes `go/lang/security`-Regelset, netzloser
  Scan (`--network none`); `--error` bricht das Gate bei Befund. Ergänzt
  golangci-lint sprachübergreifend; reproduzierbar (`DC-QA-02`), netzlos
  (`DC-QA-03`) (`ADR-0010`).
- slice-033 — alle Build- und Gate-Images per `@sha256:`-Digest gepinnt
  (alle Dockerfile-`FROM` — golang, golangci-lint, distroless — und das
  semgrep-Image; Manifest-Listen-Digest amd64+arm64, inline neben dem Tag);
  `make versions` belegt die Pins. Schließt die `ADR-0002`-§1-Digest-Drift
  und vereinheitlicht die Image-Pin-Politik (`ADR-0011`).

## [0.18.0] — 2026-06-19

### Added

- slice-030 — `--suggest-config ai-harness` / `ai-harness-init`: schlägt
  ein an die ai-harness-course-Konvention (Baseline v1.3.0) angelehntes
  `.d-check.yml` vor — kanonische `ids`-Muster, `matrix`-Klassen samt
  Referenzrichtung, Standard-Modulset und Scan-Scope. **Zwei Modi:**
  `ai-harness-init` (Voll-Kanon, alle Blöcke aktiv — Zielbild fürs leere
  Repo, läuft nach Struktur-Anlage) und `ai-harness` (repo-bewusst — nur
  vorhandene Pfade aktiv, fehlende auskommentiert mit Hinweis). Read-only,
  advisory, deterministisch (`DC-QA-02`); mit echten Quellen kombinierbar
  ([`DC-FA-CLI-006`](spec/lastenheft.md#dc-fa-cli-006--konfigurations-vorschlag-aus-autoritäts-dokumenten)).

### Changed

- Spezifikation/Dokumentation präzisiert: `--repair-broad` löst nur
  **Verschiebungen** auf (gleicher Name), keine Umbenennungen; das
  Out-of-Scope von `DC-FA-CLI-008` benennt die nicht-reparierbaren
  Befundarten und schließt git-historienbasierte Move-/Rename-Erkennung
  aus; die Reparatur-Ableitbarkeit ist als Entscheidung in `ADR-0008`
  festgehalten (Handbuch §4.10).

## [0.17.0] — 2026-06-19

### Added

- slice-029 — Maschinenlesbare Diagnose `--doctor --json`: dieselbe
  Diagnose wie `--doctor`, aber als JSON-Dokument auf stdout. Die
  `findings` tragen je Eintrag zusätzlich `reasonText` (Grund-Klartext)
  und `fixCandidate` (`{original, replacement, note}` oder explizit
  `null`, wo kein eindeutiger Fix existiert); `summary`/`exitCode` wie
  bei `--json`. Ein drittes Rendering desselben Fix-Kandidaten-Modells
  neben Prosa (`--doctor`) und Patch (`--repair`); deterministisch
  (`DC-QA-02`), read-only (`DC-QA-03`).

### Changed

- `--doctor` ist nun **mit `--json` kombinierbar** (zuvor Nutzungsfehler).
  Nutzungsfehler bleiben nur `--repair`+`--json` und `--doctor`+`--repair`
  ([`DC-FA-CLI-007`](spec/lastenheft.md#dc-fa-cli-007--diagnose-modus),
  [`DC-FA-CLI-004`](spec/lastenheft.md#dc-fa-cli-004--ausgabeformate)).

## [0.12.0] — 2026-06-18

### Added

- slice-025 — Diagnose-Modus `--doctor`: erklärende, nach Datei
  gruppierte Klartext-Diagnose auf stdout statt der knappen Befund-Zeilen,
  mit Fix-Kandidaten wo eindeutig ableitbar (in dieser Version
  `id-unlinked` → Markdown-Link auf das ids-Definitions-`target`). Grund-
  Klartext für alle 14 Grund-Codes, abgesichert durch eine
  Vollständigkeits-Prüfung gegen die Reason-Konstanten. Read-only,
  stdout-only; `--doctor` ist nicht mit `--json` kombinierbar
  (Nutzungsfehler, Exit 2). Das Fix-Kandidaten-Modell ist die
  wiederverwendbare Eingabe für den folgenden Patch-Modus `--repair`
  (slice-026)
  ([`DC-FA-CLI-007`](spec/lastenheft.md#dc-fa-cli-007--diagnose-modus)).
- slice-026 — Reparatur-Patch `--repair`: gibt einen unified diff auf
  stdout aus (`git apply`-kompatibel), der ableitbare Befunde behebt;
  schreibt selbst nichts. **Konservativ** (Default) nur eindeutige Fixes
  (`id-unlinked` → Definitions-Link, nur nackte Prosa-Vorkommen — keine
  Inline-Code- oder Mehrdeutigkeits-Reparatur); **breit** (`--repair-broad`,
  opt-in) zusätzlich Best-Guess (`target-missing` → Datei eindeutig
  gleichen Basisnamens), review-pflichtig mit Marker auf stderr, sodass
  der Patch `git apply`-rein bleibt. Nicht mit `--json`/`--doctor`
  kombinierbar; deterministisch (`DC-QA-02`), read-only (`DC-QA-03`).
  Wiederverwendung des Fix-Kandidaten-Modells aus slice-025
  ([`DC-FA-CLI-008`](spec/lastenheft.md#dc-fa-cli-008--reparatur-patch)).

### Changed

- slice-027 — `make image-test` deckt nun auch `--doctor`/`--repair` ab
  (nativ == Container byte-identisch, stdout + stderr + Exit-Code); E2E-
  Härtung des
  [`DC-FA-DIST-001`](spec/lastenheft.md#dc-fa-dist-001--docker-image)-
  Vertrags für die neuen Ausgabe-Modi (`DC-QA-02`-Parität).

## [0.11.0] — 2026-06-17

### Added

- slice-024 — Modul `matrix`: opt-in `allow-supersede-lineage` (mit
  `supersede-fields`) nimmt die Supersede-Lineage-Kante von der
  Status-Prüfung aus — eine ablösende Datei darf auf das von ihr
  abgelöste (inaktive) Dokument verweisen, ohne `matrix-inactive` zu
  erzeugen, sofern sie die Ablösung über ein deklariertes Feld benennt
  (Match über Linktext bzw. Zielpfad der Referenz)
  ([`DC-FA-MTX-001`](spec/lastenheft.md#dc-fa-mtx-001--referenzmatrix-zwischen-dokumentklassen-modul-matrix)
  Change Request 0.14.0). Wirkt nur auf `matrix-inactive`;
  `matrix-forbidden` (Klassen-Regeln) bleibt unberührt. `matrix` trägt
  bewusst **keinen** `d-check:ignore`-Marker — legitime Ausnahmen sind
  strukturell (`exclude-sections`, `allow-supersede-lineage`).
  Abwärtskompatibel: Default aus ⇒ Befundsatz byte-identisch.

## [0.10.0] — 2026-06-16

### Changed

- slice-023 — die `ids`-Ventile `exempt-paths` und `d-check:ignore`
  gelten jetzt für **alle** Vorkommen eines Musters — nackt im Fließtext
  **wie** in Inline-Code — und unabhängig von der `link-policy`
  ([`DC-FA-ID-001`](spec/lastenheft.md#dc-fa-id-001--linkpflicht-für-kennungen-modul-ids)
  Change Request 0.13.0). Bisher griffen beide nur auf die
  `always`-Inline-Code-Vorkommen; eine nackte Kennung in einer
  `exempt-paths`-Datei (oder auf einer `d-check:ignore`-Zeile) wurde
  weiterhin als `id-unlinked` gemeldet. Jetzt ein Ganzdatei- bzw.
  Ganzzeilen-Carve-out. Abwärtskompatibel: Configs ohne gesetzte Ventile
  sind byte-identisch; die Wirkung geht nur in Richtung *weniger* Befunde
  in explizit ausgenommenen Dateien/Zeilen.

## [0.9.0] — 2026-06-15

### Added

- slice-022 — Inline-HTML-Anker als gültige Anker-Menge
  ([`DC-FA-ANCH-001`](spec/lastenheft.md#dc-fa-anch-001--heading-anker-validierung-modul-anchors)
  Schärfung 0.12.0): das Modul `anchors` (und mittelbar `codepaths`)
  akzeptiert zusätzlich zu Heading-Slugs die Inline-HTML-Anker der
  Zieldatei — `id` an beliebigem Element und `name` an `<a>`
  (GitHub-Parität, wörtlicher/case-sensitiver Vergleich). HTML in
  Code-Auszeichnung (Fenced-Block oder Inline-Code) zählt nicht.
  Abwärtskompatibel: reduziert Falsch-Befunde `anchor-missing`, erzeugt
  nie neue.

## [0.8.0] — 2026-06-13

Reichhaltige `--help` (Schärfung `DC-FA-CLI-001`, slice-021): die Hilfe
nennt Synopsis und das Pfad-Argument und verweist fürs Config-Format
auf `--print-config`.

### Changed

- slice-021 — reichhaltige `--help`/`-h`
  ([`DC-FA-CLI-001`](spec/lastenheft.md#dc-fa-cli-001--aufruf-und-scan-wurzel)
  Schärfung 0.11.0): die Hilfe nennt jetzt eine Kurzbeschreibung, die
  Synopsis `d-check [optionen] [pfad]` und beschreibt das bislang
  verschwiegene Pfad-Argument (Scan-Wurzel, Default cwd); für das
  Config-Format verweist sie auf `--print-config`/`--suggest-config`
  (kein Format-Duplikat). Exit 0 / stderr unverändert.

## [0.7.0] — 2026-06-13

Konfigurations-Vorschlag aus Autoritäts-Dokumenten (`--suggest-config`,
Change Request 0.10.0, slice-020) — inkl. Review R1.

### Added

- slice-020 — Option `--suggest-config`
  ([`DC-FA-CLI-006`](spec/lastenheft.md#dc-fa-cli-006--konfigurations-vorschlag-aus-autoritäts-dokumenten),
  Change Request 0.10.0): liest benannte Autoritäts-Quellen und schlägt
  ein `.d-check.yml` vor — leitet je Quelle ein `ids`-Muster aus den in
  Überschriften **definierten** Kennungen ab (Präfix-Alternation,
  Round-Trip-Garantie; Quell-Kennungen als Kommentar) und schlägt
  opt-in-Module nach Signal vor. **Liest, schreibt nie** (read-only-
  Vertrag; Umleiten macht der Aufrufer). Bewusste Grenze: erkennt nur
  großgeschriebene Heading-Token-IDs — Scaffold, kein Orakel, der
  Mensch verengt/ergänzt. Dazu Schärfung von
  [`DC-FA-ID-001`](spec/lastenheft.md#dc-fa-id-001--linkpflicht-für-kennungen-modul-ids):
  Muster-Ableitung bleibt für die **Prüfung** Out-of-Scope, nur der
  advisory Scaffold-Modus leitet ab. Korpora-Gegentest dokumentiert
  (d-check round-trippt, b-trace zeigt die Heading-Grenze).

### Fixed

- Review R1 zu slice-020 (`/code-review`): das `--suggest-config`-Gerüst
  nimmt jetzt `ids` in die Modul-Liste auf (sonst waren die abgeleiteten
  Muster im erzeugten Config inaktiv — gültiges YAML, semantisch
  wirkungslos); Modul-Probelauf nutzt denselben Scope (`roots: ["."]`)
  wie das Gerüst; `target` wird gequotet (Quellpfade mit `:`/`#` brechen
  das YAML nicht mehr); Heading-Token-Extraktion strippt Links und
  Satzzeichen (`ADR-0001:` wird erkannt); leere Quellenliste ist ein
  Nutzungsfehler. Report unter `docs/reviews/`.

## [0.6.0] — 2026-06-13

Konfigurations-Startgerüst (`--print-config`, Change Request 0.9.0,
slice-019): neue Repos kommen ohne Handarbeit zu einer `.d-check.yml` —
das Werkzeug gibt aus, der Aufrufer leitet um; read-only bleibt.

### Added

- slice-019 — Option `--print-config`
  ([`DC-FA-CLI-005`](spec/lastenheft.md#dc-fa-cli-005--konfigurations-gerüst-ausgeben),
  Change Request 0.9.0): gibt ein kommentiertes `.d-check.yml`-Startgerüst
  auf stdout aus und endet mit Exit 0 — **kein Scan, schreibt nichts**
  (read-only-Vertrag bleibt; Anlegen via `d-check --print-config >
  .d-check.yml`). Das Gerüst ist statisch, deterministisch und
  dekodiert über den eigenen Parser; es macht die verfügbaren Module
  und Optionen als Kommentare sichtbar. Senkt die Adoptions-Reibung in
  neuen Repos ohne Konfiguration.

## [0.5.0] — 2026-06-13

Konfigurierbare Link-Politik für das Modul `ids` (Change Request 0.8.0,
slice-018): „gut verlinkte Dokumente" wird ein im `.d-check.yml`
konfigurierbares, gemessenes Property.

### Added

- slice-018 — konfigurierbare Link-Politik `ids.patterns[].link-policy`
  ([`DC-FA-ID-001`](spec/lastenheft.md#dc-fa-id-001--linkpflicht-für-kennungen-modul-ids),
  Change Request 0.8.0): `link-policy: always` macht auch
  Inline-Code-Vorkommen einer Kennung linkpflichtig — „gut verlinkt"
  als gemessenes, konfigurierbares Property statt menschlicher
  Aufmerksamkeit. Default `prose` (byte-identisch, opt-in fürs Gating).
  Zwei Ventile: `exempt-paths` (Glob-Liste je Muster) und der
  Zeilen-Marker `d-check:ignore` (Geltungsbereich von `codepaths` auf
  `ids` erweitert — illustrative Beispiel-IDs). Kalibriert über die
  drei ids-Repos (d-check, u-boot, b-trace); Dogfooding aktiv (d-check
  setzt `always` und verlinkte den eigenen Befundsatz). Nutzersichtbar
  dokumentiert in [`docs/user/operations.md`](docs/user/operations.md).

### Changed

- Dogfooding-Sweep: d-checks eigene Doku auf `link-policy: always`
  umgestellt; Inline-Code-Kennungen in Slices, ADRs, AGENTS, harness
  und Spezifikation als Links ausgeführt (Sektions-Referenzen `.a` auf
  ihre Spez-Anker), `exempt-paths` für CHANGELOG + Reviews,
  Beispiel-IDs mit `d-check:ignore`.

## [0.4.0] — 2026-06-13

Welle-06-sensorik: zwei opt-in-Sensormodule — `spans` (`DC-FA-SPAN-001`,
Markdown-Span-Artefakte) und `hostpaths` (`DC-FA-HOST-001`, host-lokale
absolute Pfade), je über 14 Korpora kalibriert und gegen die Alt-Sensoren
gegengeprüft; schließt welle-06 (slice-015, slice-016).

### Added

- slice-016 — Modul `hostpaths`
  ([`DC-FA-HOST-001`](spec/lastenheft.md#dc-fa-host-001--host-lokale-absolute-pfade-modul-hostpaths-opt-in),
  Change Request 0.6.0, opt-in): meldet host-lokale absolute Pfade
  (Maschinen-Layout-Leaks) in Prosa **und Inline-Code**
  (`hostpath-forbidden`); Unix-Präfixliste konfigurierbar via
  `hostpaths.prefixes` (Default ohne tmp — Lastenheft 0.7.2 aus dem
  Kalibrierungs-Befund: Laufzeit-Doku ist legitim),
  Windows-/UNC-Muster fest (UNC-Servername alphanumerisch — Schutz
  vor Regex-Beispiel-Treffern), Fences ausgenommen, kein
  Opt-out-Marker. Paritäts-Gegentest gegen den
  bess-ems-Rest-Sensor: identische Befunde auf identischen Zeilen;
  Kalibrierung über 14 Korpora trennte echte Workspace-Leaks
  (k-deskflight-Spec gefixt) von gewollter
  Windows-/WSL-Plattform-Doku (Opt-in-Entscheidung der Repos).

- slice-015 — Modul `spans`
  ([`DC-FA-SPAN-001`](spec/lastenheft.md#dc-fa-span-001--markdown-span-artefakte-modul-spans-opt-in),
  Change Request 0.5.0, opt-in): meldet ungeschlossene Code-Spans,
  die an Nicht-Whitespace kleben (`span-unclosed`, absatzweise —
  alleinstehende Backticks bleiben literal) und Link-Syntax im
  Linktext (`span-nested-link`; Badge-Muster `[![…](…)](…)` ist
  legal — Lastenheft 0.7.1 aus dem Kalibrierungs-Befund). Dogfooding
  aktiv; Kalibrierung über 14 Korpora fand 17 echte Artefakte (in
  den Ziel-Repos gefixt), historischer Gegentest: 14 Befunde auf dem
  u-boot-Stand vor den slice-014-Reparaturen, 0 danach.

## [0.3.0] — 2026-06-12

Modul-lokaler Scan-Scope (`<modul>.scope`, Change Request des
Erst-Bedarfsträgers grid-gym) — dazu der dokumentierte Abschluss des
13/13-Migrations-Rollouts.

### Added

- slice-017 — Modul-lokaler Scan-Scope
  ([`DC-FA-CONF-002`](spec/lastenheft.md#dc-fa-conf-002--modul-lokaler-scan-scope),
  Change Request des Erst-Bedarfsträgers grid-gym): optionaler
  Schlüssel `<modul>.scope` (`roots` Pflicht, `ignore` optional)
  ersetzt für genau dieses Modul den globalen Scan-Scope — eigener
  Discover-Lauf mit den bekannten Scan-Regeln, Lauf über die
  Vereinigungsmenge mit Einmal-Lese-Garantie; ohne `scope`
  byte-identisches Verhalten (belegt gegen v0.2.1 auf zwei Korpora).
  Konsumenten-Abnahme grid-gym: `ids` kuratiert auf `spec/` +
  `docs/user/` → 311 statt 2378 Befunde, `links`/`anchors`
  unverändert global.

- slice-014 — Rollout abgeschlossen
  ([`DC-QA-04`](spec/lastenheft.md#dc-qa-04--migrationsabdeckung-der-alt-tools)
  vollständig, 13/13): alle verbleibenden neun Alt-Tool-Vorkommen
  migriert (Shell: b-trace, m-trace, cmake-xray, k-deskflight;
  Python: c-hsm-doc, grid-gym; JS: euler-fourier-hilbert, b-cad;
  eigenständige Linie: bess-ems — Inventur-Nachtrag Lastenheft
  0.4.0). 16 echte Mehr-Befunde in den Ziel-Repos gefixt;
  Rest-Sensoren für Math-Validierung, Host-Pfad-Prosa und
  Modul-Nummern verbleiben dort. Zusatz: Neu-Adoption pkcs11-course
  (Auslöser der v0.2.1-Scan-Härtung). Vergleichstabellen in der
  slice-014-Closure-Notiz; schließt welle-05.

## [0.2.1] — 2026-06-12

Scan-Härtung aus der pkcs11-course-Adoption (slice-014) plus der
dokumentierte Rollout-Stand.

### Fixed

- `scan.ignore`-Muster prunen jetzt den Verzeichnis-Abstieg: ein
  vollständig ignorierter Teilbaum (`pfad/**` oder direkt matchendes
  Muster) wird nicht betreten — unlesbare ignorierte Verzeichnisse
  (z. B. root-eigene Laufzeit-Residuen wie SoftHSM-Tokens) brechen
  den Lauf nicht mehr mit Exit 2 ab
  ([`DC-FA-SCAN-001`](spec/lastenheft.md#dc-fa-scan-001--datei-auswahl-und-ignorier-regeln)).
- `SKIP_DIRS` um `.gradle` ergänzt (Parität zur JS-Alt-Familie);
  Spezifikation §3 inkl. Querverweis aus dem Config-Schema.

### Added

- slice-012 — Pilot-Migrationen
  ([`DC-QA-04`](spec/lastenheft.md#dc-qa-04--migrationsabdeckung-der-alt-tools)):
  drei Schwester-Repos prüfen ihre Doku jetzt digest-gepinnt über das
  GHCR-Image — d-migrate (Shell-Familie, v0.1.0-Digest, Alt-Skript
  gelöscht), ai-harness-course (JS-Familie, v0.2.0-Digest,
  `docs-check.js` auf den Modul-Nummern-Rest-Sensor geschrumpft) und
  u-boot (Python-Vollausbau, v0.2.0-Digest, `check_refs.py`
  deprecated). Vergleichsläufe und Triage in der Closure-Notiz des
  Slices; schließt welle-04 und Meilenstein M3.

## [0.2.0] — 2026-06-12

Modul `codepaths` (Change Request 0.3.0) und der absatzweise
Inline-Code-Parser aus dem `DC-QA-04`-Gegentest — damit enthält das
Image alle sechs Regelmodule (slice-013, slice-012-Vorlauf).

### Added

- slice-013 — Modul `codepaths` (`DC-FA-CODE-001`, opt-in): explizite
  Pfade in Inline-Code (`./`, `../`, konfigurierte Wurzel-Präfixe via <!-- d-check:ignore (Syntax-Beispiel) -->
  `codepaths.roots`) werden auf Existenz, Repo-Escape und — bei
  Markdown-Zielen mit Fragment — Anker geprüft; Wert-Normalisierung
  (Anführungszeichen, Satzzeichen, `Datei:Zeile`-Suffix), Headings
  ausgenommen, Zeilen-Opt-out `<!-- d-check:ignore (Begründung) -->`
  wirkt nur auf dieses Modul. Dogfooding aktiv (eigene Doku
  befundfrei; 16 begründete Marker an historischen/Beispiel-Pfaden).
- Review-Infrastruktur nach Digest-Welle-18-Konvention:
  Reviewer-Skill (`.harness/skills/reviewer.md` — Kategorien-Anker,
  Output-Schema, Negativbefund-Pflicht) und Report-Ablage
  `docs/reviews/` (ein Report pro Lauf); `.gitignore` auf
  `.harness/state/` verengt (Skills sind versionierte
  Harness-Mechanik).

### Changed

- Lastenheft 0.3.0/0.3.1 — Change Request `DC-FA-CODE-001`: neues
  opt-in-Modul `codepaths` (explizite Pfade in Inline-Code,
  Zeilen-Opt-out `d-check:ignore` nur für dieses Modul) inkl.
  Review-R1-Präzisierungen (Wert-Normalisierung, Anker-Prüfung bei
  Markdown-Zielen); Umsetzung folgt mit slice-013.

### Fixed

- Inline-Code-Erkennung absatzweise statt zeilenweise (CommonMark:
  Spans dürfen Zeilenumbrüche enthalten; Absatzgrenzen sind
  Leerzeile/Fence, ungeschlossene Backtick-Folgen sind literal und
  brechen den Scan nicht mehr ab). Behebt False-Positive-
  `id-unlinked`-Befunde auf korrekt verlinkten Kennungen nach
  Span-Fortsetzungszeilen — gefunden im
  [`DC-QA-04`](spec/lastenheft.md#dc-qa-04--migrationsabdeckung-der-alt-tools)-Gegentest
  gegen den u-boot-Vollausbau (slice-012); Spezifikation
  §`DC-FA-LINK-001.a` Schritt 2 fortgeschrieben.

## [0.1.0] — 2026-06-11

Erster Release: alle fünf Regelmodule, Gate-Vollausbau, Distribution
via `ghcr.io/pt9912/d-check` (slice-011 — `DC-FA-DIST-001`).

### Added

- GHCR-Release-Pipeline
  ([`.github/workflows/release.yml`](.github/workflows/release.yml)):
  Tag-Push `v*` → SemVer-Validate → `make ci` → OCI-Label-Pin
  (`org.opencontainers.image.version` muss der Tag-Version
  entsprechen) → Push mit Semver-Tag (+ `latest` nur für stabile
  Releases) → Digest-Pin im Job-Summary und GitHub-Release;
  Betriebs-/Release-Doku unter `docs/user/` (löst `MR-009`:
  `docs/user` ist jetzt Rang 6 der Source Precedence).
- MIT-Lizenz als Repository-Lizenz ergänzt ([`LICENSE`](LICENSE)).
- Lastenheft 0.1.0 ([`spec/lastenheft.md`](spec/lastenheft.md)):
  Konsolidierung von 12 Quell-Tools, Modul-Schnitt (`links`, `anchors`,
  `ids`, `matrix`, `external`), Docker-Distribution.
- Greenfield-Harness-Bootstrap nach AI-Harness-Kurs: `AGENTS.md`,
  `harness/`, Planning-Struktur mit Roadmap und Slices 001–004,
  Makefile-Gates (`doc-check`, `gates`), `.claude`-Hooks.
- Fundament-ADRs 0001–0004 (slice-001): Go, GHCR-Image auf
  distroless/static (Binary-Distribution vertagt mit Trigger),
  striktes YAML via yaml.v3, Architektur Hexagon light.
- Spec-Straten 2+3 (slice-002): `spec/spezifikation.md` (Prüflauf-,
  Slug-, Modul-Algorithmen; `--json`- und `.d-check.yml`-Schema;
  Defaults; Grund-Codes) und `spec/architecture.md` (Hexagon-Schnitt,
  Import-Constraints als arch-check-Grundlage, Sequenzen).

- slice-003 — erster Go-Code: CLI-Kern (`d-check [pfad]`,
  `--enable/--disable/--json`), Scanner mit Default-Wurzeln/Ignores,
  Modul `links` (Linkziele, Repo-Escape, Symlink-Vorrang,
  RFC-3986-Dekodierung), strikte `.d-check.yml`-Validierung,
  Text-/JSON-Reporter; Layout nach `ADR-0005` (hexagon-/adapter-Ordner,
  u-boot-Konvention); Dockerfile-Stages + Make-Gates `lint`, `test`,
  `arch-check` (Fitness Function R1–R5), Runtime-Image
  distroless/static mit Selbst-Smoke-Test (`make run`).

- slice-004 — Modul `anchors` (GitHub-Slug-Verfahren inkl.
  Duplikat-Suffixen, Fragment-Dekodierung, Schweigen bei fehlender
  Zieldatei) und **Dogfooding**: `make doc-check` läuft über `d-check`
  selbst (`scan.roots: ["."]`, Module links+anchors — erstmals mit
  Anker-Validierung); vendorter Bootstrap-Sensor gelöscht
  (`MR-003` → `MR-007` aufgelöst); Vergleichslauf als erster
  `DC-QA-04`-Datenpunkt.

- slice-005 — SOLID-nahes Lint-Profil (`ADR-0006`, u-boot-Parität ohne
  depguard): 5 Default- + 23 Linter mit u-boot-Kalibrierung,
  gomodguard-Anti-Module, Why-kommentierte Ausnahmen; Code-Refactoring
  statt Carveouts (Globals → Funktionen, Komplexitäts-Splits in
  cli/configyaml/core) — lint-clean ohne //nolint.

- slice-006 — Modul `ids` (`DC-FA-ID-001`): Linkpflicht für Kennungen
  nach konfigurierten Regex-Mustern (Reihenfolge = Präzedenz, erstes
  Match gewinnt pro Vorkommen); „verlinkt" = Vorkommen im Linktext
  eines Markdown-Links, Ziel-Klammern und Bildreferenzen sind
  linkpflichtfrei (kein Fließtext); Grund-Code `id-unlinked`;
  Config-Constraint `ids.patterns[].target` muss existieren (Exit 2).

- slice-007 — Modul `matrix` (`DC-FA-MTX-001`): Dokumentklassen per
  Glob (Reihenfolge = Präzedenz), Referenzregeln pro Klassen-Paar,
  Status-Bedingungen (`**Status:**`-Zeile vor Status-Heading,
  Präfix-Match case-insensitiv, ohne Status aktiv) und
  `exclude-sections` (Provenance-Ausnahme); Grund-Codes
  `matrix-forbidden`/`matrix-inactive`. **Dogfooding-
  Selbstkonfiguration:** die eigene `.d-check.yml` aktiviert
  `ids` + `matrix` (Muster `ADR-*`/`MR-*`/`DC-*`; `MR-006`-
  Referenzrichtung maschinell kodiert); ids-Fortschreibung aus dem
  Selbstlauf: Headings und Definitions-Ort des Musters sind
  linkpflichtfrei; ~50 nackte Kennungen der eigenen Doku verlinkt
  bzw. als Code-Span fixiert.

- slice-008 — Modul `external` (`DC-FA-EXT-001`, opt-in): HTTP-Port im
  Hexagon + `httpcheck`-Adapter (HEAD mit GET-Fallback bei 405/501,
  Timeout konfigurierbar, Redirect-Limit 5, begrenzte Parallelität,
  eine Prüfung pro URL); Grund-Codes
  `external-status`/`external-timeout`/`external-redirects`;
  `make doc-check` läuft jetzt mit `--network none` und ist damit die
  automatisierte `DC-QA-03`-Messmethode (netzloser Lauf aller Module
  außer `external`); Interim-Mechanismus
  `isImplemented`/`SkippedModules` entfernt — alle fünf
  Vertragsmodule sind lauffähig.

- slice-010 — Image-Integrationstests + Reproduzierbarkeits-Belege:
  `make image-test` automatisiert die `DC-FA-DIST-001`-Akzeptanzkriterien
  gegen das lokal gebaute Image (Befund-Ausgabe und Exit-Code nativ
  vs. Container byte-identisch, read-only-Mount, fehlender Mount →
  Exit 2 mit Hinweis); `make versions` (Pins + Runtime-Image-ID),
  `make ci` (gates + image-test — Target der Release-Pipeline) und
  `make fullbuild` (volle Closure inkl. Benchmark, schließt mit dem
  Image-Hash); die „Nicht behauptet"-Listen sind leer.
- slice-009 — Gate-Endausbau (welle-03-Abschluss): `make coverage-gate`
  (Coverage über `./internal/...` per `-coverpkg`, Kalibrierungs-Bindung
  85 % → 90 % bei welle-03 done; Ist-Stand 92,9 %),
  `make gate-consistency` (Meta-Gate gegen Harness-Lügen: dokumentierte
  Targets ↔ Makefile in beide Richtungen, `DC-QA-03`-Modulliste der
  `.d-check.yml`, Selbsttest mit Phantom-Target bei jedem Lauf) — beide
  in `make gates` aggregiert; `make bench` mit `DC-QA-01`-Benchmark
  (Spez §`DC-QA-01.a` eingelöst: 1.000-Dateien-Fixture, Median aus 3
  Container-Läufen; gemessen: 551 ms ≪ 5 s).

### Changed

- Review R1 zu slice-009/010 (Gate-Infrastruktur): Benchmark-Median
  aus `RUNS` abgeleitet statt hart verdrahtet (latente
  Stilles-Grün-Falle); `--cpus 2` im Benchmark-Lauf + Spez-Präzisierung
  (2-vCPU-Normierung aus `DC-QA-01`); Meta-Gate-Parser erkennt
  Mehrfach-Target-Zeilen und schließt Variablen-Zuweisungen aus (mit
  Parser-Selbsttest); `fullbuild: ci bench` statt Kettenduplikat;
  `make versions` ohne Stage-FROM-Rauschen; drei dokumentierte
  Annahmen (QA-03-Listenformat fail-closed, amd64-Kopplung des
  image-test, Bench-Fixture bleibt zur Inspektion liegen);
  93-%-Kalibrierung als Nachtrag in der slice-009-Closure-Notiz.

- Review R1 zu slice-008: Fragmente werden vor Prüfung/Dedupe entfernt
  (eine Prüfung pro Ressource, Befund am Original-Linkziel);
  Schema-Vergleich case-insensitiv (kein stiller Gap zwischen `links`
  und `external` bei `HTTP://`); explizit gesetzte 0 in
  `external.timeout-seconds`/`parallel` ist Konfigurationsfehler statt
  stillem Default; GET-Fallback drained den Body begrenzt (64 KB);
  HTTP-Adapter wird nur noch bei aktivem `external` verdrahtet
  (strukturelle Opt-in-Absicherung); Timeout-Semantik (pro Request)
  spezifiziert; QA-03-Config-Kopplung als gate-consistency-Auftrag in
  slice-009 eingetragen.
- Review R1 zu slice-007: Status-Extraktion fence-aware (Fence-Inhalt
  ist kein Statuswert) und nur für Markdown-Ziele (kein Voll-Read von
  Binärdateien); Doppel-Befund forbidden+inactive als unabhängige
  Verletzungen spezifiziert; gemeinsamer Fence-Scanner (`proseLines`)
  und gemeinsame Ziel-Auflösung (`localTarget`) statt Drittkopien;
  `exclude-sections` der Selbstkonfiguration um die realen
  nummerierten Headings („7. Historie") ergänzt.
- Review R1 zu slice-006: Config-Pfade (`scan.roots`,
  `ids.patterns[].target`) dürfen die Repo-Wurzel nicht verlassen
  (Exit 2 statt stillem Escape); Leerstring-matchende ids-Regexe sind
  Konfigurationsfehler; Inline-Code-Stripping positionserhaltend
  (keine Phantom-Kennungen durch Text-Verschmelzung); zeilenbasierte
  Link-Extraktion als normative Grenze dokumentiert.
- Harness-Hooks gehärtet (`MR-005`): Gate-Nachweis inhaltsbasiert
  (Commit ohne Gate-Lauf wird vom Stop-Hook nicht mehr freigegeben),
  PreToolUse-Guard prüft `bash/sh -c`-Sub-Shell-Strings rekursiv.
- Referenzrichtungs-Korrektur (`MR-006`): ADR-Abwärtsverweise aus
  `spec/spezifikation.md` und `spec/architecture.md` entfernt
  (Kurs-Template-Fehler; Spec-Straten verweisen nie abwärts,
  Traceability über die `Schärft:`-Felder der ADRs).
- `spec/architecture.md` sprachneutral umformuliert (Schichten/Rollen
  statt Modul-Pfade und Imports; sprachkonkrete Übersetzung lebt in
  `ADR-0004`) — Template-Hard-Rule „sprach- und meilensteinfrei" wieder
  voll erfüllt.
- Lastenheft 0.2.1 (redaktionell): Beispiel-Kennungen auf fiktive
  Nummern (`ADR-0042`, `ADR-0099`) — keine Kollision mit real
  entstandenen eigenen ADRs.
