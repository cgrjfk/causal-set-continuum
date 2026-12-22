#!/bin/bash
cd ~/workspace/causal-set-benchmark/revised-run
run(){ name=$1; lo=$2; hi=$3; initfile=$4;
 seed=$((9300 + (lo+1152)/128))
 ./code/wl --n 64 --beta 0 --mode addable --seed $seed --proposals 8000000 --record-every 200000 --init empty --init-file $initfile --wl --wl-lo $lo --wl-hi $hi --wl-width 32 --lnf0 0.01 --lnf-target 0.00001 --logg-out data/wlhigh_${name}_logg.csv --out data/wlhigh_${name}.csv 2>data/wlhigh_${name}.log
 echo done $name $(date +%T) >> data/wlhigh_progress.log; }
export -f run
> data/wlhigh_progress.log
cat data/wlhigh_jobs.txt | xargs -P 3 -L1 bash -c 'run "$@"' _
echo ALL_DONE >> data/wlhigh_progress.log
