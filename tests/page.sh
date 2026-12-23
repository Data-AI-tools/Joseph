#!/bin/bash
# Plays a session in the page, wrong requests included, and refuses any leak.
# Usage: tests/page.sh valgrind | asan [data.sql]
# With a file, only works on that file.
set -u
cd "$(dirname "$0")/.."
MODE=${1:-valgrind}
PORT=$((20000 + $$ % 20000))
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
export JOSEPH_HOME="$WORK/home"
D=tests/data
FAILED=0
COUNT=0

if [ "$MODE" = asan ]; then
    hsy build src/main.hsy --emit-c -o "$WORK/joseph" || exit 1
    cc -g -O1 -fsanitize=address,undefined -fno-sanitize-recover=undefined -fopenmp-simd -w "$WORK/joseph.c" -o "$WORK/joseph" -lm -lpthread -lssl -lcrypto || exit 1
    export ASAN_OPTIONS=detect_leaks=1:exitcode=99 UBSAN_OPTIONS=exitcode=99
    RUN="$WORK/joseph"
else
    hsy build src/main.hsy -o "$WORK/joseph" || exit 1
    RUN="valgrind -q --leak-check=full --show-leak-kinds=all --errors-for-leak-kinds=all --error-exitcode=99 $WORK/joseph"
fi
$RUN --no-browser --port $PORT >"$WORK/out" 2>&1 &
SERVER=$!

web() { curl -s --noproxy '*' -H 'X-Joseph: 1' "$@"; }
for _ in $(seq 50); do web "http://127.0.0.1:$PORT/" >/dev/null && break; sleep 0.2; done

# The text expected in the answer, then what the page asks.
says() {
    COUNT=$((COUNT + 1))
    ANSWER=$(printf '%s' "$2" | web --data-binary @- "http://127.0.0.1:$PORT/ask")
    case "$ANSWER" in *"$1"*) ;; *) FAILED=$((FAILED + 1)); echo "FAILED: “$1” missing from: $ANSWER" ;; esac
}
ask() { python3 -c 'import json,sys; a=sys.argv; print(json.dumps(dict(action=a[1],route=a[2],dataset=a[3],profile=a[4],value=a[5],files=[dict(name=p.split("/")[-1],text=open(p).read()) for p in a[6:]] or None)))' "$@"; }

# Closes the last tab, then checks that Joseph stops without any leak.
finish() {
    leave
    wait $SERVER
    CODE=$?
    [ $CODE -eq 0 ] || { echo "FAILED: code $CODE"; tail -n 40 "$WORK/out"; FAILED=$((FAILED + 1)); }
    echo "page, $MODE: $COUNT requests, $FAILED failure(s)"
    [ $FAILED -eq 0 ]
    exit
}
# A tab is a connection that stays open; leaving is cutting it.
TABS=()
arrive() { curl -sN --noproxy '*' -H 'X-Joseph: 1' -X POST "http://127.0.0.1:$PORT/stay" >/dev/null & TABS+=($!); sleep 0.5; }
leave() { kill "${TABS[-1]}"; wait "${TABS[-1]}" 2>/dev/null; unset 'TABS[-1]'; }

if [ -n "${2:-}" ]; then
    arrive
    says "table(s)" "$(ask import "" large "" "" "$2")"
    says "for each evaluator" "$(ask question "" large "" "add the average final mark per evaluator")"
    says "REFERENCES" "$(ask export "" large "" sql)"
    finish
fi

says "No data yet" "$(ask data "" "" "" "")"
says "No action is called" "$(ask action Nothing "" "" "")"
says "is empty" "$(ask import "" empty "" "" /dev/null)"
says "No file" "$(ask import "" school "" "")"
says "2 table" "$(ask import "" school "" "" $D/school/students.csv $D/school/grades.csv)"
says "already exists" "$(ask import "" school "" "" $D/school/students.csv)"
says "No column" "$(ask link "" school grades.student students.nothing)"
says "must be written" "$(ask link "" school grades students.name)"
says "refers to students.name" "$(ask link "" school grades.student students.name)"
says "refers to students.name" "$(ask link "" school grades.judge students.name)"
says "table(s)" "$(ask import "" shop "" "" $D/shop.sql)"
says "No dataset" "$(ask data "" nowhere "" "")"
says "2 table" "$(ask replace "" school "" "" $D/school/students.csv $D/school/grades.csv)"
says "refers to students.name" "$(ask data "" school "" "")"
says "local model" "$(ask question "" school "" "Hello")"
says "clean a copy" "$(ask question "" school "" "What can you do?")"

# The data work, without a model: cleaning, decisions, additions, export.
F=$D/firm
says '"action":"cleaning"' "$(ask import "" firm "" "" $F/clients.csv $F/cases.csv $F/time_entries.csv)"
says "is now “Lyon”" "$(ask check "" firm "" "")"
says "refers to clients.id" "$(ask link "" firm cases.client_id clients.id)"
says "refers to cases.id" "$(ask link "" firm time_entries.case_id cases.id)"
says "What would you rather" "$(ask cleaning "" firm "" "$(printf '\nno')")"
says "not a number" "$(ask cleaning "" firm "" "$(printf '\nswap them')")"
says "far from the others" "$(ask cleaning "" firm "" "$(printf '\nreplace it with 2')")"
says "exact copies" "$(ask cleaning "" firm "" "$(printf '\nit should be 90')")"
says "your data is clean" "$(ask cleaning "" firm "" "$(printf '\nyes')")"
says "Dates swapped" "$(ask check "" firm "" "")"
says "Done" "$(ask decide "" firm "" "$(printf 'time_entries\nrate\nfar from the others\nask')")"
says "Done" "$(ask decide "" firm "" "$(printf 'time_entries\nrate\nfar from the others\nkeep')")"
says "did not get" "$(ask decide "" firm "" "hello")"
says "total hours times rate for each client" "$(ask adding "" firm "" "$(printf '\nhours times rate per client')")"
says "the median hours times rate" "$(ask adding "" firm "" "$(printf 'hours times rate per client\nmedian instead')")"
says "for each city" "$(ask question "" firm "" "add the average time to close per city")"
says "cases_by_opened_on_month" "$(ask question "" firm "" "how many cases per month?")"
says "is out" "$(ask adding "" firm "" "$(printf '\nundo the median')")"
says "cannot find that" "$(ask adding "" firm "" "$(printf '\nthe average shoe size per client')")"
says "1. " "$(ask ideas "" firm "" "")"
says "Here are a few ideas" "$(ask adding "" firm 5 "$(printf '\nmore ideas')")"
says "Done, I added" "$(ask adding "" firm 5 "$(printf '\n1 and 3')")"
says "Done, I added" "$(ask add_idea "" firm 5 "$(printf '\n2')")"
says "so far" "$(ask add_idea "" firm 5 "$(printf '\nx')")"
says "Added: " "$(ask data "" firm "" "")"
says "clients.csv" "$(ask export "" firm "" csv)"
says "REFERENCES" "$(ask adding "" firm "" "$(printf '\nexport as sql')")"
says "already out" "$(ask take_out "" firm "" "nothing")"
says "Added: " "$(ask replace "" firm "" "" $F/clients.csv $F/cases.csv $F/time_entries.csv)"
says "I could not add" "$(ask replace "" firm "" "" $F/clients.csv)"
says "All set" "$(ask adding "" firm "" "$(printf '\nno')")"
says "No dataset" "$(ask adding "" nowhere "" "$(printf '\nideas')")"

# The actions, on a small service of our own: described, tried, saved, run again, shared, removed.
SERVICE=$((PORT + 20000))
SVC=http://127.0.0.1:$SERVICE
python3 tests/service.py $SERVICE & HELPER=$!
trap 'kill $HELPER; rm -rf "$WORK"' EXIT
for _ in $(seq 50); do curl -s --noproxy '*' "$SVC/nothing" >/dev/null && break; sleep 0.1; done
act() { printf '{"name":"%s","address":"%s","settings":[%s]%s}' "$1" "$2" "${3:-}" "${4:-}"; }
YEAR='{"name":"year","value":"2026"}'
MARKS=$(act "Marks of 2026 average logtime per month" "$SVC/logtimes" "$YEAR")
STUDENTS=$(act Students "$SVC/students" "$YEAR")
DRAFT=$(act "Open cases" "")
with_key() { python3 -c 'import json,sys; print(json.dumps(dict(action=sys.argv[1],route="",dataset="school",profile="",value=sys.argv[2],files=None,key=sys.argv[3])))' "$@"; }
says "What would you like to fetch" "$(ask new_action "" school "" "")"
says "Which address gives it" "$(ask question "" school "" "fetch the open cases")"
says "in the documentation" "$(ask acting "" school "" "$(printf '%s\nwhere do I find it?' "$DRAFT")")"
says "leave it there" "$(ask acting "" school "" "$(printf '%s\nnever mind' "$DRAFT")")"
says "Which one" "$(ask acting "" school "" "$(printf '%s\n%s/clients/{id}/cases' "$DRAFT" "$SVC")")"
says "client: 42" "$(ask acting "" school "" "$(printf '%s\nit is 42' "$(act Cases "$SVC/clients/{id}/cases" '{"name":"id","value":""}')")")"
says "tells the service" "$(ask acting "" school "" "$(printf '%s\nwhat is it?' "$(act Cases "$SVC/clients/{id}/cases" '{"name":"id","value":""}')")")"
says "I only fetch" "$(ask question "" school "" "POST $SVC/students")"
says "holds a password" "$(ask question "" school "" "https://bob:pw@a.example/x")"
says "how the 7 rows look" "$(ask question "" school "" "$SVC/students?year=2026")"
says "year is 2025" "$(ask acting "" school "" "$(printf '%s\n2025 instead' "$STUDENTS")")"
says "What should I change" "$(ask acting "" school "" "$(printf '%s\nno' "$STUDENTS")")"
says "will be called “Pupils”" "$(ask acting "" school "" "$(printf '%s\ncall it pupils' "$STUDENTS")")"
says "will go to “Firm”" "$(ask acting "" school "" "$(printf '%s\nput it in a dataset called Firm' "$STUDENTS")")"
says "speaks of the average logtime" "$(ask acting "" school "" "$(printf '%s\nyes' "$MARKS")")"
says "Done, I added" "$(ask adding "" school "" "$(printf '\nadd average logtime per month')")"
says "It had 21 before" "$(ask question "" school "" "run marks of 2026 average logtime per month")"
says "logtimes_2025" "$(ask question "" school "" "marks of 2025 average logtime per month")"
says "brought 7 rows" "$(ask save_action "" school "" "$STUDENTS")"
says "students_2" "$(ask run Students school "" "")"
says "logtimes_2025: 21 rows" "$(ask replace "" school "" "" $D/school/students.csv $D/school/grades.csv)"
says "It asks for" "$(ask action Students school "" "")"
says "Your key is not in it" "$(ask share_action Students school "" "")"
says "I can try it" "$(ask propose_action "" school "" "$(act Shared "$SVC/students?token=hush" "$YEAR")")"
says "does not describe an action" "$(ask propose_action "" school "" "hello")"
says "is removed" "$(ask remove_action Students school "" "")"
says "It is back" "$(ask restore_action Students school "" "$STUDENTS")"
says "is removed" "$(ask question "" school "" "remove the action students")"
says "Run it" "$(ask question "" school "" "what is an action?")"

# Keys: asked for apart, sent to their own service only, and never given back.
PRIVATE=$(act Private "$SVC/private/students" "$YEAR")
says '"private":{' "$(ask trial "" school "" "$PRIVATE")"
says "no space in it" "$(with_key trial "$PRIVATE" "two words")"
says "does not accept this key" "$(with_key trial "$PRIVATE" "wrong")"
says "It works" "$(with_key trial "$PRIVATE" "s3cret-key")"
case "$ANSWER" in *s3cret*) echo "FAILED: the key is in the answer"; FAILED=$((FAILED + 1)) ;; esac
says "with more rights" "$(ask trial "" school "" "$(act Staff "$SVC/staff")")"
says "It works" "$(with_key trial "$(act Named "$SVC/named")" "X-API-Key: s3cret-key")"
says "It works" "$(ask question "" school "" "$SVC/in-address?api_key=s3cret-key")"
case "$ANSWER" in *s3cret*) echo "FAILED: the key is in the answer"; FAILED=$((FAILED + 1)) ;; esac
says "It works" "$(ask trial "" school "" "$(act Address "$SVC/in-address")")"
says "is saved" "$(ask save_action "" school "" "$(act Away "http://a.example/x")")"
says "anybody on the way could read" "$(with_key trial "$(act Away "http://a.example/x")" "s3cret-key")"
says "no longer have this key" "$(ask forget_key "" school "" "$SVC")"
says '"private":{' "$(ask trial "" school "" "$PRIVATE")"
if grep -rl s3cret "$JOSEPH_HOME" | grep -v "/keys/"; then echo "FAILED: the key is outside its folder"; FAILED=$((FAILED + 1)); fi
[ "$(stat -c %a "$JOSEPH_HOME/keys")" = 700 ] || { echo "FAILED: the folder of the keys is open"; FAILED=$((FAILED + 1)); }

# The ways a service answers, the good ones and the others.
says "brought 4 rows" "$(ask save_action "" school "" "$(act Wrapped "$SVC/wrapped")")"
says "counts 50 rows and gave 2" "$(ask save_action "" school "" "$(act Short "$SVC/short")")"
says "problem on its side" "$(ask save_action "" school "" "$(act Halfway "$SVC/halfway")")"
says "on another service" "$(ask save_action "" school "" "$(act Stray "$SVC/stray")")"
case "$(web -X POST --data-binary "$(ask data "" school "" "")" "http://127.0.0.1:$PORT/ask")" in *halfway*|*stray*) echo "FAILED: half an answer was kept"; FAILED=$((FAILED + 1)) ;; esac
says "date: 2026-01-05" "$(ask trial "" school "" "$(act Days "$SVC/days")")"
says "12345678901234567890" "$(ask trial "" school "" "$(act Long "$SVC/long")")"
says "name: Ana" "$(ask trial "" school "" "$(act Table "$SVC/table.csv")")"
says "It works" "$(ask trial "" school "" "$(act Busy "$SVC/busy")")"
says "It works" "$(ask trial "" school "" "$(act Moved "$SVC/moved")")"
says "sends me to another one" "$(ask trial "" school "" "$(act Gone "$SVC/away")")"
says "from one address to another" "$(ask trial "" school "" "$(act Loop "$SVC/loop")")"
says "made for people" "$(ask trial "" school "" "$(act People "$SVC/people")")"
says "neither JSON nor CSV" "$(ask trial "" school "" "$(act Words "$SVC/words")")"
says "nothing in it" "$(ask trial "" school "" "$(act Nothing "$SVC/nothing")")"
says "nothing at this address" "$(ask trial "" school "" "$(act Lost "$SVC/lost")")"
says "cannot reach" "$(ask trial "" school "" "$(act Closed "http://127.0.0.1:1/x")")"

# The model: this tiny test model answers nonsense, only the path matters.
MODEL=$WORK/tiny-model.gguf
python3 -I tests/tiny_model.py "$MODEL" || FAILED=$((FAILED + 1))
says "No local model" "$(ask options "" "" "" "")"
says "tiny-model.gguf" "$(ask browse "" "" "" "$WORK")"
says "Cannot read" "$(ask browse "" "" "" "$PWD/nowhere")"
says "does not exist" "$(ask choose_model "" "" "" "$PWD/$D/missing.gguf")"
says "This model" "$(ask choose_model "" "" "" "$PWD/$D/shop.sql")"
says "The local model is tiny-model.gguf" "$(ask choose_model "" "" "" "$MODEL")"
says "The local model is tiny-model.gguf" "$(ask choose_model "" "" "" "$MODEL")"
says "The local model is" "$(ask options "" "" "" "")"
says "" "$(ask question "" school "" "Which students stand apart?")"
says "" "$(ask question "" school "" "$(printf 'word %.0s' $(seq 500))")"
says "" "$(ask question "" "" "" "Hello")"
says "" "$(ask acting "" school "" "$(printf '%s\ntell me a story' "$DRAFT")")"
says "missing" '{"action":"data"}'
says "" "not JSON"
says "Turn night mode off" "$(ask night "" "" "" on)"
case "$(web -X POST "http://127.0.0.1:$PORT/home")" in *'"night":true'*|*'"night": true'*) ;; *) echo "FAILED: the page is not black"; FAILED=$((FAILED + 1)) ;; esac
says "The local model is tiny-model.gguf" "$(ask choose_model "" "" "" "$MODEL")"
says "Turn night mode off" "$(ask options "" "" "" "")"
says "" "$(ask adding "" firm "" "$(printf '\nwhat can you do for me?')")"
says "" "$(ask cleaning "" firm "" "$(printf '\nwho are you?')")"
says "Turn night mode on" "$(ask night "" "" "" off)"
says "Nothing was changed" "$(ask cancel "" "" "" "")"

# Another web page, another site name and a silent connection get nothing.
[ "$(curl -s --noproxy '*' -X POST "http://127.0.0.1:$PORT/home")" = "Refused." ] || { echo "FAILED: foreign request accepted"; FAILED=$((FAILED + 1)); }
[ "$(web -H 'Host: elsewhere.example' "http://127.0.0.1:$PORT/")" = "Refused." ] || { echo "FAILED: other site accepted"; FAILED=$((FAILED + 1)); }
exec 3<>/dev/tcp/127.0.0.1/$PORT
case "$(web -X POST "http://127.0.0.1:$PORT/home")" in *Marks*) ;; *) echo "FAILED: the page is blocked"; FAILED=$((FAILED + 1)) ;; esac
printf 'POST /ask HTTP/1.1\r\nHost: 127.0.0.1:%s\r\nX-Joseph: 1\r\nContent-Length: 50\r\n\r\ncut' $PORT >&3
exec 3>&-

# Reloading a tab or closing one of two changes nothing; closing the last one stops Joseph.
arrive; arrive; leave; leave; sleep 2; arrive
sleep 12
web "http://127.0.0.1:$PORT/" >/dev/null || { echo "FAILED: stopped while a tab is open"; FAILED=$((FAILED + 1)); }
finish
