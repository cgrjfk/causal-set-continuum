# Parallel tempering follow-up

补跑平行回火（replica exchange），检验原 benchmark（`../report.md`）中
β≥0.2 的亚稳/未平衡结论在增强采样下是否改变。模型、移动、观测量定义与
原 benchmark 完全一致（`../protocol.md` §1/§4）：自然标号 poset、2D BDG
S=N−2N1+4N2−2N3、权重 exp(+βS)、加关系/删覆盖关系移动带 Hastings 修正。

## 文件

- `pt-report.md` — 中文报告（结论、数值表、与原结果对比）
- `code/pt.c` — PT 版 MCMC（副本内移动与 `../code/mcmc.c` 相同；相邻副本
  交换接受率 min(1, exp((β_i−β_{i+1})(S_{i+1}−S_i)))，满足乘积测度细致平衡）
- `code/run_pt.py` — 正式运行（种子、阶梯、步数见 `data/pt_configs.json`）
- `code/analyze_pt.py` — 汇总/ESS/双初始化一致性/快照面板/分支热力学积分/作图
- `code/causal.py` — 原观测量面板（自 `../code/causal.py` 原样复制）
- `data/series/`、`data/swaps/`、`data/snapshots/` — 原始序列、交换统计、快照
- `data/pt_summary_by_init.csv`、`data/pt_agreement.csv`、
  `data/pt_snapshot_panel.csv`、`data/pt_swap_summary.csv`、
  `data/pt_vs_original.csv`、`data/pt_branch_TI.csv` — 分析表
- `figures/` — β 扫描、交换率、双初始化分歧图

## 复现

```bash
cd pt-run
python3 code/run_pt.py        # 正式跑（约 40 分钟墙钟，共享 CPU）
python3 code/analyze_pt.py    # 分析与作图
```

主种子 20261213。未覆盖原 `../data/`。
