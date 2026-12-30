# Working on toetag

Read `.agents/skills/blood/SKILL.md` before you change Blood code.

All files in `src/` have the namespace `toetag`, also those in its folders. Put a test next to the code that it tests: Blood does not find tests outside `src/`.

If users can notice your change, add a file for it: `blood run toetag.main -- add --bump patch --message "What changed."` If they can't, run `blood run toetag.main -- add --empty`, because CI refuses a pull request without a new change file.

Do not edit the version or `CHANGELOG.md` by hand. `toetag version` writes them.

Do not commit symlinks. Blood refuses to install a package from a Git repository that contains one.

After a change of `install.sh`, `action.sh` or a command that they use, build the program and test them: `blood build --release -o /tmp/toetag && tests/install.sh /tmp/toetag && tests/action.sh /tmp/toetag`. This needs `gh`, `jq` and Python, but no network.
