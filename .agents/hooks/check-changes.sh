#!/bin/sh
set -eu

# Report a failure at most once per stop.
case $(cat) in
*'"stop_hook_active":true'* | *'"stop_hook_active": true'*) exit 0 ;;
esac

if ! command -v blood >/dev/null 2>&1; then
	echo 'The changes were not checked, because blood is not in PATH.' >&2
	exit 1
fi

# Without a Git repository, there is no place for the last state that passed.
passed=$(git rev-parse --git-path blood-check-passed 2>/dev/null) || exit 0

# The checksum, size and name of each file now, committed, ignored or neither.
# A test can read README.md. The examples in .agents/ belong to the Blood skill, not to this package.
state=$(git ls-files -coz -- '*.blood' '*.json' package.lock README.md ':!.agents' | xargs -0 cksum -- 2>/dev/null | git hash-object --stdin)
[ "$(cat "$passed" 2>/dev/null)" != "$state" ] || exit 0

status=0
for args in 'check --all-errors' lint test; do
	# shellcheck disable=SC2086 # The options are separate words.
	if ! output=$(blood $args 2>&1); then
		printf '%s\n' "$output" >&2
		status=2
	fi
done
if [ "$status" -ne 0 ]; then
	# Without any output here, Claude Code takes a "No such file" in the errors for a missing hook.
	echo 'blood found errors.'
	exit "$status"
fi
printf '%s\n' "$state" >"$passed"
