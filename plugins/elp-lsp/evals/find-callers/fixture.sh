#!/usr/bin/env bash
set -eu
mkdir -p src
echo '{erl_opts, [debug_info]}. {deps, []}.' > rebar.config
cat > src/shop.app.src <<'ERL'
{application, shop, [{vsn, "0.1.0"}, {applications, [kernel, stdlib]}]}.
ERL
cat > src/billing.erl <<'ERL'
-module(billing).
-export([charge/2]).

charge(Account, Amount) when Amount > 0 ->
    {ok, Account, Amount}.
ERL
cat > src/checkout.erl <<'ERL'
-module(checkout).
-export([pay/1]).

pay(Account) ->
    billing:charge(Account, 10).
ERL
cat > src/subscriptions.erl <<'ERL'
-module(subscriptions).
-export([renew/1]).

renew(Accounts) ->
    [billing:charge(A, 5) || A <- Accounts].
ERL
cat > src/admin.erl <<'ERL'
-module(admin).
-import(billing, [charge/2]).
-export([bulk_charge/1]).

bulk_charge(Pairs) ->
    [charge(Account, Amount) || {Account, Amount} <- Pairs].
ERL
cat > src/refunds.erl <<'ERL'
-module(refunds).
-export([reverse/1]).

reverse(Account) ->
    charge(Account, -10).

charge(Account, Amount) ->
    {refund, Account, Amount}.
ERL
cat > src/notes.erl <<'ERL'
-module(notes).
-export([why/0]).

%% Old code called billing:charge(Account, 0) here; it was removed.
why() ->
    "billing:charge/2 rejects zero amounts".
ERL
rebar3 as test compile >/dev/null
