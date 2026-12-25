---
name: erlang-code-intelligence
description: Use when reading, navigating, changing or checking Erlang code (.erl, .hrl, .escript) in a rebar3 project. Finding callers or definitions of an Erlang function, renaming or changing a function's signature, or reading ELP/eqWAlizer diagnostics after an edit.
---

# Erlang code intelligence with ELP

The `elp` language server knows the project's modules, its dependencies and
OTP. For Erlang symbols it is more precise than text search.

## Prefer the LSP over grep for Erlang symbols

- Who calls `Mod:fun/N`: use find references on the function, not
  `grep "fun("`. Grep also matches unrelated functions of the same name in
  other modules, local calls it cannot attribute, and comments.
- Where something is defined (a function, record, macro, type, behaviour
  callback): use go to definition. It resolves into dependencies and OTP.
- Before changing a function's arity or return value: find references first,
  so every caller is updated.
- If the LSP tool is not loaded in this session yet, load it first instead of
  falling back to grep.

Grep is still right for strings, config values, atoms used as data, and
non-Erlang files.

## Cold start: do not trust the first answers

ELP answers before it has finished loading the project and does not say so.
Until it has loaded:

- diagnostics show `L0003 Unknown application` on line 1,
- calls into OTP (`lists:map/2`, `gen_server:call/2`) are reported as
  undefined,
- find references returns only the declaration, or far fewer results than
  the project has.

If you see any of these, the project is still loading. Wait 30 to 60 seconds
(longer on a large repo) and query again. Never conclude "nothing calls this"
from a query made in the first minute.

If it never loads: run `rebar3 compile` (or `rebar3 as test compile`) so the
dependencies exist, and check that the session is not inside a git worktree
nested in another checkout (ELP then walks up and loads the outer project).

If the symptoms persist after the dependencies are built, the server loaded
the project before `_build` existed and will not reload. Check with
`elp eqwalize-all` on the command line: if it is clean, the editor
diagnostics are stale. Trust the command, do not "fix" errors it does not
report, and tell the user a session restart clears them.

## Diagnostics after edits

After each edit the server reports compiler errors, ELP lint and eqWAlizer
type errors for the file. Fix them before moving on; they are usually real.

Exceptions to know:

- In a repo without a test-only `eqwalizer_specs` module, eqWAlizer can report
  `[term()]` style false positives from OTP specs written as `T :: term()`.
- A repo with a large eqWAlizer backlog shows errors you did not cause. Judge
  only the lines you changed, and do not start fixing the backlog unasked.
