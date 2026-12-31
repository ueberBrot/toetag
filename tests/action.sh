#!/usr/bin/env bash
# Tests action.sh with the real `gh`, against a small GitHub on this machine.
# The scenarios run at the same time, so each one has its own folder and its own GitHub.
# Usage: tests/action.sh <toetag program>
# shellcheck disable=SC2329 # `start` and `scenario` call functions by name.
set -euo pipefail

real=$(cd "$(dirname "$1")" && pwd)/$(basename "$1")
root=$(cd "$(dirname "$0")/.." && pwd)
temp=$(cd "$(mktemp -d)" && pwd -P)
trap 'rm -rf "$temp"' EXIT
server=
failed=0
export HTTP_PROXY GH_CONFIG_DIR GIT_CONFIG_GLOBAL=$temp/gitconfig GIT_CONFIG_NOSYSTEM=1 GH_HOST=github.localhost
git config --global user.name test
git config --global user.email test@example.invalid
git config --global init.defaultBranch main
git config --global core.safecrlf false

check() {
	if [ "$2" = "$3" ]; then
		printf 'ok %s\n' "$1"
	else
		printf 'FAILED %s\n  got:    %s\n  wanted: %s\n  log:    %s\n' "$1" "$2" "$3" "$(tail -n 5 <<<"$log")"
		failed=1
	fi
}
has() { if [[ $2 == *"$3"* ]]; then check "$1" x x; else check "$1" "$2" "… $3 …"; fi; }
# The action must fail with a text in the log.
stops() { if [ "$code" = 1 ]; then has "$1" "$log" "$2"; else check "$1" "$code" 1; fi; }

# Starts a new repo and a new GitHub. The files come from the function $1.
start() {
	[ -z "$server" ] || kill "$server"
	rm -rf "$temp/repo" "$temp/work" "$temp/port" "$temp"/state*
	git init --quiet --bare "$temp/repo"
	git clone --quiet "$temp/repo" "$temp/work" 2>/dev/null
	(cd "$temp/work" && "$1" && push 'The first commit')
	python3 "$root/tests/github.py" "$temp/repo" "$temp/state" >"$temp/port" &
	server=$!
	until [ -s "$temp/port" ]; do kill -0 "$server"; sleep 0.05; done
	HTTP_PROXY=http://127.0.0.1:$(cat "$temp/port")
	: >"$temp/state.log"
}
push() { git add --all && git commit --quiet --allow-empty --message "$1" && git push --quiet origin HEAD; }
one_package() {
	printf 'Package {\n    name: "demo"\n    version: "0.0.1"\n}\n' >package.blood
	printf 'blood pkg add github:me/demo@v0.0.1\n' >README.md
	echo same >other.txt
}
mkdir_only() { mkdir lib && one_package && mv package.blood lib; }
change() { mkdir -p .toetag && printf -- '---\n"%s": %s\n---\n\n%s\n' "$2" "$3" "$4" >".toetag/$1.md"; }
work() { (cd "$temp/work" && git pull --quiet && "$@" && push "$*"); }
# As the button of the pull request.
merge() {
	work git merge --quiet --no-edit origin/toetag/release-main
	set_state '.pulls |= map(if .owner == "me" then .state = "closed" else . end)'
}
repo() { git -C "$temp/repo" "$@"; }
state() { jq -r "$1" "$temp/state"; }
set_state() {
	jq "$1" "$temp/state" >"$temp/state.new"
	mv "$temp/state.new" "$temp/state"
}

# run <event> [NAME=value...]: runs the action as in a workflow, for the commit `at` or the newest one.
# Around its own checkout there is one of the job, which must stay as it is.
at=HEAD
run() {
	local event=$1
	shift
	rm -rf "$temp/clone" "$temp/runner"
	mkdir "$temp/runner"
	git clone --quiet "$temp/repo" "$temp/clone"
	git clone --quiet "$temp/repo" "$temp/clone/.toetag-checkout"
	git -C "$temp/clone/.toetag-checkout" checkout --quiet --detach "$(repo rev-parse "$at")"
	: >"$temp/output"
	code=0
	log=$(cd / && env GITHUB_EVENT_NAME="$event" GITHUB_WORKSPACE="$temp/clone" GITHUB_REPOSITORY=me/demo GITHUB_REF_NAME=main \
		GITHUB_REF_TYPE=branch GITHUB_BASE_REF=main GITHUB_ACTION_PATH="$root" GITHUB_OUTPUT="$temp/output" RUNNER_TEMP="$temp/runner" \
		INPUT_TOKEN=secret INPUT_RELEASE=true INPUT_FILES='' INPUT_VERSION_SCRIPT='' INPUT_PROGRAM="$real" CHECKOUT_RESULT=success \
		GITHUB_SERVER_URL=https://github.com PULL_REQUEST_AUTHOR=me PULL_REQUEST_NUMBER=7 INPUT_REQUIRE_CHANGE_FILE=false "$@" "$root/action.sh" 2>&1) || code=$?
	out=$(tr '\n' ' ' <"$temp/output")
	left=$(ls -A "$temp/runner")
	[ -z "$left" ] || check 'nothing is left' "$left" ''
	left=$(git -C "$temp/clone" status --porcelain)
	[ -z "$left" ] || check 'the checkout stays the same' "$left" ''
	[[ $log != *secret* ]] || check 'the token is not in the log' "$log" ''
}

workspace() {
	mkdir -p .toetag a b
	echo 'Workspace { members: ["*"] }' >workspace.blood
	echo '{"fixed": []}' >.toetag/config.json
	for name in a b; do printf 'Package {\n    name: "%s"\n    version: "0.1.0"\n}\n' "$name" >"$name/package.blood"; done
	change x a patch 'Fix a.'
	change y b minor 'Add b.'
}
own_package() {
	mkdir -p .github src/cli
	cp "$root/package.blood" "$root/README.md" .
	cp "$root/.github/set-version.sh" .github/
	cp "$root/src/cli/args.blood" src/cli/
}

releases() {
	start one_package
	run push
	check 'nothing waits' "$code $out" '0 next=nothing '
	check 'then nothing changes on GitHub' "$(grep -cv '^GET' "$temp/state.log")" 0

	# shellcheck disable=SC2016 # It must not expand.
	evil='Fix `a`. $(touch '"$temp"'/pwned) "; exit 1; '\'' ##[error]x @me'
	work change a demo patch "$evil"
	run push
	check 'a change opens a pull request' "$code $out" '0 next=version tags=v0.0.2 '
	check 'its title and branches' "$(state '.pulls | map("\(.number) \(.title) \(.head) \(.base)") | join(",")')" '2 Release v0.0.2 toetag/release-main main'
	has 'its text' "$(state '.pulls[0].body')" "# v0.0.2

### Patch Changes

- $evil"
	check 'one commit on top of main' "$(repo log --format=%s main..toetag/release-main)" 'Release v0.0.2'
	check 'the commit has only the files of the release' "$(repo diff --name-status main toetag/release-main | tr '\t\n' '  ')" \
		'D .toetag/a.md A CHANGELOG.md M README.md M package.blood '
	check 'no text ran as a command' "$(find "$temp" -name pwned)" ''
	[[ $log != *'##['* ]] || check 'the log has no command' "$log" ''

	old=$(repo rev-parse toetag/release-main)
	run push
	check 'a second run keeps the commit' "$code $(repo rev-parse toetag/release-main)" "0 $old"
	check 'and the pull request' "$(state '.pulls | length')" 1

	# A stranger has a branch with the same name.
	set_state '.pulls = [{number: 1, state: "open", owner: "stranger", head: "toetag/release-main", base: "main", title: "x", body: "x"}] + .pulls'
	work change b demo minor 'Add b.'
	run push
	check 'another change updates the pull request' "$code $(state '.pulls | map("\(.number) \(.title)") | join(",")')" '0 1 x,2 Release v0.1.0'
	has 'and its text' "$(state '.pulls[1].body')" 'Add b.'
	check 'its commit is new and on top of main' "$(repo log --format=%s main..toetag/release-main)" 'Release v0.1.0'

	merge
	run push INPUT_RELEASE=false
	check 'after the merge, a release is due' "$code $out" '0 next=release tags=v0.1.0 '
	check 'but does not start' "$(state '.releases | length')" 0

	mkdir "$temp/dist"
	echo one >"$temp/dist/one.tar.gz"
	echo two >"$temp/dist/two.tar.gz"
	run push INPUT_FILES="$temp/dist/##[none]-*"
	check 'a file that is missing stops the release' "$code $(state '.releases | length')" '1 0'
	has 'and its name is no command in the log' "$log" 'dist/## [none]-*'
	echo x >"$temp/dist/a#b"
	run push INPUT_FILES="$temp/dist/a#b"
	stops 'a file with a # is refused' 'has a # in its name'
	rm "$temp/dist/a#b"
	echo 'POST /repos/me/demo/upload 403' >"$temp/state.fail"
	run push INPUT_FILES="$temp/dist/*.gz"
	check 'an upload that fails leaves nothing' "$code $(state '.releases | length') $(repo tag)" '1 0 '
	set_state '.releases = [{id: 50, draft: true, tag_name: "v0.1.0", assets: [], author: {login: "github-actions[bot]"}, target_commitish: ("a" * 40)}, {id: 51, draft: true, tag_name: "v0.1.0", assets: [], author: {login: "github-actions[bot]"}, target_commitish: "main"}, {id: 52, draft: true, tag_name: "v9.0.0", assets: [], author: {login: "github-actions[bot]"}, target_commitish: ("a" * 40)}, {id: 53, draft: true, tag_name: "v0.1.0", assets: [], author: {login: "me"}, target_commitish: ("a" * 40)}]'
	repo tag v2024.01 main~1
	run push INPUT_FILES="$temp/dist/one.tar.gz"$'\n\n'"$temp/dist/*.gz"
	repo tag --delete v2024.01 >/dev/null
	check 'the next run creates the release' "$code $out" '0 next=release tags=v0.1.0 '
	if [ "$(state '.releases[-1].make_latest')" = false ]; then check 'a strange tag is not a later version' false ''; fi
	check 'with all files, and without the old draft' "$(state '.releases | map("\(.id) \(.tag_name) \(.name) \(.draft) \(.prerelease) \([.assets[].name] | sort | join("+"))") | join(",")')" \
		"51 v0.1.0 null true null ,52 v9.0.0 null true null ,53 v0.1.0 null true null ,$(state '.releases[-1].id') v0.1.0 v0.1.0 false false one.tar.gz+two.tar.gz"
	check 'its text' "$(state '.releases[-1].body')" "### Minor Changes

- Add b.

### Patch Changes

- $evil"
	check 'its tag' "$(repo rev-parse v0.1.0)" "$(repo rev-parse main)"
	run push
	check 'the same run again does nothing' "$code $out $(state '.releases | length')" '0 next=nothing  4'

	work touch new.txt
	run push
	check 'a later commit without a change does nothing' "$code $out" '0 next=nothing '

	work "$real" pre enter rc
	work change c demo patch 'Fix c.'
	run push
	check 'the next version is a pre-release' "$out" 'next=version tags=v0.1.1-rc.0 '
	[[ $log != *'::warning::'* ]] || check 'without a warning' "$log" ''
	merge
	run push
	check 'and its release too' "$code $(state '.releases[-1] | "\(.tag_name) \(.prerelease)"')" '0 v0.1.1-rc.0 true'
}

errors() {
	start one_package
	work change d demo patch 'Fix d.'
	run push
	merge
	repo tag v0.0.2 main~1
	run push
	check 'a tag on another commit stops the release' "$code" 1
	has 'and says so' "$log" 'the tag v0.0.2 is on another commit and has no GitHub release'
	repo tag --force --annotate --message x v0.0.2 main >/dev/null
	run push
	check 'a tag without a release gets one' "$code $(state '.releases[-1].tag_name')" '0 v0.0.2'
	repo tag --delete v0.0.2 >/dev/null
	old=$(repo rev-parse main)
	set_state '.releases |= map(select(.tag_name != "v0.0.2"))'
	work sh -c 'mkdir -p .github/workflows && echo x >.github/workflows/x.yml'
	at=$old run push
	stops 'GitHub refuses a release for older workflows' 'the run for the newest commit can create it'
	run push
	check 'the newest commit gets it' "$code $out $(state '.releases[-1].tag_name')" '0 next=release tags=v0.0.2  v0.0.2'
	echo 'POST /repos/me/demo/releases 403' >"$temp/state.fail"
	set_state '.releases |= map(select(.tag_name != "v0.0.2"))'
	run push
	stops 'names the permission for a release' 'did not create the release v0.0.2; the lines above say why. The job needs the permission "contents: write"'
	run push
	echo 'GET /repos/me/demo/releases/tags 403' >"$temp/state.fail"
	run push
	check 'an error of GitHub is no missing release' "$code $(state '.releases | length')" '1 1'
	for wrong in GITHUB_EVENT_NAME=pull_request_target:'does not support the event pull_request_target' GITHUB_REF_TYPE=tag:'for a branch, not for a tag' 'GITHUB_REF_NAME=a"b:has characters that'; do
		run push "${wrong%%:*}"
		check "refuses ${wrong%%:*}" "$code" 1
		has 'and says why' "$log" "${wrong#*:}"
	done
	requests=$(wc -l <"$temp/state.log")
	run push GITHUB_SERVER_URL=https://github.example
	stops 'the token goes only to github.com' 'works only on github.com'
	check 'and no request goes out' "$(wc -l <"$temp/state.log")" "$requests"
	run merge_group
	check 'a merge queue passes' "$code" 0
	work change e demo patch 'Fix e.'
	set_state '.forbid_pulls = true | .pulls = []'
	run push
	stops 'names the setting for pull requests' 'at https://github.com/me/demo/settings/actions, select "Allow GitHub Actions to create and approve pull requests"'
	echo 'POST /repos/me/demo/pulls 403' >"$temp/state.fail"
	run push
	stops 'names the permission for pull requests' 'does not have the permission "pull-requests: write"'
	work change f demo patch 'Fix f.'
	echo 'POST /repos/me/demo/git/trees 403' >"$temp/state.fail"
	run push
	stops 'names the permission for the commit' 'does not have the permission "contents: write"'
	run push INPUT_PROGRAM=nope/toetag
	stops 'names a program that is missing' 'there is no program nope/toetag'
	run push CHECKOUT_RESULT=failure
	stops 'names the permission for the checkout' 'in a private repo the permission "contents: read"'
	work sh -c 'printf nonsense >.toetag/bad.md'
	run push
	stops 'a wrong change file stops it' '.toetag/bad.md does not start with a line ---'
}

old_pull_request() {
	start one_package
	first=$(repo rev-parse main)
	work change a demo patch 'Fix a.'
	run push
	old=$(repo rev-parse main)
	work change b demo minor 'Add b.'
	run push
	new=$(repo rev-parse toetag/release-main)
	at=$old run push
	check 'a run for an old commit changes nothing' "$code $out $(state '.pulls | map(.title) | join(",")')" '0 next=nothing  Release v0.1.0'
	check 'also not the branch' "$(repo rev-parse toetag/release-main)" "$new"
	at=$first run push
	check 'nor does it close the pull request' "$code $(state '.pulls | map(.state) | join(",")')" '0 open'
	work rm .toetag/a.md .toetag/b.md
	run push
	check 'without changes, the pull request closes' "$code $out $(state '.pulls | map(.state) | join(",")')" '0 next=nothing  closed'
	work change c demo patch 'Fix c.'
	run push
	check 'and the next change opens a new one' "$code $(state '.pulls | map("\(.state) \(.title)") | join(",")')" '0 closed Release v0.1.0,open Release v0.0.2'
	work change e demo minor 'Add e.'
	echo 'PATCH /repos/me/demo/git/refs 502' >"$temp/state.fail"
	run push
	check 'after another error, the pull request stays' "$code $(state '.pulls | map(.state) | join(",")')" '1 closed,open'
	echo 'PATCH /repos/me/demo/git/refs 422' >"$temp/state.fail"
	run push
	check 'a branch that GitHub does not update gets a successor' "$code $(state '.pulls | map("\(.state) \(.title)") | join(",")')" '0 closed Release v0.1.0,closed Release v0.0.2,open Release v0.1.0'
	check 'on top of main' "$(repo log --format=%s main..toetag/release-main)" 'Release v0.1.0'
	work rm .toetag/e.md
	run push
	work change d demo patch 'Fix d.'
	merge
	run push
	check 'a merge before the last update releases later' "$code $out $(state '.pulls[-1].title')" '0 next=version tags=v0.0.3  Release v0.0.3'
	has 'with a warning' "$log" '::warning::v0.0.2 has no tag.'
	repo tag v0.0.2 main~1
	merge
	repo tag v0.1.0 main~1
	run push
	check 'a lower version is not the latest one' "$code $(state '.releases[-1] | "\(.tag_name) \(.prerelease) \(.make_latest)"')" '0 v0.0.3 false false'
}

pull_requests() {
	start one_package
	repo symbolic-ref HEAD refs/heads/work
	(cd "$temp/work" && git checkout --quiet -b work && echo x >x && push x)
	# This tag has the changes already.
	repo tag origin/main work
	run pull_request INPUT_TOKEN= 'PULL_REQUEST_AUTHOR=dependabot[bot]'
	check 'Dependabot needs none' "$code $(wc -l <"$temp/state.log" | tr -d ' ')" '0 0'
	# Somebody else copied the text.
	jq -n '{pulls: [], releases: [], next: 2, comments: [{fullDatabaseId: "1", viewerDidAuthor: false, body: "<!-- toetag: no change file -->"}, {fullDatabaseId: "2", viewerDidAuthor: true, body: "x"}]}' >"$temp/state"
	run pull_request
	check 'without a change file, it passes with a comment' "$code $(state '.comments | length')" '0 3'
	has 'which says what to do' "$(state '.comments[2].body')" 'If they can'\''t, you can merge it as it is.'
	has 'and with a notice' "$log" '::notice title=No change file::'
	run pull_request INPUT_REQUIRE_CHANGE_FILE=true
	check 'it fails if the repo wants that' "$code $(state '.comments | length')" '1 3'
	has 'and changes the comment' "$(state '.comments[2].body')" 'run `toetag add --empty`'
	echo 'POST /graphql 403' >"$temp/state.fail"
	run pull_request
	check 'no right to comment does not stop it' "$code" 0
	has 'but the log says why' "$log" 'the job needs the permission "pull-requests: write"'
	(cd "$temp/work" && change a demo wrong x && push x)
	run pull_request
	check 'a change file that is not valid always fails' "$code" 1
	(cd "$temp/work" && change a demo patch x && push x)
	run pull_request
	check 'with a change file, the comment goes away' "$code $(state '[.comments[].fullDatabaseId] | join(" ")')" '0 1 2'
	: >"$temp/state.log"
	run pull_request INPUT_REQUIRE_CHANGE_FILE=true
	check 'then nothing changes on GitHub' "$code $(sort -u "$temp/state.log")" '0 POST /graphql'
}

other_files() {
	start one_package
	work change a demo patch x
	run push INPUT_VERSION_SCRIPT=$'cp package.blood copy.txt\n[ -z "${GH_TOKEN:-}${INPUT_TOKEN:-}" ]\nchmod 755 other.txt'
	check 'the version script changes more' "$code $(repo show toetag/release-main:copy.txt | grep -c 0.0.2) $(repo ls-tree toetag/release-main other.txt | cut -c1-6)" '0 1 100755'
	run push INPUT_VERSION_SCRIPT=$'false\ntrue'
	check 'a version script that fails stops it' "$code" 1
	run push INPUT_VERSION_SCRIPT='ln -sf package.blood other.txt'
	check 'a link stays a link' "$code $(repo ls-tree toetag/release-main other.txt | cut -c1-6) $(repo show toetag/release-main:other.txt)" '0 120000 package.blood'
	run push INPUT_VERSION_SCRIPT='printf "\377" >other.txt'
	stops 'a file that is no text is refused' 'the version script can only change text files'

	start one_package
	work sh -c 'echo "* text eol=crlf" >.gitattributes'
	work change a demo patch x
	run push
	check 'the files are as Git has them' "$code $(repo diff --name-status main toetag/release-main | tr '\t\n' '  ')$(repo show toetag/release-main:README.md | tr '\r' R)" \
		'0 D .toetag/a.md A CHANGELOG.md M README.md M package.blood blood pkg add github:me/demo@v0.0.2'

	start one_package
	work sh -c 'echo CHANGELOG.md >.gitignore'
	work change a demo patch x
	run push
	stops 'a changelog that Git ignores stops the release' 'Git ignores CHANGELOG.md'
	work rm .gitignore
	repo tag v0.0.2 main
	run push
	stops 'a version that has a tag already stops it too' 'the tag v0.0.2 exists already'
	check 'both without a request to GitHub' "$(cat "$temp/state.log")" ''
}

long_text() {
	start one_package
	work change a demo patch "$(head -c 70000 /dev/zero | tr '\0' x)"
	run push
	check 'the pull request has no text' "$code $(state '.pulls[0].body | contains("The text is too long for this page.")')" '0 true'
	merge
	run push
	check 'the release has it' "$code $(state '.releases[0].body | length > 70000')" '0 true'
}

job_files() {
	start one_package
	work change a demo patch x
	run push
	merge
	run push INPUT_FILES=$'nothing.txt'
	stops 'names a file that is in none of them' 'there is no file nothing.txt for the release'
	# The checkout of the job has another branch, with a new file and without one of main.
	(cd "$temp/work" && git checkout --quiet -b job && git rm --quiet other.txt && echo x >built.txt && push x)
	repo symbolic-ref HEAD refs/heads/job
	at=main run push INPUT_FILES=$'other.*\nbuilt.txt\nREADME.md\nREADME*'
	check 'finds both' "$code $(state '.releases[0].assets | map(.name) | sort | join(",")')" '0 README.md,built.txt,other.txt'
	start mkdir_only
	run push
	stops 'a repo without a package' 'there is no package.blood or workspace.blood in the root folder of the repo'
}

several_packages() {
	mkdir "$temp/dist"
	echo one >"$temp/dist/one.tar.gz"
	start workspace
	run push
	check 'each package has a tag' "$code $out $(state '.pulls[0].title')" '0 next=version tags=a-v0.1.1 b-v0.2.0  Release a-v0.1.1, b-v0.2.0'
	merge
	run push INPUT_FILES="$temp/dist/one.tar.gz"
	stops 'the files can not be for both' 'the files can only be for one release'
	# The first release is there, and then GitHub fails.
	# shellcheck disable=SC2016 # The script expands them.
	printf '#!/bin/sh\ncase "$*" in "release create b-"*) kill $PPID; exit 1 ;; esac\nexec "%s" "$@"\n' "$(command -v gh)" >"$temp/dist/gh"
	chmod 755 "$temp/dist/gh"
	run push PATH="$temp/dist:$PATH"
	check 'a stop between two releases' "$([ "$code" != 0 ] && echo stopped) $(state '.releases | map(.tag_name) | join(",")')" 'stopped a-v0.1.1'
	echo 'GET /repos/me/demo/pulls 403' >"$temp/state.fail"
	run push
	check 'the next run creates only the missing one' "$code $out $(state '.releases | map(.tag_name) | join(",")')" '0 next=release tags=b-v0.2.0  a-v0.1.1,b-v0.2.0'
	has 'an error after the release is only a warning' "$log" '::warning::The action could not look'
	has 'with its own text' "$(state '.releases[1].body')" 'Add b.'
}

this_repo() {
	start own_package
	work change a toetag minor 'Add a.'
	run push INPUT_VERSION_SCRIPT=.github/set-version.sh
	own=$(state '.pulls[0].title' | sed 's/^Release v//')
	check 'the version script changes the program too' "$code $(repo diff --name-status main toetag/release-main | tr '\t\n' '  ')" \
		'0 D .toetag/a.md A CHANGELOG.md M package.blood M src/cli/args.blood '
	has 'to the same version' "$(repo show toetag/release-main:src/cli/args.blood)" "version: \"toetag $own\""

	code=0
	log=$(cd "$temp/work" && : >package.blood && .github/set-version.sh 2>&1) || code=$?
	stops 'the script needs a version' 'package.blood has no version'
}

program() {
	start one_package
	version=$("$real" --version)
	mkdir -p "$temp/release" "$temp/net"
	for system in macos-arm64 linux-arm64 linux-x86_64; do tar -czf "$temp/release/toetag-$system.tar.gz" -C "$(dirname "$real")" "$(basename "$real")"; done
	(cd "$temp/release" && if command -v sha256sum >/dev/null; then sha256sum ./*.gz; else shasum -a 256 ./*.gz; fi | sed 's|\./||' >SHA256SUMS.txt)
	# shellcheck disable=SC2016 # The fake one expands them.
	printf '#!/bin/sh\nfor last; do :; done\necho "$last" >>"%s/asked"\nwhile [ "$1" != -o ]; do shift; done\ncp "%s/release/${last##*/}" "$2"\n' "$temp" "$temp" >"$temp/net/curl"
	chmod 755 "$temp/net/curl"
	run push INPUT_PROGRAM= PATH="$temp/net:$PATH"
	check 'downloads one fixed release' "$code $(head -n 1 "$temp/asked")" "0 https://github.com/ueberBrot/toetag/releases/download/v${version#toetag }/SHA256SUMS.txt"
	for system in macos-arm64 linux-arm64 linux-x86_64; do echo x >>"$temp/release/toetag-$system.tar.gz"; done
	run push INPUT_PROGRAM= PATH="$temp/net:$PATH"
	stops 'and checks it' 'does not have the checksum of the release'
}

# scenario <name>: runs one of them in a folder of its own.
scenario() {
	temp=$temp/$1
	GH_CONFIG_DIR=$temp/gh
	mkdir "$temp"
	trap '[ -z "$server" ] || kill "$server"' EXIT
	"$1"
	return "$failed"
}
scenarios=(releases errors old_pull_request pull_requests other_files long_text job_files several_packages this_repo program)
pids=()
for name in "${scenarios[@]}"; do
	scenario "$name" >"$temp/$name.log" 2>&1 &
	pids+=("$!")
done
for i in "${!scenarios[@]}"; do
	wait "${pids[i]}" || failed=1
	printf '# %s\n' "${scenarios[i]}"
	cat "$temp/${scenarios[i]}.log"
done
exit "$failed"
