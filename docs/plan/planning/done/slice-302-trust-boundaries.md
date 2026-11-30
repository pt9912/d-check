# Slice slice-302: Vertrauensgrenzen in der Sicht, Prüffrage und Kontext im Reviewer-Skill

**Lifecycle:** Der Zustand dieses Slice ist das Verzeichnis, in dem diese
Datei liegt — eines von `open/`, `next/`, `in-progress/`, `done/`. Er
wechselt nur durch `git mv`, siehe
Baseline-Regelwerk `modul-05-planning-harness.md` §Lifecycle als State Machine.
Übernimmt ein anderer Slice den Gegenstand oder entfällt er, geht diese Datei
aus `open/` oder `next/` nach `done/` — §7 nennt in der Zeile `Gegenstand:`
Kennung oder Grund, die Liefer-Punkte der DoD bleiben leer
(§Ein Slice, dessen Gegenstand ein anderer übernimmt).

**Welle:** [`wave-99-v700-adoption-and-version`](../wave-99-v700-adoption-and-version.md).

**Bezug:** [ADR-0005](../../adr/0005-modul-layout-hexagon-ordner.md) (die Schichten, deren Schnittstellen die Sicht
mit `ARC-*` führt); Baseline-Regelwerk `modul-04-adrs.md` §Bedrohung, Grenze, Ausgang und
`modul-10-review-harness.md`.

**Berührte Spec-Stellen:** `spec/architecture.md`, neuer Abschnitt §6 mit den `ARC-*` aus §1 und §3.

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

**Ziel:** Die Sicht nennt, wo Daten oder Steuerung von außen nach innen kommen, und der Reviewer fragt im Plan- und
Design-Review nach dem Ausgang der Bedrohungen dort.

Grundlage: [Entscheidungsvorlage](../baseline-v700-neuerungen.md), Zeilen 4a, 4b, 7a, 7c („ja“, 2026-11-27). 4b
braucht keine Datei; die Regel gilt über den Baseline-Pin und wird mit 7a abgefragt.

**Ausdrücklich NICHT in diesem Slice:**

- Keine Durchsicht aller Bedrohungen je Grenze — größere Fassung von 4a.
- Kein HIGH-Anker „Sicherheits-Anti-Pattern“ — Zeile 7b „nichts tun“ (2026-11-27), zweite Frage „nicht jetzt“
  (2026-11-29).
- Keine Grenzen des Harness selbst (Prompt-Injection, Rechte des Agenten, Container) — der Baseline-Abschnitt deckt
  sie nicht.
- Keine Bedrohungsliste und kein Register dafür — der Kanon schließt es aus.
- Keine Änderung an §1 bis §5 der Sicht. Der Frische-Marker `Letzte Änderung` wird **nicht** gesetzt: Der Slice hält
  nur die Grenzen gegen den Code, nicht die ganze Sicht.
- Kein Mindern von T1 bis T3 (unten), weder im Produktcode noch im Lastenheft: Der Auftraggeber hat sie akzeptiert.
  Der Slice ändert **keinen Produktcode**.

**Architect-Verdikt** ([Hygiene, Vertrauensgrenzen, §3.3](../../../reviews/2026-11-30-wave-99-hygiene-trust-rules-architect-verdikt.md),
2026-11-30): Für Sicht und Reviewer-Skill braucht es keine ADR; die ADR zu T1 bis T3 folgt aus der Entscheidung unten.
Neue `ARC-*`-Kennungen braucht die Tabelle nicht. Es gibt **fünf** Grenzen:

| Grenze | Außen | Innen | Was kreuzt |
|---|---|---|---|
| [`ARC-001`](../../../../spec/architecture.md#1-komponenten-übersicht) | Aufrufer (Mensch, git-Hook, CI) | CLI | Argumente, Optionen; Commit-Message aus Datei oder Standardeingabe |
| [`ARC-003`](../../../../spec/architecture.md#1-komponenten-übersicht) | geprüftes Repository | Kern | Verzeichnisbaum, Dateinamen, Inhalte, symbolische Links |
| [`ARC-006`](../../../../spec/architecture.md#1-komponenten-übersicht) / [`ARC-008`](../../../../spec/architecture.md#3-externe-abhängigkeiten) | Konfiguration aus dem geprüften Repository | Kern | **Steuerung:** Modulwahl (auch die Netz-Module), Muster, Pfade, URLs |
| [`ARC-004`](../../../../spec/architecture.md#1-komponenten-übersicht) / [`ARC-009`](../../../../spec/architecture.md#3-externe-abhängigkeiten) | fremde Server | Kern | Statuscode, Weiterleitung, Antwort-Inhalt (hinaus gehen URLs aus dem Repository) |
| [`ARC-005`](../../../../spec/architecture.md#1-komponenten-übersicht) / [`ARC-010`](../../../../spec/architecture.md#3-externe-abhängigkeiten) | git-Verzeichnis des geprüften Repositorys | Kern | Commit-Stände, Pfade, Inhalte, Messages |

Ohne eigene Zeile: [`ARC-002`](../../../../spec/architecture.md#1-komponenten-übersicht) (bekommt alles über die Ports), [`ARC-007`](../../../../spec/architecture.md#1-komponenten-übersicht) (nur hinaus), [`ARC-011`](../../../../spec/architecture.md#3-externe-abhängigkeiten) (keine Schnittstelle
zur Laufzeit). Vorbestehende Lücke der Sicht, nur benannt und nicht Gegenstand: Den YAML-Adapter für Workflow-Dateien
führen §1 und §2 nicht; seine Daten kreuzen an [`ARC-003`](../../../../spec/architecture.md#1-komponenten-übersicht).

**Bedrohungen** (vor dem Schreiben gefunden; Beleg im Verdikt; Funde, keine vollständige Liste):

- **T1** ([`ARC-006`](../../../../spec/architecture.md#1-komponenten-übersicht), [`ARC-004`](../../../../spec/architecture.md#1-komponenten-übersicht)): Ein fremdes Repository schaltet in seiner `.d-check.yml` ein Netz-Modul ein und lässt
  `d-check` beliebige, auch interne Adressen aufrufen.
- **T2** ([`ARC-003`](../../../../spec/architecture.md#1-komponenten-übersicht)): Ein symbolischer Link an einem konfigurierten Pfad lässt `d-check` außerhalb der Wurzel lesen;
  Teile des Inhalts stehen in den Befunden.
- **T3** ([`ARC-007`](../../../../spec/architecture.md#1-komponenten-übersicht)): Steuerzeichen aus dem Repository erreichen unverändert Terminal und CI-Protokoll. T3 liegt an
  keiner Grenze der Tabelle und wird nur mitgeführt, damit sie nicht verschwindet.

**Entscheidung des Auftraggebers (2026-11-30, „akzeptieren“):** T1 bis T3 werden **alle akzeptiert**, in **einer** ADR
mit dem Kern „d-check traut dem geprüften Repository; die Grenze ist der Aufruf“. Kein Produktcode. Das ist die
Empfehlung des Architect; seine Begründung und die vorgeschlagenen Re-Evaluierungs-Trigger stehen im
[Verdikt](../../../reviews/2026-11-30-wave-99-hygiene-trust-rules-architect-verdikt.md), Abschnitt *Frage an den
Auftraggeber*. Die ADR schreibt der Architect als `Proposed`. Wann sie `Accepted` wird, ist nicht entschieden.

## 2. Definition of Done

Regeln dieser Sektion: Baseline-Regelwerk `modul-05-planning-harness.md`
§Ziel-Form: Slice — **≤ 3 Liefer-Punkte**; mehr heißt: der Slice ist zu groß und
gehört zurück zur Zerlegung. Gezählt wird nur, was mit dem Umfang wächst — die
Gate-Läufe und die fünf Closure-Pflichten darunter zählen nicht mit.

- [x] **Sicht (zuerst, eigener Commit):** `spec/architecture.md` trägt den Abschnitt *Vertrauensgrenzen und
      Datenflüsse* in der Form der Vorlage (Grenze `ARC-*` · Außen · Innen · Was kreuzt) mit den fünf Grenzen aus §1,
      rund 15 Zeilen, ohne Bedrohungen, ohne Modul-Pfade, ADR-Nummern, Slice- oder Wellen-Kennungen und Daten, ohne
      neue Kennungen. Davor zwei Sätze statt des Regel-Absatzes der Vorlage (er nennt `LH-*`): Eine Grenze liegt, wo
      Daten oder Steuerung von außen nach innen kommen; die Tabelle führt Grenzen, keine Bedrohungen und keinen
      Minderungsstand, und was nur hinausgeht (Bericht, Patch, erzeugtes Gerüst), führt sie nicht.
- [x] **Reviewer-Skill:** (1) Die neue Zeile der Tabelle fragt so, dass „ja“ ein Finding ist: *Nur Plan- und
      Design-Review:* Berührt der Schnitt eine Vertrauensgrenze, und hat dort eine Bedrohung keinen Ausgang? — MEDIUM.
      Auf der zweiten Ebene: Der Befund nennt die Bedrohung beim Namen; „Auflösungs-Trigger: permanent“. (2) Der
      Kontext-Eingang nennt die Sicht, die aktiven ADRs der berührten `ARC-*` und die Slices in `open/`, die sie nennen
      — samt Grenze, mit Kommando statt Zahl: Darüber findet der Reviewer nur ADRs und Slices, die eine `ARC-*` nennen
      (Plan-Änderung in §3). (3) Die Zahl „zwanzig“ in der Überschrift der Prüffragen wird gestrichen (die Tabelle
      hat schon 21 Zeilen): zweimal in `.harness/skills/reviewer.md`, einmal in `.claude/agents/reviewer.md`. Version
      und Datum des Skills hochgezählt.
- [x] **ADR zu T1 bis T3:** Eine ADR akzeptiert alle drei Bedrohungen („d-check traut dem geprüften Repository; die
      Grenze ist der Aufruf“), mit `Schärft:` auf die `ARC-*` und Re-Evaluierungs-Trigger, samt Zeile im
      [ADR-Index](../../adr/README.md). Sie schreibt der Architect; angenommen am 2026-11-30 ([ADR-0119](../../adr/0119-checked-repository-is-trusted.md)).
- [x] `make gates` grün.
- [x] Review durchgeführt, Report unter `docs/reviews/` liegt vor
      (`.harness/skills/reviewer.md`) — Rollenwechsel nach Schritt 8 des
      Minimal Agent Workflow (`AGENTS.md` §6), kein Self-Review (Modul 8).
- [x] Closure-Notiz mit Steering-Loop-Lerneintrag.
- [x] Beobachtungs-Register (`../observations/`) fortgeschrieben — neues Verzeichnis `BEO-<KUERZEL>/<slug>/` oder eine weitere Datei in dessen `evidence/`; **kein Zaehler wird gesetzt**, er folgt aus den Dateien. Keine Beobachtung angefallen ist ebenfalls eine Antwort und wird in §7 notiert.
- [x] Jedes Risiko aus §6 trägt einen Ausgang (eingetreten / entfallen / weiter offen).
- [x] Die drei Paarungen (Anker · Folge-Slice · Register) sind getragen — im Repo **ohne** Wellen-Betrieb hier geprüft, im Repo **mit** Wellen von der nächsten Welle-Closure (auch für Slices ohne Wellen-Zugehörigkeit).

## 3. Plan (vor Code)

Regeln dieser Sektion: Baseline-Regelwerk `grundlagen-bootstrap.md`
§Was ist eine Sub-Area? — diese Liste liefert die **Pfad-Kandidaten** für §8,
nicht die Antwort: Pfad-Berührung ist nicht hinreichend, und eine
Aussagen-Berührung steht hier gar nicht.

| Datei / Komponente | Änderungs-Art | Begründung |
|---|---|---|
| `spec/architecture.md` | update | 4a |
| `.harness/skills/reviewer.md` | update | 7a, 7c |
| `.claude/agents/reviewer.md` | update | die Zahl „zwanzig“ streichen |
| neue ADR unter `docs/plan/adr/`, `docs/plan/adr/README.md` | neu / update | T1 bis T3 akzeptiert (§1); schreibt der Architect (`Proposed`), vor der Closure |

**Plan-Änderung (2026-11-30, Implementer, vor dem Schreiben):**

1. Zeile [`ARC-005`](../../../../spec/architecture.md#1-komponenten-übersicht) der Tabelle nennt in *Was kreuzt* auch die **Index-Stände**: Der VCS-Adapter liest nicht nur
   Commits, sondern auch den git-Index (`grep -n 'Storer.Index' internal/adapter/driven/git/git.go`). Es bleibt bei
   fünf Grenzen. Gezählt am Code: `ls internal/hexagon/port/driven` (vier Ports; der Workflow-Parser bekommt Daten, die
   über den Filesystem-Port gelesen sind) und `grep -rnE 'os\.(Args|Stdin|ReadFile|Getenv|LookupEnv|Environ)' cmd internal
   --include=*.go | grep -v _test.go` (außerhalb der Ports: Argumente, Standardeingabe und die Message-Datei im CLI).
2. Die Grenze des Kontext-Eingangs nennt ein Kommando statt einer Zahl: Seit [ADR-0119](../../adr/0119-checked-repository-is-trusted.md) stimmt „nur [ADR-0112](../../adr/0112-metrics-modul.md) nennt eine
   `ARC-*`“ nicht mehr (`grep -l 'ARC-[0-9]' docs/plan/adr/*.md`).
3. Zeile [`ARC-001`](../../../../spec/architecture.md#1-komponenten-übersicht) nennt auch die
   **Proxy-Umgebungsvariablen** des Aufrufers: Der HTTP-Adapter setzt keinen eigenen Transport
   (`grep -n 'Transport:' internal/adapter/driven/httpcheck/httpcheck.go`, kein Treffer), und am lokal gebauten Image
   geht eine Anfrage des Moduls `external` mit `HTTP_PROXY=http://127.0.0.1:1` an den Proxy (`proxyconnect`,
   `--network none`). Die Suche in Punkt 1 findet das nicht, weil die Standardbibliothek die Variable liest. Andere
   Variablen, die Bibliotheken lesen, sind nicht gemessen.

## 4. Trigger

Regeln dieser Sektion: Baseline-Regelwerk `modul-05-planning-harness.md`
§Trigger je Lifecycle-Übergang und WIP-Limit.

**Start** (`next` → `in-progress`): `slice-301` liegt in `done/`; `in-progress/` trägt keinen Slice.

**Rückführungen:**

- `in-progress` → `next`: Die Tabelle braucht neue `ARC-*`-Kennungen, also eine Änderung an §1 oder §3 der Sicht.
- `in-progress` → `open`: Beim Schreiben fällt eine **weitere** Bedrohung auf (außer T1 bis T3), deren Ausgang eine
  Entscheidung des Auftraggebers braucht. T1 bis T3 sind entschieden (§1); die Entscheidung gilt nur für diese drei.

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

- Beim Schreiben der Tabelle fällt eine Bedrohung auf. — **Ausgang:** *eingetreten*, schon vor Beginn (T1 bis T3,
  §1); Träger ist [ADR-0119](../../adr/0119-checked-repository-is-trusted.md) (`Accepted`).
- Die Tabelle wird als vollständig gelesen, ist es aber nicht. — **Ausgang:** *eingetreten*: Andere
  Umgebungsvariablen, die Bibliotheken lesen, sind nicht gemessen, und der Abschnitt sagt das nicht (Review F-5, LOW,
  nicht eingearbeitet).
- Zusammen machen 4a und 7a jede Bedrohung ohne Ausgang zum Befund. — **Ausgang:** *weiter offen*, die Durchsicht ist
  nicht Teil der Welle.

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

- **Geliefert:** Abschnitt *Vertrauensgrenzen und Datenflüsse* in der Sicht, Prüffrage und Kontext-Eingang im
  Reviewer-Skill, [ADR-0119](../../adr/0119-checked-repository-is-trusted.md) (`Accepted`). Belege:
  [Review](../../../reviews/2026-11-30-slice-302-review.md) (0 HIGH, 4 MEDIUM) und
  [Verifikation](../../../reviews/2026-11-30-slice-302-trust-boundaries-verify.md) (`make gates` Exit 0).
- **Nicht geprüft:** Die Berichtigungen nach Review und Verifikation hat kein Review gesehen. Die ADR wurde vor der
  Sicht committet (V-3). Den Status hat die Hauptsitzung auf ausdrückliche Anweisung des Auftraggebers gesetzt, nach
  einer Abweisung des Auto-Mode-Wächters beim Agenten.
- **Steering-Loop-Eintrag:** **Geschärfte Regel**, gezählt und nicht verkörpert. Eine ADR, die eine Bedrohung
  akzeptiert, sagt, was nicht geschützt ist, und schreibt keine gemessene Schutzanleitung: **weil** jede
  Schutz-Aussage hier eine Korrekturrunde nach sich zog.
- **Befunde ohne Umsetzung:** Review F-5, F-6, F-9; Verifikation V-2, V-3.
- **Beobachtungs-Register (`../observations/`):** `evidence/slice-302.md` bei
  [`BEO-ALL/empfehlung-weitet-anforderung-ueber-den-anlass`](../observations/BEO-ALL/empfehlung-weitet-anforderung-ueber-den-anlass/observation.md).
- **Folge-Slices:** keine.
- **Risiken aus §6:** 1 und 2 *eingetreten*, 3 *weiter offen*.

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

**Vorgelagert — Sub-Area-Wahl prüfen:** berührt ist nur der Default `*` (`spec/architecture.md`, `.harness/skills/`,
`.claude/agents/`, `docs/plan/adr/`).

<!-- d-check:cite .harness/baseline/v7.0.0/regelwerk/modul-05-planning-harness.md:422-422 -->

> **Offene Beobachtungen sichten.** Das

**Vorgelagert — offene Beobachtungen sichten:** Register durchgegangen (Stand 2026-11-30). Treffer:
[`BEO-ALL/grenzen-liste-wird-als-vollstaendig-gelesen`](../observations/BEO-ALL/grenzen-liste-wird-als-vollstaendig-gelesen/observation.md)
(verkörpert, 21×),
[`BEO-ALL/citation-stretched-beyond-scope`](../observations/BEO-ALL/citation-stretched-beyond-scope/observation.md)
(verkörpert, 21×),
[`BEO-ALL/empfehlung-weitet-anforderung-ueber-den-anlass`](../observations/BEO-ALL/empfehlung-weitet-anforderung-ueber-den-anlass/observation.md)
(offen, 2×; kleinste Fassung, siehe §1).

**Vorgelagert — Nachtlauf-Stand lesen** ([`MR-053`](../../../../harness/conventions.md#mr-053)):
`make nightly-state` beim Beanspruchen am 2026-11-30: `upstream-drift` grün (Lauf 2026-11-29T08:12:17Z),
`image-scan` grün (Lauf 2026-11-29T11:59:29Z).

**Modus-Begründungsblock:** alle berührten Sub-Areas GF.
