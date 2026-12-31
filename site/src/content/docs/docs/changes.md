---
title: Describe a change
description: Add a change file with toetag add, or write one by hand.
---

Run this after a change, on the same branch:

```sh
toetag add
```

`toetag` shows the next version for each answer, asks what changed, and writes a file in `.toetag/`. Commit this file with your change. Each change has its own file, so two branches do not conflict in the changelog.

In a script, use options:

```sh
toetag add --bump patch --message "Fix the crash on empty input."
```

## Patch, minor or major

The bump says how far the version goes up.

| Bump | From `0.0.1` | From `1.2.3` |
| --- | --- | --- |
| `patch` | `0.0.2` | `1.2.4` |
| `minor` | `0.1.0` | `1.3.0` |
| `major` | `1.0.0` | `2.0.0` |

If there are several changes, the biggest bump counts.

## Write the text for your users

The text goes into the changelog. Say what is different for the people who use your package. You can use Markdown.

## Edit a change file

You can edit a change file, or write it by hand, for example as `.toetag/my-change.md`. The name must end in `.md` and must not start with a dot. `toetag` ignores a `README.md`.

```text
---
"demo": patch
---

Fix the crash on empty input.
```

## Changes without a release

Some changes need no release, such as a fix in the tests. For these, add an empty change file:

```sh
toetag add --empty
```

## Check a branch

This command fails if your branch has changes outside `.toetag/` since `main`, but no new change file and no new version:

```sh
toetag status --since main
```

The [GitHub action](/toetag/docs/action/) does this for each pull request.
