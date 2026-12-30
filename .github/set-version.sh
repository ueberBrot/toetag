#!/bin/sh
# Copies the version of package.blood into the program, which can't read that file.
set -eu
args=src/cli/args.blood
version=$(sed -n 's/^    version: "\(.*\)"$/\1/p' package.blood)
[ -n "$version" ] || { echo 'package.blood has no version that this script can read' >&2; exit 1; }
sed "s/version: \"toetag [^\"]*\"/version: \"toetag $version\"/" "$args" >"$args.new"
mv "$args.new" "$args"
grep -qF "version: \"toetag $version\"" "$args"
