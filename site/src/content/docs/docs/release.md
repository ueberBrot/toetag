---
title: Make a release
description: Set the version, write the changelog and create the Git tag.
---

The [GitHub action](/toetag/docs/action/) can do all of this for you. This page shows the release by hand.

## See the next version

```console
$ toetag status
demo 0.0.1 -> 0.0.2
  patch  Fix the crash on empty input.
```

With `--verbose`, it also shows the names of the change files.

## Set the version

```sh
toetag version
```

This command does four things:

- It sets the next version in `package.blood`.
- It adds a section to `CHANGELOG.md`.
- It changes the version in the install lines of your `README.md`, such as `github:me/demo@v0.0.1`.
- It deletes the used change files.

If something is wrong, it changes no file. To see what it would do, run `toetag version --dry-run`.

This is the new section in `CHANGELOG.md`:

```text
## 0.0.2

### Patch Changes

- Fix the crash on empty input.
```

## Commit, tag and push

```sh
git add --all && git commit --message "Release 0.0.2"
toetag tag
git push --follow-tags
```

`toetag tag` creates the Git tag `v0.0.2` on your new commit.

## Get the text of a release

This prints the changelog of a version, for example for a GitHub release:

```sh
toetag notes v0.0.2
```

Without a version, it prints the current one.
