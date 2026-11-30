# git mv und Inhaltsänderung — Begründung, Einzelheiten, Beispiele

Ausgelagerter Körper zu `AGENTS.md` §3.3. Die Regel selbst (zwei Commits, beide
Reihenfolgen, die Ausnahme) steht dort; diese Datei trägt, was zum Nachschlagen
ist — Auslagerungs-Muster aus
[ADR-0096](../../docs/plan/adr/0096-agents-md-regel-auslagerung-harness-rules.md).

## Begründung

Ohne die Trennung fällt die Rename-Detection unter die
50%-Similarity-Schwelle und `git log --follow` wird unzuverlässig.

## Lifecycle-Übergang nach `done/`

Die Closure-Notiz ist die Bedingung für `done/`, nicht ihre Folge. Deshalb kommt
hier der Inhalt zuerst und der reine `git mv` danach.

## MR- und Wellen-Lifecycle-Move

`conventions/` → `conventions/done/` und flaches Wellendokument → `done/` sind
der **Regelfall**: reiner `git mv` zuerst — die relativen Verweise der bewegten
Datei lösen für den Moment nicht mehr auf, was Kanon ausdrücklich zulässt,
solange dieser Zwischenstand nicht die Spitze eines Push wird —, dann die
Link-Tiefen-Korrektur als eigener Commit.

Der lokale `pre-commit`-Hook prüft den **Arbeitsbaum**, nicht den git-Diff des
jeweiligen Commits: ein Zwei-Commit-Vorgang, dessen Korrektur bereits im
Arbeitsbaum vorliegt, bevor der reine Move committet wird, passiert ihn, obwohl
der Move-Commit für sich genommen inkonsistent bleibt.
[`MR-013`](../conventions.md#mr-013) ist vollständig aufgelöst
([`conventions/done/`](../conventions/done/MR-013-lifecycle-move-buendelung.md)).

## Wo die Zerlegung nichts schützt, greift sie nicht

Ersetzt ein Stub den Volltext einer Datei im selben Akt vollständig, der sie
verschiebt — kein Zwischenzustand mit unverändertem Inhalt (Wellen-/Slice-/
Review-Archiv-Stub-Moves, die einmalige Register-Formatmigration) —, bleibt es
bewusst bei **einem** deklarierten Commit; git zeigt reine `D`/`A`-Paare, keine
Renames. Einzelfälle im Konventionsspeicher (`harness/conventions/done/`).
