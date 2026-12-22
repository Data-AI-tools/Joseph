#!/bin/bash
# Joue une séance dans la page, demandes fausses comprises, et refuse la moindre fuite.
# Usage : tests/page.sh valgrind | asan
set -u
cd "$(dirname "$0")/.."
MODE=${1:-valgrind}
PORT=$((20000 + $$ % 20000))
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
export MARIA_HOME="$WORK/maison"
D=tests/donnees
FAILED=0
COUNT=0

if [ "$MODE" = asan ]; then
    hsy build src/main.hsy --emit-c -o "$WORK/maria" || exit 1
    cc -g -O1 -fsanitize=address,undefined -fno-sanitize-recover=undefined -fopenmp-simd -w "$WORK/maria.c" -o "$WORK/maria" -lm -lpthread || exit 1
    RUN="$WORK/maria"
else
    hsy build src/main.hsy -o "$WORK/maria" || exit 1
    RUN="valgrind -q --leak-check=full --show-leak-kinds=all --errors-for-leak-kinds=all --error-exitcode=99 $WORK/maria"
fi
$RUN ouvrir --sans-navigateur --port $PORT >"$WORK/out" 2>&1 &
SERVER=$!

web() { curl -s --noproxy '*' --max-time 900 -H 'X-Maria: 1' "$@"; }
for _ in $(seq 50); do web "http://127.0.0.1:$PORT/" >/dev/null && break; sleep 0.2; done

# Le texte attendu dans la réponse, puis ce que la page demande.
says() {
    COUNT=$((COUNT + 1))
    ANSWER=$(printf '%s' "$2" | web --data-binary @- "http://127.0.0.1:$PORT/ask")
    case "$ANSWER" in *"$1"*) ;; *) FAILED=$((FAILED + 1)); echo "ÉCHEC : « $1 » absent de : $ANSWER" ;; esac
}
ask() { python3 -c 'import json,sys; a=sys.argv; print(json.dumps(dict(action=a[1],chain=a[2],dataset=a[3],profile=a[4],value=a[5],files=[dict(name=p.split("/")[-1],text=open(p).read()) for p in a[6:]] or None)))' "$@"; }

says "Aucun fichier" "$(ask import "" ecole "" "")"
says "2 table" "$(ask import "" ecole "" "" $D/ecole/eleves.csv $D/ecole/notes.csv)"
says "existe déjà" "$(ask import "" ecole "" "" $D/ecole/eleves.csv)"
says "désigne eleves.nom" "$(ask link "" ecole notes.eleve eleves.nom)"
says "2 table" "$(ask replace "" ecole "" "" $D/ecole/eleves.csv $D/ecole/notes.csv)"
says "désigne eleves.nom" "$(ask data "" ecole "" "")"
says "convient" "$(ask propose_chain "" ecole "" "$(cat $D/facile.json)")"
says "enregistrée" "$(ask save_chain "" ecole "" "$(cat $D/facile.json)")"
says "ne décrit pas" "$(ask propose_chain "" ecole "" "bonjour")"
says "2 maillon" "$(ask chain Facile ecole "" "")"
says "sur 8 classés" "$(ask rank Facile ecole "" 10)"
says "au rang" "$(ask why Facile ecole ana "")"
says "Aucun profil" "$(ask why Facile ecole personne "")"
says "au moins 3" "$(ask calibrate Facile ecole "" "")"
for P in ana bob eve luc; do says "C'est noté" "$(ask judge Facile ecole $P yes)"; done
for P in zoe tom max; do says "C'est noté" "$(ask judge Facile ecole $P no)"; done
says "sont-ils des cas" "$(ask hesitate Facile ecole "" "")"
says "Je propose" "$(ask calibrate Facile ecole "" "")"
says "enregistrés" "$(ask adopt Facile ecole "" "")"
says "séparent vos 7" "$(ask suggest Facile ecole "" "")"
says "au rang" "$(ask question Facile ecole "" "Pourquoi ana ?")"
says "classés" "$(ask question Facile ecole "" "Qui ressort ?")"
says "modèle local" "$(ask question Facile ecole "" "Bonjour")"

# Le modèle : ce petit modèle de test répond n'importe quoi, seul le chemin compte.
MODEL=$WORK/petit-modele.gguf
python3 -I tests/petit_modele.py "$MODEL" || FAILED=$((FAILED + 1))
says "Aucun modèle local" "$(ask options "" "" "" "")"
says "petit-modele.gguf" "$(ask browse "" "" "" "$WORK")"
says "Impossible de lire" "$(ask browse "" "" "" "$PWD/nulle-part")"
says "n'existe pas" "$(ask choose_model "" "" "" "$PWD/$D/absent.gguf")"
says "Ce modèle ne" "$(ask choose_model "" "" "" "$PWD/$D/facile.json")"
says "Choisissez d'abord" "$(ask draft "" ecole "" "Les retards")"
says "est prêt" "$(ask choose_model "" "" "" "$MODEL")"
says "est prêt" "$(ask choose_model "" "" "" "$MODEL")"
says "Le modèle local est" "$(ask options "" "" "" "")"
says "" "$(ask question Facile ecole "" "Quels élèves sortent du lot ?")"
says "" "$(ask question Facile ecole "" "$(printf 'mot %.0s' $(seq 500))")"
says "" "$(ask question "" ecole "" "Bonjour")"
says "le reconnaissez-vous" "$(ask wish "" ecole "" "Je veux repérer les juges trop gentils")"
says "aucun signe" "$(ask draft "" ecole "" "Je veux repérer les juges trop gentils")"
says "" "$(ask draft "" ecole "" "$(printf 'Je veux repérer les juges trop gentils\nles notes sont hautes, surtout trop court')")"
DRAFT=$(cat $D/brouillon.json)
says "Quelle mesure pour « dans la classe A »" "$(ask settle "" ecole 0 "$DRAFT")"
says "Cette chaîne vous convient-elle" "$(ask settle "" ecole 1 "$DRAFT")"
says "Autre sens" "$(ask edited "" ecole "" "$DRAFT")"
says "Quelle mesure pour « trop court »" "$(ask measures "" ecole 1 "$DRAFT")"
says '"settle"' "$(ask others "" ecole 0 "$DRAFT")"
says "n'existe plus" "$(ask measures "" ecole 7 "$DRAFT")"
says "missing" '{"action":"rank"}'
says "" "pas du JSON"
says "Rien n'a été changé" "$(ask cancel "" "" "" "")"

# Une autre page web, un autre nom de site et une connexion muette n'obtiennent rien.
[ "$(curl -s --noproxy '*' -X POST "http://127.0.0.1:$PORT/home")" = "Refusé." ] || { echo "ÉCHEC : demande étrangère acceptée"; FAILED=$((FAILED + 1)); }
[ "$(web -H 'Host: ailleurs.example' "http://127.0.0.1:$PORT/")" = "Refusé." ] || { echo "ÉCHEC : autre site accepté"; FAILED=$((FAILED + 1)); }
exec 3<>/dev/tcp/127.0.0.1/$PORT
case "$(web -X POST "http://127.0.0.1:$PORT/home")" in *Facile*) ;; *) echo "ÉCHEC : la page est bloquée"; FAILED=$((FAILED + 1)) ;; esac
printf 'POST /ask HTTP/1.1\r\nHost: 127.0.0.1:%s\r\nX-Maria: 1\r\nContent-Length: 50\r\n\r\ncoupé' $PORT >&3
exec 3>&-

web -X POST "http://127.0.0.1:$PORT/close" >/dev/null
wait $SERVER
CODE=$?
[ $CODE -eq 0 ] || { echo "ÉCHEC : code $CODE"; tail -n 40 "$WORK/out"; FAILED=$((FAILED + 1)); }
echo "page, $MODE : $COUNT demandes, $FAILED échec(s)"
[ $FAILED -eq 0 ]
