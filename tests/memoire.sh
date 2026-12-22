#!/bin/sh
# Joue une séance complète, erreurs comprises, et refuse la moindre fuite ou lecture interdite.
# Usage : tests/memoire.sh valgrind | asan [donnees.sql]
# Avec un fichier, joue seulement les exemples sur ce fichier.
set -u
cd "$(dirname "$0")/.."
MODE=${1:-valgrind}
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
export MARIA_HOME="$WORK/maison"
D=tests/donnees
FAILED=0
COUNT=0

if [ "$MODE" = asan ]; then
    hsy build src/main.hsy --emit-c -o "$WORK/maria" || exit 1
    cc -g -O1 -fsanitize=address,undefined -fno-sanitize-recover=undefined -fopenmp-simd -w "$WORK/maria.c" -o "$WORK/maria" -lm -lpthread || exit 1
    export ASAN_OPTIONS=detect_leaks=1:exitcode=99 UBSAN_OPTIONS=exitcode=99
    RUN="$WORK/maria"
else
    hsy build src/main.hsy -o "$WORK/maria" || exit 1
    RUN="valgrind -q --leak-check=full --show-leak-kinds=all --errors-for-leak-kinds=all --error-exitcode=99 $WORK/maria"
fi

# Premier mot : le code de sortie attendu.
try() {
    EXPECTED=$1
    shift
    COUNT=$((COUNT + 1))
    $RUN "$@" >"$WORK/out" 2>"$WORK/err" </dev/null
    CODE=$?
    if [ $CODE -ne "$EXPECTED" ]; then
        FAILED=$((FAILED + 1))
        echo "ÉCHEC (code $CODE) : maria $*"
        tail -n 25 "$WORK/err"
    fi
}

if [ -n "${2:-}" ]; then
    try 0 importer "$2" --nom gros
    try 0 ajouter exemples/qualite-correction.json --oui
    try 0 ajouter exemples/correction-arrangee.json --oui
    try 0 classer "Correction arrangée"
    echo "$MODE : $COUNT commandes, $FAILED échec(s)"
    [ $FAILED -eq 0 ]
    exit
fi

try 0 donnees
try 0 chaines
try 1 classer Facile
try 0 importer $D/ecole
try 0 importer $D/ecole
try 1 importer $D/boite.sql --nom ecole
try 0 importer $D/boite.sql
try 1 importer $D/absent
try 1 importer $D/facile.json
try 0 donnees
try 0 donnees --nom ecole
try 0 liens --donnees ecole
try 1 liens
try 0 ajouter $D/facile.json --oui
try 0 ajouter $D/double.json --oui
try 0 ajouter $D/double.json
try 1 ajouter $D/boucle.json --oui
try 1 ajouter $D/boite.sql
try 1 classer Facile --donnees ecole
try 1 relier ecole notes.eleve eleves.rien
try 1 relier ecole notes eleves.nom
try 0 relier ecole notes.eleve eleves.nom
try 0 relier ecole notes.juge eleves.nom
try 0 importer $D/ecole
try 0 classer Double --donnees ecole
try 0 pourquoi Double ana --donnees ecole
try 1 pourquoi Double personne --donnees ecole
try 1 classer Double --donnees boite
try 0 hesiter Facile --donnees ecole
try 1 calibrer Facile --donnees ecole
for P in ana bob eve luc; do try 0 avis Facile $P oui --donnees ecole; done
for P in zoe tom max; do try 0 avis Facile $P non --donnees ecole; done
try 0 avis Facile lea ne-sais-pas --donnees ecole
try 0 hesiter Facile --donnees ecole
try 0 calibrer Facile --donnees ecole
try 0 calibrer Facile --donnees ecole --oui
grep -q "enregistrés" "$WORK/out" || { echo "ÉCHEC : le calibrage n'a rien changé"; cat "$WORK/out"; FAILED=$((FAILED + 1)); }
try 0 signes Facile --donnees ecole
try 1 signes Facile --donnees ecole --ajouter 99
try 0 signes Facile --donnees ecole --ajouter 1 --oui
try 0 chaines --nom Facile
echo "$MODE : $COUNT commandes, $FAILED échec(s)"
[ $FAILED -eq 0 ]
