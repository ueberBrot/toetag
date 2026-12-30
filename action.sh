#!/usr/bin/env bash
# The steps of action.yml. All texts from the repo stay data: they are never a part of a command.
set -euo pipefail

# Only `gh` gets the token.
token=$INPUT_TOKEN
unset INPUT_TOKEN
repo=repos/$GITHUB_REPOSITORY

github() { GH_TOKEN=$token GH_REPO=$GITHUB_REPOSITORY gh "$@"; }

# The log can show texts from strangers, so a line there must not start a command of GitHub Actions.
say() { printf 'toetag: %s\n' "${1//##[/## [}"; }

die() {
	say "$1" >&2
	exit 1
}

output() { printf '%s=%s\n' "$1" "$2" >>"$GITHUB_OUTPUT"; }

install_toetag() {
	if [ -n "$INPUT_PROGRAM" ]; then
		program=$(cd "$(dirname "$INPUT_PROGRAM")" && pwd)/$(basename "$INPUT_PROGRAM")
		return
	fi
	# This commit of the action always uses the same release.
	local version
	version=$(sed -n 's/^    version: "\(.*\)"$/\1/p' "$GITHUB_ACTION_PATH/package.blood")
	sh "$GITHUB_ACTION_PATH/install.sh" --version "$version" --bin-dir "$temp/bin" >/dev/null
	program=$temp/bin/toetag
}

# A text for GitHub, which takes only 65,536 characters in a pull request and 125,000 in a release.
write_notes() {
	local tag=$1 limit=$2 file=$3
	(cd "$next" && "$program" notes "$tag") >"$file"
	if [ "$(wc -c <"$file")" -gt "$limit" ]; then
		printf 'The text is too long for this page. See CHANGELOG.md at %s.\n' "$tag" >"$file"
	fi
}

# Creates one signed commit on `branch` with all changes in `$next`, on top of the current commit.
commit_changes() {
	local branch=$1 title=$2
	local mode status path tree commit old
	git -C "$next" add --all
	tree=$(git -C "$next" write-tree)
	old=$(github api "$repo/git/matching-refs/heads/$branch" --jq ".[] | select(.ref == \"refs/heads/$branch\") | .object.sha")
	if [ -n "$old" ] && [ "$(github api "$repo/git/commits/$old" --jq '.tree.sha + " " + (.parents | map(.sha) | join(" "))')" = "$tree $head" ]; then
		say "the branch $branch is up to date"
		return
	fi

	while IFS=' ' read -r -d '' _ mode _ _ status && IFS= read -r -d '' path; do
		if [ "$status" = D ]; then
			jq -n --arg path "$path" '{$path, mode: "100644", type: "blob", sha: null}'
		else
			jq -n --arg path "$path" --arg mode "$mode" --rawfile content "$next/$path" '{$path, $mode, type: "blob", $content}'
		fi
	done < <(git -C "$next" diff --cached --raw --no-renames --no-abbrev -z HEAD) |
		jq -s --arg base "$(git rev-parse "$head^{tree}")" '{base_tree: $base, tree: .}' >"$temp/tree.json"

	# The API takes only text files, so make sure that nothing changed on the way.
	[ "$(github api "$repo/git/trees" --input "$temp/tree.json" --jq .sha)" = "$tree" ] ||
		die 'GitHub got other files than toetag wrote; the version script can only change text files, and no links'
	# Without an author, GitHub signs the commit for the owner of the token.
	commit=$(github api "$repo/git/commits" -f "message=$title" -f "tree=$tree" -f "parents[]=$head" --jq .sha)
	# In one step, because GitHub closes a pull request without a commit.
	if [ -n "$old" ]; then
		github api -X PATCH "$repo/git/refs/heads/$branch" -f "sha=$commit" -F force=true --silent
	else
		github api "$repo/git/refs" -f "ref=refs/heads/$branch" -f "sha=$commit" --silent
	fi
}

open_pull_request() {
	local branch=toetag/release-$GITHUB_REF_NAME title body=$temp/body.md number tag
	title="Release ${tags// /, }"
	[ ${#title} -le 200 ] || title='Release the next versions'
	commit_changes "$branch" "$title"

	# shellcheck disable=SC2016 # The backticks are Markdown.
	printf 'Merge this pull request to release `%s`. Until then, each new change on `%s` updates it.\n' "${tags// /\`, \`}" "$GITHUB_REF_NAME" >"$body"
	for tag in $tags; do
		write_notes "$tag" 60000 "$temp/notes.md"
		if [ $(($(wc -c <"$body") + $(wc -c <"$temp/notes.md"))) -gt 60000 ]; then
			printf '\nThe rest of the text is too long for this page. See the changed files.\n' >>"$body"
			break
		fi
		{ printf '\n# %s\n\n' "$tag" && cat "$temp/notes.md"; } >>"$body"
	done

	# With the owner in `head`, a pull request from a fork can't take the place of this one.
	number=$(github api -X GET "$repo/pulls" -f state=open -f "base=$GITHUB_REF_NAME" -f "head=${GITHUB_REPOSITORY%%/*}:$branch" --jq '.[0].number // empty')
	if [ -n "$number" ]; then
		github api -X PATCH "$repo/pulls/$number" -f "title=$title" -F "body=@$body" --silent
		say "updated the pull request $number: $title"
	else
		number=$(github api "$repo/pulls" -f "title=$title" -f "head=$branch" -f "base=$GITHUB_REF_NAME" -F "body=@$body" --jq .number) ||
			die 'GitHub did not create the pull request; in Settings > Actions > General, allow GitHub Actions to create and approve pull requests'
		say "opened the pull request $number: $title"
	fi
}

has_release() {
	# This does not find drafts.
	local answer
	if answer=$(github api "$repo/releases/tags/$1" --silent 2>&1); then return 0; fi
	[[ $answer == *'(HTTP 404)'* ]] || die "GitHub did not answer: $answer"
	return 1
}

create_release() {
	local tag=$1 options=() draft at
	at=$(git rev-parse --verify --quiet "refs/tags/$tag^{commit}" || true)
	if [ -n "$at" ]; then
		[ "$at" = "$head" ] || die "the tag $tag is on another commit and has no GitHub release; create it with: gh release create $tag --verify-tag"
		options+=(--verify-tag)
	else
		options+=(--target "$head")
	fi
	if [[ $tag =~ v[0-9]+\.[0-9]+\.[0-9]+- ]]; then options+=(--prerelease --latest=false); fi
	# An interrupted run can leave a draft.
	for draft in $(github api --paginate "$repo/releases" --jq ".[] | select(.draft and .tag_name == \"$tag\" and .author.login == \"github-actions[bot]\") | .id"); do
		github api -X DELETE "$repo/releases/$draft" --silent
	done
	write_notes "$tag" 120000 "$temp/notes.md"
	# With files, `gh` makes a draft, uploads them, and then makes the release public.
	github release create "$tag" --title "$tag" --notes-file "$temp/notes.md" "${options[@]}" ${files[@]+"${files[@]}"}
	say "created the release $tag"
}

find_files() {
	local line path
	files=()
	while IFS= read -r line; do
		[ -n "$line" ] || continue
		local found=()
		# A pattern that finds nothing is a mistake.
		while IFS= read -r path; do found+=("$path"); done < <(compgen -G "$line" || true)
		[ ${#found[@]} -gt 0 ] || die "there is no file $line for the release"
		files+=("${found[@]}")
	done <<<"$1"
}

check_pull_request() {
	(cd "$GITHUB_WORKSPACE" && "$program" status --since "origin/$GITHUB_BASE_REF")
}

release() {
	[ "$GITHUB_REF_TYPE" = branch ] || die 'run this action for a branch, not for a tag'
	[[ $GITHUB_REF_NAME =~ ^[A-Za-z0-9._/-]+$ ]] || die "the branch name $GITHUB_REF_NAME has characters that this action does not support"
	head=$(git rev-parse HEAD)
	# In a copy, so that later steps find the files as they were.
	next=$temp/next
	git worktree add --quiet --detach "$next" HEAD

	local before after tag
	before=$(cd "$next" && "$program" tag --list 2>/dev/null) || before=
	(cd "$next" && "$program" version)
	after=$(cd "$next" && "$program" tag --list)
	if [ "$before" != "$after" ]; then
		for tag in $before; do
			git rev-parse --verify --quiet "refs/tags/$tag" >/dev/null ||
				printf '::warning::%s has no tag. If its release failed, run that workflow again.\n' "$tag"
		done
		if [ -n "$INPUT_VERSION_SCRIPT" ]; then (cd "$next" && bash -euo pipefail -c "$INPUT_VERSION_SCRIPT"); fi
		tags=$(new_words "$after" "$before")
		open_pull_request
		output next version
		output tags "$tags"
		return
	fi

	tags=
	for tag in $after; do has_release "$tag" || tags="$tags $tag"; done
	tags=${tags# }
	if [ -z "$tags" ]; then
		say 'there is nothing to release'
		output next nothing
		return
	fi
	if [ "$INPUT_RELEASE" = true ]; then
		find_files "$INPUT_FILES"
		[[ ${#files[@]} -eq 0 || $tags != *' '* ]] || die "the files can only be for one release, but there are more: $tags"
		for tag in $tags; do create_release "$tag"; done
	else
		say "a release is due: $tags"
	fi
	output next release
	output tags "$tags"
}

# The lines of the first text that are not in the second one, with spaces between them.
new_words() {
	local word words=
	for word in $1; do grep -qxF -- "$word" <<<"$2" || words="$words $word"; done
	printf '%s' "${words# }"
}

clean_up() {
	git worktree remove --force "$temp/next" 2>/dev/null || true
	rm -rf "$temp"
}

cd "$GITHUB_WORKSPACE"
temp=$(mktemp -d "$RUNNER_TEMP/toetag-XXXXXX")
trap clean_up EXIT
install_toetag

case $GITHUB_EVENT_NAME in
pull_request) check_pull_request ;;
push | schedule | workflow_dispatch) release ;;
# `pull_request_target` would run with the rights of the repo on the files of a stranger.
*) die "this action does not support the event $GITHUB_EVENT_NAME; use pull_request and push" ;;
esac
