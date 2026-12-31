---
title: Get started
description: Install toetag and make your first release of a Blood package.
---

`toetag` sets the versions and writes the changelogs of [Blood](https://blood-lang.org) packages. For each change, you add a small file that says what changed. A release takes all of these files, picks the next version and writes `CHANGELOG.md`.

If you know [changesets](https://github.com/changesets/changesets), you know how it works.

## Install

```sh wrap
curl -fsSL https://github.com/ueberBrot/toetag/releases/latest/download/install.sh | sh
```

This puts `toetag` into `~/.local/bin`. You also need Git.

| System | What it needs |
| --- | --- |
| macOS | Version 15 or later, on Apple silicon |
| Linux on x86_64 | glibc 2.34 or later, and a processor with AVX2 |
| Linux on arm64 | glibc 2.34 or later, and a processor with ARMv8.2, such as a Raspberry Pi 5 |

## Your first release

Run these commands in the folder of your package.

1. Describe a change. `toetag` asks how far the version goes up and what changed.

   ```sh
   toetag add
   ```

2. Look at the next version.

   ```console
   $ toetag status
   demo 0.0.1 -> 0.0.2
     patch  Fix the crash on empty input.
   ```

3. Set the new version and write the changelog. Then commit both.

   ```sh
   toetag version
   git add --all && git commit --message "Release 0.0.2"
   ```

4. Create the tag and push it.

   ```sh
   toetag tag
   git push --follow-tags
   ```

`toetag` never commits and never pushes. If you want that done for you, set up the [GitHub action](/toetag/docs/action/).

## Upgrade or uninstall

To get the latest release:

```sh
toetag upgrade
```

To uninstall `toetag`:

```sh
rm ~/.local/bin/toetag
```
