**Vorgang:** slice-299
**Fund:** Die neuen Digests (Frontend, Go) sind gebaut worden, unter anderem in einem Aufruf mit `--no-cache` für `linux/amd64` und `linux/arm64`; ein Bau mit leerem Layer-Cache (Basis-Images und Frontend nicht lokal) ist weder vorab (Architect-Verdikt) noch bei der Verifikation gefahren. Risiko 3 des Plans ging damit als *weiter offen* aus.
