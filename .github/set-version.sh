#!/bin/sh
# Copies the version of package.blood into the program, which can't read that file.
set -eu
version=$(sed -n 's/^    version: "\(.*\)"$/\1/p' package.blood)
sed "s/version: \"toetag [^\"]*\"/version: \"toetag $version\"/" args.blood >args.blood.new
mv args.blood.new args.blood
grep -qF "version: \"toetag $version\"" args.blood
