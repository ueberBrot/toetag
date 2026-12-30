# Working on toetag

Read `.agents/skills/blood/SKILL.md` before you change Blood code.

If users can notice your change, add a file for it: `blood run toetag.main -- add --bump patch --message "What changed."`

Do not edit the version or `CHANGELOG.md` by hand. `toetag version` writes them.

Do not commit symlinks. Blood refuses to install a package from a Git repository that contains one.

After a change of `install.sh`, `action.sh` or a command that they use, build the program and test them: `blood build --release -o /tmp/toetag && .github/tests/install.sh /tmp/toetag && .github/tests/action.sh /tmp/toetag`. This needs `gh`, `jq` and Python, but no network.
