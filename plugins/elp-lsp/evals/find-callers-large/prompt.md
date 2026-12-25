---
description: Callers of billing:charge/2 in a 60-module project with same-named local functions, a similarly named module, comments and calls through -import
max_turns: 40
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, LSP]
tags: [navigation, scale]
---

The current directory is an Erlang rebar3 project, already compiled. List every function that calls `billing:charge/2`, as `module:function/arity`, one per line. Reply with the list only.
