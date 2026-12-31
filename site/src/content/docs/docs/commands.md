---
title: Commands
description: All commands of toetag with their options and exit codes.
---

`toetag <command> --help` shows the options of a command, with examples.

| Command | What it does |
| --- | --- |
| `toetag add` | Describes a change |
| `toetag status` | Shows the changes and the next version |
| `toetag version` | Sets the next version and writes the changelog |
| `toetag tag` | Creates the Git tag |
| `toetag notes [VERSION]` | Prints the changelog of a version |
| `toetag pre enter <NAME>` | Starts pre-releases |
| `toetag pre exit` | Ends pre-releases |
| `toetag init` | Sets up the [GitHub action](/toetag/docs/action/) |
| `toetag mcp` | Lets an [agent](/toetag/docs/agents/) use the commands |
| `toetag upgrade` | Installs the latest stable release |

## Options

| Option | What it does |
| --- | --- |
| `add --package <NAME[:BUMP]>` | Names a package in a workspace, with its own bump. You can use it more than once |
| `add --bump <BUMP>` | `patch`, `minor` or `major`, for each package without a bump of its own |
| `add --message <TEXT>` | The text for the changelog, in Markdown |
| `add --empty` | Says that the change needs no release |
| `status --since <REF>` | Fails if the branch has changes outside `.toetag/` since `REF`, but no new change file and no new version |
| `status --verbose` | Shows the names of the change files too |
| `version --dry-run` | Shows what a release would do, and changes nothing |
| `tag --dry-run` | Shows which tags are missing, and creates nothing |
| `tag --list` | Prints the tags of the current versions |
| `init --dry-run` | Shows the workflow, and creates nothing |

All commands have these options:

| Option | What it does |
| --- | --- |
| `--json` | Prints one line of JSON. It does not work with `mcp` and `upgrade` |
| `--color <WHEN>` | `never`, `always` or `auto`. `NO_COLOR` turns colors off too |
| `--help` | Shows the help |
| `--version` | Shows the version of `toetag` |

## Exit codes

| Code | What it means |
| --- | --- |
| `0` | It worked |
| `1` | It did not work, or `status --since` found no change file. The message says what to do |
| `2` | The command or its options are wrong |
