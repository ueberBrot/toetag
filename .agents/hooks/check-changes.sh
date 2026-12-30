#!/bin/sh
set -eu

# Report a failure at most once per stop.
case $(cat) in
*'"stop_hook_active":true'* | *'"stop_hook_active": true'*) exit 0 ;;
esac

if ! command -v blood >/dev/null 2>&1; then
	echo 'The changes were not checked, because blood is not in PATH.' >&2
	exit 0
fi

# Without a Git repository, there is no place for the last state that passed.
passed=$(git rev-parse --git-path blood-check-passed 2>/dev/null) || exit 0

# The names and contents of the files now, committed or not.
# The examples in .agents/ belong to the Blood skill, not to this package.
set -- -co --exclude-standard -- '*.blood' '*.json' package.lock ':!.agents'
state=$({ git ls-files "$@"; git ls-files -z "$@" | xargs -0 cat 2>/dev/null; } | git hash-object --stdin)
[ "$(cat "$passed" 2>/dev/null)" != "$state" ] || exit 0

status=0
for args in 'check --all-errors' lint test; do
	# shellcheck disable=SC2086 # The options are separate words.
	if ! output=$(blood $args 2>&1); then
		printf '%s\n' "$output" >&2
		status=2
	fi
done
[ "$status" -ne 0 ] || printf '%s\n' "$state" >"$passed"
exit "$status"
