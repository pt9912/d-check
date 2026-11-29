# Eine Änderung an Bau-Eingaben ist nur mit lokal vorhandenen Images belegt

**Sub-Area:** `*`

Ein Vorgang ändert, was der Bau von außen holt (Basis-Image, BuildKit-Frontend, Digest), und belegt den Bau auf einem
Rechner, auf dem diese Images schon liegen. Ein Lauf mit leerem Layer-Cache fehlt; ein Bau mit `--no-cache` auf
demselben Rechner ist nicht derselbe Versuch.
