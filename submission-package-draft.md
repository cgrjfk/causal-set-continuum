# 投稿包草稿（未投稿，需作者拍板）

论文：*Target-Blind Continuum Emergence in Causal Set Quantum Gravity: A Falsifiable Phase, Crossover, and Renormalization-Group Program*
作者（稿件署名）：Guorui Chen，Independent Researcher，hjk256379@gmail.com
当前稿件：`paper-revised/main-revtex.tex` / `main-revtex.pdf`（REVTeX 双栏，16 页）

## Cover letter 草稿（英文，投 PRD 时可用；换期刊改抬头）

Dear Editors,

Please consider our manuscript, "Target-Blind Continuum Emergence in Causal
Set Quantum Gravity: A Falsifiable Phase, Crossover, and
Renormalization-Group Program," for publication in Physical Review D.

Whether a quantum ensemble of causal sets possesses a controlled infrared
regime interpretable as a macroscopic spacetime remains open. Suppression of
the entropically dominant layered sector does not by itself establish a
four-dimensional continuum. This manuscript formulates continuum emergence
as a target-blind inference problem: it does not presuppose four dimensions,
a second-order transition, Euclidean–Lorentzian continuity, or Einstein
dynamics, and it separates candidate discovery (intrinsic observables
calibrated on faithful sprinklings, with layered negative controls) from
out-of-sample validation.

The revision also reports an executed pilot benchmark of the proposed
protocol. Sprinkling calibration recovers the input dimension accurately
(at N=1024, Myrheim–Meyer estimates 2.004, 2.993, and 3.996 for true
d=2, 3, 4), and layered controls are cleanly separated. In the
two-dimensional BDG Euclideanized dynamical scan, however, chains at
beta >= 0.2 are severely metastable and unequilibrated
(initialization-dependent ordering fractions differing by up to 0.52), and
no beta point is retained by the preregistered candidate rule. We therefore
claim no continuum limit, renormalization-group fixed point, Lorentzian
robustness, universality, or Einstein dynamics. The contribution is
methodological: a falsifiable protocol, a validated measurement pipeline,
and a quantified sampling failure that identifies the measure, action
convention, enhanced sampling, and blocking-map issues a production study
must resolve first.

Code, the preregistered protocol, per-chain data, and figures are available
at [REPOSITORY URL / DOI — to be inserted before submission].

The manuscript is original, is not under consideration elsewhere
[CONFIRM BEFORE SUBMITTING], and all authors approve its submission
[CONFIRM BEFORE SUBMITTING].

Sincerely,
Guorui Chen
Independent Researcher
hjk256379@gmail.com

## 投稿前必须由作者决定的事（来自 changelog，未替你决定）

1. 测度动机：自然标记均匀测度是否就是要研究的理论；若不是，需换测度/论证并重跑。
2. BDG 约定：主结果用 2D 还是 4D、exp(+βS) 符号的 Wick 转动论证。
3. 平衡：β≥0.2 是否先上 parallel tempering 再投，还是按"纲领 + pilot 负结果"定位直接投。
4. 目标期刊：是否确为 PRD（REVTeX 版已备）；摘要长度/图注/参考文献按期刊终检。
5. 数据公开：仓库/DOI 链接补进 data availability（见下清单）；GitHub 仓库访问仍待账户所有者/管理员选择，未发布任何东西。
6. 署名信息：Independent Researcher 与邮箱是否按目标期刊格式填写。

## 公开仓库清单（已核对存在，尚未发布）

- `README.md`（复现命令、依赖、主种子 20261212、数据清单）
- `protocol.md`、`report.md`
- `code/`：causal.py、tests.py、run_ab.py、mcmc.c、run_c.py、run_de.py、make_figures.py
  - 发布时排除：`code/__pycache__/`、编译产物 `code/mcmc`（由 mcmc.c 现场编译）
- `data/`（约 14 MB）：A–E 汇总与逐实现/逐链 CSV、c_series/ 原始序列与快照、
  de_candidate_record.json、4D 敏感性、tests.txt、运行日志
- `figures/`：4 张 PNG
- `paper-revised/`：main-revtex.tex/pdf、main.tex/pdf、changelog.md、figures/
- 发布前建议新增：LICENSE（需作者选）、CITATION 文件、.gitignore（__pycache__、mcmc 二进制）

核对时间：2026-12-12 晚（Asia/Shanghai）；目录共 243 个文件，data 约 14 MB。
