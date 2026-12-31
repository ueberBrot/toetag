---
title: Limits
description: What toetag does not do.
---

- The [GitHub action](/toetag/docs/action/) works only on github.com, and only if the package or the workspace is in the root folder of the repo.
- Each version in `CHANGELOG.md` needs a heading such as `## 0.0.1`.
- Versions with build metadata, such as `1.0.0+build.5`, are an error.
- Before version 1.0, commands, settings and file formats can change. The changelog says what changed.

## Packages with separate versions

A project can install two packages of a workspace that share a third one only from the same commit. Use one tag for both, such as `github:<owner>/<repo>@cli-v0.3.0`.
