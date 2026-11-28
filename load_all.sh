#!/usr/bin/env bash
set -e
cd "$(dirname "$0")"
DMFLDR="${DMFLDR:-dmfldr}"
for T in store product sales return purchase; do
  echo "LOAD $T"
  "$DMFLDR" "SYSDBA/<YOUR_PASSWORD>@localhost:5236" \
    control="sql/fldr/$T.ctl" log="logs/$T.log" badfile="logs/$T.bad"
done
