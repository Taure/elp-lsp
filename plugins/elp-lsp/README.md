# elp-lsp

Erlang code intelligence for Claude Code through the
[Erlang Language Platform](https://github.com/WhatsApp/erlang-language-platform)
(ELP) language server: compiler, lint and eqWAlizer diagnostics after every
edit, go to definition, find references, call hierarchy, document and
workspace symbols, and hover, for `.erl`, `.hrl` and `.escript` files in
rebar3 projects.

It also ships:

- A skill that tells Claude to use the language server instead of grep for
  Erlang symbols, and when not to trust an answer.
- Hooks for the cases where ELP answers wrong without saying so. Claude Code
  does not tell a language server about file changes, so ELP loads a project
  once and never reloads it. At session start the plugin checks that the
  project's dependencies are built before ELP loads, and tells Claude to build
  them first. After compiles, dependency changes and `rebar.config` or
  `.elp.toml` edits it tells Claude that ELP is stale.

## Install

```
/plugin install elp-lsp --marketplace Taure/elp-lsp
```

Then restart Claude Code. Older versions: `/plugin marketplace add Taure/elp-lsp`
and `/plugin install elp-lsp@elp-lsp`.

## Requirements

`elp` on `PATH` (pick the release asset for your OTP major) and a rebar3
project.

## What it runs

- `elp server`, the language server, from your `PATH`.
- Two local shell scripts as hooks. They read files in the project
  (`rebar.config`, `rebar.lock`, `.elp.toml`, `_build/`) and write a marker
  file in the plugin's data directory. They make no network requests and send
  nothing anywhere.
- With the `auto_compile` option, which is off by default:
  `rebar3 as <profile> compile` in the project at session start, which can
  fetch the project's dependencies from Hex or Git like any rebar3 build.

## Notes

Not affiliated with WhatsApp or Meta, who develop ELP. Source, issues and
Copilot CLI instructions: https://github.com/Taure/elp-lsp. Licence:
Apache-2.0.
