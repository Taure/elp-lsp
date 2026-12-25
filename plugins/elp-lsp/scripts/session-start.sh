#!/usr/bin/env bash
# Runs before ELP starts (Claude Code starts the server on the first Erlang
# file). ELP loads the project once and is never told about later changes, so
# missing dependencies at that moment mean wrong diagnostics for the session.
set -u

input=$(cat)
session_id=$(printf '%s' "$input" | sed -n 's/.*"session_id"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n 1)
root=${CLAUDE_PROJECT_DIR:-$PWD}
state=${CLAUDE_PLUGIN_DATA:-${TMPDIR:-/tmp}/elp-lsp}

find_rebar_root() {
  local dir=$1
  while [ -n "$dir" ]; do
    if [ -f "$dir/rebar.config" ]; then
      printf '%s' "$dir"
      return 0
    fi
    [ "$dir" = / ] && return 1
    dir=$(dirname "$dir")
  done
  return 1
}

nested_projects() {
  local f
  for f in "$1"/*/rebar.config "$1"/*/*/rebar.config; do
    [ -f "$f" ] && return 0
  done
  return 1
}

elp_profile() {
  local toml=$1/.elp.toml profile=""
  if [ -f "$toml" ]; then
    profile=$(awk '
      /^[[:space:]]*\[/ { in_rebar = ($0 ~ /^[[:space:]]*\[rebar\][[:space:]]*$/) }
      in_rebar && /^[[:space:]]*profile[[:space:]]*=/ {
        sub(/^[^=]*=[[:space:]]*/, ""); gsub(/["'\''[:space:]]/, ""); print; exit
      }' "$toml")
  fi
  printf '%s' "${profile:-test}"
}

missing_deps() {
  local proj=$1 lib=$2 name
  [ -f "$proj/rebar.lock" ] || return 0
  grep -oE '\{<<"[A-Za-z0-9_]+">>,[[:space:]]*\{(pkg|git|hg)' "$proj/rebar.lock" |
    sed 's/^{<<"\([A-Za-z0-9_]*\)".*/\1/' | sort -u |
    while read -r name; do
      [ -d "$lib/$name" ] || printf '%s ' "$name"
    done
}

proj=$(find_rebar_root "$root") || proj=""

if [ -z "$proj" ]; then
  if nested_projects "$root"; then
    cat <<EOF
elp-lsp: the session root ($root) is not a rebar3 project, but it contains some. ELP loads each project lazily when one of its files is first opened, and answers from a partial load while it does (L0003 Unknown application, OTP calls reported as undefined, find references returning only the declaration). Re-query after 30 to 60 seconds before trusting a result, or start the session in the project root.
EOF
  fi
  exit 0
fi

if ! command -v elp >/dev/null 2>&1; then
  cat <<EOF
elp-lsp: \`elp\` is not on PATH, so this session has no Erlang diagnostics or code navigation. Install the ELP release that matches the local OTP major (https://github.com/WhatsApp/erlang-language-platform/releases), put it on PATH and restart the session.
EOF
  exit 0
fi

profile=$(elp_profile "$proj")
build_dir=$(printf '%s' "$profile" | tr ',' '+')
lib=$proj/_build/$build_dir/lib
if [ -d "$lib" ]; then
  missing=$(missing_deps "$proj" "$lib")
  [ -z "$missing" ] && exit 0
  reason="dependencies in rebar.lock are not built: ${missing% }"
else
  reason="_build/$build_dir/lib does not exist"
fi

compile="rebar3 as $profile compile"
auto=${CLAUDE_PLUGIN_OPTION_AUTO_COMPILE:-false}

case $auto in true | True | TRUE | 1 | yes) auto=true ;; esac

if [ "$auto" = true ] && command -v rebar3 >/dev/null 2>&1; then
  log=$(mktemp)
  limit=$(command -v timeout || command -v gtimeout)
  if (cd "$proj" && ${limit:+"$limit" 300} rebar3 as "$profile" compile) >"$log" 2>&1; then
    rm -f "$log"
    echo "elp-lsp: $reason in $proj, so the session ran \`$compile\` before ELP started. Diagnostics and navigation see the dependencies."
    exit 0
  fi
  echo "elp-lsp: $reason in $proj. Auto compile (\`$compile\`) failed; last lines:"
  tail -n 5 "$log"
  rm -f "$log"
fi

if [ -n "$session_id" ]; then
  mkdir -p "$state" 2>/dev/null && touch "$state/nobuild-$session_id"
  find "$state" -name 'nobuild-*' -mtime +2 -delete 2>/dev/null
fi

cat <<EOF
elp-lsp: $reason in $proj. ELP starts when the first Erlang file is opened and loads the project once; without built dependencies it reports L0003 Unknown application and undefined OTP calls for the whole session. Before opening or editing any .erl file, run \`$compile\` (or ask the user to). The plugin option auto_compile does this at session start.
EOF
