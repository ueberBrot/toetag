---
title: Pre-releases
description: Release versions such as 1.0.0-rc.0 before the stable one.
---

## Start

```sh
toetag pre enter rc
```

From now on, `toetag version` makes pre-releases: `0.1.0-rc.0`, `0.1.0-rc.1` and so on. Each one needs a new change.

You can use another name, such as `beta`. After the first pre-release, you can change the name only to one that comes later in the alphabet, such as from `beta` to `rc`.

## Make the stable release

```sh
toetag pre exit
toetag version
```

The changelog of the stable release has all changes since the last stable one. That is why the change files stay in `.toetag/` during the pre-releases. Only the empty ones go.
