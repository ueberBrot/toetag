#!/bin/sh
set -eu

# Report a failure at most once per stop.
case $(cat) in
*'"stop_hook_active":true'* | *'"stop_hook_active": true'*) exit 0 ;;
esac

command -v blood >/dev/null 2>&1 || exit 0

# The examples in .agents/ belong to the Blood skill, not to this package.
# Without a Git repository, there is nothing to compare with.
paths=$(git --no-optional-locks status --porcelain --untracked-files=all -- \
	'*.blood' '*.json' package.lock ':!.agents' 2>/dev/null) || exit 0
[ -n "$paths" ] || exit 0

status=0
for args in 'check --all-errors' lint test; do
	# shellcheck disable=SC2086 # The options are separate words.
	if ! output=$(blood $args 2>&1); then
		printf '%s\n' "$output" >&2
		status=2
	fi
done
exit "$status"
