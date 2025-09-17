#!/usr/bin/env bash
set -euo pipefail
# set -x   # avkommentera för debug-logg

mkdir -p /app/ebin
erlc -o /app/ebin /app/src/*.erl

: "${NODE:?ex NODE=sweden}"
: "${REG:?ex REG=r1}"
: "${NAME:?ex NAME=stockholm}"
: "${ERL_COOKIE:=routy}"

exec erl -pa /app/ebin \
  -sname "${NODE}" \
  -setcookie "${ERL_COOKIE}" \
  -kernel inet_dist_listen_min 9100 inet_dist_listen_max 9105 \
  -connect_all false \
  -noshell \
  -eval "routy:start(${REG}, ${NAME}), (catch routy_cluster:autoconnect()), timer:sleep(infinity)."
