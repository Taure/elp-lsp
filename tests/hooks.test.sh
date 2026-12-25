#!/usr/bin/env bash
set -u

here=$(cd "$(dirname "$0")" && pwd)
scripts=$here/../plugins/elp-lsp/scripts
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

stubs=$work/bin
mkdir -p "$stubs"
printf '#!/bin/sh\nexit 0\n' >"$stubs/elp"
chmod +x "$stubs/elp"
base_path=$stubs:/usr/bin:/bin

fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n%s\n' "$1" "$2"; fails=$((fails + 1)); }

expect_contains() {
  case $2 in *"$3"*) pass "$1" ;; *) fail "$1" "expected '$3' in: $2" ;; esac
}
expect_empty() {
  if [ -z "$2" ]; then pass "$1"; else fail "$1" "expected no output, got: $2"; fi
}

start() {
  local dir=$1
  shift
  printf '{"session_id":"s1","hook_event_name":"SessionStart","source":"startup"}' |
    env -i PATH="${START_PATH:-$base_path}" HOME="$work" CLAUDE_PROJECT_DIR="$dir" \
      CLAUDE_PLUGIN_DATA="$work/data" "$@" "$scripts/session-start.sh"
}

post() {
  printf '%s' "$1" |
    env -i PATH="$base_path" HOME="$work" CLAUDE_PLUGIN_DATA="$work/data" "$scripts/post-tool.sh"
}

bash_call() {
  printf '{"session_id":"s1","tool_name":"Bash","tool_input":{"command":"%s"}}' "$1"
}

edit_call() {
  printf '{"session_id":"s1","tool_name":"Edit","tool_input":{"file_path":"%s"}}' "$1"
}

project() {
  local dir=$work/$1
  mkdir -p "$dir/src"
  echo '{deps, []}.' >"$dir/rebar.config"
  cat >"$dir/rebar.lock" <<'EOF'
{"1.2.0",
[{<<"cowboy">>,{pkg,<<"cowboy">>,<<"2.12.0">>},0},
 {<<"jhn_stdlib">>,{git,"https://example.com/jhn.git",{ref,"abc"}},0}]}.
[
{pkg_hash,[
 {<<"cowboy">>, <<"F276D521A1FF88B2B9B4C54D0E753DA6C66DD7BE6C9FCA3D9418B561828A3731">>}]}
].
EOF
  printf '%s' "$dir"
}

mkdir -p "$work/empty"
expect_empty "no project, nothing nested" "$(start "$work/empty")"

mkdir -p "$work/monorepo/org"
p=$(project monorepo/org/app)
expect_contains "session root above projects" "$(start "$work/monorepo")" "is not a rebar3 project, but it contains some"

p=$(project built)
mkdir -p "$p/_build/test/lib/cowboy" "$p/_build/test/lib/jhn_stdlib"
expect_empty "deps built" "$(start "$p")"
expect_empty "deps built, session in a subdirectory" "$(start "$p/src")"

p=$(project partial)
mkdir -p "$p/_build/test/lib/cowboy"
expect_contains "lock dep not built" "$(start "$p")" "dependencies in rebar.lock are not built: jhn_stdlib"

p=$(project profile)
printf '[build_info]\nfile = "x"\n[rebar]\nprofile = "ci"\n' >"$p/.elp.toml"
out=$(start "$p")
expect_contains "profile from .elp.toml" "$out" "_build/ci/lib does not exist"
expect_contains "compile command uses profile" "$out" "rebar3 as ci compile"

p=$(project multiprofile)
printf '[rebar]\nprofile = "test,eqwalizer"\n' >"$p/.elp.toml"
mkdir -p "$p/_build/test+eqwalizer/lib/cowboy" "$p/_build/test+eqwalizer/lib/jhn_stdlib"
expect_empty "combined profile maps to test+eqwalizer" "$(start "$p")"
rm -rf "$p/_build"
expect_contains "combined profile compile command" "$(start "$p")" "rebar3 as test,eqwalizer compile"

p=$(project nobuild)
out=$(START_PATH=/usr/bin:/bin start "$p")
expect_contains "elp missing" "$out" "is not on PATH"

rm -rf "$work/data"
out=$(start "$p")
expect_contains "no _build" "$out" "_build/test/lib does not exist"
if [ -f "$work/data/nobuild-s1" ]; then pass "marker written"; else fail "marker written" "no marker"; fi
expect_empty "unrelated command" "$(post "$(bash_call 'ls -la')")"
out=$(post "$(bash_call 'rebar3 as test compile')")
expect_contains "compile after unbuilt start" "$out" "were not built when this session started"
if command -v jq >/dev/null 2>&1; then
  if printf '%s' "$out" | jq -e '.hookSpecificOutput.additionalContext' >/dev/null; then
    pass "post-tool output is JSON"
  else
    fail "post-tool output is JSON" "$out"
  fi
fi
if [ ! -f "$work/data/nobuild-s1" ]; then pass "marker consumed"; else fail "marker consumed" "still there"; fi
expect_empty "second compile is quiet" "$(post "$(bash_call 'rebar3 as test compile')")"

expect_contains "deps changed" "$(post "$(bash_call 'cd app && rebar3 upgrade --all')")" "dependency set may have changed"
expect_contains "rebar.config edited" "$(post "$(edit_call "$p/rebar.config")")" "reads rebar.config and .elp.toml only when it starts"
expect_contains ".elp.toml edited" "$(post "$(edit_call "$p/.elp.toml")")" "after a session restart"
expect_empty "erl file edited" "$(post "$(edit_call "$p/src/rebar_config.erl")")"

printf '#!/bin/sh\nmkdir -p _build/test/lib\n' >"$stubs/rebar3"
chmod +x "$stubs/rebar3"
p=$(project auto)
expect_contains "auto compile succeeds" "$(start "$p" CLAUDE_PLUGIN_OPTION_AUTO_COMPILE=true)" "ran \`rebar3 as test compile\` before ELP started"
if [ -d "$p/_build/test/lib" ]; then pass "auto compile ran in project root"; else fail "auto compile ran in project root" "no _build"; fi

printf '#!/bin/sh\necho "===> Package not found: nope" >&2\nexit 1\n' >"$stubs/rebar3"
p=$(project autofail)
out=$(start "$p" CLAUDE_PLUGIN_OPTION_AUTO_COMPILE=true)
expect_contains "auto compile failure reported" "$out" "Package not found: nope"
expect_contains "falls back to the warning" "$out" "Before opening or editing any .erl file"

if [ "$fails" -ne 0 ]; then
  echo "$fails failed"
  exit 1
fi
echo "all passed"
