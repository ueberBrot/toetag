#!/bin/sh
# Installs or updates toetag.
#
#   curl -fsSL https://github.com/ueberBrot/toetag/releases/latest/download/install.sh | sh
set -eu

say() { printf '%s\n' "$1"; }

die() {
	printf 'toetag: %s\n' "$1" >&2
	exit 1
}

usage() {
	cat <<'HELP'
Installs or updates toetag.

  sh install.sh [--version X.Y.Z] [--bin-dir DIR] [--from DIR]

--version  a release, instead of the latest one
--bin-dir  the folder for the program, instead of ~/.local/bin
--from     a folder with the archive and SHA256SUMS.txt, instead of a download
HELP
}

find_system() {
	case "$(uname -s)" in
	Darwin)
		# With Rosetta, `uname -m` says x86_64 on Apple silicon too.
		[ "$(/usr/sbin/sysctl -n hw.optional.arm64 2>/dev/null)" = 1 ] || die 'toetag needs a Mac with Apple silicon.'
		say macos-arm64
		;;
	Linux)
		case "$(uname -m)" in
		aarch64)
			grep -w asimddp /proc/cpuinfo | grep -qw atomics || die 'toetag needs a processor with ARMv8.2.'
			say linux-arm64
			;;
		x86_64)
			grep -qw avx2 /proc/cpuinfo || die 'toetag needs a processor with AVX2.'
			say linux-x86_64
			;;
		*) die "there is no toetag for this processor: $(uname -m)" ;;
		esac
		;;
	*) die "there is no toetag for this system: $(uname -s)" ;;
	esac
}

fetch() {
	if [ -n "$source" ]; then
		cp "$source/$1" "$stage/$1"
	else
		curl --proto '=https' --tlsv1.2 -fsSL --retry 3 -o "$stage/$1" "$remote/$1"
	fi
}

checksum() {
	if command -v sha256sum >/dev/null; then sha256sum <"$1"; else shasum -a 256 <"$1"; fi | cut -d ' ' -f 1
}

main() {
	# With it, `cd` could go to another folder.
	unset CDPATH
	version='' folder='' source=''
	while [ $# -gt 0 ]; do
		case $1 in
		-h | --help)
			usage
			exit 0
			;;
		--version | --bin-dir | --from) [ -n "${2:-}" ] || die "$1 needs a value" ;;
		*) die "there is no option $1; see sh install.sh --help" ;;
		esac
		case $1 in
		--version)
			version=${2#v}
			[ -n "$version" ] || die "$2 is not a version, such as 1.2.3"
			;;
		--bin-dir) folder=$2 ;;
		--from) source=$2 ;;
		esac
		shift 2
	done
	case $version in *[!0-9A-Za-z.-]*) die "$version is not a version, such as 1.2.3" ;; esac
	[ -n "$source" ] || command -v curl >/dev/null || die 'this script needs curl'
	folder=${folder:-${HOME:?}/.local/bin}
	system=$(find_system)

	mkdir -p -- "$folder" && [ -w "$folder" ] || die "you can't write to $folder; change its permissions, or run install.sh with another --bin-dir"
	folder=$(cd -- "$folder" && pwd)
	program=$folder/toetag
	[ ! -L "$program" ] || die "$program is a symbolic link; delete it, or choose another folder with --bin-dir"
	[ ! -d "$program" ] || die "$program is a folder; choose another one with --bin-dir"

	# In the same folder, so that the last step replaces the program at once.
	stage=$(mktemp -d "$folder/.toetag-XXXXXX")
	trap 'rm -rf "$stage"' EXIT
	trap 'exit 1' HUP INT TERM

	releases=https://github.com/ueberBrot/toetag/releases
	if [ -n "$version" ]; then remote=$releases/download/v$version; else remote=$releases/latest/download; fi
	archive=toetag-$system.tar.gz
	fetch SHA256SUMS.txt || die 'the checksums of the release are missing; nothing was installed'
	fetch "$archive" || die "the release has no $archive; nothing was installed"

	expected=$(awk -v name="$archive" '$2 == name { print $1 }' "$stage/SHA256SUMS.txt")
	# Also not two of them.
	case $expected in *[!0-9a-f]*) expected='' ;; esac
	[ ${#expected} -eq 64 ] || die "the release has no checksum for $archive; nothing was installed"
	[ "$(checksum "$stage/$archive")" = "$expected" ] || die 'the download does not have the checksum of the release; nothing was installed'

	tar -xzof "$stage/$archive" -C "$stage" toetag || die "$archive has no toetag; nothing was installed"
	new=$("$stage/toetag" --version </dev/null) || new=
	case $new in
	'toetag '*) ;;
	*) die 'the program does not start here; it needs macOS 15, or Linux with glibc 2.34; nothing was installed' ;;
	esac
	[ -z "$version" ] || [ "$new" = "toetag $version" ] || die "the release $version has another version inside: $new; nothing was installed"

	old=$("$program" --version </dev/null 2>/dev/null) || old=
	if [ -x "$program" ] && [ "$(checksum "$stage/toetag")" = "$(checksum "$program")" ]; then
		say "$new is already installed in $folder"
	else
		mv -f "$stage/toetag" "$program"
		case $old in
		'toetag '*) say "replaced toetag ${old#toetag } with ${new#toetag } in $folder" ;;
		*) say "installed $new in $folder" ;;
		esac
	fi

	found=$(command -v toetag || true)
	if [ -z "$found" ]; then
		say "your shell does not find it yet; add this line to ~/.zshrc or ~/.bashrc: export PATH=\"$folder:\$PATH\""
	elif [ "$(cd -- "$(dirname -- "$found")" && pwd -P)" != "$(cd -- "$folder" && pwd -P)" ]; then
		say "your shell uses another toetag first: $found"
	fi
}

# The shell reads all of this script before it starts, also if the download stops early.
main "$@"
