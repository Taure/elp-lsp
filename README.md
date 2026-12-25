# elp-lsp

Erlang code intelligence for [Claude Code](https://claude.com/claude-code)
through the [Erlang Language Platform](https://github.com/WhatsApp/erlang-language-platform)
(ELP): diagnostics after every edit (compiler, ELP lint, eqWAlizer), go to
definition, find references and hover.

It also ships a skill that tells Claude to use the language server instead of
grep for Erlang symbols, and how to spot answers given before the project has
loaded.

## Install

```
/plugin marketplace add Taure/elp-lsp
/plugin install elp-lsp@elp-lsp
```

Restart Claude Code afterwards. Language servers start with the session, so a
running session does not pick the plugin up.

## Requirements

- `elp` on `PATH`. Release assets are built per OTP major, so pick the one for
  the OTP you run (for example `elp-linux-x86_64-unknown-linux-gnu-otp-29.1.tar.gz`).
  Check with `elp version`.
- A rebar3 project. ELP finds it from `rebar.config`, or from `.elp.toml`.
- Dependencies fetched and compiled: run `rebar3 compile` (or
  `rebar3 as test compile`) once in a fresh checkout.

## Things to know

**Cold start.** ELP answers queries before it has loaded the project and does
not say so. Until it is done you see `L0003 Unknown application` on line 1,
OTP calls reported as undefined, and find references returning only the
declaration. On a large repo this lasts up to a minute. Then the answers are
right. The bundled skill tells Claude to wait and query again.

**Nested git worktrees.** A worktree inside another checkout (for example
`.claude/worktrees/<branch>`) makes ELP walk up past the worktree's `.git` file
and load the outer checkout. Diagnostics then describe the wrong tree. Keep
worktrees beside the repo: `git worktree add ../repo-branch`.

**Stale diagnostics in fresh checkouts.** If the session starts before the
dependencies are built (a new worktree, a fresh clone), ELP loads the project
without them and does not reload once `_build` appears. Diagnostics then keep
showing `L0003 Unknown application`, OTP calls as undefined and eqWAlizer
errors that `elp eqwalize-all` on the command line does not report. Run
`rebar3 as test compile` before starting the session. If the editor
diagnostics and `elp eqwalize-all` disagree, trust the command and restart the
session.

**eqWAlizer noise.** Diagnostics include eqWAlizer type errors for every
module. Two cases make that noisy:

- OTP specs that constrain a type variable to `term()` (`lists:sort/1`,
  `lists:reverse/1` and others) make eqWAlizer return `[term()]` whatever list
  goes in. A test-only `eqwalizer_specs` module with generic specs fixes it,
  see [rebar3_audit's](https://github.com/Taure/rebar3_audit/blob/main/test/eqwalizer_specs.erl)
  for an example.
- In a repo with a large existing backlog, eqWAlizer errors you did not cause
  bury the ones you did. To keep compiler and lint diagnostics but type check
  only opted-in modules, add to `.elp.toml`:

  ```toml
  [eqwalizer]
  enable_all = false
  ```

  Modules with `-typing([eqwalizer]).` are still checked.

## Licence

Apache-2.0, see [LICENSE](LICENSE).
