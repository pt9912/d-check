# Trigger-Audit wave-98 — Zweige ADR, Reifestufe, Hard Rule und Lese-Schritt des Registers (Architect)

**Rolle:** Architect (Modul 8, §Rollen-Sequenz für eine Welle, Closure-Schritt 2 und 3b). Rolleninhaber: pt9912.
**Gegenstand:** [wave-98](../plan/planning/done/wave-98/wave-98-baseline-v700.md), Closure-Trigger (e), Range `590dde3d^..HEAD`
(79 Commits, Spitze `afa8828f`).
**Nicht Gegenstand:** Carveouts, die Adaptions-Trigger (`MR-*`), Closure-Trigger (a)–(d), (f), (g).
**Datum:** 2026-11-27.

## Gesamturteil

**Keine Folge-ADR, keine neue Reifestufe, keine Hard-Rule-Zeile fällt.** Zwei ADR-Trigger sind fällig; beide Antworten
stehen schon in der jeweiligen ADR, keiner ist durch diese Welle entstanden. Die 3×-Beobachtung ist `verkörpert`.

## Methode und Grenzen

Die Trigger-Abschnitte aller ADRs, die einen tragen (97, 20 ohne), gegen die Änderung der Welle gelesen; am
Gegenstand nachgemessen, wo die Welle ihn berührt (Konfiguration, Vorlagen und Regelwerk alt gegen neu,
`tools/archive-wave`, die Spezifikation, `AGENTS.md`). `make adr-check RANGE=590dde3d^..HEAD`: 0 Befunde.

**Nicht geprüft:** Zustände außerhalb des Repos (Schwester-Repo, Bibliotheken, Registries, Adopter-Meldungen),
Trigger mit Zeitfenster über Monate, und ob ein **vor** der Welle eingetretener Trigger an einem von ihr unberührten
Gegenstand je beantwortet wurde. Den Image-Inhalt zu [ADR-0011](../plan/adr/0011-digest-pins-build-gate-images.md)
habe ich nicht nachgemessen (Zeile A8 der Vorlage tut das), nur Dateien und Historie.

**Gate-Lage über die Welle:** `.d-check.yml` (fünf datei-skopierte `ignore-refs` nach
[`MR-069`](../../harness/conventions.md#mr-069), ein `codepaths.ignore-refs` nach
[ADR-0025](../plan/adr/0025-codepaths-ignore-refs.md), `planning.waves` nach
[ADR-0117](../plan/adr/0117-wellen-namen-ueber-die-konfiguration.md), Klasse `wave` und `ids`-Pfade nach
[`MR-082`](../../harness/conventions.md#mr-082)), `.d-check.closure.yml` (Glob geweitet), `Makefile` (ein Hilfetext).
Jede Senkung hat ihren Träger.

## Zweig ADR

| ADR | Trigger | Ergebnis |
|---|---|---|
| [ADR-0011](../plan/adr/0011-digest-pins-build-gate-images.md) | Image-Update, Digest mitheben | **fällig.** `tools/archive-wave/Dockerfile` trägt noch den Digest, den die Wurzel mit `d3294836` (2026-09-03, 1.27.0 auf 1.27.1) abgelegt hat; der Aufruf aus der Wurzel übergibt 1.27.4. Die Entscheidung gilt, der Stand weicht ab: **keine Folge-ADR**, die Behebung ist beschlossen (A8, [Vorlage](../plan/planning/baseline-v700-neuerungen.md)) |
| [ADR-0096](../plan/adr/0096-agents-md-regel-auslagerung-harness-rules.md) | `AGENTS.md` nähert sich 400 Zeilen („z. B. 320“) | **fällig, dem Wortlaut nach.** 362 Zeilen (`wc -l`); schon bei der Annahme 355 (`d60f1baf`), die Welle fügt keine Zeile hinzu; die Trigger-Audits unter `docs/reviews/` haben es nicht benannt. Die ADR nennt die zwei Antworten: auslagern (keine neue ADR) oder die Schwelle durch den Auftraggeber anheben. **Empfehlung: auslagern**, Kandidat der Körper von §3.3, als Vorgang der nächsten Welle; bis dahin hält das Gate bei 400 |
| [ADR-0025](../plan/adr/0025-codepaths-ignore-refs.md) | Register wächst stark oder wird missbraucht | nicht fällig: ein exakter Pfad mit Begründung und Grenze am Eintrag |
| ADR-0025 | eine unveränderliche Doku verlinkt einen entfernten Pfad | dem Wortlaut nach eingetreten (fünf ADRs auf den alten Baum), **schon beantwortet**: das verlangte Link-Ventil gibt es (datei-skopiertes `ignore-refs`) und wird genutzt. Keine Folge |
| [ADR-0059](../plan/adr/0059-closure-waechter-weicht-structure-regel.md) | Vorlagen-Bump ändert die Platzhalter-Form | nicht fällig, **mitgeprüft**: `slice.template.md` in `v7.0.0` trägt `<eingetreten:` und `<…>` unverändert |
| [ADR-0016](../plan/adr/0016-adr-immutable-gate.md), [ADR-0024](../plan/adr/0024-vcs-immutable-gate.md) | ADR-Vorlage ändert `## Geschichte` oder die Status-Zeile | nicht fällig: die Vorlage ändert den Spezifikations-Pfad und einen Absatz zu Bedrohungen |
| [ADR-0103](../plan/adr/0103-adr-gate-laesst-pfad-nachzug-durch.md), [ADR-0115](../plan/adr/0115-vcs-folgt-umbenennung.md) | Baseline ändert die Pfad-Nachzug-Ausnahme · Nachzug verschiebt eine ADR-Aussage | nicht fällig: im Diff der Bäume nichts dazu; die Reviews der Welle melden keinen solchen Fall an einer ADR (slice-297 F-2 betrifft [`MR-006`](../../harness/conventions.md#mr-006)) |
| [ADR-0079](../plan/adr/0079-register-deckung-zaehlt-linktext.md), [ADR-0097](../plan/adr/0097-matrix-aussen-adaptionsblock-historie-status-ausnahmen.md), [ADR-0100](../plan/adr/0100-targets-authority-liste.md), [ADR-0101](../plan/adr/0101-targets-authority-disjunkt.md) | der Kanon setzt eine neue Regel oder löst eine Form ab | nicht fällig: `v7.0.0` tut keines davon |
| [ADR-0105](../plan/adr/0105-reviews-liest-done-unterverzeichnisse.md), [ADR-0106](../plan/adr/0106-skip-allows-empty-erklaert-den-ruhezustand.md) | Stub-Marker ändert seine Form | nicht fällig: `stub.go` ändert den Archiv-Namen, nicht die Marker-Zeile |
| ADR-0117 | Produkt-Merkmal entschieden · Bestand umbenannt · Defekt in einer Bestands-Welle | nicht fällig |
| übrige | | kein Anlass aus der Welle |

## Zweig Reifestufe

**Nicht fällig.** `git grep -niE 'bootstrap-aware|hochschalt|reifestufe'` über Makefiles, Konfiguration, `tools/`,
`harness/` und `AGENTS.md` trifft nur die Beschreibung in einem Adaptions-Eintrag, kein Gate mit Stufe. Die
Coverage-Schwelle steht unverändert auf 93.

## Zweig Hard Rule

**Nicht fällig.** `AGENTS.md` ändert Versionsstempel, den Spezifikations-Namen und in §3.7 die Anker-Schreibweise;
kein Auflösungs-Trigger aus §3 oder §5 ist eingetreten (der einzige bedingte, Regel 17, hängt an den Spiegel-Tests,
die die Welle nicht ändert). Die eingebetteten Regeln in `implement-slice.md` sind *permanent*; die Welle bringt kein
Gate, das eine ihrer Klassen jetzt deckt.

## Lese-Schritt: `BEO-ALL/testfall-faehrt-seine-regel-nicht` (3×)

**Ausgang: `verkörpert`**, [`implement-slice.md`](../../.claude/commands/implement-slice.md) Schritt 19, `seit wave-98`,
*permanent*. Geschärft statt neu: kein zusätzlicher Schritt.

- **Schritt 19 trug es nicht.** Er galt „Wächtern“, verlangte die Mutation zu **benennen** und fragte nur, ob sie
  gesehen wurde. Er stand seit `f7944d05` da; die Belege
  [slice-292](../plan/planning/observations/BEO-ALL/testfall-faehrt-seine-regel-nicht/evidence/slice-292.md) und
  [slice-298](../plan/planning/observations/BEO-ALL/testfall-faehrt-seine-regel-nicht/evidence/slice-298.md) sind
  jünger, und beide fand erst der Reviewer durch eigene Mutationen. Schritt 18 trägt nichts davon.
- **Modul 11 §Bewusstes Brechen** ist dieselbe Probe an anderer Stelle: beim Verifier, für DoD-Behauptungen, nach dem
  Review. Der Schritt zieht sie je Testfall zum Schreibenden; Verifier-Pflicht und Baseline bleiben.
- **Ausschreiben vor dem Lauf** (Vorschlag des Planners) reicht nicht: Der Beleg aus slice-298 ist ein ausgeschriebener
  Rot-Satz, der nicht stimmte. Gefahren wird die Mutation.
- **Mitgenommen im selben Schritt:** Gegenprobe und Regressionswächter sind benannt (Lernsignal 1 von slice-298); der
  Verweis auf `AGENTS.md` §3.6 und auf einen Mutations-Sensor entfällt (§3.6 handelt vom Lockern der Gates, einen
  solchen Sensor führt das Repo nicht).
- **Nicht `geplant`:** ein Mutations-Werkzeug wäre ein neues Gate ohne Beleg, dass der Schritt nicht reicht.
- **Akzeptierte Negative:** Ein Testfall, der nur im Plan eines Slice ohne Code steht (slice-291), wird erst beim
  Implementieren fahrbar; bis dahin trägt ihn das Review. Der Bestand wird nicht nachgefahren; der in slice-298
  benannte `TestRunSlice_RejectsWelleSlice` bleibt, wie dort entschieden, ungeschnitten.

## Für die Closure und die nächste Welle

- `wave-98-results.md`, Steering-Loop-Eintrag: Regel · `BEO-ALL/testfall-faehrt-seine-regel-nicht` · Belege slice-291,
  slice-292, slice-298 · liegt in `.claude/commands/implement-slice.md`.
- Trigger-Audit dort: ADR-0011 fällig (Slice zu A8), ADR-0096 fällig (auslagern oder anheben, offen).
- Der Slice zu A8 braucht sein eigenes Architect-Verdikt; die dort gestellte Frage, ob der neue `pinsync`-Pin eine ADR
  braucht, ist hier nicht beantwortet.
