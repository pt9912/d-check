**Vorgang:** slice-299
**Fund:** Der neue Digest an den zwei `# syntax=`-Zeilen (BuildKit-Frontend) wird weder von Dependabot noch von einem `*-digest`-Target gelesen. Der Digest an `make tidy` dagegen hängt über einen `pinsync`-Pin an der Wurzel, die `make go-base-digest` liest.
