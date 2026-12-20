#!/usr/bin/env bash
# Runs every headless test in tests/ and fails if one fails or logs a script
# error. Godot exits with 0 after a runtime error, and the error only stops
# the test function it happens in: the checks after it would be skipped in
# silence, so the log is read too, and a test passes only once it has said
# "all tests passed". A test that hangs is stopped after TEST_TIMEOUT seconds
# (300 by default) where the `timeout` command is there.
# From the project folder: tools/run_tests.sh [path to the Godot binary]
set -u
GODOT="${1:-${GODOT:-godot}}"
# A relative path means from where the script was started, not the project.
case "$GODOT" in
	/*) ;;
	*/*) GODOT="$PWD/$GODOT" ;;
	*) GODOT="$(command -v "$GODOT" || echo "$GODOT")" ;;
esac
if ! "$GODOT" --version > /dev/null 2>&1; then
	echo "Godot not found or not runnable: $GODOT"
	echo "Pass its path: tools/run_tests.sh /path/to/godot (or set GODOT)"
	exit 2
fi
cd "$(dirname "$0")/.." || exit 1
LIMIT=()
if command -v timeout > /dev/null; then
	LIMIT=(timeout "${TEST_TIMEOUT:-300}")
elif command -v gtimeout > /dev/null; then
	LIMIT=(gtimeout "${TEST_TIMEOUT:-300}")
fi
if [ ! -d .godot ]; then
	# A fresh checkout: class names and imported files come from the import.
	${LIMIT[@]+"${LIMIT[@]}"} "$GODOT" --headless --path . --import > /dev/null 2>&1
fi
failed=0
for test in tests/test_*.gd; do
	log=$(${LIMIT[@]+"${LIMIT[@]}"} "$GODOT" --headless --path . --script "res://$test" 2>&1)
	code=$?
	if [ "$code" -ne 0 ] || grep -qE "SCRIPT ERROR|Parse Error" <<< "$log" \
			|| ! grep -q "all tests passed" <<< "$log"; then
		failed=$((failed + 1))
		if [ "$code" -eq 124 ] && [ ${#LIMIT[@]} -gt 0 ]; then
			echo "FAIL $test (stopped after ${TEST_TIMEOUT:-300} s)"
		elif [ "$code" -eq 0 ] && ! grep -qE "SCRIPT ERROR|Parse Error" <<< "$log"; then
			echo "FAIL $test (exit 0, but it never said \"all tests passed\")"
		else
			echo "FAIL $test (exit $code)"
		fi
		if grep -qE "^FAIL|SCRIPT ERROR|Parse Error" <<< "$log"; then
			grep -E -A1 "^FAIL|SCRIPT ERROR|Parse Error" <<< "$log" | sed 's/^/     /'
		else
			# Nothing to point at (a crash, a hang): the end of what it said.
			tail -n 8 <<< "$log" | sed 's/^/     /'
		fi
	else
		echo "ok   $test"
		# Parts a test could not run here (no relay, no network): say so.
		grep -E "skipped|^skip " <<< "$log" | sort -u | sed 's/^/     /'
	fi
done
if [ "$failed" -gt 0 ]; then
	echo "$failed test files failed"
	exit 1
fi
echo "all test files passed"
