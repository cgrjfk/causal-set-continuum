#!/bin/bash
cd ~/workspace/causal-set-benchmark/revised-run
run(){ name=$1; lo=$2; hi=$3; initfile=$4;
 seed=$((9200 + (lo+1152)/128))
 ./code/wl --n 64 --beta 0 --mode addable --seed $seed --proposals 8000000 --record-every 200000 --init empty --init-file $initfile --wl --wl-lo $lo --wl-hi $hi --wl-width 32 --lnf0 0.01 --lnf-target 0.00001 --logg-out data/wlfull_${name}_logg.csv --out data/wlfull_${name}.csv 2>data/wlfull_${name}.log
 echo done $name $(date +%T) >> data/wlfull_progress.log; }
export -f run
> data/wlfull_progress.log
cat data/wlfull_jobs.txt | xargs -P 3 -L1 bash -c 'run "$@"' _
echo ALL_DONE >> data/wlfull_progress.log
