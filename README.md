# toetag

A command-line tool that writes the changelog and sets the version of a Blood package. It works like [changesets](https://github.com/changesets/changesets).

Each change adds a small file that says what changed. A release takes all of these files, picks the next version and writes `CHANGELOG.md`. Branches do not conflict, because each one adds its own file.

## Install

You need Blood 0.0.26 and Git. Take the tag from the [latest release](https://github.com/ueberBrot/toetag/releases/latest):

```sh
git clone --branch v<version> https://github.com/ueberBrot/toetag
cd toetag
blood build --release -o ~/.local/bin/toetag
```

You can use any other folder in your `PATH`. `toetag` is tested on macOS and Linux. Windows is untested.

`blood pkg add` does not work for `toetag`, because Blood cannot run a program from a dependency.

## Use

Run `toetag` in the folder of the package. When you change something, describe it:

```console
$ toetag add
Bump demo 0.0.1 by patch, minor or major? patch
What changed? Fix the crash on empty input.
created .toetag/warm-island-walks.md
```

Commit the new file with your change. To see what waits for a release, run `toetag status`:

```console
$ toetag status
demo 0.0.1 -> 0.0.2
  patch  warm-island-walks.md  Fix the crash on empty input.
```

To make a release, run `toetag version`, commit the result, and create the tag:

```console
$ toetag version
demo 0.0.1 -> 0.0.2
  changed CHANGELOG.md
  changed README.md
  deleted .toetag/warm-island-walks.md
  changed package.blood
$ git add --all && git commit --quiet --message "Release 0.0.2"
$ toetag tag
created the tag v0.0.2; to release it, run git push origin v0.0.2
```

`toetag` never commits and never pushes.

## Change files

A change file has the name of the package, the bump and a text in Markdown:

```md
---
"demo": patch
---

Fix the crash on empty input.
```

You can edit it, for example to add more lines, or write it by hand. The name can be anything that ends with `.md`, except `README.md` and names that start with a dot.

## Commands

### `toetag add`

Scripts and agents can give the answers as options:

```sh
toetag add --bump minor --message "Add the option --quiet."
```

If a change needs no release, such as a fix in the tests, run `toetag add --empty`. It creates a file without a bump. `toetag version` deletes it and does not add it to the changelog.

### `toetag status`

Shows the changes in `.toetag/` and the next version. It also finds the errors that would stop `toetag version`.

With `--since main`, it fails if your branch changed other files since it left `main`, but adds no change file. Files that are not committed yet count too. A branch that changes the version is a release and needs no change file.

### `toetag version`

Uses the biggest bump of all change files. A minor bump turns `0.0.1` into `0.1.0`, and a major bump turns it into `1.0.0`. The command changes these files:

- `package.blood`
- `README.md`, only the version in `github:<owner>/<package>@v<version>`
- `CHANGELOG.md`, with a new section at the top

It also deletes the change files. If something is wrong, it changes nothing. If you stop it halfway, the next run tells you to restore the files with Git. `CHANGELOG.md` then still has the texts of change files that you did not commit. If `CHANGELOG.md` is new, delete it last.

### `toetag tag`

Creates the tag `v<version>` on the current commit, or does nothing if it is already there. It refuses if changes in `.toetag/` still wait for a release, if some files are not committed, or if the tag exists on another commit.

### `toetag notes [VERSION]`

Prints the changelog section of a version, such as `0.0.2` or `v0.0.2`. Without a version, it takes the current one.

## In GitHub Actions

If the workflow already installs Blood, this step installs `toetag`:

```yaml
- run: |
    git clone --depth 1 --branch v<version> https://github.com/ueberBrot/toetag "$RUNNER_TEMP/toetag"
    cd "$RUNNER_TEMP/toetag"
    blood build --release -o toetag
    echo "$PWD" >> "$GITHUB_PATH"
```

Check that each pull request has a change file:

```yaml
- uses: actions/checkout@v7
  with:
    fetch-depth: 0
- run: toetag status --since "origin/$GITHUB_BASE_REF"
```

Use the changelog as the text of a GitHub release, in a workflow that runs when you push a tag. The job needs the permission `contents: write`:

```yaml
- uses: actions/checkout@v7
- run: toetag notes "$GITHUB_REF_NAME" > notes.md
- run: gh release create "$GITHUB_REF_NAME" --verify-tag --notes-file notes.md
  env:
    GH_TOKEN: ${{ github.token }}
```

## Limits

- One package per repo. A `workspace.blood` is an error.
- In `CHANGELOG.md`, each version must have a heading such as `## 0.0.1`.
- No prerelease versions, such as `1.0.0-beta.1`.

## License

[ISC](LICENSE)
