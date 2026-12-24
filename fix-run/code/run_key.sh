#!/bin/bash
# Key comparison runs (addable / orig-withdrawn / reject).  Fails loudly:
# any job failure -> nonzero exit and no ALL_DONE.  Binary is compiled
# explicitly from code/fix.c unless $FIX_BIN points at an existing
# executable (checked before any log/data file is touched).
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p data
TMPD="$(mktemp -d)"
trap 'rm -rf "$TMPD"' EXIT
if [ -n "${FIX_BIN:-}" ]; then
  BIN="$FIX_BIN"
  if [ ! -x "$BIN" ]; then
    echo "ERROR: FIX_BIN=$BIN is not an executable file" >&2
    exit 1
  fi
else
  BIN="$TMPD/fix"
  echo "compile: gcc -O2 -o $BIN code/fix.c -lm" >&2
  gcc -O2 -o "$BIN" code/fix.c -lm
fi
export BIN
run() {
  local mode=$1 N=$2 beta=$3 init=$4 seed=20261222
  local out="data/key_${mode}_N${N}_b${beta}_${init}.csv"
  local cmd=("$BIN" --n "$N" --beta "$beta" --mode "$mode" --seed "$seed"
             --proposals 300000 --record-every 500 --init "$init"
             --out "$out")
  echo "start mode=$mode N=$N beta=$beta init=$init seed=$seed cmd: ${cmd[*]}" \
    >> data/key_progress.log
  if ! "${cmd[@]}" 2>>data/key.log; then
    echo "FAIL mode=$mode N=$N beta=$beta init=$init seed=$seed cmd: ${cmd[*]}" \
      >> data/key_progress.log
    return 1
  fi
  echo "done $mode $N $beta $init seed=$seed $(date +%T)" >> data/key_progress.log
}
export -f run
: > data/key_progress.log
: > data/key.log
JOBS="$TMPD/jobs.txt"
{
  for N in 64 128; do for beta in 0 0.1 0.15 0.3 0.8; do
    for init in empty chain; do echo "addable $N $beta $init"; done
  done; done
  for N in 64 128; do for init in empty chain; do
    echo "orig $N 0.15 $init"; done; done
  for beta in 0 0.1 0.3; do for init in empty chain; do
    echo "reject 64 $beta $init"; done; done
} > "$JOBS"
xargs -a "$JOBS" -P 3 -L1 bash -c 'run "$@"' _
echo ALL_DONE >> data/key_progress.log
