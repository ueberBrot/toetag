---
title: Coding agents
description: Let Claude Code, Codex or another agent add change files and make releases.
---

An agent can run `toetag` in the terminal. `toetag --help` tells it all it needs.

## MCP

An agent can also use the commands as MCP tools. They work in the folder where you start the agent.

For Claude Code:

```sh
claude mcp add toetag -- toetag mcp
```

For Codex:

```sh
codex mcp add toetag -- toetag mcp
```

For another agent, add the command `toetag mcp` as an MCP server on standard input and output.

## JSON

With `--json`, all commands except `mcp` and `upgrade` print their answer as one line of JSON:

```console
$ toetag status --json
{"packages":[{"name":"demo","version":"0.0.1","next":"0.0.2","ignored":false}],"changes":[{"file":".toetag/deep-meadow-laughs.md","packages":[{"name":"demo","bump":"patch"}],"text":"Fix the crash on empty input."}]}
```

An error has the form `{"error":{"message":"..."}}`. The message says what to do.
