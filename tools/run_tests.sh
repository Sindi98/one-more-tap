#!/usr/bin/env bash
# Runs every headless test in tests/ and fails if one fails or logs a script
# error. Godot exits with 0 after a runtime error, and the error only stops
# the test function it happens in: the checks after it would be skipped in
# silence, so the log is read too.
# From the project folder: tools/run_tests.sh [path to the Godot binary]
set -u
GODOT="${1:-${GODOT:-godot}}"
cd "$(dirname "$0")/.." || exit 1
if [ ! -d .godot ]; then
	# A fresh checkout: class names and imported files come from the import.
	"$GODOT" --headless --path . --import > /dev/null 2>&1
fi
failed=0
for test in tests/test_*.gd; do
	log=$("$GODOT" --headless --path . --script "res://$test" 2>&1)
	code=$?
	if [ "$code" -ne 0 ] || grep -qE "SCRIPT ERROR|Parse Error" <<< "$log"; then
		failed=$((failed + 1))
		echo "FAIL $test (exit $code)"
		grep -E -A1 "^FAIL|SCRIPT ERROR|Parse Error" <<< "$log" | sed 's/^/     /'
	else
		echo "ok   $test"
	fi
done
if [ "$failed" -gt 0 ]; then
	echo "$failed test files failed"
	exit 1
fi
echo "all test files passed"
