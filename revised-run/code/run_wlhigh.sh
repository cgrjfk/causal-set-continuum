#!/bin/bash
# Wang-Landau windows (wlhigh, corrected addable kernel).  Fails
# loudly: any job failure -> nonzero exit and no ALL_DONE.  Binary is
# compiled explicitly from code/wl.c unless $WL_BIN points at an
# existing executable (checked before any log/data file is touched).
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p data
TMPD="$(mktemp -d)"
trap 'rm -rf "$TMPD"' EXIT
if [ -n "${WL_BIN:-}" ]; then
  BIN="$WL_BIN"
  if [ ! -x "$BIN" ]; then
    echo "ERROR: WL_BIN=$BIN is not an executable file" >&2
    exit 1
  fi
else
  BIN="$TMPD/wl"
  echo "compile: gcc -O2 -o $BIN code/wl.c -lm" >&2
  gcc -O2 -o "$BIN" code/wl.c -lm
fi
export BIN
JOBS_FILE="data/wlhigh_jobs.txt"
if [ ! -s "$JOBS_FILE" ]; then
  echo "ERROR: jobs file $JOBS_FILE missing or empty" >&2
  exit 1
fi
run() {
  local name=$1 lo=$2 hi=$3 initfile=$4
  local seed=$(( 9300 + (lo + 1152) / 128 ))
  if [ ! -f "$initfile" ]; then
    echo "FAIL $name: init file $initfile missing" >> data/wlhigh_progress.log
    return 1
  fi
  local cmd=("$BIN" --n 64 --beta 0 --mode addable --seed "$seed"
             --proposals 8000000 --record-every 200000 --init empty
             --init-file "$initfile" --wl --wl-lo "$lo" --wl-hi "$hi"
             --wl-width 32 --lnf0 0.01 --lnf-target 0.00001
             --logg-out "data/wlhigh_${name}_logg.csv"
             --out "data/wlhigh_${name}.csv")
  echo "start $name lo=$lo hi=$hi init=$initfile seed=$seed cmd: ${cmd[*]}" \
    >> data/wlhigh_progress.log
  if ! "${cmd[@]}" 2>"data/wlhigh_${name}.log"; then
    echo "FAIL $name lo=$lo hi=$hi seed=$seed cmd: ${cmd[*]}" \
      >> data/wlhigh_progress.log
    return 1
  fi
  echo "done $name seed=$seed $(date +%T)" >> data/wlhigh_progress.log
}
export -f run
: > data/wlhigh_progress.log
xargs -a "$JOBS_FILE" -P 3 -L1 bash -c 'run "$@"' _
echo ALL_DONE >> data/wlhigh_progress.log
