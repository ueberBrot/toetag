#!/bin/sh
set -eu
dest=${1:?provide a fresh directory}
sums=$(cd "$(dirname "$0")" && pwd)/blood-checksums.txt
version=$(sed -n 's/^[[:space:]]*toolchain: "\([0-9.]*\)"$/\1/p' package.blood)
case "$version" in
'' | *[!0-9.]*)
	echo 'Expected one Blood version in package.blood' >&2; exit 1
	;;
esac
case "$(uname -s)-$(uname -m)" in
Darwin-arm64) target=macos-arm64 ;;
Linux-aarch64) target=linux-arm64 ;;
Linux-x86_64) target=linux-x86_64 ;;
*)
	echo 'Unsupported compiler target' >&2; exit 1
	;;
esac
file="blood-$version-$target.tar.gz"
sum=$(awk -v name="$file" '$2 == name {print $1}' "$sums")
case "$sum" in
'' | *[!a-f0-9]*)
	echo "Missing or ambiguous checksum for $file" >&2; exit 1
	;;
esac
test "${#sum}" -eq 64
if [ -e "$dest" ]; then
	echo "$dest already exists. Delete it, or choose another folder." >&2; exit 1
fi
mkdir -m 700 "$dest"
cd "$dest"
curl --proto '=https' --proto-redir '=https' --fail --location --silent --show-error --retry 3 -o "$file" \
	"https://github.com/anomalyco/blood/releases/download/v$version/$file"
printf '%s  %s\n' "$sum" "$file" >archive.sha256
if command -v shasum >/dev/null; then
	shasum -a 256 -c archive.sha256
else
	sha256sum -c archive.sha256
fi
tar -xzf "$file"
rm "$file" archive.sha256
test -s std-store/sysroot.k2
./blood --version
