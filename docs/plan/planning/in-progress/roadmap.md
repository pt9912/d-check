# Roadmap

**Format-Regel:** Die Roadmap ist eine Reihenfolge von **Wellen**, keine Reihenfolge von
Terminen (siehe [Baseline-Regelwerk `modul-06-roadmap.md`](../../../../.harness/baseline/v7.0.0/regelwerk/modul-06-roadmap.md)).
Termine erscheinen — falls überhaupt — als Konsequenz der Wellen-Schätzung, nie als
Treiber.

---

## Offene Wellen

Regeln dieser Sektion: Baseline-Regelwerk `modul-06-roadmap.md`
§Roadmap-Struktur (v7.0.0): *Offene Wellen* trägt **zwei unabhängige
Aussagen**. Die **Liste** folgt den Dateien — je offener Welle-Datei ein
Zeiger; Ziel, Trigger und Closure-Kriterien stehen in der Welle-Datei,
nicht hier, das *Geplante Ende* dort ist Schätzung, kein Closure-Kriterium,
und woran gerade gearbeitet wird, sagt das `Welle:`-Feld der Slices in
`in-progress/`. Der deklarierte **Ruhe-Marker** folgt dem Anspruch — er
steht genau dann, wenn `in-progress/` keinen Slice trägt, **zusätzlich**
zur Liste, nicht an ihrer Stelle; beides zugleich ist der Normalfall
direkt nach der Wellen-Eröffnung. Gewächtert ist die Marker-Hälfte in
beide Richtungen (`make planning-check` hält ihn gegen das Verzeichnis);
die Listen-Hälfte misst `wave-drift` als Kennungs-Bijektion (je offener
Welle-Datei ein Zeiger, beidseitig; `waves.mode: many`) — diese Prosa
bleibt deshalb frei von Wellen-Kennungen.

**Mehr-Wellen-Betrieb ist zugelassen** (Roadmap-Entscheid des Auftraggebers,
2026-08-22): unabhängige Stränge — etwa eine Baseline-Hebung neben einer
Produkt-Welle — dürfen gleichzeitig als flache Wellendokumente offen sein; je
Strang ein Zeiger in der Liste, die Bijektion hält beides, und das
`Welle:`-Feld des Slices sagt, wohin er gehört. Eröffnet wird weiterhin nur,
was einen eigenen Closure-Grund hat (Baseline-Regelwerk `modul-06-roadmap.md`
§Wann Arbeit eine Welle braucht) — Parallelität ist Erlaubnis, kein Ziel.


Nichts in Arbeit.

## Nächste Wellen

Regeln dieser Sektion: Baseline-Regelwerk `modul-06-roadmap.md`
§Roadmap-Struktur: fünf Abschnitte, Bullet *Nächste Wellen* — die geordnete
Vorschau: je Zeile Welle, Trigger als beobachtbare Bedingung, wichtigste Slices
und geschätzter Aufwand (S/M/L, kein Termin).

| Welle | Trigger | Wichtigste Slices | Geschätzter Aufwand |
|---|---|---|---|
| — keine — | | | |

## Meilensteine

Regeln dieser Sektion: Baseline-Regelwerk `modul-06-roadmap.md`
§Welle ≠ Meilenstein ≠ Release.

| Meilenstein | Welle(n) | Trigger | Status |
|---|---|---|---|
| — keine — | | | |

Status-Form für den nächsten Eintrag: `offen` oder `erreicht <Datum>` samt Beleg als
auflösbarer Anker (Tag, Workflow-Lauf, Ergebnisnotiz); die Status-Zelle erzählt nicht,
wie es dazu kam. Erreichte Meilensteine gehören **hierher** und nicht ins Drift-Log —
die drei erreichten dieses Repos sind vor dieser Regel aus der Tabelle entfernt worden
und werden nicht rekonstruiert; ihr Beleg ist die Release-Historie.

## Abhängigkeitsgraph

Regeln dieser Sektion: Baseline-Regelwerk `modul-06-roadmap.md`
§Roadmap-Struktur: fünf Abschnitte, Bullet *Nächste Wellen* — die Abhängigkeit steht als
beobachtbare Bedingung in der `Trigger`-Spalte **und** als gerichtete Kante hier; eine
Welle, die ohne fertige Vorgängerin nicht starten kann, ist eine Phantom-Welle.

```mermaid
flowchart LR
    W78["welle-78 - Baseline-Migration v5.6.0 (geschlossen)"]
    W79["welle-79 - Baseline v5.7.0 + Listen-Praedikat (geschlossen)"]
    W78 --> W79
    W80["welle-80 - Struktur-IDs nach Baseline, Umkehr MR-027 (geschlossen)"]
    W79 --> W80
    W81["welle-81 - Baseline v5.9.0, Zustandsfelder (geschlossen)"]
    W82["welle-82 - Config-Flaechen weiten, Release v0.63.0 (geschlossen)"]
    W81 --> W82
    W83["welle-83 - Baseline-Migration v5.11.0, Delta-Audit (geschlossen)"]
    W84["welle-84 - Durchsetzung: Hard Rules und ihre Gates (geschlossen)"]
    W83 --> W84
    W82 --> W83
    W80 --> W81
```

## Abgeschlossene Wellen

Regeln dieser Sektion: Baseline-Regelwerk `modul-06-roadmap.md`
§Roadmap-Struktur: fünf Abschnitte.

| Welle | Abschluss | Closure-Notiz |
|---|---|---|
| wave-99-v700-adoption-and-version | 2026-11-30 | [`wave-99-results.md`](../done/wave-99-results.md) |
| wave-98-baseline-v700 | 2026-11-27 | [`wave-98-results.md`](../done/wave-98-results.md) |
| welle-97-linelength-eingerueckte-tabellen | 2026-11-24 | [`welle-97-results.md`](../done/welle-97-results.md) |
| welle-96-vcs-folgt-umbenennung | 2026-11-24 | [`welle-96-results.md`](../done/welle-96-results.md) |
| welle-95-linelength-modul | 2026-11-23 | [`welle-95-results.md`](../done/welle-95-results.md) |
| welle-94-pinsync-modul | 2026-10-31 | [`welle-94-results.md`](../done/welle-94-results.md) |
| welle-93-metrics-modul | 2026-10-31 | [`welle-93-results.md`](../done/welle-93-results.md) |
| welle-92-namens-slices-und-home-variablen | 2026-10-29 | [`welle-92-results.md`](../done/welle-92-results.md) |
| welle-91-adoption-ai-harness-init | 2026-09-29 | [`welle-91-results.md`](../done/welle-91-results.md) |
| welle-90-eigenstaendige-review-archivierung | 2026-09-04 | [`welle-90-results.md`](../done/welle-90-results.md) |
| welle-89-wellenlose-review-archivierung | 2026-09-04 | [`welle-89-results.md`](../done/welle-89-results.md) |
| welle-88-baseline-v600-migration | 2026-09-04 | [`welle-88-results.md`](../done/welle-88-results.md) |
| welle-86-closure-uebergang-durchsetzen | 2026-09-03 | [`welle-86-results.md`](../done/welle-86-results.md) |
| welle-87-wellen-archivierung | 2026-09-03 | [`welle-87-results.md`](../done/welle-87-results.md) |
| welle-85-baseline-v5120-migration | 2026-08-26 | [`welle-85-results.md`](../done/welle-85-results.md) |
| welle-84-durchsetzung | 2026-08-23 | [`welle-84-results.md`](../done/welle-84-results.md) |
| welle-83-baseline-v5110-migration | 2026-08-23 | [`welle-83-results.md`](../done/welle-83-results.md) |
| welle-82-config-flaechen | 2026-08-23 | [`welle-82-results.md`](../done/welle-82-results.md) |
| welle-81-zustandsfelder | 2026-08-22 | [`welle-81-results.md`](../done/welle-81-results.md) |
| welle-80-struktur-ids | 2026-08-22 | [`welle-80-results.md`](../done/welle-80-results.md) |
| welle-79-zwei-haelften-ein-waechter | 2026-08-21 | [`welle-79-results.md`](../done/welle-79-results.md) |
| welle-78-baseline-v560-migration | 2026-08-21 | [`welle-78-results.md`](../done/welle-78-results.md) |
| welle-77-chronologie-ordnung | 2026-08-21 | [`welle-77-results.md`](../done/welle-77-results.md) |
| welle-76-ortsfeste-verweise | 2026-08-16 | [`welle-76-results.md`](../done/welle-76-results.md) |
| welle-75-wellen-register | 2026-08-16 | [`welle-75-results.md`](../done/welle-75-results.md) |
| welle-74-geteilte-lexik-raender | 2026-08-16 | [`welle-74-results.md`](../done/welle-74-results.md) |
| welle-73-structure-umsetzung | 2026-08-15 | [`welle-73-results.md`](../done/welle-73-results.md) |
| welle-72-closure-semantik | 2026-08-10 | [`welle-72-results.md`](../done/welle-72-results.md) |
| welle-71-closure-konsumenten-paritaet | 2026-08-10 | [`welle-71-results.md`](../done/welle-71-results.md) |
| welle-70-fence-lexik | 2026-08-10 | [`welle-70-results.md`](../done/welle-70-results.md) |
| welle-69-structure-schnitt | 2026-08-09 | [`welle-69-results.md`](../done/welle-69-results.md) |
| welle-68-planning-roadmap-harness | 2026-08-09 | [`welle-68-results.md`](../done/welle-68-results.md) |
| welle-67-baseline-v500-migration | 2026-08-03 | [`welle-67-results.md`](../done/welle-67-results.md) |
| welle-66-release-prep-aufgabenregel | 2026-07-19 | [`welle-66-results.md`](../done/welle-66-results.md) |
| welle-65-handbuch-aufgaben | 2026-07-19 | [`welle-65-results.md`](../done/welle-65-results.md) |
| welle-64-dpin-ergonomie | 2026-07-19 | [`welle-64-results.md`](../done/welle-64-results.md) |
| welle-63-sources | 2026-07-19 | [`welle-63-results.md`](../done/welle-63-results.md) |
| welle-62-zitat-verifikation | 2026-07-18 | [`welle-62-results.md`](../done/welle-62-results.md) |
| welle-61-referenz-ventil-quell-skopus | 2026-07-18 | [`welle-61-results.md`](../done/welle-61-results.md) |
| welle-60 (Kette slice-071/073/075/076) | 2026-07-17 | [`welle-60-results.md`](../done/welle-60-results.md) |

## Historische Trigger-Verschiebungen

Regeln dieser Sektion: Baseline-Regelwerk `modul-06-roadmap.md`
§Roadmap-Struktur: fünf Abschnitte, Bullet *Historische Trigger-Verschiebungen* — das
Drift-Log: **nur Umplanungen** mit Datum, Änderung, Grund — Trigger verschoben,
präzisiert oder ersetzt; Slice oder Welle umgehängt oder neu geschnitten. **Keine**
Schließungen (die stehen im Closure-Log darüber) und **keine** erreichten Meilensteine
(die stehen in der Status-Spalte) — sonst führt diese Tabelle ein zweites Closure-Log,
und zwei Logs driften. Leer heißt starre Roadmap, jede Zeile voll heißt treibende.

| Datum | Was wurde geändert? | Warum? |
|---|---|---|
| 2026-11-30 | **wave-99: slice-304 entfällt in der großen Fassung; Closure-Trigger (a) und (d) angepasst** ([Plan-Änderung in der Welle](../done/wave-99/wave-99-v700-adoption-and-version.md)) | Auftraggeber: Aufwand vor Nutzen; die Abweichung steht in [`MR-084`](../../../../harness/conventions.md#mr-084). |
| 2026-11-27 | **wave-98: Closure-Trigger (g), zweite Hälfte, lässt die vier Slice-Dateien der Welle als neue Dateien unter `done/` zu, gemessen vor dem ersten Closure-Commit** (Freigabe des Auftraggebers 2026-11-27; [Plan-Änderung in der Welle](../done/wave-98/wave-98-baseline-v700.md)) | Der Wortlaut war zusammen mit „alle vier Slices sind `done/`“ nicht erfüllbar, und die Closure legt selbst Dateien unter `done/` ab ([Verifikation](../../../reviews/2026-11-27-wave-98-closure-verify.md), V-1 und V-3). |
| 2026-11-27 | **wave-98: Closure-Trigger (b) um genau eine Datei erweitert und (f) auf ein Zählkommando festgelegt** ([Plan-Änderung in der Welle](../done/wave-98/wave-98-baseline-v700.md)) | Die Entscheidungsvorlage nennt den alten Pin als ihren Gegenstand, entstand nach dem Stand, an dem [`MR-081`](../../../../harness/conventions.md#mr-081) die Menge zählt, und bleibt flach liegen; (f) verwies auf eine Stelle mit zwei Kommandos. |
| 2026-10-29 | **welle-92: Closure-Trigger-Punkt „Beide Issues tragen eine Antwort mit Verweis auf das Ergebnis“ auf die Release-Prep verschoben** (alle übrigen Punkte unverändert erfüllt) | Eine Antwort mit Verweis auf das Ergebnis wäre vor Push, Tag und Release falsch: der Stand liegt nur lokal. Die Antworten an die GitHub-Issues 11 und 12 gehören zur Release-Prep und sind eine Handlung des Auftraggebers. |
| 2026-08-29 | **slice-172 ein zweites Mal zurückgeführt, [slice-178](../done/wellenlos/slice-178-offene-tasks-roh.md) davorgeschnitten** (Entscheid des Auftraggebers, im Lauf): der DoD-Haken-Wächter wartet jetzt auf eine Bedingung, die den **rohen** Abschnittstext liest | Review und Verifikation fanden zwei **stille** Blindstellen: ein einzelner überzähliger Backtick im DoD-Absatz schaltet den Wächter **ganz** ab (gemessen: 1 Befund ⇒ 0 Befunde, Exit 0), und die Bullet-Formen `* [ ]`/`+ [ ]` laufen durch ein `forbid-pattern` auf `- \[ \]` hindurch. Beides ist die Bauform, gegen die welle-86 gebaut ist — ein Wächter, der grün meldet, wo er nichts gesehen hat. Zwei Auswege standen zur Wahl: die Blindstelle benennen und den Wächter stehen lassen, oder die Produkt-Frage zuerst lösen. Gewählt ist die zweite; die Alternative wäre ein benannter Blindfleck in einer **Vorbedingung** gewesen. Die Regel, ihre Adaption und die Zustellung sind zurückgenommen, die Messungen bleiben in slice-172 §2 |
| 2026-08-29 | **slice-172 zurückgeführt, [slice-177](../done/wellenlos/slice-177-structure-hint.md) davorgeschnitten** (Entscheid des Auftraggebers, im Lauf): der DoD-Haken-Sensor von [slice-172](../done/welle-86/slice-172-closure-uebergang-waechtern.md) wartet auf ein neues Feld `structure[].hint`, statt seinen §2 Punkt 4 fallenzulassen | Der Sensor war fertig entworfen und **beidseitig gemessen** (37 Befunde ohne Bestands-Ausnahme, null mit ihr, Positiv-Probe grün), als sein eigener §2 auf eine **Produkt-Grenze** traf: er verlangt eine Meldung, die sagt, *was zu tun ist*, und `structure` kennt keine regel-eigene Meldung — der `--doctor`-Klartext hängt am **Grund-Code**, nicht an der Regel. Zwei Auswege standen zur Wahl: die Grenze benennen und den Punkt in einen Folge-Kandidaten verschieben, oder die Fähigkeit bauen. Gewählt ist die zweite, als **eigener** Slice vor slice-172 — die Fähigkeit gehört jeder `structure`-Regel, nicht nur dieser. Die gemessene Vorarbeit bleibt in slice-172 §2 stehen, damit die nächste Beanspruchung sie nicht wiederholt |
| 2026-08-29 | **slice-168 im Umfang erweitert** (Entscheid des Auftraggebers, im Lauf): zusätzlich zur neunten Bedingung wird die **Konfigurationsform** aller tabellenbezogenen `structure`-Bedingungen umgeformt — eine Klammer `table`, die Zellengrenzen als **Liste je Spalte** ([ADR-0070](../../adr/0070-tabellen-klammer-und-spaltenliste.md)). Das migriert `table-order`/`table-column` aus der **ausgelieferten** [ADR-0057](../../adr/0057-structure-tabellen-monotonie.md) mit; beide ADRs sind jetzt teil-superseded | Der erste echte Konsument zeigte, was die flache Form kostet: vier Spalten desselben Abschnitts brauchten vier Regeln mit viermal wortgleichem `files`/`section`. Das ist heute **einmal** real, aber es ist die Form, die jede künftige Mehrspalten-Zusage erbt — und `cell-max-column` war zusätzlich falsch benannt (er trug `max` im Namen, auch wo nur eine Untergrenze stand; der eigene Bestand belegte es). **Das Zeitfenster gab den Ausschlag:** die Bedingung stand unter `[Unreleased]`, und gemessen führte kein Schwester-Repo einen der Schlüssel — heute eine Korrektur vor der Auslieferung, nach dem Release eine Migration mit Konsumenten. Kein zweiter Slice, weil das WIP-Limit hart ist (Eintrag 2026-07-17) |
| 2026-08-26 | **welle-85 geschlossen; zwei Slices herausgelöst** — [slice-151](../done/wellenlos/slice-151-urteilsfreie-haelfte-voll.md) und [slice-152](../done/wellenlos/slice-152-citations-scharfschalten.md) sind ab jetzt wellenlos | Die drei Closure-Trigger der Welle sind erfüllt: Pin gehoben und in allen Spiegel-Klassen gezählt, alle 16 Adaptionen gefragt, je Kurs-Welle eine Antwort. Die zwei Etappe-C-Slices berühren die Pin-Hebung nicht mehr, und ihre Closure-Bedingung geht nicht über die eigene DoD hinaus — sie in der Welle zu halten hieße, sie für Arbeit offen zu lassen, die ihr Ziel nicht betrifft |
| 2026-08-26 | **Etappe C um C-3 erweitert** — welle-85 §4 um [slice-152](../done/wellenlos/slice-152-citations-scharfschalten.md) nachgeführt | Die Regelfrage aus [slice-150](../done/welle-85/slice-150-pin-gebundene-zitate.md) ist beantwortet, und die Messung dazu fand die mechanische Form **fertig gebaut** (Modul `citations`, seit v0.50.0). Sie läuft heute nicht an: der Direktiven-Scan ist fence-, aber nicht inline-code-bewusst und bricht fail-closed an der eigenen Dokumentation seiner Syntax |
| 2026-08-26 | **Etappe C geschnitten** — welle-85 §4 um [slice-150](../done/welle-85/slice-150-pin-gebundene-zitate.md) (C-1: pin-gebundene Zitate) und [slice-151](../done/wellenlos/slice-151-urteilsfreie-haelfte-voll.md) (C-2: die volle urteilsfreie Hälfte) nachgeführt | Das Delta-Audit der Etappe B liegt vor: vier Kurs-Wellen, vier Antworten. Zwei tragen Handlung — die Klärung zu *Modul-Pfad* bestätigt [`MR-033`](../../../../harness/conventions.md#mr-033) und legt zugleich frei, dass sein **Zitat** der alten Fassung mitgehoben wurde (C-1); die neu benannte urteilsfreie Hälfte reicht weiter als unsere Regel sie prüft (C-2). Zwei sind belegt folgenlos |
| 2026-08-23 | **welle-84 eröffnet** — Durchsetzung: je Hard Rule ein tragender Gate-Lauf oder die Ausweisung als einseitig | Der Kanon nennt eine Hard Rule ohne Feedback-Hälfte **halb durchgesetzt**. Für **drei** der zehn Regeln ist die Einseitigkeit belegt (aus welle-83); für die übrigen ist die Frage offen, nicht beantwortet — niemand hat je Regel für Regel gefragt, welcher Gate-Lauf sie trägt. Den Anlass gab ein Fund beim Sichten der Schwester-Werkzeuge: `tools/harness/fetch-baseline-cache.sh` trägt Integritätsprüfung, Currency-Audit und Content-Drift — und **kein Target, kein Workflow, kein Hook ruft es auf**. Dass der Kurs `v5.11.0` veröffentlicht hatte, hat uns der Auftraggeber gesagt, nicht der dafür gebaute Sensor. Die Produkt-Frage (Freshness als Modul) bleibt ausdrücklich draußen: sie hätte mit einem Release eine eigene Closure-Bedingung, und die gemessene Lage spricht gegen ein vorschnelles Ja — d-check scannt nur Markdown (467 geprüfte Dateien = 467 `.md`), die zwei ungewachten Toolchain-Pins stehen im `Dockerfile` |
| 2026-08-23 | **Etappe C geschnitten** — welle-83 §4 um [slice-130](../done/welle-83/slice-130-lastenheft-historie-form.md) (Historie-Form, Kurs-Welle 90) und [slice-131](../done/welle-83/slice-131-reviewer-skill-waisen.md) (Reviewer-Skill-Waisen, Kurs-Welle 94) ergänzt | Das Delta-Audit liegt vor: je Kurs-Welle 87–94 eine Antwort mit Beleg. **Zwei** Wellen verlangen Handlung, sechs sind belegt folgenlos — der Regelwerks-Diff berührt nur fünf Dateien, und Wellen ohne Diff sind damit nicht vermutet, sondern gemessen folgenlos. Der Vollständigkeits-Zensus aus Kurs-Welle 94 ergab **drei** Fundorte statt des einen bekannten; der dritte ist der Reviewer-Skill und wiegt schwerer als `CLAUDE.md`. Nebenbefund, der die Prüf-Form bestätigt: ein Muster-`grep` meldet für `CLAUDE.md` null Treffer, obwohl dort zwei Waisen stehen — der Kanon nennt die Prüfung deshalb **Prüffrage**, nicht `grep` |
| 2026-08-23 | **slice-127 pausiert** (`in-progress/` → `next/`), zum zweiten Mal am selben Tag zurückgeführt | Auftraggeber-Entscheid: **erst den Konsumenten-CR klären, dann den Slice**. Ein Zensus über sieben Schwester-Repos zeigt, dass die Änderung nicht in einem Repo fällig ist, sondern in sieben — `CLAUDE.md` schwankt dort zwischen **3 und 477 Zeilen**, **vier** tragen eine Hard Rule in einer Datei ohne Rang in der Source Precedence, und das Repo des Kanons selbst praktiziert bereits die Pointer-Form, ohne dass sein Regelwerk sie kennt. Eine Form zu setzen, bevor der Kanon sie kennt, hieße sie siebenmal zu setzen und danach womöglich siebenmal zu korrigieren. Mitkorrigiert: der zuvor geplante `MR-`Eintrag war das falsche Instrument — dieses Repo führt für repo-lokale Hard Rules keine MRs |
| 2026-08-23 | **slice-127 zurückgeführt** (`in-progress/` → `next/`), Implementierung zurückgenommen | Der unabhängige Review hat die **Prämisse** des Slice widerlegt, nicht seine Ausführung: `CLAUDE.md` trug sehr wohl Eigeninhalt. Zwei Aussagen stehen im ganzen Repo nirgends sonst — die **Meldepflicht** bei Quellen-Konflikt (AGENTS.md §1 regelt nur die Präzedenz zwischen *dieser Datei* und einer kanonischen Quelle, nicht zwei kanonische gegeneinander, und verlangt kein Melden) und die Pflicht, **vor** der Implementierung Slice-ID, betroffene Module und auszuführende Gates zu **benennen** (§6.3 verlangt nur, Requirement-/ADR-IDs zu *identifizieren*). Damit ist es kein Kürzungs-, sondern ein **Umzugs**-Slice — genau der Fall, den §6 des Plans als Rückführung vorgesehen hat. Die Zensur „jede Zeile steht schon woanders" war selbst aus dem Anlass gebildet und ist die siebte Instanz von `BEO-ALL/rule-drawn-from-occasion-not-inventory` in dieser Welle |
| 2026-08-23 | **slice-126 in welle-82 nachgeschnitten** (nach der Closure von slice-125, vor dem Wellen-Closure) | Zwei Doku-Befunde derselben Klasse sind erst beim Nachfragen des Auftraggebers aufgefallen und gehören nicht in einen geschlossenen, bereits ausgelieferten Slice: das Ventil-Gefälle zwischen `codepaths.check-lines` und dem parameterlosen Modul `citations` (derselbe Grund-Code, einmal stummschaltbar, einmal nicht — an einer Fixture gemessen) und ein §5-Abschnitt, dessen Überschrift zwei Fähigkeiten nennt, während er sechs Module über 183 Zeilen trägt. Der Zensus über alle dreizehn §5-Abschnitte zeigt genau **einen** solchen Fall — der Befund ist aus dem Bestand gezogen, nicht aus dem Anlass. Die Welle bleibt bis dahin offen; ihre Ergebnisnotiz nimmt die Klasse mit |
| 2026-08-21 | **slice-110 neu geschnitten** beim Öffnen von welle-79 | Beim Öffnen zeigte die Sichtung, dass der Bump und die Produkt-Konsequenz zwei Slices sind statt eines. |
| 2026-08-21 | **Etappe C geschnitten** — welle-78 §4 um [slice-108](../done/welle-78/slice-108-roadmap-offene-wellen.md) (C-1: Roadmap auf §Offene Wellen) und [slice-109](../done/welle-78/slice-109-v560-konventions-nachzuege.md) (C-2…C-6: ID-Schema-Deklaration, Kommentar-Regel-Träger, Kennungs-Anker, Leseordnung, Bestands-Stichprobe) nachgeführt | Der Stufen-Audit ([slice-107](../done/welle-78/slice-107-baseline-v560-delta-audit.md) §9) liegt vor: je Regel eine Antwort über sechs Stufen. **Der größte Befund ist die Roadmap-Form selbst** — v5.5.0 ersetzt §Aktuelle Welle durch §Offene Wellen (derivativ, Marker „Nichts in Arbeit"); das Produkt deckt die neue Form per Config, der Entscheid folgt der Auftraggeber-Linie „Baseline-Default sticht". Konform-Belege ohne Handlung je Zeile (u. a. `.a`-Verfeinerung, TA-7/Hauptzweig, Gate-Obermenge-Nachweis), n.-a.-Belege mit Begründung (Reconciliation/BF, Golden-Set/deterministischer Kern, team-sim, Mehr-Schreiber-Teile). **Wiedervorlage slice-090:** die upstream 5-vs-6-Feld-Drift besteht in v5.6.0 fort (modul-10 fünf Felder, Template sechs) — Upstream-Notiz, keine d-check-Handlung |
| 2026-08-21 | **slice-106 neu geschnitten** beim Öffnen von welle-78 | Beim Öffnen zeigte die Sichtung, dass die Migration in Etappen zerfällt statt in einen Slice. |
| 2026-08-21 | **slice-105 neu geschnitten** beim Öffnen von welle-77 | Beim Öffnen zeigte die Sichtung, dass die Chronologie-Regel als eigener Slice trägt. |
| 2026-08-10 | **[slice-104](../done/welle-72/slice-104-floskel-wortgrenze.md) angelegt** (Change Request des Auftraggebers): der Floskel-Vergleich soll an **Wortgrenzen** statt als Teilstring laufen | Gemessen über die 96 eigenen Closure-Notizen: bei `ok` sind **67 von 68** Treffern Falsch-Positive (68 → 1), `n/a` 2 → 0, `fertig` 3 → 0; mehrwortige Phrasen sind verhaltensgleich (`läuft jetzt` 3 = 3) und die fünf **aktuell** konfigurierten ändern sich nicht — für den eigenen Lauf byte-identisch. Der CR macht damit genau die Phrasen brauchbar, die [slice-093](../done/welle-68/slice-093-closure-note-gate.md) als Teilstring **verwerfen musste**. Nachgemessen und im Slice benannt: Wortgrenzen machen kurze Phrasen brauchbar, nicht automatisch **sicher** (der eine verbleibende `ok`-Treffer ist echt), und RE2s `\w` ist ASCII-only — die Umlaut-Lage ist ein eigener Abnahme-Punkt. **Nicht begonnen** (WIP-Limit; slice-098 in Arbeit); als Wellen-Kandidat mit [slice-094](../done/welle-72/slice-094-closure-zaehl-paritaet.md) gebündelt, weil beide dieselbe Risiko-Klasse tragen |
| 2026-08-02 | **Etappe D neu geordnet**: slice-088 auf **Planning-Layer-Form** umgewidmet (D-1/D-2/D-3/D-4/D-9 statt Doc-Form); Doc-Form (D-8/D-11) → slice-089 | Auslöser: welle-67 lief ohne ihr Baseline-Wellendokument (Nutzer-Hinweis) — Roadmap-Form (D-1), Wellen-Lifecycle (D-2) und Beobachtungs-Register (D-3) sind EIN kohärenter Planning-Layer und gehören zuerst; die laufende Welle wird konform dokumentiert (`welle-67-baseline-v500-migration.md` flach angelegt, `observations.md` als stehendes Register mit `— keine —`). Review-Infrastruktur (D-6/D-7/D-10) → slice-090, Slice-Status (D-5) → slice-091 |
| 2026-07-18 | slice-071 wieder aufgenommen (`open/`→`in-progress/`), welle-60 wieder aktiv | Blocker aufgelöst: die Direktiven-Toleranz aus slice-074 (v0.48.1) lässt den `17. Testarchitektur`-Abschnitt durchlaufen, statt an `architecture.md:913` abzubrechen. WIP-Slot frei (Modul 5), daher `open→next→in-progress` in einem Zug. Der von [ADR-0038](../../adr/0038-trace-cross-consistency.md) Entscheidung 7 geforderte Realdatenbeleg gegen grid-gym ist damit fahrbar |
| 2026-07-17 | slice-074 aus welle-60 zurückgestellt (`in-progress/` → `open/`), Implementierung zurückgenommen; slice-076 in welle-60 nachgenommen | Drei unabhängige Reviews belegten an fünf aufeinanderfolgenden Fassungen dieselbe Klasse, zuletzt einen Stilles-Grün-Pfad (R3-F-1). Der Realdatenbeleg für slice-071 ist damit weiter blockiert — offen ausgewiesen statt still weitergeschoben. slice-076 kam aus dem Spike, den die Rücknahme ausgelöst hat |
| 2026-07-17 | **WIP-Limit wiederhergestellt:** slice-071 `in-progress`→`open` (Blocker), slice-076 `in-progress`→`next`; welle-60 führt nur noch slice-073 in Arbeit. Reihenfolge danach: slice-073 zu Ende (vier offene R1-Befunde + bestätigender Review) → Closure → slice-075 | `in-progress/` trug **drei** Slices gleichzeitig; Modul 5: „WIP-Limit pro Implementer = 1 ist eine harte Größe, kein Vorschlag" und `next→in-progress` verlangt „WIP-Limit frei". Bei slice-076 wurde die Bedingung beim Einplanen schlicht nicht geprüft (`6d60094`); slice-071 war bereits blockiert und hätte nach Modul 5 längst zurückgeführt gehört — beides still, bis der Auftraggeber die Regel einforderte. slice-075 erhält Vorrang vor slice-076, weil er produktiv verdrahtetes `trace.coverage` **verfälscht** (Auftraggeber-Meldung grid-gym), während slice-076 Blindheit ohne Falschaussage ist |
| 2026-06-11 | slice-012-Trigger: „slice-011 done" → „slice-011 **und** slice-013 done" | Der [`DC-QA-04`](../../../../spec/lastenheft.md#dc-qa-04--migrationsabdeckung-der-alt-tools)-Vergleichslauf gegen das erweiterte `docs-check.js` zeigte die Inline-Code-Pfad-Prüfung als Konsolidierungs-Lücke; Change Request [`DC-FA-CODE-001`](../../../../spec/lastenheft.md#dc-fa-code-001--explizite-pfade-in-inline-code-modul-codepaths-opt-in) (Lastenheft 0.3.0) als slice-013 eingeschoben |
