# Welle wave-99 — Übernahmen aus der `v7.0.0`-Sichtung und `--version` — Closure-Notiz

> **Zitier-Form** *(bleibt stehen — Norm, kein Ausfüll-Hinweis).* Dieses
> Artefakt friert ein; was es zitiert, bewegt sich weiter. Deshalb: **Kennung,
> nicht Adresse** — `slice-<Kennung>` statt seines Lifecycle-Pfads, `make <target>`
> statt eines Links auf die Sensor-Datei, eine Baseline-Stelle als
> `v<X.Y.Z>` · `regelwerk/<datei>.md` §<Abschnitt> statt als Link
> (Baseline-Regelwerk `grundlagen-harness-dateien.md` §harness/README.md als
> Einstiegspunkt — beim Ausfüllen mit dem adoptierten Tag schreiben).

**Welle:** wave-99-v700-adoption-and-version
**Abschluss:** 2026-11-30
**Verantwortlich:** pt9912

## Was wurde geliefert?

Regeln dieser Sektion: Baseline-Regelwerk `modul-06-roadmap.md`
§Wellen-Closure-Prozedur, Schritt 3.

- Digests am BuildKit-Frontend und an `make tidy`, Go-Digest in `tools/archive-wave` samt `pinsync`-Pin,
  `harness/image-hash.txt` (slice-299, [ADR-0118](../../adr/0118-image-hash-lokaler-beleg-ohne-ci-gate.md)).
- Meldende Digest- und Versions-Achsen (slice-305); Frontend und `moby/buildkit` danach angehoben.
- `d-check --version` (slice-300, [`DC-FA-CLI-001`](../../../../spec/lastenheft.md#dc-fa-cli-001--aufruf-und-scan-wurzel)).
- Arbeitsbäume vom Prüfbereich ausgenommen, Handbuch-Satz zu `wave-<NN>`, Beispiel-Pfade `spec/specification.md`
  (slice-301).
- Vertrauensgrenzen in der Sicht, Prüffrage im Reviewer-Skill, [ADR-0119](../../adr/0119-checked-repository-is-trusted.md) (slice-302).
- `AGENTS.md` §3.3 ausgelagert, [`MR-084`](../../../../harness/conventions.md#mr-084), Hinweis im Handbuch zu Repositorys, denen man nicht traut (slice-303).
- **Nicht geliefert:** Umgebungs-Zusage im Lastenheft und Tool-/Versions-Check (slice-304, Gegenstand entfällt).

### Je Zeile der Vorlage (`baseline-v700-neuerungen`)

| Zeile | Beleg oder Ausgang |
|---|---|
| A1 | `syntax`-Zeilen beider Dockerfiles, `make tidy` |
| A3, A6, A7 | nicht übernommen: [`MR-084`](../../../../harness/conventions.md#mr-084) |
| A5 | `make build` schreibt `harness/image-hash.txt`; [ADR-0118](../../adr/0118-image-hash-lokaler-beleg-ohne-ci-gate.md) |
| A8 | `pinsync`-Pin in `.d-check.yml` |
| A9 bis A20 | nicht übernommen: [`MR-084`](../../../../harness/conventions.md#mr-084) |
| 4a | `spec/architecture.md` §6 |
| 4b | gilt über den Baseline-Pin |
| 5b | `.d-check.yml`, `.a-check.yml`, `.gitignore` |
| 7a, 7c | `.harness/skills/reviewer.md` |
| 10a | nicht übernommen: es gibt keinen Check |
| 10b | `AGENTS.md` §3.1 |
| B1 | Benutzerhandbuch, Modul `planning` |
| B2 | Vorlage, Vorschlag, Spezifikation, Handbuch |

## Was hat funktioniert?

Regeln dieser Sektion: Baseline-Regelwerk `modul-06-roadmap.md`
§Wellen-Closure-Prozedur, Schritt 3.

- Review und Verifikation fanden Aussagen, die mehr zusagten als das Programm hält (slice-300, slice-302, slice-305).

## Was ging anders als geplant?

Regeln dieser Sektion: Baseline-Regelwerk `modul-06-roadmap.md`
§Wellen-Closure-Prozedur, Schritt 3.

- **Der Aufwand stand nicht im Verhältnis zum Auftrag**; der Auftraggeber hat es beanstandet. Konsequenz: slice-304
  entfällt, slice-303 und die Closure liefen ohne getrennte Planner-, Implementer- und Verifier-Läufe, mit einem
  Review. Geschrieben und geschlossen hat dort derselbe Kontext.
- **Nicht geprüft:** Die Einarbeitung der letzten zwei Review-Befunde, die Register-Ausgänge, die vier Regel-Zusätze
  und diese Notiz hat kein Review gesehen. Das Trigger-Audit lief ohne Architect.
- Die ADR-Annahme hat der Auto-Mode-Wächter beim Agenten abgewiesen; die Hauptsitzung hat sie auf ausdrückliche
  Anweisung gesetzt (slice-302).

## Steering-Loop-Einträge

Regeln dieser Sektion: Baseline-Regelwerk `modul-06-roadmap.md`
§Wellen-Closure-Prozedur, Schritt 3 · `grundlagen-traceability.md` §Herkunfts-Anker.

- **Sensor** ergänzt: Digest- und Versions-Achsen für Pins ohne Leser — liegt in `Makefile:frontend-digest`.
  Auslöser: `BEO-ALL/digest-pin-ohne-frische-achse` (4×). Grenze: eine neue Debian-Suite bei `distroless` meldet
  keine Achse.
- **Guide** ergänzt: Zugesagte Randfälle bekommen einen Test oder die Zusage wird gestrichen — liegt in `.claude/commands/implement-slice.md`.
  Auslöser: `BEO-ALL/spec-randbedingung-ohne-test` (4×).
- **Guide** ergänzt: vor der Bestätigung kleinste Fassung und Zahl der Läufe nennen — liegt in `.claude/commands/plan-welle.md`.
  Auslöser: `BEO-ALL/empfehlung-weitet-anforderung-ueber-den-anlass` (3×).
- **Guide** ergänzt: *eingetreten* braucht eine Folge-Kennung oder den Satz, dass es keine gibt — liegt in `.claude/commands/close-welle.md`.
  Auslöser: `BEO-ALL/eingetreten-ohne-folge-kennung` (5×).
- **Spec-Lücke** aus wave-98 (Umgebungs-Zusage): nicht geschlossen, als Abweichung geführt in [`MR-084`](../../../../harness/conventions.md#mr-084).

## Beobachtungs-Register (Zeiger)

Regeln dieser Sektion: Baseline-Regelwerk `modul-06-roadmap.md`
§Das Beobachtungs-Register.

Der Zähler steht in [`../observations/`](../observations/).

## Folge-Slices

Regeln dieser Sektion: Baseline-Regelwerk `modul-06-roadmap.md`
§Wellen-Closure-Prozedur, Schritt 3.

- Keine.

## Trigger-Audit

- [ADR-0011](../../adr/0011-digest-pins-build-gate-images.md): beantwortet, `pinsync` über `tools/archive-wave` ohne Befund.
- [ADR-0096](../../adr/0096-agents-md-regel-auslagerung-harness-rules.md): `AGENTS.md` hat 344 Zeilen, über dem Beispielwert 320 und unter der Schwelle 400. Keine weitere
  Auslagerung beschlossen.
- Carveouts: keine offenen. Hard Rules: keine Auflösung. Weitere ADR-Trigger wurden nicht einzeln durchgegangen.

## Offen beim Auftraggeber

- **Release-Prep:** `CHANGELOG.md` nennt `--version` und die Vorschlags-Pfade `spec/specification.md` (ein Repo mit
  `spezifikation.md` bekommt mit dem neuen Vorschlag keinen Befund und keinen Hinweis); READMEs sagen noch
  „paired pins“ bzw. „Doppel-Pins“.
- **Nach dem Push:** Im ersten Nachtlauf zeigen die neuen Versions-Schritte `ok` oder `VERALTET`, nicht `SKIP`.
  `moby/buildkit` v0.35.1 belegt erst der nächste Release.
- **Vor dem Push:** Verdikt, Reports und [ADR-0119](../../adr/0119-checked-repository-is-trusted.md) beschreiben Schwachstellen öffentlich.
- Ob `d-check` Symlinks und `..`-Pfade aus dem Repository heraus selbst sperrt, ist nicht entschieden.

## Verifikation

Regeln dieser Sektion: Baseline-Regelwerk `modul-06-roadmap.md`
§Wellen-Closure-Prozedur, Schritt 1.

Stand `c82cd4dd`:

- `make fullbuild` Exit 0, Image-Hash `sha256:19142539e5e121f2517aebc03bb6a5b6282a99911d70ce72eaa63e64d7e6a86c`,
  58 Anforderungen, 0 Waisen, Bench-Median 967 ms.
- `make selbstpruefung` Exit 0.
- `make gates` Exit 0 in einem Wegwerf-Klon mit echtem Arbeitsbaum unter `.claude/worktrees/`.
- `make blackbox-probe REF=153885c4`: byte-identisch über 20 Vergleiche. Hilfe, `--manual`, `--print-config` und
  `--suggest-config` deckt die Probe nicht ab.
- Nach dem Archivieren: `make fullbuild` Exit 0, Image-Hash
  `sha256:0eefa36ac027e9cbd8f9337fab187b037ba9a072b6378e1606cb44cf60e0260f`, 58 Anforderungen, 0 Waisen.
- Paarungen: die vier Zielorte tragen `seit wave-99`; kein Folge-Slice genannt; die vier Register-Verzeichnisse
  führen Belege.
