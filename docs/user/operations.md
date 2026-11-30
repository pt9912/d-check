# Operations — d-check Aufruf-Referenz

Kurzreferenz für den Betrieb; verbindliche Verträge stehen im
[Lastenheft](../../spec/lastenheft.md) (Anforderungen) und in der
[Spezifikation](../../spec/specification.md) (Schemata, Defaults,
Grund-Codes) — diese Seite dupliziert sie nicht.

## Aufruf

```sh
docker run --rm -v "$PWD:/repo:ro" ghcr.io/pt9912/d-check@sha256:<digest>
```

Dasselbe Bild liegt gespiegelt auf Docker Hub
([`DC-FA-DIST-002`](../../spec/lastenheft.md#dc-fa-dist-002--docker-hub-spiegel));
der Spiegel ist eine Kopie, und der **Index**-Digest ist auf beiden Registries
gleich — derselbe Pin gilt für `docker.io`. Jeder Tag trägt die Plattformen
`linux/amd64` und `linux/arm64`:

```sh
docker run --rm -v "$PWD:/repo:ro" pt9912/d-check@sha256:<digest>
```

Das Image prüft das nach `/repo` gemountete Repository (read-only
genügt — das Tool schreibt nie,
[`DC-QA-03`](../../spec/lastenheft.md#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)).
CLI-Optionen werden als Container-Argumente angehängt.

## Optionen

| Option | Wirkung |
|---|---|
| `--enable <modul>` / `--disable <modul>` | Regelmodule zu-/abschalten (`links`, `anchors`, `ids`, `matrix`, `external`, `codepaths`, `spans`, `hostpaths`, `diagrams`, `versions`, `pins`, `immutable`, `vcs`, `commits`, `planning`, `tracked`, `targets`, `citations`, `sources`, `structure`, `workflows`, `reviews`, `mentions`, `file`, `metrics`, `pinsync`, `linelength`); CLI schlägt Konfiguration ([`DC-FA-CLI-002`](../../spec/lastenheft.md#dc-fa-cli-002--regelmodul-auswahl)) |
| `--json` | maschinenlesbare Gesamt-Ausgabe ([Schema](../../spec/specification.md)) |
| `--yaml` | wie `--json`, aber als YAML — gleiche Struktur (`findings`/`summary`/`exitCode`), nur Serialisierung; `--json` und `--yaml` schließen sich aus ([`DC-FA-CLI-004`](../../spec/lastenheft.md#dc-fa-cli-004--ausgabeformate)) |
| `--doctor` | erklärende, nach Datei gruppierte Diagnose auf stdout statt der Befund-Zeilen, mit Fix-Kandidaten wo eindeutig (v1: `id-unlinked` → Definitions-Link) — **liest, schreibt nichts**; mit `--json` oder `--yaml` kombinierbar (maschinenlesbare Diagnose: `findings` zusätzlich mit `reasonText`/`fixCandidate`), nicht mit `--repair` ([`DC-FA-CLI-007`](../../spec/lastenheft.md#dc-fa-cli-007--diagnose-modus)) |
| `--repair` | **konservativer** Reparatur-Patch (unified diff) auf stdout, `git apply`-kompatibel — nur eindeutige Fixes (v1: `id-unlinked` auf nackte Prosa-Vorkommen). **Liest, schreibt nichts**; Anwenden via `d-check --repair > fix.patch && git apply fix.patch`. Nicht mit `--json`/`--yaml`/`--doctor` kombinierbar ([`DC-FA-CLI-008`](../../spec/lastenheft.md#dc-fa-cli-008--reparatur-patch)) |
| `--repair-broad` | wie `--repair`, zusätzlich **Best-Guess** (z. B. `target-missing` → Datei gleichen Basisnamens) — review-pflichtig, die Markierung erscheint auf **stderr** (Patch auf stdout bleibt `git apply`-rein) |
| `--config <datei>` | **ersetzt** für diesen Lauf die konventionelle `.d-check.yml` der Scan-Wurzel durch die genannte Datei (Pfad relativ zur Wurzel, muss **innerhalb** liegen; gleiche strikte Validierung). Ersetzt statt zu ergänzen — eine vorhandene `.d-check.yml` wird nicht gelesen und nicht zusammengeführt; damit fährt ein Repo mehrere Prüf-Profile (Inner-Loop vs. Closure). **Kein stiller Rückfall:** fehlende Datei, Verzeichnis-Ziel, Symlink-Ausbruch aus der Wurzel oder ein **leerer** Wert ⇒ Exit 2 ([`DC-FA-CLI-012`](../../spec/lastenheft.md#dc-fa-cli-012--konfigurations-pfad-überschreiben)) |
| `--version` | eine Zeile `d-check <version>` auf stdout, dann Exit 0 — **kein Scan, schreibt nichts**, kein Mount nötig; geht den anderen Modi vor, nur `-h`/`--help` gewinnt gegen sie. Exit 2 bleiben nur Fehler, die schon das Lesen der Optionen erkennt (unbekannte oder falsch geschriebene Option, Option ohne Wert, ungültiger Wert eines Schalters, zweiter Pfad, leeres `--config`, leerer `--manual`-Begriff, unzulässige Kombination), nicht etwa ein unbekannter Modulname oder eine fehlende `--config`-Datei ([`DC-FA-CLI-001`](../../spec/lastenheft.md#dc-fa-cli-001--aufruf-und-scan-wurzel)) |
| `--print-config` | kommentiertes `.d-check.yml`-Startgerüst auf stdout, dann Exit 0 — **kein Scan, schreibt nichts**; Anlegen via Umleitung: `d-check --print-config > .d-check.yml` ([`DC-FA-CLI-005`](../../spec/lastenheft.md#dc-fa-cli-005--konfigurations-gerüst-ausgeben)) |
| `--print-mk` | include-bares `d-check.mk` auf stdout, dann Exit 0 — **kein Scan, schreibt nichts**; `DCHECK_IMAGE ?= ghcr.io/pt9912/d-check:v<version>` (eingebettete Release-Version; Digest via `DCHECK_IMAGE`- oder `DCHECK_DIGEST`-Override), die Variable `TRACE_FLAGS` und vierzehn `##`-annotierte `doc-*`-Targets — vom Befund-Gate `doc-check` über die Fokus-Targets der opt-in-Module bis zu `doc-usage` (Hilfe des Werkzeugs), `doc-manual` (Handbuch und Spezifikation, `MANUAL=<begriff>`) und `doc-help` (Liste der Targets); die vollständige Aufzählung nennt das erzeugte Fragment selbst. Einbinden: `d-check --print-mk > d-check.mk`, dann `include d-check.mk` ([`DC-FA-CLI-010`](../../spec/lastenheft.md#dc-fa-cli-010--makefile-fragment-ausgeben)) |
| `--manual <begriff>` | gibt die Abschnitte von Benutzerhandbuch und Spezifikation aus, deren **Überschrift** den Begriff nennt (Groß-/Kleinschreibung egal, samt Unterabschnitten), je Abschnitt mit Kopfzeile `==> <datei>:<zeile>`, dann Exit 0 — **kein Scan, kein Netz, kein Mount nötig**; die Dokumente sind die des Images. Kein Treffer, leerer Begriff oder ein weiterer Modus ⇒ Exit 2 ([`DC-FA-CLI-013`](../../spec/lastenheft.md#dc-fa-cli-013--handbuch-und-spezifikation-aus-dem-werkzeug-lesen)) |
| `--suggest-config <quelle>[,…]` | liest die benannten Autoritäts-Quellen und schlägt ein `.d-check.yml` vor (abgeleitete `ids`-Muster + opt-in-Module nach Signal) — **liest, schreibt nichts**; Umleiten via `> .d-check.yml`. Die reservierten Quellen `ai-harness` (repo-bewusst) und `ai-harness-init` (Voll-Kanon fürs leere Repo) schlagen stattdessen eine an die ai-harness-course-Konvention angelehnte Vorlage vor (kanonische `ids`-Muster, `matrix` samt Referenzrichtung, Standard-Modulset; Anforderungs-Präfix via `--id-prefix` bzw. abgeleitet, sonst Platzhalter) ([`DC-FA-CLI-006`](../../spec/lastenheft.md#dc-fa-cli-006--konfigurations-vorschlag-aus-autoritäts-dokumenten)) |
| `--trace` | **Requirements Traceability Matrix** auf stdout: je Anforderung die referenzierenden ADRs/Slices + Waisen-Markierung — **liest, schreibt nichts**, kein Dokument erzeugt; Default Markdown-Tabelle, mit `--json`/`--yaml` maschinenlesbar; nicht mit `--doctor`/`--repair`. Anforderungsquelle als Heading (Default) oder konfigurierte Markdown-Pipe-Tabelle (`trace.requirements.format`/`table.*`), auch als Liste mehrerer Quellen (Vereinigung, doppelte Kennung ⇒ Exit 2); nichtleer explizite Quelle oder Tabellenmodus ohne erkannte Anforderung ⇒ Exit 2. Weitere Quellen per `trace`-Block konfigurierbar — ohne Block byte-identisch. Der opt-in `trace.cross-consistency`-Block vergleicht zusätzlich zwei Traceability-Sichten (Vorwärts-RTM-Tabelle gegen Rückwärts-`Bezug`-Kanten) und meldet je Anforderung beide Mengendifferenzen als **eigenen** Abschnitt unter der RTM (keine RTM-Spalte); advisory (Exit 0), fail-closed inkl. vakuumem Abgleich ([`DC-FA-CLI-009`](../../spec/lastenheft.md#dc-fa-cli-009--requirements-traceability-matrix), [`DC-FA-REQ-001`](../../spec/lastenheft.md#dc-fa-req-001--anforderungsquellen-als-headings-oder-tabellen), [`DC-FA-XREF-001`](../../spec/lastenheft.md#dc-fa-xref-001--kreuzverweis-konsistenz-zweier-traceability-sichten-tracecross-consistency-opt-in)) |
| `--require-complete` | nur mit `--trace`: bei ≥1 Requirements-Waise **Exit 1** statt 0 (opt-in Vollständigkeits-Gate; die RTM bleibt unverändert auf stdout, der Default-`--trace` bleibt advisory Exit 0) — bei aktivem `trace.cross-consistency` **ebenso bei ≥1 Kreuzverweis-Differenz** (beide Ursachen melden getrennt auf stderr). Ohne `--trace` Nutzungsfehler (Exit 2) ([`DC-FA-CLI-011`](../../spec/lastenheft.md#dc-fa-cli-011--vollständigkeits-prüfung-als-opt-in-exit-code), [`DC-FA-XREF-001`](../../spec/lastenheft.md#dc-fa-xref-001--kreuzverweis-konsistenz-zweier-traceability-sichten-tracecross-consistency-opt-in)) |
| `--range <base>..<head>` | Module `vcs`/`commits`: prüft die git-Commit-Range statt des Arbeitsbaums (`vcs`: Core-Immutabilität über die Range, `commits`: Traceability-Kennung jeder Commit-Message); fail-closed ohne `.git` ([`DC-FA-VCS-001`](../../spec/lastenheft.md#dc-fa-vcs-001--git-diff-immutabilität-des-core-über-eine-commit-range-modul-vcs-opt-in), [`DC-FA-COMMITS-001`](../../spec/lastenheft.md#dc-fa-commits-001--traceability-kennung-in-commit-messages-über-eine-commit-range-modul-commits-opt-in)) |
| `--staged` | Modul `vcs`: staged-Diff (lokaler `pre-commit`-Hook) statt `--range` ([`DC-FA-VCS-001`](../../spec/lastenheft.md#dc-fa-vcs-001--git-diff-immutabilität-des-core-über-eine-commit-range-modul-vcs-opt-in)) |
| `--commit-msg <datei\|->` | Modul `commits`: genau **eine** Commit-Message aus Datei oder stdin (`-`) auf eine Traceability-Kennung prüfen (`commit-msg`-Hook) ([`DC-FA-COMMITS-001`](../../spec/lastenheft.md#dc-fa-commits-001--traceability-kennung-in-commit-messages-über-eine-commit-range-modul-commits-opt-in)) |

Default-Module ohne Konfiguration: `links` + `anchors`. Die Module
`external` und `sources` sind strikt opt-in (die einzigen Netzwerk-Türen,
beide nie im Default-Lauf).

## Exit-Codes

`0` = keine Befunde, `1` = mindestens ein Befund, `2` = Nutzungs-
oder Umgebungsfehler
([`DC-FA-CLI-003`](../../spec/lastenheft.md#dc-fa-cli-003--exit-codes)).

## Konfiguration

Optionale `.d-check.yml` in der Repo-Wurzel; Schema und Defaults in
der [Spezifikation §`.d-check.yml`](../../spec/specification.md#spec-005--d-checkyml),
Vollvalidierung gemäß
[`DC-FA-CONF-001`](../../spec/lastenheft.md#dc-fa-conf-001--konfigurationsdatei)
(jeder Konfigurationsfehler → Exit 2). Ein Beispiel im Vollausbau ist
die [Selbstkonfiguration dieses Repos](../../.d-check.yml).

## Linkdichte erzwingen — `link-policy: always`

Das Modul `ids` prüft per Default nur, dass *nackte* Kennungen im
Fließtext verlinkt sind; eine Kennung in Inline-Code (`` `…` ``) bleibt
frei. Wer **gut verlinkte Dokumente** als gemessenes Property will
(jede Kennung eine navigierbare Referenz), setzt pro Muster
`link-policy: always` — dann ist auch eine Kennung in Inline-Code
linkpflichtig
([`DC-FA-ID-001`](../../spec/lastenheft.md#dc-fa-id-001--linkpflicht-für-kennungen-modul-ids)):

```yaml
ids:
  patterns:
    - regex: 'ADR-\d{4}'
      target: docs/plan/adr/
      link-policy: always            # prose (Default) | always
      exempt-paths: [CHANGELOG.md, "docs/reviews/**"]
```

Zwei Ventile nehmen eine Datei bzw. Zeile von der Linkpflicht eines
Musters aus — für **alle** Vorkommen (nackt im Fließtext wie in
Inline-Code) und unabhängig von der `link-policy`:

- **`exempt-paths`** (Glob-Liste, Syntax wie `scan.ignore`): Dateien
  ohne Linkpflicht für das Muster — typischerweise literal-schwere
  Artefakte wie Changelogs oder Review-Reports. Gilt gleich, ob die
  Kennung dort nackt oder in Backticks steht.
- **`d-check:ignore`** (HTML-Kommentar auf der Zeile, Begründung
  empfohlen): nimmt die ganze Zeile aus — für bewusst illustrative
  Beispiel-Kennungen. Denselben Marker honorieren `codepaths`, `versions`
  und `diagrams`; in `diagrams` als **Token** statt als HTML-Kommentar (in
  einem Fence gibt es keine Markdown-Kommentare) und dort auch auf der
  **Öffnungszeile** für den ganzen Block. Die übrigen Module kennen ihn nicht.

Beide Ventile gelten auch unter der Default-Politik `prose`: eine nackte
Kennung in einem ausgenommenen Artefakt (etwa einem Review-Report) lässt
sich so stummschalten, ohne `always` zu aktivieren.

**Bewusst opt-in:** Der Default bleibt `prose`, damit bestehende
Konfigurationen byte-identisch laufen und kein Repo ungefragt rote
Läufe bekommt. Das heißt **nicht**, dass ungenügende Verlinkung
unsichtbar bleibt: Sie zu *entdecken* ist eine Bringschuld des
Betreibers — ein `always`-Lauf über die geprüften Repos zeigt die
Lücken, unabhängig davon, ob ein Repo `always` schon aktiviert hat
([`DC-QA-04`](../../spec/lastenheft.md#dc-qa-04--migrationsabdeckung-der-alt-tools)-Muster).

## Referenzmatrix — Supersede-Lineage und Marker-Politik

Das Modul `matrix`
([`DC-FA-MTX-001`](../../spec/lastenheft.md#dc-fa-mtx-001--referenzmatrix-zwischen-dokumentklassen-modul-matrix))
meldet Referenzen auf inaktive Dokumente (Status `superseded`/
`deprecated`) als `matrix-inactive`. Eine **ablösende** Datei verweist
aber per Definition auf das Dokument, das sie ablöst — diese
Lineage-Kante ist legitim. Die opt-in Konfiguration nimmt sie aus:

```yaml
matrix:
  status:
    forbidden: [superseded, deprecated]
    allow-supersede-lineage: true
    supersede-fields: [Supersedes, Aenderungstyp]
```

Genau die Kante X → Y wird von der Status-Prüfung ausgenommen, wenn X
über eines der `supersede-fields` (Form `**Feld:** Wert` oder
`Feld: Wert`) deklariert, dass es Y ablöst — erkannt am Linktext oder
Zielpfad der Referenz. Alle anderen Referenzen auf Y bleiben
`matrix-inactive`, und die Klassen-Regeln (`matrix-forbidden`) sind
unberührt. Default aus: ohne das Flag ist der Befundsatz byte-identisch.

**Kein Zeilen-Marker für `matrix`.** Der `d-check:ignore`-Marker wirkt in genau
vier Modulen — `ids`, `codepaths`, `versions` und `diagrams` (illustrative
Beispiele). Diese vier sind eine **benannte Liste**, kein ableitbares Kriterium:
`matrix` konfiguriert mit `classes[].token` ebenfalls ein eigenes Muster und
meldet ebenfalls auf Zeilen, trägt den Marker aber nicht — ebenso `structure`
und `citations`, das dieselben Grund-Codes meldet wie das ventil-tragende
`codepaths`.
`matrix`-Befunde werden behoben oder **strukturell** ausgenommen
(`exclude-sections` für Provenance-/Historie-Sektionen,
`allow-supersede-lineage` für die Lineage-Kante) — legitime Ausnahmen
sind deklarierte Konfiguration, keine verstreuten Kommentare.

## Config vorschlagen — `--suggest-config`

`d-check --suggest-config spec/lastenheft.md,harness/conventions.md,docs/plan/adr/`
liest die benannten **Autoritäts-Quellen** (Dateien/Verzeichnisse, in
denen Kennungen *definiert* sind) und gibt ein vorgeschlagenes
`.d-check.yml` auf stdout aus — es liest das Repo, **schreibt aber nie**
(read-only-Vertrag; Umleiten macht der Aufrufer). Je Quelle wird ein
`ids`-Muster abgeleitet, dessen `regex` alle dort gefundenen Kennungen
matcht (die Quell-Kennungen stehen als Kommentar dabei); zusätzlich
werden opt-in-Module vorgeschlagen, die echtes Signal liefern.

**Harness-Vorlage (`ai-harness` / `ai-harness-init`):** Statt Pfaden geben
sie eine an die ai-harness-course-Konvention (Baseline `v1.3.0`) angelehnte
Vorlage aus: die kanonischen `ids`-Muster (`ADR-`, `MR-`, `DC-`, `slice`),
die `matrix`-Klassen samt Referenzrichtung und das fixe Standard-Modulset
(`links`, `anchors`, `ids`, `matrix`, `codepaths`, `spans`, `hostpaths`) samt
repo-bewusstem `planning`-Block; situative Range-Module (`vcs`/`commits`) liefert
`--print-mk`, den Rest zeigt `--print-config`. Zwei
Modi (das passende ist nicht auto-erkennbar — Henne-Ei):

- **`ai-harness-init`** gibt den **Voll-Kanon** aus (alle Blöcke aktiv) —
  Zielbild fürs **leere Repo**; läuft, sobald die Struktur (Scan-Wurzeln,
  `ids`-Targets) existiert.
- **`ai-harness`** ist **repo-bewusst** — nur existierende Pfade aktiv,
  fehlende auskommentiert mit Hinweis; läuft sofort gegen ein
  **bestehendes** Repo.

Beide read-only und mit echten Quellen kombinierbar.

**Scaffold, kein Orakel — die Grenze ist bewusst:** Erkannt werden
Kennungen, die als **führendes Token einer Überschrift** in
Großschreibung definiert sind (`### DC-FA-ID-001 — …`, `# ADR-0001 — …`). <!-- d-check:ignore (Format-Beispiele) -->
**Nicht** erkannt werden kleingeschriebene IDs (`slice-001`) und solche,
die nicht in Überschriften definiert sind (z. B. in Tabellen). Der
Vorschlag ist eine **Best-Guess-Ableitung**, die der Mensch prüft,
verengt (etwa `ADR-\d+` → `ADR-\d{4}`) und ergänzt — kein automatisch
verbindlicher Check (die Prüfung läuft stets gegen explizit
konfigurierte Muster, [`DC-FA-ID-001`](../../spec/lastenheft.md#dc-fa-id-001--linkpflicht-für-kennungen-modul-ids)).
