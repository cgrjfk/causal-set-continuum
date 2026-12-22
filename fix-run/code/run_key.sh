#!/bin/bash
cd ~/workspace/causal-set-benchmark/fix-run
run(){ mode=$1;N=$2;beta=$3;init=$4;
  ./code/fix --n $N --beta $beta --mode $mode --seed 20261222 --proposals 300000 --record-every 500 --init $init --out data/key_${mode}_N${N}_b${beta}_${init}.csv 2>>data/key.log
  echo done $mode $N $beta $init $(date +%T) >> data/key_progress.log; }
export -f run
> data/key_progress.log; > data/key.log
for N in 64 128; do for beta in 0 0.1 0.15 0.3 0.8; do for init in empty chain; do echo "addable $N $beta $init"; done; done; done > /tmp/jobs.txt
for N in 64 128; do for init in empty chain; do echo "orig $N 0.15 $init"; done; done >> /tmp/jobs.txt
# reject acceptance comparison subset
for beta in 0 0.1 0.3; do for init in empty chain; do echo "reject 64 $beta $init"; done; done >> /tmp/jobs.txt
cat /tmp/jobs.txt | xargs -P 3 -L1 bash -c 'run "$@"' _
echo ALL_DONE >> data/key_progress.log
