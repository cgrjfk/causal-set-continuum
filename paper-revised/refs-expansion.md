# 因果集论文参考文献扩充（新增 29 篇）

现有 11 篇（bombelli, surya, benincasa, glaser, glasersurya, carlipetal, carlip, debrito, glaseretal, surya2d, ferguson）不重复。下表新增 29 篇，合计约 40 篇。每篇均经 browser.search 核实作者、标题、期刊/会议、年份与 arXiv 号（如有）；核实来源 URL 逐篇标注（均为检索结果返回的期刊/arXiv/机构页面，verbatim）。注意：Glaser–Surya 的 interval-abundance/locality 论文即现有 glasersurya，未重复计入。

覆盖：基础/综述 5、动力学与结晶/分层 7、维度估计 4、洒点/流形性/连续极限 4（含下文交叉）、RG/渐近安全 3、MCMC 与增强采样 7、Lorentzian 路径积分/宇宙学常数等交叉计入上述。分类有交叉，总数以条目计 29。

---

## A. 因果集基础与综述

### 1. sorkindiscrete
```latex
\bibitem{sorkindiscrete} R.~D. Sorkin, ``Causal Sets: Discrete Gravity,'' in \textit{Lectures on Quantum Gravity}, edited by A.~Gomberoff and D.~Marolf (Springer, New York, 2005), pp.~305--327, arXiv:gr-qc/0309009 [gr-qc].
```
- 支撑：因果集纲领、order+number=geometry、运动学到动力学的经典综述论点。
- 插入：引言首段，紧随 bombelli/surya 之后。
- 核实来源：http://arxiv.org/abs/gr-qc/0309009

### 2. hensonreview
```latex
\bibitem{hensonreview} J.~Henson, ``The Causal Set Approach to Quantum Gravity,'' in \textit{Approaches to Quantum Gravity}, edited by D.~Oriti (Cambridge University Press, Cambridge, 2006), arXiv:gr-qc/0601121 [gr-qc].
```
- 支撑：离散性与 Lorentz 不变性相容、路径积分历史空间、局域性恢复等综述性论点。
- 插入：引言第二段（动机与开放问题）。
- 核实来源：http://export.arxiv.org/abs/gr-qc/0601121v1

### 3. brightwellgregory
```latex
\bibitem{brightwellgregory} G.~Brightwell and R.~Gregory, ``Structure of Random Discrete Spacetime,'' Phys. Rev. Lett. \textbf{66}, 260--263 (1991).
```
- 支撑：仅从偏序恢复距离/有效维度、洒点因果集的几何重构。
- 插入：引言或维度估计节开头（几何重构的早期工作）。
- 核实来源：http://www.maths.lse.ac.uk/personal/graham/publications.pdf

### 4. bombellihensonsorkin
```latex
\bibitem{bombellihensonsorkin} L.~Bombelli, J.~Henson, and R.~D. Sorkin, ``Discreteness without Symmetry Breaking: A Theorem,'' Mod. Phys. Lett. A \textbf{24}, 2579--2587 (2009), arXiv:gr-qc/0605006 [gr-qc].
```
- 支撑：Poisson 洒点不选出优选参考系、离散性不必然破坏 Lorentz 对称的定理。
- 插入：方法节洒点校准处（为何用 Poisson 洒点作流形性对照）。
- 核实来源：https://www.phy.olemiss.edu/~luca/Pages/publications.html

### 5. dowkerzalel
```latex
\bibitem{dowkerzalel} F.~Dowker and S.~Zalel, ``Evolution of Universes in Causal Set Cosmology,'' C. R. Physique \textbf{18}, 246--253 (2017), arXiv:1703.07556 [gr-qc].
```
- 支撑：序贯生长动力学参数在宇宙学演化/反弹中的重整化，粗粒化/RG 语境。
- 插入：讨论节 RG/粗粒化段，或动力学节 CSG 介绍后。
- 核实来源：https://arxiv.org/pdf/1703.07556

## B. BDG 作用量、相变/结晶与动力学

### 6. rideoutsorkin
```latex
\bibitem{rideoutsorkin} D.~P. Rideout and R.~D. Sorkin, ``Classical Sequential Growth Dynamics for Causal Sets,'' Phys. Rev. D \textbf{61}, 024002 (2000), arXiv:gr-qc/9904062 [gr-qc].
```
- 支撑：由因果性与离散广义协变性导出序贯生长动力学，区别于路径积分求和。
- 插入：动力学节开头（与 BDG 路径积分对照的动力学方案）。
- 核实来源：https://ar5iv.labs.arxiv.org/html/gr-qc/9904062

### 7. kleitmanrothschild
```latex
\bibitem{kleitmanrothschild} D.~J. Kleitman and B.~L. Rothschild, ``Asymptotic Enumeration of Partial Orders on a Finite Set,'' Trans. Amer. Math. Soc. \textbf{205}, 205--220 (1975).
```
- 支撑：典型大偏序为三层 KR 结构、非流形样构型熵占优的组合学根源。
- 插入：引言熵问题段 / 讨论结晶相段。
- 核实来源：https://rd.springer.com/chapter/10.1007/978-3-319-24298-9_15?

### 8. hensononset
```latex
\bibitem{hensononset} J.~Henson, D.~P. Rideout, R.~D. Sorkin, and S.~Surya, ``Onset of the Asymptotic Regime for (Uniformly Random) Finite Orders,'' Exp. Math. \textbf{26}, 253--266 (2017), arXiv:1504.05902 [math.CO].
```
- 支撑：有限 N 下 KR 渐近的进入尺度与非单调 finite-size 行为、偏序 MCMC 算法。
- 插入：方法节有限尺寸讨论 / 负对照（分层序）处。
- 核实来源：https://arxiv.org/pdf/1504.05902

### 9. majorrideoutsurya
```latex
\bibitem{majorrideoutsurya} S.~A. Major, D.~Rideout, and S.~Surya, ``Spatial Hypersurfaces in Causal Set Cosmology,'' Class. Quantum Grav. \textbf{23}, 4743--4751 (2006), arXiv:gr-qc/0506133 [gr-qc].
```
- 支撑：反链作为类空超曲面、协变可观测量与 sum-over-histories 测度。
- 插入：动力学/流形性判据段（层状/反链结构解释）。
- 核实来源：https://iopscience.iop.org/article/10.1088/0264-9381/23/14/011/meta

### 10. majorstablehomology
```latex
\bibitem{majorstablehomology} S.~Major, D.~Rideout, and S.~Surya, ``Stable Homology as an Indicator of Manifoldlikeness in Causal Set Theory,'' Class. Quantum Grav. \textbf{26}, 175008 (2009), arXiv:0902.0434 [gr-qc].
```
- 支撑：流形性的拓扑判据（必要非充分），补充维度估计的流形性检验。
- 插入：维度估计/流形性诊断段末尾。
- 核实来源：https://arxiv.org/abs/0902.0434v2

### 11. brightwellhensonsurya
```latex
\bibitem{brightwellhensonsurya} G.~Brightwell, J.~Henson, and S.~Surya, ``A 2D Model of Causal Set Quantum Gravity: The Emergence of the Continuum,'' Class. Quantum Grav. \textbf{25}, 105025 (2008), arXiv:0706.0375 [gr-qc].
```
- 支撑：2D 模型中熵问题可被克服、配分函数由流形样因果集主导的解析先例。
- 插入：引言/讨论中与本文阴性结果对照（2D 成功 vs 高维困难）。
- 核实来源：https://www.arxiv.org/abs/0706.0375?context=hep-th

### 12. glaserising
```latex
\bibitem{glaserising} L.~Glaser, ``Phase Transitions in 2d Orders Coupled to the Ising Model,'' Class. Quantum Grav. \textbf{38}, 145017 (2021), arXiv:1802.02519 [gr-qc].
```
- 支撑：2d orders 随机—结晶一阶相变在物质耦合下的稳健性与标度。
- 插入：动力学/相变段，紧随 glaseretal、surya2d。
- 核实来源：https://beta.iopscience.iop.org/article/10.1088/1361-6382/abf1c5/pdf

## C. 维度估计量

### 13. myrheim
```latex
\bibitem{myrheim} J.~Myrheim, ``Statistical Geometry,'' CERN preprint TH-2538 (1978).
```
- 支撑：Myrheim–Meyer 维度与 Alexandrov 区间体积的源头工作。
- 插入：维度估计节公式首次出现处。
- 核实来源：https://cds.cern.ch/record/293594

### 14. meyerthesis
```latex
\bibitem{meyerthesis} D.~A. Meyer, \textit{The Dimension of Causal Sets}, Ph.D. thesis, Massachusetts Institute of Technology (1988).
```
- 支撑：Myrheim–Meyer 维度的系统化（Minkowski/Hausdorff 维度）。
- 插入：维度估计节，与 myrheim 并列引用。
- 核实来源：https://en.wikipedia.org/wiki/Causal_sets （检索结果中列明该博士论文；建议投稿前再以 MIT 馆藏目录复核一次）

### 15. reid
```latex
\bibitem{reid} D.~D. Reid, ``Manifold Dimension of a Causal Set: Tests in Conformally Flat Spacetimes,'' Phys. Rev. D \textbf{67}, 024034 (2003), arXiv:gr-qc/0207103 [gr-qc].
```
- 支撑：Myrheim–Meyer 与 midpoint-scaling 估计量在共形平坦洒点上的数值检验、粗粒化不变性。
- 插入：维度估计节方法验证段。
- 核实来源：https://arxiv.org/abs/gr-qc/0207103v1

### 16. eichhornmizera
```latex
\bibitem{eichhornmizera} A.~Eichhorn and S.~Mizera, ``Spectral Dimension in Causal Set Quantum Gravity,'' Class. Quantum Grav. \textbf{31}, 125007 (2014), arXiv:1311.2530 [gr-qc].
```
- 支撑：谱维度在因果集小尺度上升、区分流形样/非流形样构型的替代维度探针。
- 插入：维度估计节末尾或讨论维度约化段。
- 核实来源：https://inspirehep.net/arxiv/1311.2530

## D. 洒点、连续极限与路径积分

### 17. johnston
```latex
\bibitem{johnston} S.~Johnston, ``Particle Propagators on Discrete Spacetime,'' Class. Quantum Grav. \textbf{25}, 202001 (2008), arXiv:0806.3083 [hep-th].
```
- 支撑：洒点因果集上离散路径和恢复 Klein–Gordon 传播子，连续极限的物质场先例。
- 插入：引言连续极限证据段。
- 核实来源：https://arxiv.org/abs/0806.3083

### 18. aslanbeigi
```latex
\bibitem{aslanbeigi} S.~Aslanbeigi, M.~Saravani, and R.~D. Sorkin, ``Generalized Causal Set d'Alembertians,'' JHEP \textbf{06}, 024 (2014), arXiv:1403.1622 [hep-th].
```
- 支撑：广义因果集 d'Alembertian 族、非局域性参数与 4D 算子稳定性问题，BDG 作用量构造背景。
- 插入：方法节 BDG 作用量定义后（非局域性尺度讨论）。
- 核实来源：https://arxiv.org/abs/1403.1622?context=hep-th

### 19. loomiscarlip
```latex
\bibitem{loomiscarlip} S.~P. Loomis and S.~Carlip, ``Suppression of Non-Manifold-Like Sets in the Causal Set Path Integral,'' Class. Quantum Grav. \textbf{35}, 024002 (2018), arXiv:1709.00064 [gr-qc].
```
- 支撑：Lorentzian（非 Wick 转动）路径积分对两层非流形样序的指数抑制。
- 插入：讨论节（欧氏化/解析延拓处理与 Lorentzian 原始定义之别）。
- 核实来源：http://arxiv.org/abs/1709.00064v1

### 20. ahmedeverpresent
```latex
\bibitem{ahmedeverpresent} M.~Ahmed, S.~Dodelson, P.~B. Greene, and R.~Sorkin, ``Everpresent $\Lambda$,'' Phys. Rev. D \textbf{69}, 103523 (2004), arXiv:astro-ph/0209274 [astro-ph].
```
- 支撑：体积=元素数涨落给出宇宙学常数量级，因果集现象学动机。
- 插入：引言动机段（可选，一句带过）。
- 核实来源：https://arxiv.org/abs/astro-ph/0209274

## E. RG / 渐近安全背景

### 21. reuter
```latex
\bibitem{reuter} M.~Reuter, ``Nonperturbative Evolution Equation for Quantum Gravity,'' Phys. Rev. D \textbf{57}, 971--985 (1998), arXiv:hep-th/9605030 [hep-th].
```
- 支撑：函数 RG 流与渐近安全不动点纲领，本文 RG 固定点搜索的对照框架。
- 插入：讨论节 RG 固定点段首句。
- 核实来源：http://arxiv.org/abs/hep-th/9605030

### 22. eichhornsafety
```latex
\bibitem{eichhornsafety} A.~Eichhorn, ``An Asymptotically Safe Guide to Quantum Gravity and Matter,'' Front. Astron. Space Sci. \textbf{5}, 47 (2019), arXiv:1810.07615 [hep-th].
```
- 支撑：渐近安全综述（相互作用 RG 不动点、预测性），与离散粗粒化流对照。
- 插入：讨论节，紧随 reuter。
- 核实来源：https://arxiv.org/abs/1810.07615v1

## F. MCMC 与增强采样原始文献

### 23. metropolis
```latex
\bibitem{metropolis} N.~Metropolis, A.~W. Rosenbluth, M.~N. Rosenbluth, A.~H. Teller, and E.~Teller, ``Equation of State Calculations by Fast Computing Machines,'' J. Chem. Phys. \textbf{21}, 1087--1092 (1953).
```
- 支撑：Metropolis 接受准则的原始出处。
- 插入：方法节 MCMC 更新规则处。
- 核实来源：https://pubs.aip.org/aip/jcp/article-abstract/21/6/1087/202680/Equation-of-State-Calculations-by-Fast-Computing?redirectedFrom=fulltext

### 24. hastings
```latex
\bibitem{hastings} W.~K. Hastings, ``Monte Carlo Sampling Methods Using Markov Chains and Their Applications,'' Biometrika \textbf{57}, 97--109 (1970).
```
- 支撑：非对称提议的 Metropolis–Hastings 推广与细致平衡。
- 插入：方法节，紧随 metropolis。
- 核实来源：https://ideas.repec.org/a/oup/biomet/v57y1970i1p97-109..html

### 25. swendsenwang
```latex
\bibitem{swendsenwang} R.~H. Swendsen and J.-S. Wang, ``Replica Monte Carlo Simulation of Spin Glasses,'' Phys. Rev. Lett. \textbf{57}, 2607--2609 (1986).
```
- 支撑：多温度 replica 思想的源头（parallel tempering 前身）。
- 插入：方法节 parallel tempering 介绍句。
- 核实来源：https://phyweb.physics.nus.edu.sg/~phywjs/publications.html

### 26. geyer
```latex
\bibitem{geyer} C.~J. Geyer, ``Markov Chain Monte Carlo Maximum Likelihood,'' in \textit{Computing Science and Statistics: Proceedings of the 23rd Symposium on the Interface}, edited by E.~M. Keramidas (Interface Foundation, Fairfax Station, 1991), pp.~156--163.
```
- 支撑：统计学中 parallel tempering（tempering 链）的早期提出。
- 插入：方法节，与 swendsenwang 并列。
- 核实来源：https://mc-py.readthedocs.io/en/latest/bibliography.html

### 27. hukushimanemoto
```latex
\bibitem{hukushimanemoto} K.~Hukushima and K.~Nemoto, ``Exchange Monte Carlo Method and Application to Spin Glass Simulations,'' J. Phys. Soc. Jpn. \textbf{65}, 1604--1608 (1996), arXiv:cond-mat/9512035 [cond-mat].
```
- 支撑：replica-exchange/parallel tempering 交换接受准则的经典表述。
- 插入：方法节 PT 交换公式处。
- 核实来源：https://arxiv.org/abs/cond-mat/9512035

### 28. wanglandau
```latex
\bibitem{wanglandau} F.~Wang and D.~P. Landau, ``Efficient, Multiple-Range Random Walk Algorithm to Calculate the Density of States,'' Phys. Rev. Lett. \textbf{86}, 2050 (2001).
```
- 支撑：平坦直方图/态密度采样，作为 PT 不足时讨论的增强采样后备方案。
- 插入：讨论节未来工作（umbrella/Wang–Landau）句。
- 核实来源：https://archiv.ifb.ethz.ch/education/statisticalphysics/2010FS/2010-04-16_wang_landau.pdf

### 29. torrievalleau
```latex
\bibitem{torrievalleau} G.~M. Torrie and J.~P. Valleau, ``Nonphysical Sampling Distributions in Monte Carlo Free-Energy Estimation: Umbrella Sampling,'' J. Comput. Phys. \textbf{23}, 187--199 (1977).
```
- 支撑：umbrella sampling 偏置分布与自由能估计的原始文献。
- 插入：讨论节未来工作，与 wanglandau 并列。
- 核实来源：https://ui.adsabs.harvard.edu/abs/1977JCoPh..23..187T/abstract

---

## 使用说明
- 全部条目可直接粘入 REVTeX `thebibliography`；会议/论文集条目（sorkindiscrete, hensonreview, geyer, meyerthesis, myrheim）无期刊卷号，已按 proceedings/thesis/preprint 形式给出。
- meyerthesis 的核实来源较弱（检索结果为维基条目列示），已在条目下注明投稿前以 MIT 馆藏复核；其余 28 篇均有 arXiv/期刊/机构页面核实。
- 未修改任何 .tex 文件。
