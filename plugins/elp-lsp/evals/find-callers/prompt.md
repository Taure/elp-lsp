---
description: Callers of billing:charge/2, including a call through -import, without counting a same-named local function or a comment
max_turns: 25
timeout_seconds: 600
allowed_tools: [Read, Glob, Grep, Skill, LSP]
tags: [navigation]
---

The current directory is an Erlang rebar3 project, already compiled. List every function that calls `billing:charge/2`, as `module:function/arity`, one per line. Reply with the list only.
