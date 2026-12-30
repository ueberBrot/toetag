# toetag

`toetag` sets the versions and writes the changelogs of packages for [Blood](https://github.com/anomalyco/blood). It works like [changesets](https://github.com/changesets/changesets).

> [!WARNING]
> **Do not use `toetag` in production.** It is written in [Blood](https://github.com/anomalyco/blood), a new language that is not stable yet. Commands, settings and file formats can change without notice.

Each branch adds a small file that says what changed. A release takes all of these files, picks the next version and writes `CHANGELOG.md`.

## Install

```sh
curl -fsSL https://github.com/ueberBrot/toetag/releases/latest/download/install.sh | sh
```

This puts the program into `~/.local/bin`. It runs on macOS 15 or later with Apple silicon, and on Linux (arm64 and x86_64) with glibc 2.34 or later. You also need Git.

To get the latest release later, run `toetag upgrade`. To uninstall it, run `rm ~/.local/bin/toetag`.

## Use

After a change, describe it:

```sh
toetag add
```

`toetag` asks how far the version goes up, shows the next version for each answer, and asks what changed. It writes a file in `.toetag/`. Commit this file with your change. In a script, use options:

```sh
toetag add --bump patch --message "Fix the crash on empty input."
```

If a change needs no release, such as a fix in the tests, run `toetag add --empty`.

To see what waits for a release:

```console
$ toetag status
demo 0.0.1 -> 0.0.2
  patch  Fix the crash on empty input.
```

With `--verbose`, it also shows the names of the change files.

To make a release:

```sh
toetag version
git add --all && git commit --message "Release 0.0.2"
toetag tag
git push --follow-tags
```

`toetag version` changes `package.blood`, `CHANGELOG.md` and the version in the install lines of your `README.md`. Then it deletes the used files. `toetag` never commits and never pushes.

The [GitHub action](#github-action) can make the release for you.

### Change files

You can edit a change file, or write it by hand:

```md
---
"demo": patch
---

Fix the crash on empty input.
```

The first part has the name of the package and `patch`, `minor` or `major`. The text is Markdown.

## Commands

| Command | What it does |
| --- | --- |
| `toetag add` | Describes a change |
| `toetag status` | Shows the changes and the next version. With `--since main`, fails if your branch has no change file |
| `toetag version` | Makes the release in the files. `--dry-run` only shows it |
| `toetag tag` | Creates the Git tag. `--dry-run` only shows it |
| `toetag notes [VERSION]` | Prints the changelog of a version |
| `toetag pre enter <NAME>`, `toetag pre exit` | Starts and ends pre-releases |
| `toetag mcp` | Lets an agent use these commands |
| `toetag upgrade` | Installs the latest stable release |

`toetag <command> --help` has the details. With `--json`, all commands except `mcp` and `upgrade` print their answer or their error as one line of JSON.

### Agents

An agent can use the commands in the terminal, or as MCP tools in the folder where you start it:

```sh
claude mcp add toetag -- toetag mcp
codex mcp add toetag -- toetag mcp
```

## GitHub action

The action checks that each pull request has a change file. On `main`, it keeps a pull request open with the next release. When you merge that one, it creates the tag and the GitHub release.

Save this as `.github/workflows/release.yml`. Take the commit and the version from the [latest release](https://github.com/ueberBrot/toetag/releases/latest):

```yaml
name: Release

on:
  push:
    branches: [main]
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
    if: github.event_name == 'pull_request' && github.event.pull_request.user.login != 'dependabot[bot]'
    runs-on: ubuntu-24.04
    permissions:
      contents: read
    steps:
      - uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1 # v7.0.1
        with:
          fetch-depth: 0
          persist-credentials: false
      - uses: ueberBrot/toetag@<commit> # v<version>

  release:
    name: Release
    if: github.ref == 'refs/heads/main'
    runs-on: ubuntu-24.04
    permissions:
      contents: write
      pull-requests: write
    steps:
      - uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1 # v7.0.1
        with:
          fetch-depth: 0
          persist-credentials: false
      - uses: ueberBrot/toetag@<commit> # v<version>
```

If `CHANGELOG.md` has a section for the current version, the first run creates its release. If this version already has a tag on an older commit but no GitHub release, create the release first: `gh release create <tag> --verify-tag`.

In the settings of the repo, under Actions > General, select "Allow GitHub Actions to create and approve pull requests".

GitHub does not start other workflows by itself for what this action does:

- In the release pull request, select "Approve workflows to run" to start your checks.
- The new tag and the new release start no workflow. To add files to the release, build them in this workflow and use the input `files`.

Merge the release pull request only after the action added the newest changes of `main`. If a run stops, run it again. It creates only what is missing. [action.yml](action.yml) describes all inputs and outputs.

## Pre-releases

```sh
toetag pre enter rc
```

From now on, each `toetag version` makes the next pre-release: `0.1.0-rc.0`, `0.1.0-rc.1` and so on. The change files stay until the stable release. For that one, run `toetag pre exit`, and then `toetag version`. Its changelog has all changes since the last stable release.

## Workspaces

In a repo with a `workspace.blood`, `toetag` finds the packages itself. Each one gets its own `CHANGELOG.md`. A package without a `version` gets no release.

`toetag add` asks which packages changed. In a script, name them:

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

All packages have the same version, and one tag `v<version>` is for all of them. If you want something else, create `.toetag/config.json`:

```json
{
  "fixed": [["core", "cli"]],
  "linked": [["json", "yaml"]],
  "ignore": ["demo"]
}
```

- `fixed`: these packages always have the same version.
- `linked`: these packages get the same version if they change in the same release.
- `ignore`: these packages get no release, and their change files wait.

With `fixed` or `linked`, all other packages have their own versions, and the tags are `<package>-v<version>`. For own versions everywhere, use `{"fixed": []}`. If a package changes, each package that uses it gets at least a patch.

## Limits

- The action works only if the package or the workspace is in the root folder of the repo.
- Each version in `CHANGELOG.md` needs a heading such as `## 0.0.1`.
- Versions with build metadata, such as `1.0.0+build.5`, are an error.
- With own versions, a project can install two packages that share a third one only from the same commit. Use one tag for both, such as `github:<owner>/<repo>@cli-v0.3.0`.
- Windows and Macs with an Intel processor are not supported. On Linux, the processor needs AVX2 (x86_64) or ARMv8.2 (arm64, such as a Raspberry Pi 5).

## License

[ISC](LICENSE)
