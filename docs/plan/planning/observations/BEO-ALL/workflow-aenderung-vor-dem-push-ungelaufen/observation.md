# Eine Workflow-Änderung ist beim Abschluss noch auf keinem Runner gelaufen

**Sub-Area:** `*`

Ein Vorgang ändert, was ein Workflow auf einem fremden Runner tut, und schließt vor dem Push. Belegt ist nur, was die
gerufenen Targets auf dem eigenen Rechner liefern. Was erst der Runner mitbringt (Anmeldedaten aus dem Checkout,
Netz, Zeitbudget des Jobs, vorhandene Werkzeuge), ist ungemessen. Bei fail-open-Schritten genügt auch ein grüner Lauf
nicht: Erst die Ausgabe zeigt, ob der Schritt geurteilt oder übersprungen hat.
