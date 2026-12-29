---
"toetag": patch
---

The first release.

- `toetag add` describes a change in a small file, so that branches do not conflict in the changelog.
- `toetag status` shows the next version, and lets CI find branches without a change file.
- `toetag version` sets the version, writes `CHANGELOG.md` and deletes the used files.
- `toetag tag` and `toetag notes` create the Git tag and print the text of the release.
