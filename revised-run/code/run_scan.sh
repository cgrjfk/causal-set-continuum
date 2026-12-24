#!/bin/bash
# Experiment C rerun scan (corrected addable kernel).  Fails loudly: any
# job failure -> nonzero exit and no ALL_DONE.  Binary is compiled
# explicitly from ../fix-run/code/fix.c unless $FIX_BIN points at an
# existing executable (checked before any log/data file is touched).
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
  echo "compile: gcc -O2 -o $BIN ../fix-run/code/fix.c -lm" >&2
  gcc -O2 -o "$BIN" ../fix-run/code/fix.c -lm
fi
export BIN
run() {
  local N=$1 beta=$2 init=$3 props=$4 seed=$5
  local out="data/scan_N${N}_b${beta}_${init}.csv"
  local log="data/scan_N${N}_b${beta}_${init}.log"
  local cmd=("$BIN" --n "$N" --beta "$beta" --mode addable --seed "$seed"
             --proposals "$props" --record-every 2000 --init "$init"
             --out "$out")
  echo "start N=$N beta=$beta init=$init seed=$seed cmd: ${cmd[*]}" \
    >> data/scan_progress.log
  if ! "${cmd[@]}" 2>"$log"; then
    echo "FAIL N=$N beta=$beta init=$init seed=$seed cmd: ${cmd[*]} (see $log)" \
      >> data/scan_progress.log
    return 1
  fi
  echo "done $N $beta $init seed=$seed $(date +%T)" >> data/scan_progress.log
}
export -f run
: > data/scan_progress.log
JOBS="$TMPD/scan_jobs.txt"
python3 - > "$JOBS" <<'PY'
seed = 2026122200
for beta in [0, 0.03, 0.06, 0.09, 0.12, 0.15, 0.2, 0.3, 0.5, 0.8]:
    for init in ['empty', 'chain']:
        seed += 1
        print(64, beta, init, 3000000, seed)
for beta in [0, 0.06, 0.09, 0.12, 0.15, 0.2, 0.3]:
    for init in ['empty', 'chain']:
        seed += 1
        print(128, beta, init, 1500000, seed)
PY
xargs -a "$JOBS" -P 3 -L1 bash -c 'run "$@"' _
echo ALL_DONE >> data/scan_progress.log
