# Welle wave-99: Übernahmen aus der `v7.0.0`-Sichtung und `--version`

**Lifecycle:** Diese Datei entsteht bei der **Eröffnung** der Welle und liegt
flach unter `docs/plan/planning/`; bei Closure wandert sie per `git mv` nach
`done/` (neben ihre `wave-<Kennung>-results.md`). Der Zustand ist die
Verzeichnis-Position — kein Status-Feld. **Geplante Wellen bekommen noch keine
Datei:** Sie stehen in der Roadmap unter *Nächste Wellen* und nirgends sonst —
zwei Positionen, nicht drei.

**Zielmeilenstein:** kein Meilenstein-Bezug.

**Verantwortlich:** pt9912. **Datum:** 2026-11-29.

---

## 1. Welle-Ziel

Regeln dieser Sektion: Baseline-Regelwerk `modul-06-roadmap.md`
§Wann Arbeit eine Welle braucht.

Nach dieser Welle ist umgesetzt, was der Auftraggeber aus der
[Entscheidungsvorlage](../baseline-v700-neuerungen.md) angenommen hat. Dazu gibt `d-check --version` die Version aus,
und [`AGENTS.md`](../../../../AGENTS.md) §3.3 ist ausgelagert. Prüfbar ist das so: *Given ein frischer Klon am Endstand
mit einem Arbeitsbaum unter `.claude/worktrees/`, when `make gates` läuft, then läuft zuerst der
Tool-/Versions-Check und der Lauf endet mit Exit 0.*

**Freigegebener Schnitt** (Auftraggeber, 2026-11-29, „ja“ auf diese Tabelle samt Empfehlungen), in dieser Reihenfolge.
Die Zeilen *nach 1* und *nach 305* kamen am selben Tag als eigene Entscheide dazu (unten, Entscheide 3 und 5):

| Nr | Gegenstand (Zeilen der Vorlage) | Slice |
|---|---|---|
| 1 | Pins: Digests für das BuildKit-Frontend und das `make tidy`-Image (A1), `harness/image-hash.txt` (A5), Go-Digest in `tools/archive-wave` samt `pinsync`-Pin (A8) | `299` <!-- d-check:ignore (Beleg-Datei, nicht versioniert) --> |
| nach 1 | Frische-Achse: meldende Achsen für das BuildKit-Frontend, die zwei Builder-Images in `release.yml` und den `distroless`-Digest in `tools/archive-wave` — neuer Bau desselben Tags (alle vier) und neuere Version (drei; `distroless` hat keine Versionsreihe) (Entscheid 4) | `305` |
| nach 305 | Pin-Commits außerhalb des Slice-Umfangs: BuildKit-Frontend `docker/dockerfile` und `moby/buildkit` anheben (Entscheid 5) | ohne Slice |
| 2 | `--version`: „kleinste Fassung: eine Zeile `d-check 0.93.0` (der vorhandene Wert `cli.version`) auf stdout, Exit 0, es wird nichts gescannt“; Anforderung ins Lastenheft, dazu Spezifikation, Hilfe, Handbuch, Test; wirkt mit dem nächsten Release | `300` |
| 3 | Arbeitsbäume ausnehmen (5b), Handbuch-Satz zu den Globs (B1, kleinste Fassung), Beispiel-Pfade auf `specification.md` (B2, alle oder keine) | `301` |
| 4 | Vertrauensgrenzen (4a, 4b, 7a, 7c): zuerst die Sicht, dann der Reviewer-Skill; 7b: nichts tun | `302` |
| vor 5 | `AGENTS.md` §3.3 nach `harness/rules/` auslagern | `303` |
| 5 | Umgebungs-Zusage, große Fassung (A3, A6, A7; A9 bis A20 folgen daraus), mit 10a und 10b | `304` |

**Neue Entscheide des Auftraggebers (bindend; 1 bis 6 vom 2026-11-29, 7 vom 2026-11-30):**

1. **Zeile 7b, zweite Frage** (HIGH-Anker „Sicherheits-Anti-Pattern“ im Reviewer-Skill): **nicht jetzt.** Nachgetragen
   in der Vorlage, Zeile 7b.
2. **Re-Evaluierungs-Trigger von [ADR-0096](../../adr/0096-agents-md-regel-auslagerung-harness-rules.md)**
   (`AGENTS.md` mit 362 Zeilen): **den Text von §3.3 nach `harness/rules/` auslagern; die Schwelle 400 wird nicht
   angehoben.** Umsetzung vor Punkt 5.
3. **Eigener Slice für die Frische-Achse** ([slice-305](slice-305-digest-freshness-axes.md)), direkt nach Punkt 1.
   Den Umfang setzt Entscheid 4.
4. **Umfang der Frische-Achse:** **„auch neuere Versionen melden“.** Die Achsen melden einen neuen Bau desselben Tags
   und eine neuere Version, weiter kein Gate. Das ersetzt die kleinste Fassung aus dem
   [Architect-Verdikt](../../../reviews/2026-11-29-wave-99-pins-architect-verdikt.md) (nur Digest-Achsen). Eine ADR
   braucht dieser Umfang nicht; Versionsreihen haben drei der vier Bezüge
   ([Verdikt zu den Frische-Achsen](../../../reviews/2026-11-29-wave-99-freshness-axes-architect-verdikt.md)).
5. **Hebung der zwei Stände, die ab Einbau `VERALTET` melden** (Frontend `1.7` gegen `1.29`, BuildKit `0.33.1` gegen
   `0.35.1`; Entscheid vom 2026-11-29, „ja“ auf die Empfehlung): `docker/dockerfile` und `moby/buildkit` werden
   **direkt nach `slice-305`** in eigenen kleinen Pin-Commits angehoben, möglichst vor dem nächsten Push. Das ist eine
   freigegebene Ergänzung außerhalb des Slice-Umfangs. BuildKit ist erst mit dem nächsten Release-Lauf belegt.
6. **`distroless` auf Debian 13** (Entscheid vom 2026-11-29, „ja“ auf die Empfehlung): **jetzt nichts tun.** Keine
   Achse meldet die neue Debian-Suite; der Wechsel wäre ein eigener Vorgang mit Folge-ADR.
7. **Bedrohungen T1 bis T3** aus dem
   [Verdikt zu Hygiene, Vertrauensgrenzen und §3.3](../../../reviews/2026-11-30-wave-99-hygiene-trust-rules-architect-verdikt.md)
   (Entscheid vom 2026-11-30, „akzeptieren“): **alle drei akzeptiert**, in einer ADR („d-check traut dem geprüften
   Repository; die Grenze ist der Aufruf“), kein Produktcode. Die ADR gehört zu `slice-302`; der Architect schreibt sie
   als `Proposed`.

**Vor dem nächsten Push:** Das Verdikt aus Entscheid 7 beschreibt T1 bis T3 und ist noch nicht gepusht; die Pläne, die
sie nennen, sind es auch nicht. Das Repository ist öffentlich. Der Auftraggeber ist vor dem Push darauf hinzuweisen.

**Vorgaben des Auftraggebers:** Spec-Arbeit bleibt klein (kleinste tragende Fassung, größere nur benannt). Je Slice
höchstens zwei Review-Runden, eingearbeitet werden nur HIGH und MEDIUM. Es kommt nichts dazu, was nicht freigegeben
ist.

## 2. Trigger (Welle startet)

Regeln dieser Sektion: Baseline-Regelwerk `modul-06-roadmap.md`
§Roadmap-Regeln — ein Trigger ist **beobachtbar** dann, wenn ein *anderer*
Mensch ohne Rückfrage sagen kann, ob er eingetreten ist; ein Datum darf erwähnt
werden, aber nie Trigger sein. Und der **Start**-Trigger ist **kein Ergebnis
dieser Welle**: Steht er in der Slice-Liste unten, ist er falsch platziert.

- [wave-98](wave-98-results.md) ist geschlossen: ihre Ergebnisnotiz liegt unter `done/`.
- Der Auftraggeber hat den Schnitt in §1 freigegeben.
- Am Stand `153885c4`: `in-progress/` trägt nur die Roadmap, `next/` ist leer, `open/` bekommt nur die sechs Slices
  des Eröffnungs-Schnitts (der siebte kam danach dazu, §1). `git rev-list --left-right --count origin/main...HEAD` ergab nach `git fetch` `0 11` (nichts
  nachzuholen; der Push liegt beim Auftraggeber).

## 3. Closure-Trigger (Welle schließt)

Regeln dieser Sektion: Baseline-Regelwerk `modul-06-roadmap.md`
§Wann Arbeit eine Welle braucht — der Trigger muss das *Mehr* gegenüber den
einzelnen Slice-DoDs benennen; kann er das nicht, liegt keine Welle vor.

- Alle sieben Slices sind `done/`.
- `make fullbuild` Exit 0 am Endstand, und noch einmal nach dem Archivieren (dort auch `completeness-check`: die neuen
  Anforderungen aus `slice-304` sind keine Waisen).
- **Das Mehr gegenüber den Slice-DoDs**, gemessen am Endstand:
  - (a) `make selbstpruefung` Exit 0: `make gates` samt Tool-/Versions-Check läuft in einem frischen Klon.
  - (b) In einem Wegwerf-Klon mit echtem `git worktree` unter `.claude/worktrees/`: `make gates` Exit 0, auch mit
    allem, was nach `slice-301` an Gates dazukam.
  - (c) `make blackbox-probe REF=153885c4`: jede Abweichung gehört zu einer benannten Klasse — Hilfe (neue Option),
    `--manual` (geänderter Text von Handbuch und Spezifikation), `--print-config` und `--suggest-config` (Beispiel-Pfade
    aus B2). Jede andere Abweichung ist ein Befund.
  - (d) Die Ergebnisnotiz führt je Zeile A1, A3, A5, A6, A8, A9 bis A20, 4a, 4b, 5b, 7a, 7c, 10a, 10b, B1, B2 der
    Vorlage den Beleg (Datei oder Kommando) oder den benannten Ausgang (etwa A14).
  - (e) Trigger-Audit: die zwei fälligen Trigger aus wave-98 sind beantwortet
    ([ADR-0011](../../adr/0011-digest-pins-build-gate-images.md): `pinsync` über `tools/archive-wave` ohne Befund;
    [ADR-0096](../../adr/0096-agents-md-regel-auslagerung-harness-rules.md): `wc -l AGENTS.md` genannt).
- Closure-Notiz in `wave-99-results.md`, mit den Ausgängen der Register-Einträge, die 3× erreicht haben.

**Plan-Änderung (2026-11-30, Auftraggeber: „so schnell es geht abschließen“):** `slice-304` entfällt in der großen
Fassung ([`MR-084`](../../../../harness/conventions.md#mr-084)). Damit entfallen aus §1 der Tool-/Versions-Check als erster
Schritt von `make gates`, aus diesem Abschnitt der Zusatz „samt Tool-/Versions-Check“ in (a) und die neuen
Anforderungen beim Waisen-Check; die Zeilen A3, A6, A7, A9 bis A20 und 10a der Vorlage bekommen in (d) den Ausgang
*nicht übernommen*. `slice-303` und die Welle-Closure werden ohne getrennte Planner-, Implementer- und
Verifier-Läufe geschlossen, mit einem Review (Entscheid des Auftraggebers).

## 4. Slices in dieser Welle

Regeln dieser Sektion: Baseline-Regelwerk `modul-05-planning-harness.md`
§Lifecycle als State Machine — der Zustand eines Slice ist sein
Lifecycle-Verzeichnis und wird hier **nicht** gespiegelt.

| Slice | Titel | Bezug |
|---|---|---|
| [slice-299](slice-299-pin-digests-and-image-hash.md) | Digests, Image-Hash-Beleg, `tools/archive-wave` (M) | [ADR-0011](../../adr/0011-digest-pins-build-gate-images.md), [ADR-0002](../../adr/0002-distribution-ghcr-image.md), [ADR-0118](../../adr/0118-image-hash-lokaler-beleg-ohne-ci-gate.md) |
| [slice-305](slice-305-digest-freshness-axes.md) | Frische-Achsen für Digest-Pins ohne Leser (M) | [ADR-0011](../../adr/0011-digest-pins-build-gate-images.md), [`SPEC-098`](../../../../spec/specification.md#7-festlegungen-der-harness-werkzeuge), [`SPEC-099`](../../../../spec/specification.md#7-festlegungen-der-harness-werkzeuge) |
| [slice-300](slice-300-version-option.md) | Option `--version` (M) | Kriterium an [`DC-FA-CLI-001`](../../../../spec/lastenheft.md#dc-fa-cli-001--aufruf-und-scan-wurzel) |
| [slice-301](slice-301-worktree-exclude-and-glob-notes.md) | Arbeitsbäume, Handbuch-Satz, Beispiel-Pfade (S) | [`DC-FA-PLAN-001`](../../../../spec/lastenheft.md#dc-fa-plan-001--planning-lifecycle-konsistenz-modul-planning-opt-in), [`MR-025`](../../../../harness/conventions.md#mr-025) |
| [slice-302](slice-302-trust-boundaries.md) | Vertrauensgrenzen in Sicht und Reviewer-Skill (S) | Baseline `modul-04`, `modul-10`; neue ADR (Entscheid 7) |
| [slice-303](slice-303-move-agents-section-3-3.md) | `AGENTS.md` §3.3 auslagern (S) | [ADR-0096](../../adr/0096-agents-md-regel-auslagerung-harness-rules.md) |
| [slice-304](slice-304-environment-promise-and-tool-check.md) | Umgebungs-Zusage und Tool-/Versions-Check (L) | neue Anforderung, neue ADR |

## 5. Abhängigkeiten

Regeln dieser Sektion: Baseline-Regelwerk `modul-06-roadmap.md`
§Roadmap-Struktur: fünf Abschnitte.

- **Reihenfolge:** 299, 305, die zwei Pin-Commits (§1, Entscheid 5), dann 300 bis 304, ein Slice nach dem anderen. 305
  setzt auf die Pins aus 299 auf. 303 muss vor 304 fertig sein; 304 setzt ebenfalls auf die Pins aus 299 auf.
- **Blockiert** nichts. Ein Release (für `--version` und B2 beim Konsumenten) ist ein eigener Vorgang danach.
- **Wird blockiert von:** keiner Welle.

**Stand 2026-11-30:** Bis `bc4b96c5` ist gepusht, der CI-Lauf 46377799929 ist grün. Noch ungelaufen sind der Nachtlauf
mit den neuen Frische-Achsen und `moby/buildkit` v0.35.1 im Release.

**Freigabe des Auftraggebers (2026-11-30):** `slice-301` bis `slice-303` werden ohne Zwischenfragen durchgearbeitet;
**vor `slice-304` wird angehalten.**

**Register-Sichtung zur Eröffnung** (Stand 2026-11-29; Einzelheiten je Slice in dessen §8).
[`BEO-ALL/digest-pin-ohne-frische-achse`](../observations/BEO-ALL/digest-pin-ohne-frische-achse/observation.md) hat zwei
Belege. `slice-299` pinnt weitere Digests, die kein `*-digest`-Target liest; damit erreicht der Eintrag **3×**. Der
Kanon (`modul-06`, Eröffnung Schritt 2) sieht dafür einen eigenen Slice vor, spätestens die Welle-Closure muss dem
Eintrag einen Ausgang geben. Der Slice ist [slice-305](slice-305-digest-freshness-axes.md) (§1, Entscheide 3
und 4). Er meldet den neuen Bau desselben Tags für alle vier Bezüge und die neuere Version für Frontend, BuildKit und
binfmt. Den Ausgang des Eintrags setzt die Welle-Closure.

Die Architect-Fragen zu `slice-299` sind im
[Verdikt](../../../reviews/2026-11-29-wave-99-pins-architect-verdikt.md) beantwortet.
Die Fragen zu `slice-305` (Versionsreihen, Quelle, ADR, Größe) sind im
[Verdikt zu den Frische-Achsen](../../../reviews/2026-11-29-wave-99-freshness-axes-architect-verdikt.md) beantwortet,
seine zwei Fragen an den Auftraggeber durch die Entscheide 5 und 6 (§1).
[ADR-0118](../../adr/0118-image-hash-lokaler-beleg-ohne-ci-gate.md) hat der Auftraggeber am 2026-11-29 angenommen
(`Accepted`); das angekündigte CI-Gate fällt damit.
Die Architect-Fragen zu `slice-300` sind im
[Verdikt zu `--version`](../../../reviews/2026-11-30-wave-99-version-option-architect-verdikt.md) beantwortet:
Kriterium an [`DC-FA-CLI-001`](../../../../spec/lastenheft.md#dc-fa-cli-001--aufruf-und-scan-wurzel), keine ADR.
Zu `slice-301`, `slice-302` und `slice-303` liegt das
[Verdikt zu Hygiene, Vertrauensgrenzen und §3.3](../../../reviews/2026-11-30-wave-99-hygiene-trust-rules-architect-verdikt.md)
vor: Keiner der drei braucht für den Slice eine neue ADR; die Plan-Änderungen stehen in den drei Plänen. Seine Frage an
den Auftraggeber ist durch Entscheid 7 (§1) beantwortet; daraus folgt für `slice-302` die eine ADR.

**Offen vor der Umsetzung:**

| An | Frage | Betrifft |
|---|---|---|
| Architect | ADR für das neue Gate; Ausführungsort und Soll-Quelle des Checks; trifft die neue Anforderung den globalen Ausschluss „Build-Reproduzierbarkeits-Prüfung“ im Lastenheft §5? | 304 |

## 6. Out-of-Scope für diese Welle

Regeln dieser Sektion: Baseline-Regelwerk `modul-06-roadmap.md`
§Wellen-Closure-Prozedur, Eröffnung Schritt 1 — Out-of-Scope gehört zur
Zielsetzung: Was nicht ausdrücklich ausgeschlossen ist, dehnt die Welle, bis
der Closure-Trigger unerreichbar wird.

- Release, Tag, Push, GHCR, Release-Prep (`CHANGELOG.md`, READMEs, Handbuch-Kopf).
- Zeile 7b in beiden Teilen; Zeile 5a (parallele Läufe).
- Die größeren Fassungen, nur benannt: Pin über die Versions-Zeilen
  in `tools/archive-wave` (A8); Tausch der Default-Globs oder mehrere Präfixe (B1); `--suggest-config` erkennt den
  Dateinamen selbst (B2); mehr Angaben in `--version`; Durchsicht aller Bedrohungen je Grenze (4a); Probe im leeren
  Kontext (A14).
- Vertrauensgrenzen des Harness selbst (Prompt-Injection über Repo-Inhalte, Rechte des Agenten, Container).
- Das Mindern von T1 bis T3 in Code oder Lastenheft (§1, Entscheid 7).
- Das CI-Gate auf digest-stabilen Bau, das [ADR-0002](../../adr/0002-distribution-ghcr-image.md) ankündigt — es wird
  nicht gebaut ([ADR-0118](../../adr/0118-image-hash-lokaler-beleg-ohne-ci-gate.md), `Accepted`).
- Der Wechsel von `distroless` auf Debian 13 (§1, Entscheid 6).
- Code-Kommentare, die noch den alten Spezifikations-Namen tragen.

## 7. Closure-Notiz

Regeln dieser Sektion: Baseline-Regelwerk `grundlagen-traceability.md`
§Herkunfts-Anker für Steering-Loop-Regeln — dort die **Ruheort-Regel**: Die
beiden Zeiger unten sind so zu schreiben, wie sie vom Ruheort `done/` auflösen,
nicht vom Schreibort.

Ergebnis: `wave-99-results.md` (Geschwister im Ruheort `done/`, entsteht bei der Closure)
Zähler: [Beobachtungs-Register](../observations/README.md)
