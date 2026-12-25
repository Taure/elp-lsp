#!/usr/bin/env bash
set -eu
mkdir -p src
echo '{erl_opts, [debug_info]}. {deps, []}.' > rebar.config
echo '{application, shop, [{vsn, "0.1.0"}, {applications, [kernel, stdlib]}]}.' > src/shop.app.src

printf -- '-module(billing).\n-export([charge/2]).\n\ncharge(Account, Amount) when Amount > 0 ->\n    {ok, Account, Amount}.\n' > src/billing.erl
printf -- '-module(billing_v2).\n-export([charge/2]).\n\ncharge(Account, Amount) ->\n    billing:charge(Account, Amount * 2).\n' > src/billing_v2.erl

qualified() {
  printf -- '-module(%s).\n-export([%s/1]).\n\n%s(Account) ->\n    _ = log(Account),\n    billing:charge(Account, 10).\n\nlog(A) -> A.\n' "$1" "$2" "$2" > "src/$1.erl"
}
imported() {
  printf -- '-module(%s).\n-import(billing, [charge/2]).\n-export([%s/1]).\n\n%s(Pairs) ->\n    [charge(A, N) || {A, N} <- Pairs].\n' "$1" "$2" "$2" > "src/$1.erl"
}
qualified checkout pay
qualified subscriptions renew
qualified invoices settle
imported admin bulk_charge
imported payroll run

for i in $(seq 1 20); do
  printf -- '-module(refunds_%02d).\n-export([reverse/1]).\n\nreverse(Account) ->\n    charge(Account, -%d).\n\ncharge(Account, Amount) ->\n    {refund, Account, Amount}.\n' "$i" "$i" > "src/refunds_$(printf %02d "$i").erl"
done
for i in $(seq 1 12); do
  printf -- '-module(notes_%02d).\n-export([why/0]).\n\n%%%% Removed: billing:charge(Account, 0) used to be called here.\nwhy() ->\n    "see billing:charge/2".\n' "$i" > "src/notes_$(printf %02d "$i").erl"
done
for i in $(seq 1 15); do
  printf -- '-module(upgrades_%02d).\n-export([apply/1]).\n\napply(Account) ->\n    billing_v2:charge(Account, %d).\n' "$i" "$i" > "src/upgrades_$(printf %02d "$i").erl"
done
rebar3 as test compile >/dev/null
