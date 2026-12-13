# 修订说明（Changelog）

原稿：*Target-Blind Continuum Emergence in Causal Set Quantum Gravity: A Falsifiable Phase, Crossover, and Renormalization-Group Program*（Guorui Chen，2026 年 9 月，10 页）  
修订稿：`main.tex` / `main.pdf`（2026 年 12 月，单栏 article 版式，24 页）  
数值来源：`../report.md`、`../protocol.md`、`../data/` 下的 CSV/JSON；四张图复制到 `figures/` 后以相对路径引用。

## 总体变化

- 保留原题名、作者、target-blind 逻辑主线和原有章节顺序；新增一整节数值 pilot benchmark（正文第 16 节），并把附录从“未来要跑的最小 benchmark”改成“已执行的 benchmark 与可复现记录”。
- 全文删除或改写了已经不成立的说法，例如摘要和致谢中“没有数值证据”一类表述。现在的准确说法是：pilot 已执行；校准和负对照通过；β≥0.2 动力学链亚稳、未平衡；预注册候选规则下没有 β 点被保留；不声称连续极限、RG 不动点、洛伦兹稳健性、普适性或爱因斯坦动力学。
- 新增 4 张图和 5 张表（含 staged benchmark 表）：校准表、分层负对照表、N=256 动力学扫描代表点表、RG 位移表。图注写明样本量、误差含义和关键 caveat，尤其是 Fig. 3 的双初始化亚稳和 Fig. 4 的 diagnostic-only 性质。
- 参考文献保留原 [1]–[11]，未新增无法核实的文献；正文引用改为 BibTeX 风格的 `\cite{}` 键，但参考文献表仍内嵌在 `main.tex` 中，源码自包含。

## 逐节修改

- **摘要**：加入 pilot 的核心数值与负结果，包括 N=1024 时 d_MM=2.004/2.993/3.996、β≥0.2 亚稳、种子排序分数差最大 0.52、无候选点被保留；明确 pilot 只验证管线并量化亚稳。
- **第 1 节 Introduction**：新增一段说明本修订版报告了已执行的 pilot、结果混合且以警示为主，不把纲领升级为连续涌现 claim。
- **第 2–5 节**：基本保留原论证；补充 pooled bimodality 若来自两条未平衡链则不能当一级相变证据；补充 thinning 下观测量平凡近不变不是不动点证据。
- **第 6 节 Intrinsic observables**：把原来含糊的观测量写成精确定义：
  - 排序分数 f 与 Myrheim–Meyer 反演公式 f(d)=Γ(d+1)Γ(d/2)/(2Γ(3d/2))，并注明 f(2)=1/2、f(4)=1/10；
  - 区间丰度 a_k、区间矩 m_q、区间维度估计量 d_int（内点数 ≥16、少于 10 个区间时未定义）；
  - 高度 h 与 Mirsky 秩宽 w，并明确它不是 Dilworth 反链宽；
  - 秩带异质性 H 的四带划分公式；
  - 非局域诊断 C_NL = f_long − f 及其区间选择；
  - 说明 d_int 与 d_MM 相关、不是独立证据，协方差需报告。
- **第 7 节 Surviving ensemble**：补充 pilot 远不能估计 f_cont，原因是链未平衡且测度是特定的自然标记测度。
- **第 8 节 Phase diagnostics**：补充诊断必须与平衡证据一起解释；hysteresis、极小 ESS、pooled bimodality 首先是采样警告。
- **第 9–10 节 RG / Universality**：写明 pilot 的两种 blocking（p=1/2 thinning 与秩分层 systematic blocking），并预先声明二者不一致是结果、不能事后挑有利的 map；说明 pilot 不构成普适性检验。
- **第 11–12 节 Lorentzian / Einstein**：保留原逻辑，明确 pilot 未检验洛伦兹延拓，也未达到爱因斯坦动力学样本外检验的前提。
- **第 13 节 Sampling**：这是补缺口最重的一节：
  - 明确原稿未写 BDG 维度与欧氏符号；pilot 主选择为 2D BDG，S=N−2N1+4N2−2N3，权重 exp(+βS)，即 S_E=−S_BDG，并给出理由；
  - 写明区间计数索引：N1=links（0 个内点）、N2=1 个内点、N3=2 个内点、N4=3 个内点，并给出 4D 敏感性检查的作用量 S=N−N1+9N2−16N3+8N4；
  - 明确测度 μ(C) 为自然标记偏序上的均匀计数测度，及其按自然标记数加权、β=0 基线偏爱近全序的局限；
  - 写明 add/remove-cover 移动、proposal-count Hastings 修正公式、遍历性，以及 N=4 全部 40 个自然标记偏序的细致平衡暴力验证（误差约 1e-16）；
  - 写明主种子 20261212、proposals、burn-in、ESS/自相关报告要求。
- **第 14 节 Pre-registration**：把 pilot 候选保留规则写死在正文：N=256、双链 d_MM∈[1.5,6]、f∈[0.02,0.6]、种子 |z|<3、接受率 >0.01、ESS>50；结果为无 β 点通过，且规则未在看过扫描后放宽。
- **第 15 节 Staged benchmark**：保留八阶段表，图注/表注说明 pilot 只触及 Stage I–IV 的管线验证，未通过 Stage III，因此不能支持 Stage V–VIII 的 claim。
- **第 16 节 Pilot numerical benchmark（新增）**：
  - 16.1 方法与规模：A 240 个构型、B 320 个构型、C 90 条链/2340 万 proposals、burn-in 25%、记录间隔、ESS 定义、无 parallel tempering 的预注册取舍；两处扫描前偏差（proposals ×5、所有 N 保存快照）如实记录。
  - 16.2 Experiment A：N=1024 时 d_MM=2.004/2.993/3.996，d_int=2.004/3.003/4.022；有限尺寸漂移 −0.031/+0.058/−0.023；估计量相关系数 0.72/0.26/0.54；|⟨C_NL⟩|≤0.003；同时报告 H 对 d=4 洒点大且非单调（0.90→0.26）的弱点。含 Table 2 与 Fig. 1。
  - 16.3 Experiment B：N=1024 分层 K=4/8/16 的 f=0.751/0.876/0.938、d_MM=1.44/1.21/1.10、作用量密度 −383/−223/−119，对比 d=4 洒点 f=0.101、S/N=−17.8；指出 d_int 对分层给出 1.22–2.52 的假维度。含 Table 3 与 Fig. 2。
  - 16.4 Experiment C：β=0/0.1 双初始化一致但 f≈0.97–0.99、d_MM≈1.01–1.05、近全序；β≥0.2 亚稳未平衡，N=256 合并作用量密度 1.70→15.7→30.2；β=0.8 空初始化 S/N=54.1、f=0.484、h=9、d_MM=2.04、d_int=3.44，链初始化 f=0.994、S/N=6.28、h=133；最大种子差 |Δf|=0.52，β≥0.2 时 ESS 中位数 4.4；pooled bimodality >0.95 明确警告不能当一级相变证据。含 Table 4 与 Fig. 3。另报告 4D 作用量小敏感性检查（N=128，作用量密度约 84–115，f=0.35–0.49，d_MM≈2.0–2.5，ESS 约 3–5）。
  - 16.5 Experiments D/E：无候选点，diagnostic 模式；thinning 的 Δf∈[−0.0006,+0.0003]、Δd_MM∈[−0.0006,+0.0010]，是平凡近不变；秩分层 blocking 的 Δf≈+0.0023…+0.0032、Δd_MM≈−0.004…−0.007，与 thinning 不一致，普适性未建立；β_eff 投影多值病态。含 Table 5 与 Fig. 4。
  - 16.6 讨论：明确区分 benchmark 能证明的（管线、校准、负对照、亚稳量化、单观测量陷阱、blocking 依赖）与不能证明的（连续极限、动力学维度、局域性、洛伦兹稳健性、普适性、爱因斯坦动力学），并给出下一步优先级。
- **第 17 节 Failure modes**：新增 “Sampling failure” 一类，强调采样失败不能重释为相、相变阶数或理论的零结果。
- **第 18–19 节**：逻辑合取式保留；预期结果 A–D 保留，并明确 pilot 结果不属于 A–D 中任何一个 production 结论，而是初步的采样/管线结果。
- **第 20 节 Limitations**：按 benchmark 暴露的问题重写并排序：未平衡、测度、BDG 约定、粗粒化不唯一、观测量构造、度规/应力张量反问题、洛伦兹符号问题、计算规模；最后给出具体的下一步顺序。
- **第 21 节 Conclusion**：改成与数值结果一致的结论：管线可用，但第一道真正的障碍是测度定义与平衡，而不是维度选择。
- **Acknowledgements and data availability**：改为准确陈述 pilot 提供了哪些数值证据、没有提供哪些；写明代码、protocol、逐实现/逐链数据、原始序列与快照、汇总表、候选记录、测试输出和图都保存在 benchmark 记录中，主种子与逐任务种子随数据记录。
- **附录 A**：标题改为 “Executed minimal benchmark and reproducibility record”；A–E 改为已执行细节，保留五类机器可读记录清单，并明确 pilot 不尝试证明完整的正 claim 合取式。

## 数值核对

- 表格与正文关键数字已逐项对照 `report.md`，并用 CSV 复核：`a_calibration_summary.csv`、`b_layered_summary.csv`、`c_cube_by_chain.csv`、`c_cube_pooled.csv`、`c_sens4d_cube_by_chain.csv`、`de_rg_summary.csv`、`de_candidate_record.json`。
- 例如 CSV 中 N=1024、d=4 的 d_MM 均值为 3.995666，正文按报告四舍五入为 3.996；d_int 均值为 4.022058，正文为 4.022。C 中最大种子排序分数差由 pooled 表复核为 0.519，正文为 0.52；β≥0.2 逐链 ESS 中位数复核为 4.37，正文为 4.4。
- 未新增任何报告和数据中没有的数值；4D 敏感性检查只引用报告与 CSV 中已有的范围。

## 编译与版面

- 本机无预装 TeX/pandoc。先尝试下载 Tectonic 二进制，但其默认 bundle 下载超时并返回 403；随后改用 workspace 内下载的 TinyTeX-1（TeX Live）以 `pdflatex` 编译成功。
- 为保证源码在轻量 TeX 环境可编译，移除了 `caption`、`enumitem`、`microtype` 三个 TinyTeX-1 未包含的宏包，改用标准 article 宏包（geometry、amsmath、amssymb、graphicx、booktabs、array、xcolor、hyperref）。
- `main.pdf` 共 24 页，单栏。已用 `pdftoppm` 渲染全部页面并目检 contact sheet；四张图、五张表均未溢出，最终编译日志无 overfull hbox、无未定义引用/引用文献警告。
- 辅助文件（aux/log/out、渲染图、contact sheet、编译日志）不属于交付物，已清理；交付目录只保留 `main.tex`、`main.pdf`、`changelog.md` 与 `figures/`。

## 投稿前仍需作者处理的问题

1. **测度动机**：自然标记均匀测度是否就是你想研究的理论？若不是，需要换测度或给出物理论证，并重跑扫描；这是目前最容易被审稿人抓住的一点。
2. **BDG 约定**：2D 主扫描与 exp(+βS) 符号是 pilot 选择。投稿时需决定主结果到底用 2D 还是 4D BDG，并把 Wick 转动/符号约定写成可辩护的论证，而不只是 pilot 约定。
3. **平衡证明**：β≥0.2 必须上 parallel tempering 或等价增强采样，并以初始化无关性、ESS 和跨盆地混合证明平衡；否则所有 β≥0.2 均值只能称亚稳态描述。
4. **规模与 RG**：N≤256、单步 RG 不够。需要更大 N、多步 RG、至少两种 thinning 分数和两种 blocking map 的系统比较。
5. **观测量修复**：秩带异质性 H 需要更好的子区域构造或校准扣除；宽度若要与文献比较，需区分 Mirsky 秩宽与 Dilworth 宽；d_int 与 d_MM 相关，不能当独立证据。
6. **候选规则**：当前规则下无点保留。若未来放宽或修改规则，必须在新一轮扫描前预注册，不能用本 pilot 数据事后调阈值。
7. **洛伦兹与爱因斯坦阶段**：尚未检验。投稿定位建议保持为“纲领 + pilot 负结果/管线验证”，不要写成连续涌现的证据。
8. **数据公开方式**：正文只说 benchmark 记录随附保存。正式投稿前需决定代码与数据的公开仓库/DOI，并把链接补进 data availability；同时确认作者邮箱与单位信息是否按目标期刊格式填写。
9. **版式**：当前为单栏 article。若投 PRD/CQG 等期刊，需再套 REVTeX 或期刊模板，并按期刊要求调整摘要长度、图注和参考文献格式。

## REVTeX 双栏版（PRD 格式）

- 新增 `main-revtex.tex` 与 `main-revtex.pdf`：`revtex4-2` 文档类，选项 `aps,prd,twocolumn,10pt,superscriptaddress,nofootinbib`；作者 Guorui Chen、单位 Independent Researcher、邮箱 hjk256379@gmail.com（REVTeX 前置信息脚注）、日期 December 2026。摘要移至 `\maketitle` 前，致谢/数据可用性改用 `acknowledgments` 环境；致谢末尾与前置信息重复的联系方式句已删去，邮箱仍在首页脚注。
- 科学内容、数值、四张图、五张表、参考文献 [1]–[11] 与谨慎结论均未改动，仅做版式转换：宽表（阶段表）与四张图用 `table*`/`figure*` 跨双栏，其余四张窄表用单栏 `table`（`\footnotesize`）以避免浮动体堆积；表题按 APS 习惯移至表上方，图题保留在图下方；图 3 宽度为 `0.88\textwidth`，其余图为 `\textwidth`。
- 七条超栏公式改为多行 `aligned` 断行（分层抑制蕴含式、区间维度估计量、欧氏/洛伦兹端点条件、有效作用量、Hastings 接受率、一般 Metropolis–Hastings 接受率、逻辑链蕴含式），公式内容不变。
- 编译路线：TinyTeX-1（workspace 内）原无 REVTeX，用其 `tlmgr install revtex textcase` 装入 workspace 本地 TeX 树（未用 sudo），`pdflatex` 编译三遍。REVTeX 与 `array` 宏包冲突（p 列报错），故 REVTeX 版不加载 `array`。
- `main-revtex.pdf` 共 16 页（Letter 双栏），约 700 KB。已用 `pdftoppm` 渲染全部 16 页并逐页目检：四张图、五张表齐全且未溢出，章节编号与交叉引用正常。最终日志无 Warning、无 overfull hbox、无未定义引用/文献；仅剩 9 处 underfull hbox（badness ≤4193，双栏两端对齐的正常松散行），未做强制处理。
- 投稿前仍需作者处理的问题同上第 1–8 条；第 9 条版式已由本 REVTeX 版解决，但摘要长度、数据公开链接等仍需按 PRD 投稿要求最后核对。

## 2026-12-13 整合：平行回火补跑 + 参考文献扩充

- **PT 整合**：`figures/figPT_beta_scan.png` 复制到 `figures/`；数值节新增 “Parallel-tempering follow-up: barrier quantification” 小节（方法：β 阶梯 Δβ=0.01/81 副本（N≤128）、Δβ=0.02/41 副本（N≥192，算力取舍如实标注）、双初始化、swap-every=2、主种子 20261213；结果表：各 N 的 |Δf|(β) 与 β=0.8 的 ΔlogZ/N；Fig. 5）。核心表述：β≤0.1 平衡且与原扫描一致，β=0.2 为转变前沿，β≥0.3 两初始化完全分离（max |Δf|=0.52）未平衡；交换率 0.73–0.91 但空初始化往返为 0，势垒在构型空间不在 β 阶梯；分支热力学积分 ΔlogZ/N 在 β=0.8 随 N 增长至 +19.5，转变前沿 β≈0.14–0.16，与一级相变式结晶相容但未平衡不能声称相变阶数；无 β 点通过候选保留规则，原负结论不变且加强。
- **全文同步更新**：摘要、引言、采样协议、方法、benchmark 讨论、failure modes、局限、下一步、结论、附录（新增 PT 附录小节与机器可读记录第 (vi) 类）均已改写；删除/修正“平行回火是下一步必需品”类旧表述，改为势垒量化与 umbrella/Wang–Landau 或非局域移动展望。数据可用性加入公开仓库 https://github.com/cgrjfk/causal-set-continuum。
- **参考文献扩充**：11 → 40 篇，新增 29 篇均经网络检索核实（核实记录见 `refs-expansion.md`），覆盖因果集基础/综述、动力学与结晶/分层、维度估计、洒点/连续极限/Lorentzian 路径积分、RG/渐近安全、MCMC 与增强采样原始文献；每篇均在正文相应位置真实引用。`meyerthesis` 核实来源较弱，投稿前建议以 MIT 馆藏目录复核。
- **编译**：REVTeX 版 19 页（原 16 页），单栏版 29 页；无 undefined reference/citation，REVTeX 无 overfull hbox；抽查 PT 表/图所在页版式正常。

## 2026-12-13 美化：图片重绘 + 排版微调

- **图片重绘**：5 张图（figA/figB/figC/figDE/figPT）用原始 CSV 数据按统一风格重绘（`code/make_figures_v2.py`）：Okabe--Ito 色盲友好配色、300 dpi、按 REVTeX 双栏宽度定尺寸、面板标号 (a)(b)…、去掉图内标题（图注在正文）、数学符号轴标签、无框图例、内向刻度。只改呈现不改数值，关键值已核对（A: N=1024 时 d_MM=2.004/2.993/3.996；B: f=0.751/0.876/0.938；C/PT: β=0.8 最大初始化差异 0.51/0.52）。figB 箱线图叠加原始散点；figC 快照 d_MM 面板纵轴收紧到数据范围；figDE 归一化位移改对数轴；figPT 改为 f 与 S/N 两行并标出转变前沿 β≈0.14–0.16 灰带。副本同步到 `figures/` 与 `pt-run/figures/`。
- **排版微调**：两版 tex 加 widow/club penalty 与 emergencystretch 防孤行、表格行距 arraystretch=1.08；REVTeX 版图 3/图 5 宽度 0.88→0.97 textwidth 并补 keywords。科学内容与数值未改。
- **编译**：REVTeX 版 19 页、单栏版 29 页；两版均无 overfull hbox、无 undefined reference/citation；渲染全部页面目检无溢出。

## 2026-12-13 图片 v3：回到原图风格重绘

- 作者认为 v2 期刊风图片（Okabe--Ito 克制配色、按双栏缩放的小字号、无图内标题）不如原图直观，要求按原图风格重绘一版更清楚的。
- **v3 风格**（`code/make_figures_v3.py`）：回到原图（`code/make_figures.py`）的 matplotlib 默认 tab10 鲜明配色、每面板粗体标题、可见网格、带框图例、大字号；同时修掉原图硬伤：300 dpi（原图 150）、线条加粗标记加大、图例位置避开数据（figA 改图上方统一图例、figB 图例移至左上空白、figC ordering fraction 面板纵轴下限放宽使图例不压 empty-init 点）、figC 快照 d_MM 面板纵轴保持收紧到数据范围（原图 0--8 压扁曲线）、figPT 保持与图注一致的 f 与 S/N 两行布局和转变前沿灰带但用原图风格呈现（empty 蓝实线圆点、chain 红虚线方点）。只改呈现不改数值，关键值逐图核对与 v2 一致（A: N=1024 时 d_MM=2.004/2.993/3.996、f=0.499/0.230/0.101；B: f 均值 0.499/0.230/0.101/0.751/0.876/0.938/0.814；C: N=256、β=0.8 时 f=0.484/0.994；DE: Δf 范围 −0.00061…+0.00321；PT: N=256、β=0.8 时 f=0.466/0.990，差异 0.524）。副本同步到 `figures/` 与 `pt-run/figures/`。
- **编译**：REVTeX 版 19 页（不变）、单栏版 30 页（图幅变高多 1 页）；两版均无 overfull hbox、无 undefined reference/citation；渲染全部页面目检，图清楚无溢出。科学内容、数值、图注未改。
