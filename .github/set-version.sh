#!/bin/sh
# Copies the version of package.blood into the program, which can't read that file.
set -eu
version=$(sed -n 's/^    version: "\(.*\)"$/\1/p' package.blood)
sed "s/version: \"toetag [^\"]*\"/version: \"toetag $version\"/" main.blood >main.blood.new
mv main.blood.new main.blood
grep -qF "version: \"toetag $version\"" main.blood
