# Slice slice-299: Digests für die restlichen Image-Bezüge, Beleg-Datei für den Image-Hash, `tools/archive-wave` baut mit dem genannten Go

**Lifecycle:** Der Zustand dieses Slice ist das Verzeichnis, in dem diese
Datei liegt — eines von `open/`, `next/`, `in-progress/`, `done/`. Er
wechselt nur durch `git mv`, siehe
Baseline-Regelwerk `modul-05-planning-harness.md` §Lifecycle als State Machine.
Übernimmt ein anderer Slice den Gegenstand oder entfällt er, geht diese Datei
aus `open/` oder `next/` nach `done/` — §7 nennt in der Zeile `Gegenstand:`
Kennung oder Grund, die Liefer-Punkte der DoD bleiben leer
(§Ein Slice, dessen Gegenstand ein anderer übernimmt).

**Welle:** [`wave-99-v700-adoption-and-version`](../wave-99-v700-adoption-and-version.md).

**Bezug:** [ADR-0011](../../adr/0011-digest-pins-build-gate-images.md),
[ADR-0002](../../adr/0002-distribution-ghcr-image.md), [ADR-0113](../../adr/0113-pinsync-modul.md),
[ADR-0118](../../adr/0118-image-hash-lokaler-beleg-ohne-ci-gate.md) (`Proposed`),
[`DC-QA-02`](../../../../spec/lastenheft.md#dc-qa-02--determinismus),
[`DC-FA-PSYNC-001`](../../../../spec/lastenheft.md#dc-fa-psync-001--gleichheit-eines-wertes-an-mehreren-stellen-modul-pinsync-opt-in).

**Berührte Spec-Stellen:** —

**Verantwortlich:** pt9912

**Autor:** pt9912. **Datum:** 2026-11-29.

---

## 1. Ziel und Abgrenzung

Regeln dieser Sektion: Baseline-Regelwerk `modul-05-planning-harness.md`
§Ziel-Form: Slice — Schnitt nach Lieferwert, nicht nach Schichten; jeder Slice
ist einzeln lieferbar. **§1 nennt Ziel und Abgrenzung** (Out-of-Scope-Disziplin
des Lastenhefts, auf den Slice-Plan angewandt); die vier Klassen des
Ausschlusses stehen in **eben diesem Abschnitt** des Baseline-Regelwerks,
zusammen mit der Begründungs-Pflicht je Punkt.

**Ziel:** Das BuildKit-Frontend und das Image von `make tidy` tragen einen Digest, der Image-Hash steht in einer Datei,
und `tools/archive-wave` baut mit dem Go, das der Aufruf nennt.

Grundlage: [Entscheidungsvorlage](../baseline-v700-neuerungen.md), Zeilen A1, A5, A8 („ja“, 2026-11-27).

**Ausdrücklich NICHT in diesem Slice:**

- Keine Frische-Achse und kein neues `*-digest`-Target — die Achse gehört dem Folge-Slice
  [slice-305](../open/slice-305-digest-freshness-axes.md); hier entstehen die Pins, der `pinsync`-Pin und die Beleg-Datei.
  Kein neues Gate: A1 nennt als kleinste Antwort nur die Digests.
- Kein Pin über die Versions-Zeilen in `tools/archive-wave` — der `pinsync`-Pin aus A8 hält die Digests gleich, nicht
  die Version zum Digest. Die größere Fassung ist nur benannt; ebenso ein Pin über den `distroless`-Digest oder über
  die zwei `syntax`-Zeilen.
- Kein CI-Gate auf digest-stabilen Bau — es wird nicht gebaut
  ([ADR-0118](../../adr/0118-image-hash-lokaler-beleg-ohne-ci-gate.md) löst die Ankündigung aus
  [ADR-0002](../../adr/0002-distribution-ghcr-image.md) ab, sobald sie `Accepted` ist).

## 2. Definition of Done

Regeln dieser Sektion: Baseline-Regelwerk `modul-05-planning-harness.md`
§Ziel-Form: Slice — **≤ 3 Liefer-Punkte**; mehr heißt: der Slice ist zu groß und
gehört zurück zur Zerlegung. Gezählt wird nur, was mit dem Umfang wächst — die
Gate-Läufe und die fünf Closure-Pflichten darunter zählen nicht mit.

- [ ] **A1:** Die zwei `# syntax=`-Zeilen (`Dockerfile`, `tools/archive-wave/Dockerfile`) tragen
      `docker/dockerfile:1.7@sha256:a57df69d0ea827fb7266491f2813635de6f17269be881f696fbfdf2d83dda33e` (Index-Digest,
      [ADR-0011](../../adr/0011-digest-pins-build-gate-images.md) Entscheidung 3). Die Image-Zeile von `make tidy`
      trägt **denselben** Digest wie die `FROM`-Zeile der Wurzel (`golang:$(GO_VERSION)@sha256:…`). Beide Werte beim
      Umsetzen neu nachsehen. Beleg: `git grep -n '^# syntax='` zeigt zwei Zeilen mit `@sha256:`; `make tidy` läuft und
      ändert nichts.
- [ ] **A5:** `make build` schreibt die Image-ID in `harness/image-hash.txt`; die Datei steht in `.gitignore` und in <!-- d-check:ignore (geplante Datei, noch nicht angelegt) -->
      `.dockerignore` und ist in `harness/README.md` genannt. Belege: Der Inhalt ist gleich
      `docker image inspect d-check:latest --format '{{.Id}}'`; `git status` zeigt die Datei nicht; ein zweiter
      `make build` ohne Änderung übersetzt nichts neu.
- [ ] **A8:** `tools/archive-wave` steht auf Version und Digest der Wurzel (`go.mod` des Werkzeugs bleibt), und
      `.d-check.yml` trägt **einen** `pinsync`-Pin über den Go-Digest mit **drei** Quellen (`Dockerfile`,
      `tools/archive-wave/Dockerfile`, `Makefile`). Beleg: Stehen Pin und Digest an `make tidy`, während
      `tools/archive-wave` noch alt ist, meldet `make doc-check` `pinsync-mismatch`; nach dem Heben 0 Befunde;
      `make archive-wave-test` Exit 0.
- [ ] `make gates` grün.
- [ ] Review durchgeführt, Report unter `docs/reviews/` liegt vor
      (`.harness/skills/reviewer.md`) — Rollenwechsel nach Schritt 8 des
      Minimal Agent Workflow (`AGENTS.md` §6), kein Self-Review (Modul 8).
- [ ] Closure-Notiz mit Steering-Loop-Lerneintrag.
- [ ] Beobachtungs-Register (`../observations/`) fortgeschrieben — neues Verzeichnis `BEO-<KUERZEL>/<slug>/` oder eine weitere Datei in dessen `evidence/`; **kein Zaehler wird gesetzt**, er folgt aus den Dateien. Keine Beobachtung angefallen ist ebenfalls eine Antwort und wird in §7 notiert.
- [ ] Jedes Risiko aus §6 trägt einen Ausgang (eingetreten / entfallen / weiter offen).
- [ ] Die drei Paarungen (Anker · Folge-Slice · Register) sind getragen — im Repo **ohne** Wellen-Betrieb hier geprüft, im Repo **mit** Wellen von der nächsten Welle-Closure (auch für Slices ohne Wellen-Zugehörigkeit).

## 3. Plan (vor Code)

Regeln dieser Sektion: Baseline-Regelwerk `grundlagen-bootstrap.md`
§Was ist eine Sub-Area? — diese Liste liefert die **Pfad-Kandidaten** für §8,
nicht die Antwort: Pfad-Berührung ist nicht hinreichend, und eine
Aussagen-Berührung steht hier gar nicht.

| Datei / Komponente | Änderungs-Art | Begründung |
|---|---|---|
| `Dockerfile`, `tools/archive-wave/Dockerfile` | update | Frontend-Digest; im zweiten dazu Version und Basis-Digest |
| `Makefile`, `tools/archive-wave/Makefile` | update | Digest an `make tidy`; `make build` schreibt die Beleg-Datei (`--iidfile`); Go-Version des Werkzeugs |
| `harness/image-hash.txt` | neu (nicht versioniert) | Beleg-Datei, geschrieben von `make build` ([ADR-0118](../../adr/0118-image-hash-lokaler-beleg-ohne-ci-gate.md)) <!-- d-check:ignore (geplante Datei, noch nicht angelegt) --> |
| `.gitignore` | update | die Beleg-Datei wird nicht versioniert |
| `.dockerignore` | neu | eine Zeile: Die Beleg-Datei bleibt aus dem Build-Kontext, sonst bricht der Layer-Cache <!-- d-check:ignore (geplante Datei, noch nicht angelegt) --> |
| `.d-check.yml` | update | der `pinsync`-Pin mit drei Quellen; auch der Kommentar über dem `pinsync`-Block („nicht die Digests der Basis-Images“), mit Zeiger auf [ADR-0113](../../adr/0113-pinsync-modul.md) und [ADR-0011](../../adr/0011-digest-pins-build-gate-images.md) |
| `harness/sensors/doc-check.md` | update | Grenze 5 („zwei Paare“, ungeprüfte Digests der Basis-Images) ([`MR-025`](../../../../harness/conventions.md#mr-025)) |
| `harness/README.md`, Hilfetext von `make doc-check` | update | Spiegel: Zeile `make doc-check` („die zwei Doppel-Pins“); Nennung der Beleg-Datei mit `d-check:ignore`-Marker (im frischen Klon fehlt sie vor dem ersten Bau) |
| [ADR-0118](../../adr/0118-image-hash-lokaler-beleg-ohne-ci-gate.md), [ADR-Index](../../adr/README.md), `## Geschichte` von [ADR-0002](../../adr/0002-distribution-ghcr-image.md) | update bei der Closure (Architect) | Status auf `Accepted`, Index-Eintrag, eine Zeile in der Geschichte der abgelösten ADR |

Mögliche Regex-Form der Quellen (an Kopien erprobt,
[Architect-Verdikt](../../../reviews/2026-11-29-wave-99-pins-architect-verdikt.md), Frage 2; der Pin-Name ist frei):
`^FROM .*golang:\$\{GO_VERSION\}@(sha256:[0-9a-f]{64})` in beiden `Dockerfile`,
`golang:\$\(GO_VERSION\)@(sha256:[0-9a-f]{64})` im `Makefile` — dort darf genau eine Zeile treffen, auch kein
Kommentar.

**Hingenommen** (aus dem Verdikt): Wer `GO_VERSION` ohne Digest hebt oder beim Aufruf überschreibt, bekommt weiter die
Version des Digests. Das Feld `Schärft:` von [ADR-0011](../../adr/0011-digest-pins-build-gate-images.md) und
`make versions` führen Frontend und `make tidy` weiter nicht.

**Plan-Änderung (2026-11-29, vor dem Code)** — Ergebnis des Spiegel-Greps
([`MR-025`](../../../../harness/conventions.md#mr-025)) über `pinsync`, `Doppel-Pin`, `golang:`, `syntax=` und
`image-hash`:

- **Zusätzlich zur Zeile `Makefile`:** Die Hinweistexte (`ADVICE`) von `make freshness-go` und der Digest-Achsen
  (`image-digest-axis`) nennen für eine Go-Hebung nur den `Dockerfile`. Sie nennen ab jetzt auch
  `tools/archive-wave/Dockerfile` und `make tidy`. Kein neues Target, kein neuer Vergleich.
- **Nennung der Beleg-Datei:** in `harness/README.md` als eigener Absatz unter den Gate-Tabellen, nicht in einer
  Tabellenzeile. Der Hilfetext von `make build` nennt die Datei ebenfalls.
- **Treffer, die unverändert bleiben:** `README.md` und `README.de.md` („paired pins“ / „Doppel-Pins“) — Sache der
  Release-Prep ([`AGENTS.md`](../../../../AGENTS.md) §5 Zeile 17) und damit ein offener Spiegel;
  `spec/lastenheft.md`, Kriterium „Eigener Bestand“ („die zwei Pins“) — die zwei Versions-Pins gibt es weiter, der
  Satz bleibt wahr; [ADR-0113](../../adr/0113-pinsync-modul.md) — immutabel (Verdikt, Frage 1);
  [`MR-081`](../../../../harness/conventions.md#mr-081) — Verlauf; `harness/sensors/runtime-base-digest.md` — Messsatz zu
  `golang:1.27.0`, die Datei gehört [slice-305](../open/slice-305-digest-freshness-axes.md);
  `.github/dependabot.yml` — der Kommentar zu `FROM golang:` bleibt wahr.

**Zählungen zum Pin** (am Code, 2026-11-29):

- Die zwei Ausdrücke treffen je genau eine Zeile in den drei Quellen und sonst keine außerhalb von `docs/` und
  `.harness/`: `git grep -cE '^FROM .*golang:\$\{GO_VERSION\}@(sha256:[0-9a-f]{64})' -- . ':!docs' ':!.harness'` und
  `git grep -cE 'golang:\$\(GO_VERSION\)@(sha256:[0-9a-f]{64})' -- . ':!docs' ':!.harness'`.
- „Drei Werte“ in der Sensor-Datei: `make doc-check` nennt `pinsync: 3 Pin(s) geprüft, 7 Quelle(n) gelesen`.
- Die Liste der nicht verglichenen Digests dort:
  `git grep -nE '@sha256:[0-9a-f]{64}|_DIGEST:-sha256' -- Dockerfile 'tools/*Dockerfile' 'tools/*.sh' .github/workflows a-check.mk Makefile`.

**Plan-Änderung (2026-11-29, beim Beleg zu A5)** — wozu `.dockerignore` gebraucht wird, ist anders als in der
Tabelle und in §6 beschrieben. `docker build --iidfile` entfernt die alte Datei, bevor es den Kontext liest. Ein
zweiter `make build` trifft den Cache deshalb **auch ohne** die Zeile; er belegt sie nicht. Die Zeile wirkt bei
Bauten ohne `--iidfile`: An einem Wegwerf-Klon (`make build`, `make compile`, `make build`, `make compile`) übersetzt
der letzte Lauf ohne die Zeile neu und mit ihr nicht. Zusätzlicher Beleg zu A5 ist deshalb diese Folge. Die
Entscheidung (Datei nicht im Build-Kontext) bleibt. Der Satz in
[ADR-0118](../../adr/0118-image-hash-lokaler-beleg-ohne-ci-gate.md) §Kontext („bei jedem Bau neu übersetzt“) ist für
`make build` so nicht zutreffend — Befund an den Architect, solange die ADR `Proposed` ist.

## 4. Trigger

Regeln dieser Sektion: Baseline-Regelwerk `modul-05-planning-harness.md`
§Trigger je Lifecycle-Übergang und WIP-Limit.

**Start** (`next` → `in-progress`): Das
[Architect-Verdikt](../../../reviews/2026-11-29-wave-99-pins-architect-verdikt.md) liegt vor und beantwortet die drei
Fragen: Der neue Pin braucht keine ADR; der Digest an `make tidy` ist die dritte Quelle desselben Pins; die
Beleg-Datei wird ignoriert, `make build` schreibt sie
([ADR-0118](../../adr/0118-image-hash-lokaler-beleg-ohne-ci-gate.md)). `in-progress/` trägt keinen Slice.

**Rückführungen:**

- `in-progress` → `next`: Der Review passt nicht in eine Sitzung — dann A8 abtrennen.
- `in-progress` → `open`: `make archive-wave-test` wird mit dem neuen Go rot und die Ursache ist nicht in diesem Slice
  zu beheben.

## 5. Closure-Trigger

Regeln dieser Sektion: Baseline-Regelwerk `modul-05-planning-harness.md`
§Closure- und Lerneintrag-Regeln — zwei beobachtbare Kriterien **und** ein
Lerneintrag; ohne ihn ist der Slice nur abgelegt.

DoD vollständig (§2); Review- und Verifikations-Report liegen unter `docs/reviews/`; Closure-Notiz mit Lerneintrag;
der Architect hat [ADR-0118](../../adr/0118-image-hash-lokaler-beleg-ohne-ci-gate.md) auf `Accepted` gesetzt oder der
Auftraggeber hat abgelehnt (§6).
**Vorgabe der Welle:** höchstens zwei Review-Runden, eingearbeitet werden nur HIGH und MEDIUM.

## 6. Risiken und offene Punkte

Regeln dieser Sektion: Baseline-Regelwerk `modul-05-planning-harness.md`
§Offene Risiken werden bei Closure aufgelöst — **jedes** Risiko bekommt genau
**einen** Ausgang, und kein Slice geht nach `done/`, während eines ohne Ausgang
dasteht.

- Den neuen Frontend-Digest liest weder Dependabot noch ein `*-digest`-Target
  ([`BEO-ALL/digest-pin-ohne-frische-achse`](../observations/BEO-ALL/digest-pin-ohne-frische-achse/observation.md),
  zwei Belege; mit diesem Slice drei). Der Digest an `make tidy` hängt über den `pinsync`-Pin an der Wurzel, die
  `make go-base-digest` liest. — **Ausgang:** *eingetreten* → [slice-305](../open/slice-305-digest-freshness-axes.md). Er
  meldet einen neuen Bau desselben Tags, keine neuere Version (dort §1).
- Die Tests von `tools/archive-wave` laufen mit dem neuen Go nicht. Vorab an einer Kopie gemessen: Exit 0
  (Verdikt, M5); im Repo noch zu belegen. — **Ausgang:** *entfallen*, wenn `make archive-wave-test` Exit 0 ist; sonst
  *eingetreten*.
- Nicht gemessen sind ein Bau mit leerem Layer-Cache und der Bau für beide Plattformen. — **Ausgang:** *entfallen*,
  wenn beides gefahren ist; sonst *weiter offen* mit Nennung in §7.
- Eine geschriebene Beleg-Datei macht den Gate-Nachweis ungültig, veraltet mit jedem Commit oder bricht den
  Layer-Cache. Vorab an einer Kopie gemessen: ohne `.dockerignore` übersetzt die Go-Stufe bei jedem Bau neu, mit
  Eintrag trifft der Cache (Verdikt, M8); im Repo noch zu belegen. — **Ausgang:** *entfallen*, wenn nach `make gates`
  der Arbeitsbaum sauber ist, der Stop-Hook nicht blockt und der zweite Bau nichts neu übersetzt; sonst
  *eingetreten*.
- Ein Spiegel der Pin-Zahl bleibt stehen
  ([`BEO-ALL/semantic-change-body-only-edges-stale`](../observations/BEO-ALL/semantic-change-body-only-edges-stale/observation.md)).
  — **Ausgang:** *entfallen*, wenn Review und Verifikation keinen finden; sonst *eingetreten*.

**Offen beim Auftraggeber, kein Risiko:** [ADR-0118](../../adr/0118-image-hash-lokaler-beleg-ohne-ci-gate.md) lässt
das angekündigte CI-Gate fallen. Sie bleibt bis zur Closure `Proposed`; ein Nein ist bis dahin ohne Folge-ADR möglich.

**Vor der Umsetzung mitlesen** (aus [wave-98](../done/wave-98-results.md)): N-1 — die gebundenen Stellen von
[ADR-0011](../../adr/0011-digest-pins-build-gate-images.md) nennen Frontend und `make tidy` nicht; die Zeile A1 ist
kein Verstoß gegen sie. N-2, N-3 — der Digest an `make tidy` ist eine weitere Stelle des Go-Digests; der
`pinsync`-Pin hält sie jetzt. R2-1 — das angekündigte CI-Gate: beantwortet durch
[ADR-0118](../../adr/0118-image-hash-lokaler-beleg-ohne-ci-gate.md). F-12 — siehe §1. Das Trigger-Audit von wave-98
führt [ADR-0011](../../adr/0011-digest-pins-build-gate-images.md) als fällig; A8 ist die Antwort darauf, die ADR ist
bestätigt (Verdikt, Frage 4).

## 7. Closure-Notiz

Regeln dieser Sektion: Baseline-Regelwerk `modul-06-roadmap.md`
§Das Beobachtungs-Register (vorhandene `BEO-<KUERZEL>/<slug>` **zitieren** statt neu
formulieren — sonst zählt das Register zwei Namen getrennt) ·
`grundlagen-traceability.md` §Herkunfts-Anker für Steering-Loop-Regeln (das
Feld `liegt in` steht **nur**, wenn mit diesem Slice wirklich etwas verkörpert
wurde; Feld und Zielort auf **einer** Zeile, Sektionsangabe innerhalb der
Backticks). Ging der Gegenstand an einen anderen Slice oder entfiel er, trägt
diese Sektion die Zeile `Gegenstand:` mit Kennung oder Grund und jedes Risiko
aus §6 seinen Ausgang; die Liefer-Punkte der DoD bleiben leer
(`modul-05-planning-harness.md` §Ein Slice, dessen Gegenstand ein anderer
übernimmt).

*(Wird bei der Closure gefüllt.)*

## 8. Sub-Area-Prüfungen und Modus-Begründung

Regeln dieser Sektion: Baseline-Regelwerk `modul-05-planning-harness.md`
§Ziel-Form: Sub-Area-Modus-Begründung — dort die **zwei vorgelagerten
Schritte** (sie stehen in jedem Slice-Plan, unabhängig von Modus und
Slice-Typ) und die **vier Pflichtkriterien** (Konventionen-Dichte ·
Phase-Reife · Evidenz-/Diskrepanz-Risiko · Reconciliation-Aufwand), vier und
nicht mehr.

**Der Abschnitt selbst entfällt nie.** Die zwei vorgelagerten Prüfungen laufen
in **jedem** Slice-Plan — sie hängen weder am Modus noch am Slice-Typ. Bedingt
ist allein der Modus-Begründungsblock am Ende; deshalb nennt der Titel beide
Hälften.

<!-- d-check:cite .harness/baseline/v7.0.0/regelwerk/modul-05-planning-harness.md:416-417 -->

> **Sub-Area-Wahl prüfen.** Jede Sub-Area, die der Slice als berührt führt,
> muss das Inklusionskriterium erfüllen — drei Achsen, Schwelle ≥ 2

**Vorgelagert — Sub-Area-Wahl prüfen:** berührt ist der Default `*` (`Dockerfile`, `Makefile`,
`tools/archive-wave/`, `.d-check.yml`, `.gitignore`, `.dockerignore`, `harness/`, `docs/plan/adr/`). <!-- d-check:ignore (geplante Datei, noch nicht angelegt) -->
`tools/harness/` bleibt unberührt.

<!-- d-check:cite .harness/baseline/v7.0.0/regelwerk/modul-05-planning-harness.md:422-422 -->

> **Offene Beobachtungen sichten.** Das

**Vorgelagert — offene Beobachtungen sichten:** Register durchgegangen (Stand 2026-11-29, Zähler = Dateien unter
`evidence/`). Treffer:
[`BEO-ALL/digest-pin-ohne-frische-achse`](../observations/BEO-ALL/digest-pin-ohne-frische-achse/observation.md)
(offen, 2×),
[`BEO-ALL/pin-bump-mirrors-ungated`](../observations/BEO-ALL/pin-bump-mirrors-ungated/observation.md) (ohne
formgültigen Ausgang, 8×),
[`BEO-ALL/schwelle-mit-mehreren-traegern-ohne-gleichhalter`](../observations/BEO-ALL/schwelle-mit-mehreren-traegern-ohne-gleichhalter/observation.md)
(offen, 1×),
[`BEO-ALL/semantic-change-body-only-edges-stale`](../observations/BEO-ALL/semantic-change-body-only-edges-stale/observation.md)
(verkörpert, 22×).

**Vorgelagert — Nachtlauf-Stand lesen** ([`MR-053`](../../../../harness/conventions.md#mr-053)):
`make nightly-state` am 2026-11-29: `upstream-drift` grün (Lauf 2026-11-28T08:36:46Z), `image-scan` grün (Lauf
2026-11-28T11:51:06Z). Beim Beanspruchen am 2026-11-29 neu gelesen: dieselben zwei Läufe, beide grün.

**Modus-Begründungsblock:** alle berührten Sub-Areas GF.
