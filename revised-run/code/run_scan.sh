#!/bin/bash
cd ~/workspace/causal-set-benchmark/revised-run
BIN=../fix-run/code/fix
run(){ N=$1; beta=$2; init=$3; props=$4; seed=$5;
  $BIN --n $N --beta $beta --mode addable --seed $seed --proposals $props --record-every 2000 --init $init --out data/scan_N${N}_b${beta}_${init}.csv 2>data/scan_N${N}_b${beta}_${init}.log
  echo done $N $beta $init $(date +%T) >> data/scan_progress.log; }
export -f run; export BIN
> data/scan_progress.log
python3 - <<'PY' > /tmp/scan_jobs.txt
seed=2026122200
for beta in [0,0.03,0.06,0.09,0.12,0.15,0.2,0.3,0.5,0.8]:
 for init in ['empty','chain']:
  seed+=1; print(64,beta,init,3000000,seed)
for beta in [0,0.06,0.09,0.12,0.15,0.2,0.3]:
 for init in ['empty','chain']:
  seed+=1; print(128,beta,init,1500000,seed)
PY
cat /tmp/scan_jobs.txt | xargs -P 3 -L1 bash -c 'run "$@"' _
echo ALL_DONE >> data/scan_progress.log
