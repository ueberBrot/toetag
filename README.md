<a href="https://ueberbrot.github.io/toetag/"><img src="site/public/card.png" alt="Every change gets a tag. Two feet under a red sheet, with a toe tag for the package john_doe."></a>

# toetag

`toetag` sets the versions and writes the changelogs of [Blood](https://github.com/anomalyco/blood) packages. It works like [changesets](https://github.com/changesets/changesets): each change adds a small file, and a release uses all of them.

[Read the docs](https://ueberbrot.github.io/toetag/docs/)

## Install

```sh
curl -fsSL https://github.com/ueberBrot/toetag/releases/latest/download/install.sh | sh
```

It runs on macOS 15 or later with Apple silicon, and on Linux. [See what it needs](https://ueberbrot.github.io/toetag/docs/#install)

## Use

After a change, describe it. `toetag` asks how far the version goes up and what changed. Commit the new file with your change.

```sh
toetag add
```

To see the next version and its changes:

```console
$ toetag status
demo 0.0.1 -> 0.0.2
  patch  Fix the crash on empty input.
```

To make the release:

```sh
toetag version
git add --all && git commit --message "Release 0.0.2"
toetag tag
git push --follow-tags
```

`toetag version` sets the next version, writes `CHANGELOG.md` and deletes the used files. `toetag` never commits and never pushes.

## Let GitHub make the release

With the GitHub action, you only add change files and merge. It checks your pull requests and keeps one open with the next release. When you merge that one, it creates the tag and the GitHub release.

This command writes the workflow for your repo:

```sh
toetag init
```

[Set up the action](https://ueberbrot.github.io/toetag/docs/action/), or see it on [GitHub Marketplace](https://github.com/marketplace/actions/toetag-for-blood)

## More

- [Release several packages from one repo](https://ueberbrot.github.io/toetag/docs/workspaces/)
- [Make pre-releases](https://ueberbrot.github.io/toetag/docs/pre-releases/)
- [Use it with a coding agent](https://ueberbrot.github.io/toetag/docs/agents/)
- [All commands](https://ueberbrot.github.io/toetag/docs/commands/)
- [Limits](https://ueberbrot.github.io/toetag/docs/limits/)

## License

[ISC](LICENSE)
