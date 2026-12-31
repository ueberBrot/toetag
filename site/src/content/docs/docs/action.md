---
title: GitHub action
description: Let GitHub check pull requests and make your releases.
---

The action does three things:

- It checks that a pull request with changes outside `.toetag/` has a new change file or a new version. It skips the pull requests of Dependabot.
- It keeps a pull request open with the next release.
- When you merge that pull request, it creates the tag and the GitHub release.

## Set it up

1. Run this in your repo. It writes `.github/workflows/release.yml`.

   ```sh
   toetag init
   ```

2. Let GitHub Actions create pull requests. Open `https://github.com/<owner>/<repo>/settings/actions`, select "Allow GitHub Actions to create and approve pull requests" and save. `toetag init` prints this link, and a command that does the same.

3. Commit the file and push it. If you do that in a pull request, run `toetag add --empty` first and commit that file too.

Does `CHANGELOG.md` already have a section for the current version, but there is no tag and no GitHub release? Then the first run creates both, unless a change waits for the next release.

## Make a release

Merge the release pull request when the workflow for its newest commit is done.

GitHub does not start your other workflows by itself for what the action does:

- In the release pull request, select "Approve workflows to run" to start your checks.
- The new tag and the new release start no workflow. To add files to a release, build them in this workflow and use the input `files`. The [workflow of `toetag`](https://github.com/ueberBrot/toetag/blob/main/.github/workflows/release.yml) shows how.

If a run stops, run it again. It creates only what is missing.

## The workflow

This is `.github/workflows/release.yml`. `toetag init` fills in your default branch, and the commit and the version of your `toetag`.

```yaml
name: Release

on:
  push:
    branches: ["main"]
  pull_request:
  workflow_dispatch:

permissions: {}

# Without `queue`, GitHub cancels a waiting run when a newer one comes.
concurrency:
  group: release-${{ github.ref }}
  queue: max

jobs:
  check:
    name: Look for a change file
    if: github.event_name == 'pull_request'
    runs-on: ubuntu-24.04
    permissions:
      contents: read
    steps:
      - uses: ueberBrot/toetag@<commit> # v<version>

  release:
    name: Release
    if: github.ref == 'refs/heads/main'
    runs-on: ubuntu-24.04
    permissions:
      contents: write
      pull-requests: write
    steps:
      - uses: ueberBrot/toetag@<commit> # v<version>
```

## Inputs

| Input | What it does |
| --- | --- |
| `files` | Adds files to the GitHub release: one path or pattern in each line. The release becomes public when all files are there. It works only if the release has a single tag |
| `release` | With `false`, the action creates no release. The output `next` says if one is due, so that other jobs can build its files first |
| `token` | The token for the pull request, the tags and the releases |
| `version-script` | Shell commands that run after `toetag version`, for example to change the version in other files |
| `program` | The path of a `toetag` program to use instead of the released one |

## Outputs

| Output | What it says |
| --- | --- |
| `next` | `version` if there is a release pull request, `release` if a release is due or was created, or else `nothing`. It is empty for a pull request |
| `tags` | The tags for `next`, with spaces between them |

## Update the action

`toetag upgrade` updates only the program on your computer. Dependabot updates the action, if `.github/dependabot.yml` has the package ecosystem `github-actions`.
