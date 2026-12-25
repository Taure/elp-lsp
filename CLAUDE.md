# elp-lsp

Claude Code plugin marketplace with one plugin: `plugins/elp-lsp` (ELP language server + the `erlang-code-intelligence` skill).

- Bump `version` in `plugins/elp-lsp/.claude-plugin/plugin.json`, `plugins/elp-lsp/.github/plugin/plugin.json` (Copilot CLI manifest; Copilot reads it before `.claude-plugin/`, and needs `fileExtensions` where Claude Code needs `extensionToLanguage`) and `.claude-plugin/marketplace.json` on every change users should get.
- Run `tests/hooks.test.sh` after touching `plugins/elp-lsp/scripts/`; the hooks must stay portable (GNU and BSD tools, no jq).
- Validate before pushing: `claude plugin validate . --strict` and `claude plugin validate plugins/elp-lsp --strict --profile directory`.
- Keep the skill short. It is loaded into context whenever Erlang code is touched.
