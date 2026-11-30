# Architect-Verdikt — wave-99, Arbeitsbäume, Vertrauensgrenzen, `AGENTS.md` §3.3: Pläne gegen Entscheidungslage

**Rolle:** Architect (Modul 8), frischer Kontext, **vor** der Beanspruchung. Rolleninhaber: pt9912.
**Gegenstand:** die Pläne `slice-301`, `slice-302` und `slice-303` in wave-99, Stand `bc4b96c5`.
**Datum:** 2026-11-30.
**Geändert:** diese Datei und eine Zeile in §Geschichte von
[ADR-0096](../plan/adr/0096-agents-md-regel-auslagerung-harness-rules.md). Kein Code, keine Spec, keine Konfiguration,
kein Harness-Text, kein Plan. Die Plan-Änderungen unten trägt der Planner ein.

Der Name dieser Datei nennt keinen Slice: Sie ist kein Review und soll nicht als Review-Report zählen.

Verdikt-Kürzel (Modul 8, Konflikt-Pfad): **V1** = Entscheidung gilt, Plan hat falsch behauptet oder ausgelassen ·
**E** = Frage beantwortet, kein Konflikt.

## Gesamturteil

| Slice | Urteil | Neue ADR | Vor der Beanspruchung | Frage an den Auftraggeber |
|---|---|---|---|---|
| `slice-301` | trägt, kleine Ergänzungen | **nein** | Plan nachziehen | keine |
| `slice-302` | trägt, Plan lässt etwas aus | **nein** für den Slice | Plan nachziehen | **eine** (drei Bedrohungen ohne Ausgang) |
| `slice-303` | trägt, Kern ist genauer zu fassen | **nein**; Zeile in §Geschichte: **ja, steht** | Plan nachziehen | keine |

Die Reihenfolge 301, 302, 303 bleibt. 302 kann beginnen, bevor die Frage beantwortet ist; schließen kann er erst
danach.

## `slice-301` — Arbeitsbäume, Handbuch-Satz, Beispiel-Pfade

### Brauchen die Ausschlüsse eine ADR ([`AGENTS.md`](../../AGENTS.md) §3.6)? — **E: nein**

Gemessen am 2026-11-30, Wegwerf-Klon von `bc4b96c5`, Image aus `make build` im Klon, Container nacheinander.

**Was die Ausschlüsse heute aus dem Prüfbereich nehmen: nichts.**

- `git ls-files .claude/worktrees` ist leer, im Repo und im Klon.
- Ohne Arbeitsbaum melden `d-check` und das Closure-Profil mit und ohne Ausschluss dieselben Zahlen: 1390 und 1242
  Dateien, je 0 Befunde.

**Was sie mit einem echten `git worktree` unter `.claude/worktrees/w1` wegnehmen: nur die zweite Kopie.**

| Lauf mit Arbeitsbaum | ohne Ausschluss | mit den vier Zeilen |
|---|---|---|
| `make doc-check` | rot, 4055 Befunde, alle unter `.claude/worktrees/` | grün, 1390 Dateien |
| `make a-check` | rot, Dateien der Kopie in keiner Schicht | grün |
| `make semgrep` | **grün**, aber 3146 Dateien (150 mit Go-Regeln) | 1573 Dateien (75 mit Go-Regeln) |
| `make lint`, `make test`, `make coverage-gate` | grün | grün |
| `make workflow-pins`, `make planning-check`, `make gate-consistency`, `make baseline-verify` | grün | grün |
| `make mention-coverage` | grün, 2827 Dateien in der Meldung | grün, 1384 |
| `make verify-closure-notes`, `make completeness-check`, `make review-coverage` | grün | nicht einzeln gefahren |
| `make gates` als Ganzes | nicht als Ganzes gefahren | **Exit 0** |

Die Ausschlüsse sind keine Lockerung im Sinne von §3.6: Es sinkt keine Schwelle, keine Regel wird schwächer, und kein
versionierter Inhalt verlässt den Prüfbereich. Die Baseline verlangt sie
(`v7.0.0` · `regelwerk/modul-05-planning-harness.md` §Lifecycle als State Machine). Keine ADR, auch kein
Adaptions-Eintrag: Es ist keine Abweichung.

**Bedingung des Urteils:** Das Muster ist genau `.claude/worktrees/**` (in `.gitignore`: `.claude/worktrees/`). Ein
weiteres Muster (`.claude/**`, `**/worktrees/**`) nähme versionierte Dateien oder fremde Orte mit und bräuchte ein
neues Urteil.

**Akzeptierte Negative:**

- Eine mit `git add -f` erzwungene Datei unter `.claude/worktrees/` prüfen `d-check` und a-check nicht. Das ist ein
  bewusster Akt an `.gitignore` vorbei.
- `.dockerignore` nennt den Pfad nicht. Die Kopie wandert in den Build-Kontext und kostet Cache, färbt aber kein Gate
  rot (`lint`, `test`, `coverage-gate` oben). Das ist nicht freigegeben und bleibt eine Nennung.

### B1 und B2 — gegen den Gegenstand geprüft

**B1** trägt: Die Kennung ist „das literale Glob-Präfix plus die unmittelbar folgende Ziffernfolge“
([`specification.md`](../../spec/specification.md), Wellen-Mengen, Schritt W2). Gemessen mit `waves.dir` und
`mode: many`, einer Welle `wave-99` ohne Zeiger und einer Register-Zeile `wave-98` ohne Notiz:

| gesetzt | Ergebnis |
|---|---|
| kein Glob | 0 Befunde, Exit 0 |
| nur `glob` oder nur `results-glob` | Exit 2 (Präfixe passen nicht) |
| beide | `wave-drift` und `wave-results-missing`, Exit 1 |

**B2** trägt: Die vier Dateien aus §3 des Plans auf `specification.md` gestellt, je zwei Zeilen; `make test` Exit 0.

### Plan-Änderungen (**V1**, klein)

1. §2, 5b: „vier Zeilen in drei Dateien, Muster genau `.claude/worktrees/**`“. Dazu die zwei Kommentare in
   `.d-check.yml` nachziehen (der Kopplungs-Satz am `citations`-Scope spricht von „beiden“ Ausschlüssen).
2. §2, 5b, Beleg: zusätzlich `make semgrep` im Klon mit derselben Dateizahl wie ohne Arbeitsbaum. Die `.gitignore`-Zeile
   ist nicht nur Ordnung: Sie hält `semgrep` aus der Kopie, und `semgrep` wäre sonst auch bei Fehler der Zeile grün.
3. §2, B1: Der Handbuch-Satz sagt die drei Fälle der Tabelle. Er gehört in den Abschnitt zum Modul `planning`
   (Wellen-Register); dort steht heute keiner der zwei Schlüssel.
4. §6, Risiko 1: Die gefahrenen Targets stehen oben. Nicht gefahren: `image-test`, `bench`, `trace-check`,
   `adr-check`, `blackbox-probe`, `selbstpruefung`.
5. §4 Start: Die ADR-Frage ist beantwortet.

## `slice-302` — Vertrauensgrenzen in Sicht und Reviewer-Skill

### Sprachfreiheit der Sicht ([`AGENTS.md`](../../AGENTS.md) §3.4) — **E**

Erlaubt sind Rollen, `ARC-*` und die Format- und Protokollwörter, die die Sicht schon führt (HTTP, git, YAML,
`.d-check.yml`). Nicht in den Abschnitt gehören Modul-Pfade, ADR-Nummern, Slice- und Wellen-Kennungen und Daten.

Den Regel-Absatz der Vorlage nicht wörtlich übernehmen: Er nennt die Baseline-Form `LH-*`. Zwei Sätze genügen: Eine
Grenze liegt, wo Daten oder Steuerung von außen nach innen kommen; die Tabelle führt Grenzen, keine Bedrohungen und
keinen Minderungsstand, und was nur hinausgeht (Bericht, Patch, erzeugtes Gerüst), führt sie nicht. Der zweite
Halbsatz ist die Grenze des Abschnitts, die Risiko 2 verlangt.

### Welche Grenzen gibt es wirklich? — **E: fünf**

Geprüft gegen §1 und §3 der Sicht und gegen die Adapter und den CLI-Einstieg im Code.

| Grenze | Außen | Innen | Was kreuzt |
|---|---|---|---|
| `ARC-001` | Aufrufer (Mensch, git-Hook, CI) | CLI | Argumente, Optionen; Commit-Message aus Datei oder Standardeingabe |
| `ARC-003` | geprüftes Repository | Kern | Verzeichnisbaum, Dateinamen, Inhalte, symbolische Links |
| `ARC-006` / `ARC-008` | Konfiguration aus dem geprüften Repository | Kern | **Steuerung:** Modulwahl (auch die Netz-Module), Muster, Pfade, URLs |
| `ARC-004` / `ARC-009` | fremde Server | Kern | Statuscode, Weiterleitung, Antwort-Inhalt (hinaus gehen URLs aus dem Repository) |
| `ARC-005` / `ARC-010` | git-Verzeichnis des geprüften Repositorys | Kern | Commit-Stände, Pfade, Inhalte, Messages |

Ohne eigene Zeile: `ARC-002` (bekommt alles über die Ports), `ARC-007` (nur hinaus), `ARC-011` (keine Schnittstelle zur
Laufzeit). Neue Kennungen braucht die Tabelle nicht; die Rückführung nach `next` tritt nicht ein.

**Zwei Hinweise an den Implementierer:**

- **Vorbestehende Lücke der Sicht, nicht Gegenstand:** Workflow-Dateien liest ein eigener YAML-Adapter, den §1 und §2
  nicht führen; `ARC-008` sagt „vollständig im Adapter gekapselt“. Die Daten kreuzen trotzdem an `ARC-003`. Hier nur
  benannt.
- Deshalb den Frische-Marker `Letzte Änderung` der Sicht **nicht** setzen: Der Slice hält nur die Grenzen gegen den
  Code, nicht die ganze Sicht.

### Reviewer-Skill — **V1**

Der Plan trägt. Vier Dinge gehören dazu:

1. Die Tabelle fragt so, dass „ja“ ein Finding ist. Die neue Zeile also: *Nur Plan- und Design-Review:* Berührt der
   Schnitt eine Vertrauensgrenze, und hat dort eine Bedrohung keinen Ausgang? — MEDIUM. Auf der zweiten Ebene: Der
   Befund nennt die Bedrohung beim Namen (sonst fehlt das Versagens-Bild), und „Auflösungs-Trigger: permanent“.
2. Der Kontext-Eingang nennt seine Grenze: Heute nennt nur eine ADR eine `ARC-*`
   ([ADR-0112](../plan/adr/0112-metrics-modul.md); `grep -l "ARC-0"` über `docs/plan/adr/`). Ältere ADRs zeigen auf
   Abschnitte; über die `ARC-*` findet der Reviewer sie nicht.
3. Die Überschrift sagt „zwanzig Prüffragen“, die Tabelle hat schon 21 Zeilen. Beim Hinzufügen die Zahl streichen:
   zweimal in `reviewer.md`, einmal in `.claude/agents/reviewer.md`.
4. Version und Datum des Skills hochzählen (steht schon im Plan).

### Bedrohungen ohne Ausgang — gefunden vor dem Schreiben

Keine Durchsicht aller Grenzen (das ist die größere Fassung). Drei Stellen sind aufgefallen und an Wegwerf-Repos
nachgestellt (`--network none`):

| Nr | Bedrohung | Beleg | Was schon einen Ausgang hat |
|---|---|---|---|
| T1 (`ARC-006`, `ARC-004`) | Ein fremdes Repository schaltet in seiner `.d-check.yml` ein Netz-Modul ein und lässt `d-check` beliebige Adressen aufrufen, auch interne; der Befund zeigt die Antwort. | `modules: [external]` mit Link auf `127.0.0.1`: `d-check` verbindet und meldet den Verbindungsfehler. `--disable external` hält es an. | Netz nur bei aktivem Modul ([`DC-QA-03`](../../spec/lastenheft.md#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)); Größe und Weiterleitungen ([`DC-FA-EXT-001`](../../spec/lastenheft.md#dc-fa-ext-001--externe-links-modul-external-opt-in), [`DC-FA-SRC-001`](../../spec/lastenheft.md#dc-fa-src-001--upstream-content-drift-externer-quellen-modul-sources-opt-in-netz)). Nicht: **wer** aktiviert und **wohin**. |
| T2 (`ARC-003`) | Ein symbolischer Link an einem in der Konfiguration genannten Pfad lässt `d-check` außerhalb der Wurzel lesen; Teile des Inhalts stehen in den Befunden. | `targets.makefiles` als Link auf die Passwort-Datei: ihre Zeilen-Anfänge erscheinen als `gate-undocumented`. | Linkziele, Scan, `--config`, `pinsync` weisen Symlinks ab. [ADR-0113](../plan/adr/0113-pinsync-modul.md) nennt, dass `targets` folgt, akzeptiert es aber nicht als Bedrohung. Andere Leser konfigurierter Pfade: nicht geprüft. |
| T3 (`ARC-007`) | Steuerzeichen aus Repository-Inhalt erreichen unverändert Terminal und CI-Protokoll. | Ein Linkziel mit ESC-Folge steht roh in der Textausgabe; `--json` maskiert sie (`\u001b`). | keiner für die Textausgabe |

T3 liegt an keiner Grenze der Tabelle (die Daten gehen hinaus). Es ist trotzdem eine Bedrohung aus demselben Eingang
und wird hier mitgeführt, damit sie nicht verschwindet.

### Frage an den Auftraggeber

**Welchen Ausgang bekommen T1 bis T3?** Die Baseline verlangt sofort einen
(`v7.0.0` · `regelwerk/modul-04-adrs.md` §Bedrohung, Grenze, Ausgang); die Welle erlaubt nichts Nicht-Freigegebenes.

**Empfehlung: alle drei akzeptieren, in einer ADR.** Kern: „`d-check` traut dem geprüften Repository; die Grenze ist
der Aufruf.“

- Warum: Netz nur mit Netz-Modul, und wer fremden Code prüft, erzwingt `--network none` (die Targets aus `--print-mk`
  tun es) oder `--disable`. Verteilt wird ein Image; im dokumentierten Aufruf ist nur das geprüfte Repository
  eingehängt. Wer Ausgabe maschinell oder aus fremden Quellen liest, nimmt `--json`.
- Re-Evaluierungs-Trigger: ein natives Binary als Auslieferung, weitere Einhängungen im dokumentierten Aufruf, oder ein
  vorgesehener Lauf über fremde Pull Requests mit Netz-Modul oder Geheimnissen.
- Ablauf: Nach dem „ja“ schreibt der Architect die ADR als `Proposed` (mit `Schärft:` auf die `ARC-*`), vor der
  Closure von `slice-302`.

Größer, nur benannt: **mindern** (Netz-Module nur über die Kommandozeile; Symlinks bei allen konfigurierten Pfaden
abweisen; Steuerzeichen maskieren) braucht Lastenheft, Code und Release. **Offen lassen** braucht je einen Slice in
`open/`.

Ich habe die ADR noch nicht geschrieben: Welcher Ausgang gilt, entscheidet der Auftraggeber, und eine Annahme auf
Vorrat wäre nicht freigegeben.

### Plan-Änderungen (**V1**)

1. §2, Sicht: die fünf Grenzen oben; der Abschnitt nennt, dass er Ausgaben nicht führt.
2. §2, Reviewer-Skill: Punkte 1 bis 3 oben.
3. §6, Risiko 1: steht vor Beginn auf *eingetreten* (T1 bis T3), Ausgang nach der Antwort.
4. §4: Die Rückführung „in-progress → open“ gilt nur noch für eine **weitere** Bedrohung. T1 bis T3 halten den Slice
   nicht auf, die Tabelle hängt nicht an der Antwort.
5. §2 Closure: Die Antwort auf die Frage liegt vor (bei „akzeptiert“ als ADR samt Index-Zeile).

## `slice-303` — `AGENTS.md` §3.3 auslagern

### Eine neue ADR? — **E: nein**

Der Trigger von [ADR-0096](../plan/adr/0096-agents-md-regel-auslagerung-harness-rules.md) nennt selbst die zwei
Antworten: eine weitere Regel auslagern oder die Schwelle anheben. Der Auftraggeber hat die erste gewählt (2026-11-29).
Die Entscheidung der ADR gilt unverändert; es wird nichts abgelöst.

**Zeile in §Geschichte: ja. Ich habe sie mit diesem Verdikt angehängt** (Trigger, Entscheid mit Datum, Umsetzung durch
`slice-303`).

### Was bleibt in `AGENTS.md`? — **V1: der Kern ist größer als „die Regel“**

Andere Stellen verlassen sich auf bestimmte Sätze **in §3.3**. Deshalb bleiben:

| bleibt | weil es dort gesucht wird |
|---|---|
| Überschrift im Wortlaut | Anker-Link aus [ADR-0028](../plan/adr/0028-planning-lifecycle-modul.md) |
| zwei Commits, Move-Commit rein; beide Reihenfolgen (Regelfall, auch MR- und Wellen-Move · nach `done/` samt „andere Dateien dürfen mitreisen“) | [ADR-0115](../plan/adr/0115-vcs-folgt-umbenennung.md), `implement-slice.md`, `close-welle.md`, `AGENTS.md` §5 Regel 7, `harness/README.md`, `docs/plan/planning/README.md` |
| die Ausnahme „vollständig ersetzter Inhalt: ein deklarierter Commit“, als ein Satz | `harness/conventions.md`, Zeile MR-059: „§3.3 trägt die Klasse … als einen Satz“ |
| `make planning-check` hält die Kopplung Lifecycle ↔ Ruhe-Marker; die Zerlegung sieht kein Gate | `spec/lastenheft.md` (Modul `planning`, „Kopplung aus dem Agenten-Briefing §3.3“) und `harness/sensors/planning-check.md` |
| Zeiger auf die neue Datei | ADR-0096 |

**Wandert:** die Begründung, die Einzelheiten zu MR- und Wellen-Move (Zwischenstand nie Spitze eines Push, die Lücke
des `pre-commit`-Hooks, MR-013) und die Beispiele und Einzelfälle zur Ausnahme.

Mit dieser Aufteilung bleibt jeder Verweis gültig; **keine** zitierende Datei muss geändert werden. Gesucht mit
`git grep` nach `§3.3`, dem Anker und `AGENTS.md:<Zeile>`; `done/` und `docs/reviews/` bleiben wie sie sind.

### Weitere Nachzüge

- `.harness/skills/reviewer.md`: `d-check:cite AGENTS.md:287-287` neu ankern, **im selben Commit** wie `AGENTS.md`
  (sonst ist `make doc-check` rot). Das ist das einzige Zeilen-Zitat auf `AGENTS.md`. `slice-304` verschiebt es noch
  einmal.
- In der neuen Datei die relativen Links eine Ebene tiefer schreiben (`../conventions.md#mr-013`,
  `../conventions/done/…`); Kopf wie bei den anderen Dateien unter `harness/rules/`.
- Rückführung „in-progress → open“: tritt nicht ein. In `internal/`, `tools/`, `.githooks/` und `.d-check.yml` liest
  nichts den Text von §3.3.

### Plan-Änderungen

1. §2, erster Punkt: die Tabelle „bleibt“ als Maßstab.
2. §2, zweiter Punkt, und §3: Die ADR-Zeile steht schon; für den Slice bleibt das Neu-Ankern.
3. §6, Risiko 1: Schätzung korrigieren. §3.3 hat 42 Zeilen, der Kern braucht rund 18 bis 20; `AGENTS.md` landet bei
   rund **340** (nicht 330), also **über** dem Beispielwert 320 und mit rund 60 Zeilen Reserve unter 400. Das ist eine
   Schätzung; die Zahl misst der Slice.

**Frage an den Auftraggeber:** keine jetzt. Die gemessene Zahl geht laut Risiko 1 bei der Closure an ihn. Empfehlung
dann: nichts weiter verschieben; die Schwelle 400 hält, und `make doc-check` meldet das Überschreiten.

## Grenzen dieses Verdikts

- Die Messungen zu `slice-301` liefen mit einem sauberen Arbeitsbaum auf demselben Commit. Ein Arbeitsbaum mit anderem
  Stand wird vom Ausschluss genauso erfasst, ist aber nicht gemessen.
- T1 bis T3 sind Funde, keine Liste der Bedrohungen.
- Die Verweise auf §3.3 sind über Textmuster gesucht; eine Nennung ohne Nummer und Anker findet das nicht.
