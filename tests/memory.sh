#!/bin/sh
# Plays a whole session, mistakes included, and refuses any leak or invalid read.
# Usage: tests/memory.sh valgrind | asan [data.sql]
# With a file, only plays the examples on that file.
set -u
cd "$(dirname "$0")/.."
MODE=${1:-valgrind}
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
export MARIA_HOME="$WORK/home"
D=tests/data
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

# First word: the expected exit code.
try() {
    EXPECTED=$1
    shift
    COUNT=$((COUNT + 1))
    $RUN "$@" >"$WORK/out" 2>"$WORK/err" </dev/null
    CODE=$?
    if [ $CODE -ne "$EXPECTED" ]; then
        FAILED=$((FAILED + 1))
        echo "FAILED (code $CODE): maria $*"
        tail -n 25 "$WORK/err"
    fi
}

if [ -n "${2:-}" ]; then
    try 0 import "$2" --name large
    try 0 add examples/rushed-review.json --yes
    try 0 add examples/arranged-review.json --yes
    try 0 rank "Arranged review"
    echo "$MODE: $COUNT commands, $FAILED failure(s)"
    [ $FAILED -eq 0 ]
    exit
fi

try 0 data
try 0 chains
try 1 rank Easy
try 0 import $D/school
try 0 import $D/school
try 1 import $D/shop.sql --name school
try 0 import $D/shop.sql
try 1 import $D/missing
try 1 import $D/easy.json
try 0 data
try 0 data --name school
try 0 links --data school
try 1 links
try 0 add $D/easy.json --yes
try 0 add $D/double.json --yes
try 0 add $D/double.json
try 1 add $D/loop.json --yes
try 1 add $D/shop.sql
try 1 rank Easy --data school
try 1 link school grades.student students.nothing
try 1 link school grades students.name
try 0 link school grades.student students.name
try 0 link school grades.judge students.name
try 0 import $D/school
try 0 rank Double --data school
try 0 why Double ana --data school
try 1 why Double nobody --data school
try 1 rank Double --data shop
try 0 hesitate Easy --data school
try 1 calibrate Easy --data school
for P in ana bob eve luc; do try 0 answer Easy $P yes --data school; done
for P in zoe tom max; do try 0 answer Easy $P no --data school; done
try 0 answer Easy lea unsure --data school
try 0 hesitate Easy --data school
try 0 calibrate Easy --data school
try 0 calibrate Easy --data school --yes
grep -q "weights are saved" "$WORK/out" || { echo "FAILED: calibration changed nothing"; cat "$WORK/out"; FAILED=$((FAILED + 1)); }
try 0 signs Easy --data school
try 1 signs Easy --data school --add 99
try 0 signs Easy --data school --add 1 --yes
try 0 chains --name Easy
echo "$MODE: $COUNT commands, $FAILED failure(s)"
[ $FAILED -eq 0 ]
