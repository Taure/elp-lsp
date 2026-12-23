# elp-lsp

Claude Code plugin marketplace with one plugin: `plugins/elp-lsp` (ELP language server + the `erlang-code-intelligence` skill).

- Bump `version` in both `plugins/elp-lsp/.claude-plugin/plugin.json` and `.claude-plugin/marketplace.json` on every change users should get.
- Validate before pushing: `claude plugin validate .` and `claude plugin validate plugins/elp-lsp`.
- Keep the skill short. It is loaded into context whenever Erlang code is touched.
