#!/usr/bin/env bash
# Claude Code never sends workspace/didChangeWatchedFiles, so ELP does not
# reload after dependency or configuration changes. Say so when they happen.
set -u

input=$(cat)
session_id=$(printf '%s' "$input" | sed -n 's/.*"session_id"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n 1)
state=${CLAUDE_PLUGIN_DATA:-${TMPDIR:-/tmp}/elp-lsp}
marker=$state/nobuild-$session_id

say() {
  printf '{"hookSpecificOutput":{"hookEventName":"PostToolUse","additionalContext":"%s"}}\n' "$1"
  exit 0
}

case $(printf '%s' "$input" | sed -n 's/.*"tool_name"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n 1) in
  Bash)
    printf '%s' "$input" | grep -qE '"command"[[:space:]]*:[[:space:]]*"[^"]*rebar3' || exit 0
    if [ -n "$session_id" ] && [ -f "$marker" ] &&
       printf '%s' "$input" | grep -qE 'rebar3[^"]*[[:space:]](compile|get-deps|upgrade)'; then
      rm -f "$marker"
      say "elp-lsp: dependencies were not built when this session started. If any Erlang file was opened or edited before this command, ELP already loaded the project without them and will not reload: its L0003 and undefined-function diagnostics stay wrong until the session restarts, so check with \`elp eqwalize-all\` instead. If no Erlang file was opened yet, ELP will load correctly."
    fi
    if printf '%s' "$input" | grep -qE 'rebar3[^"]*[[:space:]](get-deps|upgrade|unlock)'; then
      say "elp-lsp: the dependency set may have changed. ELP does not reload during a session, so diagnostics and navigation for changed dependencies can be stale until the session restarts; \`elp eqwalize-all\` reflects the current tree."
    fi
    ;;
  Edit | Write | MultiEdit)
    if printf '%s' "$input" | grep -qE '"file_path"[[:space:]]*:[[:space:]]*"[^"]*/(rebar\.config|rebar\.config\.script|\.elp\.toml)"'; then
      say "elp-lsp: ELP reads rebar.config and .elp.toml only when it starts, and is not told about changes. This edit reaches ELP after a session restart; until then its diagnostics and navigation follow the old configuration."
    fi
    ;;
esac
exit 0
