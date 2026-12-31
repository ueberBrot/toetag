---
title: Workspaces
description: Release several Blood packages from one repo, with one version or with their own.
---

If your repo has a `workspace.blood`, `toetag` finds the packages itself. Each one gets its own `CHANGELOG.md`. A package without a `version` gets no release.

## Describe a change

`toetag add` asks which packages changed. If you run it in the folder of a package, it takes that one. In a script, name the packages:

```sh
toetag add --package core:minor --package cli:patch --message "Add a cache."
```

```console
$ toetag status
Next versions
  cli   0.0.1 -> 0.1.0
  core  0.0.1 -> 0.1.0

Waiting changes
  minor  core  Add a cache.
  patch  cli   Add a cache.
```

## One version for all

This is the default. All packages have the same version, and one tag `v<version>` is for all of them.

## Separate versions

If you want something else, create `.toetag/config.json`:

```json
{
  "fixed": [["core", "cli"]],
  "linked": [["json", "yaml"]],
  "ignore": ["demo"]
}
```

| Setting | What it does |
| --- | --- |
| `fixed` | These packages always have the same version |
| `linked` | These packages get the same version if they change in the same release |
| `ignore` | These packages get no release, and their change files wait |

With `fixed` or `linked`, all other packages have their own versions, and the tags are `<package>-v<version>`. If each package needs its own version, use `{"fixed": []}`.

If a package changes, each package that uses it gets at least a patch.
