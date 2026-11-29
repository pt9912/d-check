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
[`DC-QA-02`](../../../../spec/lastenheft.md#dc-qa-02--determinismus),
[`DC-FA-PSYNC-001`](../../../../spec/lastenheft.md#dc-fa-psync-001--gleichheit-eines-wertes-an-mehreren-stellen-modul-pinsync-opt-in).

**Berührte Spec-Stellen:** —

**Verantwortlich:** —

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

- Keine Frische-Achse für die neuen Digests und kein neues Gate — A1 nennt als kleinste Antwort nur die Digests.
- Kein Pin über die Versions-Zeilen in `tools/archive-wave` — der Pin aus A8 hält die zwei Digests gleich, nicht den
  Tag zum Digest. Die größere Fassung ist nur benannt.
- Kein CI-Gate auf digest-stabilen Bau — [ADR-0002](../../adr/0002-distribution-ghcr-image.md) kündigt es an, A5 löst
  es nicht ein.

## 2. Definition of Done

Regeln dieser Sektion: Baseline-Regelwerk `modul-05-planning-harness.md`
§Ziel-Form: Slice — **≤ 3 Liefer-Punkte**; mehr heißt: der Slice ist zu groß und
gehört zurück zur Zerlegung. Gezählt wird nur, was mit dem Umfang wächst — die
Gate-Läufe und die fünf Closure-Pflichten darunter zählen nicht mit.

- [ ] **A1:** Die zwei `# syntax=`-Zeilen (`Dockerfile`, `tools/archive-wave/Dockerfile`) und die Image-Zeile von
      `make tidy` tragen den Index-Digest ([ADR-0011](../../adr/0011-digest-pins-build-gate-images.md) Entscheidung 3).
      Beleg: `git grep -n '^# syntax='` zeigt zwei Zeilen mit `@sha256:`; `make tidy` läuft und ändert nichts.
- [ ] **A5:** `harness/image-hash.txt` wird beim Bau geschrieben und in `harness/README.md` genannt. Beleg: Der Inhalt <!-- d-check:ignore (geplante Datei, noch nicht angelegt) -->
      ist gleich `docker image inspect d-check:latest --format '{{.Id}}'`.
- [ ] **A8:** `tools/archive-wave` steht auf Version und Digest der Wurzel, und `.d-check.yml` trägt einen
      `pinsync`-Pin über die zwei Basis-Digests. Beleg: Mit dem Pin und dem alten Stand meldet `make doc-check`
      `pinsync-mismatch`, nach dem Heben nichts; `make archive-wave-test` Exit 0.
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
| `Makefile`, `tools/archive-wave/Makefile` | update | Digest an `make tidy`; Schreiben der Beleg-Datei; Go-Version des Werkzeugs |
| `harness/image-hash.txt`, ggf. `.gitignore` | neu | Beleg-Datei; ob committet oder ignoriert, sagt das Architect-Verdikt <!-- d-check:ignore (geplante Datei, noch nicht angelegt) --> |
| `.d-check.yml` | update | dritter `pinsync`-Pin |
| `harness/README.md`, `harness/sensors/doc-check.md`, Hilfetext von `make doc-check` | update | Spiegel: sie nennen heute zwei Doppel-Pins ([`MR-025`](../../../../harness/conventions.md#mr-025)); Nennung der Beleg-Datei |

## 4. Trigger

Regeln dieser Sektion: Baseline-Regelwerk `modul-05-planning-harness.md`
§Trigger je Lifecycle-Übergang und WIP-Limit.

**Start** (`next` → `in-progress`): Das Architect-Verdikt liegt unter `docs/reviews/` und beantwortet: Braucht der
neue Pin eine ADR? Kommt der Digest an `make tidy` als dritte Quelle in denselben Pin? Wird die Beleg-Datei committet
oder ignoriert, und welches Target schreibt sie? `in-progress/` trägt keinen Slice.

**Rückführungen:**

- `in-progress` → `next`: Der Review passt nicht in eine Sitzung — dann A8 abtrennen.
- `in-progress` → `open`: `make archive-wave-test` wird mit dem neuen Go rot und die Ursache ist nicht in diesem Slice
  zu beheben.

## 5. Closure-Trigger

Regeln dieser Sektion: Baseline-Regelwerk `modul-05-planning-harness.md`
§Closure- und Lerneintrag-Regeln — zwei beobachtbare Kriterien **und** ein
Lerneintrag; ohne ihn ist der Slice nur abgelegt.

DoD vollständig (§2); Review- und Verifikations-Report liegen unter `docs/reviews/`; Closure-Notiz mit Lerneintrag.
**Vorgabe der Welle:** höchstens zwei Review-Runden, eingearbeitet werden nur HIGH und MEDIUM.

## 6. Risiken und offene Punkte

Regeln dieser Sektion: Baseline-Regelwerk `modul-05-planning-harness.md`
§Offene Risiken werden bei Closure aufgelöst — **jedes** Risiko bekommt genau
**einen** Ausgang, und kein Slice geht nach `done/`, während eines ohne Ausgang
dasteht.

- Die Digests an Frontend und `make tidy` liest weder Dependabot noch ein `*-digest`-Target
  ([`BEO-ALL/digest-pin-ohne-frische-achse`](../observations/BEO-ALL/digest-pin-ohne-frische-achse/observation.md),
  zwei Belege; mit diesem Slice drei). — **Ausgang:** *weiter offen* → Register; den Ausgang bei 3× klärt der
  Auftraggeber.
- Die Tests von `tools/archive-wave` laufen mit dem neuen Go nicht — nicht gemessen. — **Ausgang:** *entfallen*, wenn
  `make archive-wave-test` Exit 0 ist; sonst *eingetreten*.
- Nicht gemessen sind ein Bau mit leerem Layer-Cache und der Bau für beide Plattformen. — **Ausgang:** *entfallen*,
  wenn beides gefahren ist; sonst *weiter offen* mit Nennung in §7.
- Eine geschriebene Beleg-Datei macht den Gate-Nachweis ungültig oder veraltet mit jedem Commit. — **Ausgang:**
  *entfallen*, wenn nach `make gates` der Arbeitsbaum sauber ist und der Stop-Hook nicht blockt; sonst *eingetreten*.
- Ein Spiegel der Pin-Zahl bleibt stehen
  ([`BEO-ALL/semantic-change-body-only-edges-stale`](../observations/BEO-ALL/semantic-change-body-only-edges-stale/observation.md)).
  — **Ausgang:** *entfallen*, wenn Review und Verifikation keinen finden; sonst *eingetreten*.

**Vor der Umsetzung mitlesen** (aus [wave-98](../done/wave-98-results.md)): N-1 — die gebundenen Stellen von
[ADR-0011](../../adr/0011-digest-pins-build-gate-images.md) nennen Frontend und `make tidy` nicht; die Zeile A1 ist
kein Verstoß gegen sie. N-2, N-3 — der Digest an `make tidy` ist eine weitere, unbewachte Stelle des Go-Digests.
R2-1 — das angekündigte CI-Gate bleibt offen. F-12 — siehe §1. Das Trigger-Audit von wave-98 führt
[ADR-0011](../../adr/0011-digest-pins-build-gate-images.md) als fällig; A8 ist die Antwort darauf.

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
`tools/archive-wave/`, `.d-check.yml`, `harness/`). `tools/harness/` bleibt unberührt.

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
2026-11-28T11:51:06Z). Beim Beanspruchen neu lesen.

**Modus-Begründungsblock:** alle berührten Sub-Areas GF.
