# Welle wave-98 — Baseline-Pin auf `v7.0.0`, Namensregel für Neues, Neuerungen vorgelegt — Closure-Notiz

> **Zitier-Form** *(bleibt stehen — Norm, kein Ausfüll-Hinweis).* Dieses
> Artefakt friert ein; was es zitiert, bewegt sich weiter. Deshalb: **Kennung,
> nicht Adresse** — `slice-<Kennung>` statt seines Lifecycle-Pfads, `make <target>`
> statt eines Links auf die Sensor-Datei, eine Baseline-Stelle als
> `v7.0.0` · `regelwerk/<datei>.md` §<Abschnitt> statt als Link
> (Baseline-Regelwerk `grundlagen-harness-dateien.md` §harness/README.md als
> Einstiegspunkt).

**Welle:** wave-98
**Abschluss:** 2026-11-27
**Verantwortlich:** pt9912

## Was wurde geliefert?

Regeln dieser Sektion: Baseline-Regelwerk `modul-06-roadmap.md`
§Wellen-Closure-Prozedur, Schritt 3 — Ergebnis, nicht Tätigkeit.

- **slice-295** (Bump): der vendorte Baum steht auf `v7.0.0`
  ([`MR-081`](../../../../harness/conventions.md#mr-081)); keine Neuerung ist damit übernommen.
- **slice-297** (Namensregel, Hälfte 1): die Spezifikation heißt `spec/specification.md`; `--manual` nennt den neuen
  Pfad, Lastenheft 0.115.2 redaktionell, der Vertrag von
  [`DC-FA-CLI-013`](../../../../spec/lastenheft.md#dc-fa-cli-013--handbuch-und-spezifikation-aus-dem-werkzeug-lesen)
  bleibt im Wortlaut.
- **slice-298** (Namensregel, Hälfte 2): neue Wellen heißen `wave-<NN>`, neue Archive `archive.zip`, neue Anker
  `seit wave-<NN>`; der Bestand bleibt ([`MR-082`](../../../../harness/conventions.md#mr-082),
  [ADR-0117](../../adr/0117-wellen-namen-ueber-die-konfiguration.md)). `wave-drift` und `wave-results-missing` sehen die
  Bestands-Wellen damit nicht mehr; das ist die in der ADR benannte Senkung.
- **slice-296** (Sichtung): die [Entscheidungsvorlage zu den Neuerungen](../baseline-v700-neuerungen.md). Der
  Auftraggeber hat am 2026-11-27 entschieden; 47 von 91 Zeilen tragen einen Eintrag (die Zeilen *folgt X*
  eingeschlossen), 44 bleiben leer. **Übernommen ist nichts.**
- **Harness:** [`MR-083`](../../../../harness/conventions.md#mr-083) (der alte Baseline-Baum fällt erst nach der
  Sichtung) und der geschärfte Schritt 19 im Workflow-Skelett (Steering-Loop-Eintrag unten).

## Was hat funktioniert?

Regeln dieser Sektion: Baseline-Regelwerk `modul-06-roadmap.md`
§Wellen-Closure-Prozedur, Schritt 3.

- **Probelauf vor dem Plan.** Build-Bruch beim Umbenennen und die für `planning-check` unsichtbare `wave-99`-Datei
  standen vor dem ersten Slice fest. Die Sichtbarkeit von `wave-99` haben die Proben zu Trigger (g) am Endstand
  gegengeprüft.
- **Die Zählung am Bundle hielt** in den Nachmessungen: 54 und 55 Dateien, 47 gleichnamig, 38 byte-verschieden, 31
  inhaltlich verschieden, 7 umbenannt, 1 neu (Closure-Verifikation, aus beiden Bäumen neu gerechnet).
- **Die Abgrenzung „keine Übernahme“ hielt** bis zur Entscheidung des Auftraggebers.

## Was ging anders als geplant?

Regeln dieser Sektion: Baseline-Regelwerk `modul-06-roadmap.md`
§Wellen-Closure-Prozedur, Schritt 3 — jede Zeile möglichst mit der Konsequenz,
die daraus schon gezogen wurde (Folge-Slice, Spec-Version).

- **Aus zwei Slices wurden vier.** Der Auftraggeber korrigierte am 2026-11-25 den Entscheid zur Namensregel;
  `slice-297` und `slice-298` kamen dazu.
- **Trigger (b) konnte die Entscheidungsvorlage nicht enthalten** (Verifikation zu `slice-296`, V-2). Ursache: Die
  Hebung galt als abgeschlossen (alter Baum entfernt, Menge der Nennungen festgestellt), bevor die Unterschiede
  gesichtet waren. Konsequenz: [`MR-083`](../../../../harness/conventions.md#mr-083) regelt die Reihenfolge ab der
  nächsten Hebung; (b) wurde um genau eine Datei erweitert, (f) auf ein Zählkommando festgelegt.
- **Trigger (g) war nach seinem Wortlaut nicht erfüllbar**, dieselbe Klasse ein zweites Mal: Das Kommando nennt die
  vier Slice-Dateien der Welle, die der erste Trigger-Punkt in `done/` verlangt. Der Auftraggeber hat am 2026-11-27
  die Erweiterung um genau diese vier Dateien samt Messstand freigegeben; Beleg im Register
  ([`BEO-ALL/closure-trigger-misst-was-ein-spaeterer-slice-veraendert`](../observations/BEO-ALL/closure-trigger-misst-was-ein-spaeterer-slice-veraendert/observation.md),
  jetzt 2×). Für die Klasse selbst ist nichts verkörpert.
- **Die Closure hielt einmal an:** (g) brauchte die Freigabe des Auftraggebers, das Trigger-Audit und die
  3×-Beobachtung den Architect. Dazwischen liefen eine eigene Verifikation und das Architect-Audit.
- **Zwei Zeilen der Vorlage hießen „befolgt“, ohne es zu sein** (A5 im Review, A1 in der Verifikation zu
  `slice-296`); beide wurden behoben, die Korrektur an A1 hat die Nachprüfung des Verifiers gesehen, kein Review.
- **Ein Fund an diesem Repo, nicht behoben:** `tools/archive-wave/` wird mit Go 1.27.4 als Argument gebaut und trägt
  den Digest von 1.27.0 (Zeile A8 der Vorlage). Der Auftraggeber hat die Behebung beschlossen.
- **Ein neuer Test fuhr seine Regel nicht** (`slice-298`); damit erreichte die Klasse 3× (Steering-Loop-Eintrag).

## Steering-Loop-Einträge

Regeln dieser Sektion: Baseline-Regelwerk `modul-06-roadmap.md`
§Wellen-Closure-Prozedur, Schritt 3 (hier stehen **nur** Beobachtungen, die im
Register 3× erreicht haben; jeder Eintrag nennt seine `BEO-<KUERZEL>/<slug>`) ·
`grundlagen-traceability.md` §Herkunfts-Anker für Steering-Loop-Regeln (Feld
und Zielort auf **einer** Zeile, Sektionsangabe innerhalb der Backticks; die
**Spec-Lücke** trägt statt `liegt in` ihre `LH-*`-ID).

- **Workflow-Skelett Schritt 19** geschärft: zu jedem neuen oder geänderten Wächter und Testfall die rot färbende
  Mutation **fahren**, nicht nur benennen; Gegenprobe und Regressionswächter werden als solche ausgewiesen —
  liegt in `.claude/commands/implement-slice.md`.
  Auslöser:
  [`BEO-ALL/testfall-faehrt-seine-regel-nicht`](../observations/BEO-ALL/testfall-faehrt-seine-regel-nicht/observation.md)
  (slice-291, slice-292, slice-298 — 3×). Ausgang aus dem Architect-Verdikt (Trigger-Audit, unten), *permanent*.
- **Spec-Lücke** benannt, **noch nicht aufgelöst** (`slice-296`): Keine Stelle sagt zu, welche Eingaben der
  Lauf-Umgebung dieses Repos festgelegt sein müssen; die vier Qualitäts-Anforderungen im Lastenheft sagen keine
  Umgebung zu. Der Auftraggeber hat am 2026-11-27 „Lastenheft und Prüfung“ gewählt: eine neue
  Qualitäts-Anforderung und ein Tool-/Versions-Check vor den anderen Gates. Eine Kennung ist noch nicht vergeben.

Keine weitere Beobachtung erreicht in dieser Welle die Schwelle 3× ohne Ausgang.

## Beobachtungs-Register (Zeiger)

Regeln dieser Sektion: Baseline-Regelwerk `modul-06-roadmap.md`
§Das Beobachtungs-Register — der Zähler wird **nicht** hier gepflegt; diese
Sektion ist ein Zeiger und trägt keine Daten.

Der Zähler steht in [`../observations/`](../observations/).
Was in dieser Welle **3×** erreicht hat, steht oben unter
*Steering-Loop-Einträge*.

## Folge-Slices

Regeln dieser Sektion: Baseline-Regelwerk `modul-06-roadmap.md`
§Wellen-Closure-Prozedur, Schritt 3 — **derivativ**: Diese Liste zeigt nur,
das Original ist die Slice-Datei. Jeder genannte Folge-Slice muss als Datei im
Planning-Lifecycle existieren; genannt ohne angelegt ist dieselbe Klasse wie
ein halluziniertes Gate.

- **Keine angelegt, keine genannt.** Die Übernahmen nach der
  [Entscheidungsvorlage](../baseline-v700-neuerungen.md) werden in einem eigenen Lauf geschnitten; der Auftraggeber
  sieht den Schnitt vor der Umsetzung.

### Vor der Umsetzung mitlesen

Befunde aus Review und Verifikation zu `slice-296`, die **nicht** in die Vorlage eingearbeitet sind (F- aus Runde 1,
R2- aus Runde 2, V- und N- aus der Verifikation; dort *vor der Entscheidung mitlesen*). Der Plan, der sie führt,
wandert ins Archiv.

| Zeile der Vorlage | Befund | Was beim Entscheiden zu beachten ist |
|---|---|---|
| A1 | N-1 | Der zitierte Satz aus [`ADR-0011`](../../adr/0011-digest-pins-build-gate-images.md) bindet laut ihrem Feld `Schärft:` nur `FROM`-Zeilen, Scanner-Image und Pin-Beleg. Frontend und `make tidy` fallen **nicht** darunter; die Zeile ist kein Verstoß gegen diese ADR. Klasse und Empfehlung stehen auf dem Kapitel. |
| A1 | N-2, N-3 | Ein Digest an `make tidy` ist eine weitere, von nichts bewachte Stelle des Go-Digests (dieselbe Klasse wie A8). Für die Zeile spricht: Am Messtag zeigte der lokale Tag auf ein anderes Image als der Build. |
| A5 | R2-1 | Derselbe Spiegelstrich in [`ADR-0002`](../../adr/0002-distribution-ghcr-image.md), der die Datei nennt, kündigt auch ein CI-Gate auf digest-stabilen Bau an; das lösen die fünf Zeilen nicht ein. Wer die Datei nicht will, braucht neben der Folge-ADR einen Adaptions-Eintrag. |
| A8 | F-12 | Der vorgeschlagene Pin bewacht die Versions-Zeilen in `tools/archive-wave/` nicht. |
| A6, A9 bis A20 | R2-2 | „Lücke (wahlfrei)“ heißt: anwendbar, nicht verlangt. Die verlangten Lücken sind A1, A3, A5, A7, A8. |
| 4a bis 4d | V-6 | Der Abschnitt der Baseline deckt das Modell des Harness selbst (Prompt-Injection über Repo-Inhalte, Rechte des Agenten, Container) **nicht**. |
| 4a mit 7a | F-11 | Beide zusammen machen jede Bedrohung ohne Ausgang zum Befund; die als „größer“ geführte Durchsicht folgt dann. |
| 7b | R2-4 | Die „eigene Frage an Sie“ (HIGH-Anker im Reviewer-Skill) hat weder eigenes Feld noch eigene Empfehlung; „nichts tun“ gilt dem Kleinsten. |
| 28 | V-5 | Die Quelle setzt fort: für die Werkzeuge im Image gilt die Vorstufe nur, wenn der Check im Image läuft. |
| 5a | F-9, V-5 | `implement-slice.md` sagt „WIP-Limit = 1 pro Implementer“; ein zweiter Implementer-Lauf ist damit nicht ausgeschlossen. |
| 1a, 1d | N-4, V-7 | 1a folgt „A3, A7“ und nennt A1 nicht; 1d lässt eine umformulierte Stelle in `modul-14` aus (sachlich in 1b und A7). |
| 22, 31, 32 | F-10 | Je zwei Änderungen in einer Zeile; die zweite ist der entschiedene Namens-Nachzug. |
| 2f, A5 | R2-3 | Die zwei Wortlaute enden vor den Wörtern, auf die sich die Zeile beruft; die Quelle trägt sie. |
| 40 Zeilen | V-4 | Fundstelle ohne Anker: Die Datei ist verlinkt, der Abschnitt ist darin zu suchen. |
| ganze Vorlage | F-11 | Ein leeres Feld an einer Zeile mit „0 Dateien; wirkt über den Pin“ heißt: Die Regel gilt. „Closure-Profil“, „Break-Test“, „Waise“ und „Wellen-Präfix“ sind nicht erklärt. |

Nicht gemessen sind die geschätzten Zeilen- und Datei-Zahlen der Preise; zum Digest aus A1 fehlen ein Lauf mit
leerem Layer-Cache, der Multi-Plattform-Build und `make tidy` selbst.

Ohne Eintrag blieb in der Vorlage auch Zeile 10a: Ihr Halbsatz zum Inventar gilt, sobald das Repo einen
Tool-/Versions-Check führt, und den hat der Auftraggeber beschlossen. Die zweite Frage in Zeile 7b (HIGH-Anker im
Reviewer-Skill) hat kein Feld und ist nicht entschieden.

### Für die Release-Prep

`CHANGELOG.md`: `--manual` gibt die Spezifikation unter dem neuen Namen aus. Die Kopfzeile lautet
`==> spec/specification.md:<n>`; wer auf `==> spec/spezifikation.md:` greppt, bricht. Dazu ändern sich in der
Ausgabe die Selbst-Link-Ziele der Spezifikation, die Pin-Nennung und die Pfad-Nennung in Spezifikation und Handbuch.

## Verifikation

Regeln dieser Sektion: Baseline-Regelwerk `modul-06-roadmap.md`
§Wellen-Closure-Prozedur, Schritt 1 — keine Behauptung ohne nachprüfbaren
Anker (Hash, Lauf, Zahl).

Belege: [Verifikation der Closure-Trigger](../../../reviews/2026-11-27-wave-98-closure-verify.md) (Stand
`9426498b`) und [Trigger-Audit des Architect](../../../reviews/2026-11-27-wave-98-trigger-audit.md). Vor-Bump ist
`738d2bca`.

| Trigger | Ergebnis |
|---|---|
| Alle vier Slices in `done/` | erfüllt |
| `make fullbuild` | Exit 0 auf `afa8828f` (Planner): Image-Hash `sha256:047c80d387dd310a49ead21f3259195cce1db431b3d2cf4bf0f1dfe6c535e0f5`, Coverage 94,90 % bei Schwelle 93 %, Bench-Median 1108 ms, 58 Anforderungen, 0 Waisen. Der Verifier hat den Lauf nicht wiederholt; der Lauf nach dem Archivieren steht unten |
| (a) | `make baseline-verify` Exit 0 (55 Dateien), `make baseline-freshness` Exit 0: `v7.0.0` ist der neueste Tag, upstream unverändert |
| (b) | vor dem Move 9 Dateien, die erwartete Menge; die Vorlage 3 Zeilen, 0 Link-Ziele; 0 Symlinks auf den alten Stand |
| (c) | `make doc-check` ohne Befund; `ignore-refs` nur um die fünf Ventil-Einträge und den einen `codepaths`-Eintrag gewachsen; `make adr-check RANGE=738d2bca..HEAD` Exit 0 |
| (d) | (d1) nur `manual.go` und zwei Tests; (d2) `make blackbox-probe REF=738d2bca` byte-identisch über 20 Vergleiche; (d3) `--manual` zu `planning`, `Spezifikation`, `manual`: 1, 161, 2 abweichende Zeilen, keine sechste Klasse; (d4) Wortlaut unverändert |
| (f) | 40 Dateinummern; die Vorlage liegt vor und ist entschieden |
| (g), erste Hälfte | in einem Wegwerf-Klon: `wave-drift` ohne Zeiger, Exit 0 mit Zeiger; `make archive-wave` findet `wave-99` und `welle-97`; `section-missing`; `matrix-forbidden` in Spec-Straten, Sicht und ADR |
| (g), zweite Hälfte | am Stand `36d1f6ed`, vor dem ersten Closure-Commit unter `done/`: `git diff --stat -M 738d2bca..HEAD -- docs/plan/planning/done` nennt 27 Dateien — die vier Slice-Dateien als neue Dateien und 23 Nachzüge; jede der 23 ist byte-gleich dem alten Stand, nachdem allein in Link-Zielen die Ersetzungen aus Frage 5 angewandt sind |

**(e), Trigger-Audit, je Klasse:**

- **Carveout:** 0 aktive (`docs/plan/carveouts/README.md`, *Aktive Carveouts*).
- **Adaptions-Trigger:** der namentlich verlangte von [`MR-080`](../../../../harness/conventions.md#mr-080) („die
  nächste Pin-Hebung“) ist eingetreten und vollzogen: aufgelöst nach `harness/conventions/done/`,
  [`MR-081`](../../../../harness/conventions.md#mr-081) führt *Löst auf*.
- **ADR:** keine Folge-ADR. Zwei Trigger sind fällig, keiner durch diese Welle entstanden:
  [ADR-0011](../../adr/0011-digest-pins-build-gate-images.md) (Digest in `tools/archive-wave/` nicht mitgehoben; die
  Behebung ist mit der Übernahme zu Zeile A8 beschlossen und noch nicht umgesetzt) und
  [ADR-0096](../../adr/0096-agents-md-regel-auslagerung-harness-rules.md) (`AGENTS.md` mit 362 Zeilen nahe der
  Obergrenze). **Dazu steht der Entscheid des Auftraggebers aus: auslagern oder die Schwelle anheben**; der Architect
  empfiehlt auslagern.
- **Reifestufe:** keine fällig; die Coverage-Schwelle steht unverändert auf 93.
- **Hard Rule:** keine Zeile fällt.

**Die drei Paarungen:**

- **Anker:** der eine Eintrag mit `liegt in` — `.claude/commands/implement-slice.md` existiert und trägt
  `seit wave-98`.
- **Folge-Slice:** keiner genannt, auch nicht in den vier Slices.
- **Register:** die Notiz und die vier Slices nennen 28 Kennungen; 27 bestehen mit nicht leerem `evidence/`. Die
  eine ohne ist `BEO-ALL/kanal-kennung-als-inhalt-gelesen`, die nur diese Zeile nennt: Altbestand (Wachposten mit
  Zähler 0 seit der Register-Migration), das einzige von 90 Verzeichnissen ohne `evidence/`. Diese Closure ändert
  daran nichts.

**Nach dem Archivieren, am Stand `808a0f1a`:**

- `make fullbuild` Exit 0: Image-Hash `sha256:ae1f787e2160e45c1e6f4587264fe144ba4a87e3c6ae6cbf7a3db6cb8789b5a9`,
  Coverage 94,90 %, Bench-Median 1304 ms, 58 Anforderungen, 0 Waisen, Closure-Profil 0 Befunde.
- **(b):** 8 Dateien (die Welle-Datei liegt unter `done/`), die Vorlage 3 Zeilen und 0 Link-Ziele.
- **(c):** `make doc-check` ohne Befund, `make adr-check RANGE=738d2bca..HEAD` Exit 0 über 81 Commits.
- **(g), zweite Hälfte:** das Kommando nennt jetzt 30 Dateien — dieselben 23 Nachzüge, weiter byte-gleich, und sieben
  neue Dateien der Closure (diese Notiz, `archive.zip`, fünf Stubs). Das ist der Grund für den Messstand im Kriterium.

**Befunde der Closure-Verifikation ohne Umsetzung** (LOW und INFO): V-4 (Schritt 18 des Workflow-Skeletts nennt
einen Mutations-Sensor, den das Repo nicht führt), V-5 (die Aufzählung in Schritt 19, warum ein Test grün bleibt,
ist nicht vollständig), V-7 (die `d-check:cite`-Spannen der vier Slices liegen unter `done/` außerhalb des
`citations`-Scopes), V-8 (zwei `state.md` nennen „Schritt 19“ für zwei Regeln, eine Angabe war schon vorher
überholt).

**Nicht geprüft:** die CI-Läufe nach dem Push. Release, Tag und Release-Prep sind nicht Teil dieser Welle.
