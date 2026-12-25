---
name: erlang-code-intelligence
description: Use when reading, navigating, changing or checking Erlang code (.erl, .hrl, .escript) in a rebar3 project. Finding callers or definitions of an Erlang function, renaming or changing a function's signature, or reading ELP/eqWAlizer diagnostics after an edit.
---

# Erlang code intelligence with ELP

The `elp` language server knows the project's modules, its dependencies and
OTP. For Erlang symbols it is more precise than text search, and cheaper than
reading whole files.

## Use the LSP tool for Erlang symbols

Load the LSP tool first if it is not loaded yet, instead of falling back to
grep.

- Who calls `Mod:fun/N`: `findReferences` lists every call site;
  `incomingCalls` groups them by calling function. Grep also matches
  same-named functions in other modules, local calls it cannot attribute, and
  comments.
- What a function depends on: `outgoingCalls`, resolved into dependencies and
  OTP.
- Where something is defined (function, record, macro, type, callback):
  `goToDefinition`. A module's shape: `documentSymbol`, before reading a large
  file. A symbol whose module you do not know: `workspaceSymbol`.
- Before changing a function's arity or return value: `findReferences`
  first, so every caller is updated.

Grep is still right for strings, config values, atoms used as data, and
non-Erlang files.

## When not to trust an answer

ELP loads a project once and is not told about later changes. Answers are
wrong, without saying so, when:

- **It is still loading** (the first minute, or the first time a file from
  another project is opened): `L0003 Unknown application` on line 1, OTP calls
  reported as undefined, references returning only the declaration or nothing.
  Wait 30 to 60 seconds and query again. Never conclude "nothing calls this"
  from one early query.
- **It loaded without built dependencies**: the same symptoms, and they never
  clear. Run `rebar3 as test compile` before opening Erlang files. If it is
  too late, the session needs a restart.
- **Dependencies or `rebar.config`/`.elp.toml` changed in this session**: ELP
  still works from the old state until a restart.

The plugin's hooks add an `elp-lsp:` note to the conversation when they see one
of these. When diagnostics look wrong, check with the CLI, which always loads
fresh: `elp eqwalize-all` (types) or `elp lint` (lint). Trust the CLI, do not
"fix" errors it does not report, and tell the user a restart clears them.

## Diagnostics after edits

After each edit the server reports compiler errors, ELP lint and eqWAlizer
type errors for the file. Fix them before moving on; they are usually real.
`elp explain --code W0017` explains a code.

- Without a test-only `eqwalizer_specs` module, eqWAlizer can report
  `[term()]` style false positives from OTP specs written as `T :: term()`.
- A repo with an eqWAlizer backlog shows errors you did not cause. Judge only
  the lines you changed, and do not start fixing the backlog unasked.
