# Die Ablösung einer ADR steht im Index, aber nicht in ihrem Status

**Sub-Area:** `*`

Der Kopf des [ADR-Index](../../../../adr/README.md) verlangt, eine Ablösung im
Status der abgelösten ADR zu führen, nicht nur im Index. Der Index nennt sich
zugleich derivativ: Weicht er von der ADR-Datei ab, gilt die ADR. Führt die
Datei nur `Accepted`, widersprechen sich beide Regeln im Ergebnis: Maßgeblich
ist dann eine Datei, die ihre Ablösung nicht nennt. Kein Gate vergleicht die
beiden Angaben. Verwandt, aber eine andere Richtung:
[`BEO-ALL/registry-vs-authority-table-drift`](../registry-vs-authority-table-drift/observation.md).
