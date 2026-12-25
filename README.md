# elp-lsp

Erlang code intelligence for [Claude Code](https://claude.com/claude-code)
through the [Erlang Language Platform](https://github.com/WhatsApp/erlang-language-platform)
(ELP): diagnostics after every edit (compiler, ELP lint, eqWAlizer), go to
definition, find references, call hierarchy, document and workspace symbols,
and hover.

On top of the language server it ships:

- **A skill** that tells Claude to use the language server instead of grep for
  Erlang symbols, and when not to trust an answer.
- **Hooks** for the cases where ELP answers wrong without saying so. Claude
  Code does not tell a language server about file changes, so ELP loads a
  project once and never reloads it. At session start the plugin checks that
  the project's dependencies are built for ELP's profile (`.elp.toml`
  `[rebar] profile`, default `test`) and tells Claude to build them before
  opening Erlang files, or builds them itself with `auto_compile`. It also
  warns when the session root holds several projects, when `elp` is missing,
  and after commands or edits that change dependencies, `rebar.config` or
  `.elp.toml`.

## Install

```
/plugin install elp-lsp --marketplace Taure/elp-lsp
```

On Claude Code before 2.1.275: `/plugin marketplace add Taure/elp-lsp`, then
`/plugin install elp-lsp@elp-lsp`.

Restart Claude Code afterwards. Language servers start with the session, so a
running session does not pick the plugin up.

### GitHub Copilot CLI

The same repository works as a Copilot CLI marketplace. Copilot gets the
language server and the skill; the hooks are written for Claude Code.

```
copilot plugin marketplace add Taure/elp-lsp
copilot plugin install elp-lsp@elp-lsp
copilot lsp list
```

### Options

To build missing dependencies automatically at session start (runs
`rebar3 as <profile> compile`, which can fetch packages), turn on the
`auto_compile` option in `/config`, or from the shell:

```
echo '{"auto_compile": true}' | claude plugin configure elp-lsp@elp-lsp --values-stdin
```

## Requirements

- `elp` on `PATH`. Release assets are built per OTP major, so pick the one for
  the OTP you run (for example `elp-linux-x86_64-unknown-linux-gnu-otp-29.1.tar.gz`).
  Check with `elp version`.
- A rebar3 project. ELP finds it from `rebar.config`, or from `.elp.toml`.
- Dependencies built for ELP's profile before the first Erlang file is opened:
  `rebar3 as test compile`. The session-start hook checks this.

## Things to know

**Cold start.** ELP answers queries before it has loaded the project and does
not say so. Until it is done you see `L0003 Unknown application` on line 1,
OTP calls reported as undefined, and find references returning only the
declaration. On a large repo this lasts up to a minute. Then the answers are
right. The same happens the first time a file from another project is
opened, so start the session in the project root. The bundled skill tells
Claude to wait and query again.

**Nested git worktrees.** A worktree inside another checkout (for example
`.claude/worktrees/<branch>`) makes ELP walk up past the worktree's `.git` file
and load the outer checkout. Diagnostics then describe the wrong tree. Keep
worktrees beside the repo: `git worktree add ../repo-branch`.

**No reload during a session.** ELP reloads a project when the editor reports
changes to `rebar.config`, `.elp.toml` or the build, and Claude Code never
does. If ELP loaded before the dependencies were built (a new worktree, a
fresh clone), diagnostics keep showing `L0003 Unknown application`, OTP calls
as undefined and eqWAlizer errors that `elp eqwalize-all` on the command line
does not report. The hooks catch the common cases. If the editor diagnostics
and `elp eqwalize-all` disagree, trust the command and restart the session.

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

## Development

```
tests/hooks.test.sh
claude plugin validate .
claude plugin validate plugins/elp-lsp
claude plugin eval plugins/elp-lsp --scaffold --allow-tools LSP --no-publish
```

The eval suite under `plugins/elp-lsp/evals/` asks for the callers of a
function in a 6-module and a 55-module rebar3 project with grep traps
(same-named local functions, comments, a similarly named module, calls through
`-import`), with and without the plugin. Its scaffold needs `rebar3` and OTP
on `PATH`. On Claude Code 2.1.358 both arms answer correctly; with the plugin
Claude loads the skill and uses `findReferences` in every run, and on the
larger project it needs fewer turns.

## Licence

Apache-2.0, see [LICENSE](LICENSE). Not affiliated with WhatsApp or Meta, who develop ELP.
