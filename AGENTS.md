# Working on toetag

Read `.agents/skills/blood/SKILL.md` before you change Blood code.

If users can notice your change, add a file for it: `blood run toetag.main -- add --bump patch --message "What changed."`

Do not edit the version or `CHANGELOG.md` by hand. `toetag version` writes them.

Do not commit symlinks. Blood refuses to install a package from a Git repository that contains one.
