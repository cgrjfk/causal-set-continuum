# 筛选器 Lean 化（协议第 3 环）pilot + 补完

2026-12-24。把筛选论文的流形性筛选面板（minimal panel）形式化为 Lean 4
可计算定义 + 机器证明，与已有 Lean 采样器证明（协议第 2 环，
`causal-set-continuum/lean-kernel/`，122 定理）衔接。同日补完三件事：
DP 版 rank/height（等价性已证）、d_int 数值窗口的有理数 inner/outer
形式化、对账扩到 N=32/64。另修正 pilot 的一处漏项：`dIntDefined`
原缺 `f_int = 0 ⇒ NaN` 条件（见下）。

## 文件

- `Screener.lean` — 全部定义与定理。只用 Lean core（无 Mathlib 依赖），
  `lean Screener.lean` 独立编译（Lean 4.15.0，与 lean-kernel 同版本）。
- `check_consistency.py` — Python（`pilot.observables`）与 Lean 定义逐构型对账。
- `Check.lean` / `consistency.json` — 对账生成的 Lean 程序与结果。

## 形式化了什么

自然标记偏序集以邻接函数 `rel : Nat → Nat → Bool` 表示（`rel i j = true`
即 `i ≺ j`，输入约定 `i < j`，与 Python 一致）。

| Python（pilot.py `observables`） | Lean |
|---|---|
| `rel = A.sum()` | `relCount`（pairs 上 countP） |
| `nk[0]`（cover 数） | `linkCount`（rel 且 interior = 0） |
| `rank` DP / `height` | `rank`（标签递归，attach 证终止）/ `height`；迭代 DP 版 `ranksUpTo`/`rankDP`/`heightDP`，已证与朴素版逐点相等 |
| `link_frac = nk[0]/rel` | 整数对 + 交叉乘法比较 `linkFracGe/Le` |
| `f_int = num/den`（区间聚合） | `fIntNum`/`fIntDen` 精确整数计数，f_int 是二者之比 |
| `d_int = d_mm(f_int)`，NaN 条件 | `dIntDefined`：≥5 个 interior ≥ max(4, N/16) 的区间 ∧ 分母 > 0 ∧ **分子 > 0** |
| `3.1 ≤ d_int ≤ 4.9`（pass_frac 窗口） | `dIntWindowInner`（充分）/ `dIntWindowOuter`（必要）：f_int 的有理数界，交叉乘法判定 |
| 面板判定（finite d_int 强制） | `panelPass`；DP 计算版 `panelPassDP`（已证相等）；含 d_int 窗口版 `panelPassDInt`/`panelPassDIntOuter` |

**pilot 漏项修正**：Python `d_mm(f)` 在 `f ≤ 0` 时返回 NaN，故
`f_int = 0`（如 3 层分层序：大区间的 interior 是反链，分子为 0）时
d_int 亦为 NaN。pilot 的 `dIntDefined` 只查了区间数与分母，会把这类
构型误判为有定义；现已补 `0 < fIntNum`，`dIntDefined_iff` 给出与
Python 三个 NaN 条件的精确对应。

取舍：`d_mm` 的实数反演（Gamma 函数）仍不形式化。数值窗口走
inner/outer 夹逼：`mm_f(d)=Γ(d+1)Γ(d/2)/(2Γ(3d/2))` 严格递减，
故 `3.1 ≤ d_int ≤ 4.9 ⟺ mm_f(4.9) ≤ f_int ≤ mm_f(3.1)`
（抽象单调等价已在 Lean 证，见下）。阈值
`mm_f(4.9)=0.046459296334340485…`、`mm_f(3.1)=0.210765845692840177…`
（mpmath 50 位，外部数值证书，非 Lean 证明）被分母 10⁹ 的有理数夹住：
`46459296/10⁹ < mm_f(4.9) < 46459297/10⁹`、
`210765845/10⁹ < mm_f(3.1) < 210765846/10⁹`（各边余量 3–7×10⁻¹⁰）。
inner 用内侧界（充分）、outer 用外侧界（必要），二者只在 f_int 距
阈值 <10⁻⁹（约 d_int 距边界 <10⁻⁸）的不确定带内可能不一致——
**不声称与浮点计算精确等价**，误差方向与带宽都写在定义注释里。
另有 Python 二分误差 ≤11·2⁻⁶⁰ 与 float Gamma 误差，未形式化。

## 证了什么（29 条公开定理 + 7 条 private 辅助，无 sorry）

pilot 原有 10 条：

1. `panelPass_false_of_dInt_undefined` — **undefined d_int ⇒ 面板拒绝**，
   强制规则在定义里，不可跳过；
2. `dIntDefined_of_panelPass` — 通过 ⇒ d_int 有定义；
3. `height_mem_of_panelPass` — 通过 ⇒ height 在窗口内；
4. `relCount_pos_of_panelPass` — 通过 ⇒ 至少一条关系（link_frac NaN 亦拒绝）；
5. `panelPass_total` — 判定全函数/可判定；
6. `rank_pos`、`height_pos` — rank/height ≥ 1（非空）；
7. `linkCount_le_relCount` — link 数 ≤ 关系数（link fraction ≤ 1）；
8. `rank_le`、`height_le` — rank j ≤ j+1，height ≤ n。

补完新增 19 条：

9. DP 等价（6 条）：`ranksUpTo_length`、`ranksUpTo_getD`
   （DP 表第 i 项 = 朴素 `rank c i`）、`ranksUpTo_succ`、
   `rankDP_eq_rank`、`heightDP_eq_height`、
   `panelPassDP_eq_panelPass`——可扩展的迭代计算与朴素递归定义
   逐点相等，N=64 构型单例约数秒（mask 表示，`lean --run`）；
10. d_int 定义/窗口（10 条）：`dIntDefined_iff`（三 NaN 条件精确刻画）、
    `dIntWindowInner_iff`/`dIntWindowOuter_iff`（交叉乘法刻画）、
    `dIntDefined_of_dIntWindowInner`、`dIntWindowOuter_of_inner`
    （inner ⇒ outer，不确定带即二者之差）、
    `dIntWindowInner_false_of_outer_false` 及面板版
    `panelPass_of_panelPassDInt`、`dIntWindowInner_of_panelPassDInt`、
    `panelPassDIntOuter_of_panelPassDInt`、
    `panelPassDInt_false_of_dInt_undefined`；
11. `rankDP_le`、`heightDP_le`（界的 DP 版）；
12. `window_iff_of_strict_antitone` — **抽象单调等价**：任意有序类型上
    严格反单调 F、f = F d 时
    `lo ≤ d ∧ d ≤ hi ⟺ F hi ≤ f ∧ f ≤ F lo`
    （序公理以假设形式给出，core 无 LinearOrder；对 ℝ 成立）。
    代入 F=mm_f、lo=3.1、hi=4.9 即窗口到 f_int 界的转换；
    mm_f 本身的反单调性与阈值数值不在 Lean 内证明（见取舍）。

## 没证什么

- `d_mm`/`d_int` 的实数值与维度解释；`mm_f` 的严格反单调性、
  阈值 `mm_f(3.1)`/`mm_f(4.9)` 的数值（外部 mpmath 证书）、
  Python 二分/float 误差——窗口判定因此是 inner 充分 / outer 必要
  的夹逼，f_int 距阈值 <10⁻⁹ 时不确定，非精确等价；
- 阈值的校准合理性（数值问题）；
- 输入确为传递偏序集（rel 的传递性/反对称性未作为结构公理强制，
  定义对任意 Bool 矩阵都有意义，与 Python 行为一致）；
- 面板与 Python 在所有构型上等价（目前是样本对账，非等价定理）；
- 协议第 1 环见文末 Protocol.lean 章（已补）。

## 对账

`check_consistency.py`（Python 侧用
`screening-data-repo/scripts/estimators.py` 的 `observables`/
`sprinkling`/`layered`/`kr_bipartite`/`random_dag`，面板阈值同 pilot：
height ∈ [3,10]、link_frac ∈ [0.4,0.9]，d_int 窗口 [3.1,4.9]）：
pilot 回归集 N=6/8/10/12 共 28 个 + 扩充集 N=32/64 各 25 个
（链/反链、KR 二分 p=0.18/0.5、分层 K=2/3/4/8、随机 DAG 闭包
p=0.01/0.03/0.1、sprinkling d=2/3/4/5），共 **78 个构型**，
Lean 侧用 DP height 计算。逐构型精确比对 height、rel、links、
dIntDefined、panel、fIntNum、fIntDen；窗口比对 inner ⇒ Python ⇒
outer 的蕴含，并统计精确一致数。结果（2026-12-24 实跑，约 3 分钟）：

- **精确字段 78/78 全一致，0 不一致**；窗口 inner=Python=outer
  亦 78/78，panelFull 同 78/78，无构型落入 10⁻⁹ 不确定带
  （样本中 f_int 距最近阈值最小距离约 0.011，远大于带宽）；
- dIntDefined 为真 24 例（pilot 5、N=32 共 7、N=64 共 12），
  d_int 窗口为真 5 例（均为 sprinkling：N=32 d3 一例，
  N=64 d3 一例 + d4 三例），panel 通过 10 例，panelFull 通过 5 例；
- 分层 K=3（N=32/64）正是 pilot 漏项的实证：fIntNum=0、
  区间数 121/441、分母 >0，Python d_int=NaN，修正后 Lean 一致判
  undefined（修正前会误判 defined）。

详见 `consistency.json`（含 summary 与逐构型两侧数值）。

## 协议第 1 环：角色分离 / 阈值冻结 / f_cont / 零事件上界（Protocol.lean）

2026-12-24 新增。上文「没证什么」里「协议第 1 环尚未做」已被本章取代。
`Protocol.lean` import `Screener.lean`（第 3 环面板），只用 Lean core
（无 Mathlib；core 4.15 没有 `Rat`/`Real`，有理数用分子/分母对 +
交叉乘法，与 Screener 的 link-fraction 比较同风格）。编译：

```bash
lean -o Screener.olean Screener.lean
LEAN_PATH=. lean Protocol.lean   # 输出 #eval 示例：0 / 5 / false
```

无 sorry（`#print axioms zero_event_bound` 只有 propext /
Classical.choice / Quot.sound 三个标准公理）。共 19 条定理
（12 条公开 + 7 条 private 辅助）。

### 证了什么

**1. 角色分离类型化。** `CalibrationSet` / `DiscoverySet` /
`HeldOutSet` 是三个不同结构，构造器与字段均 private；原始数据经
`declareCalibration` / `declareDiscovery` / `declareHeldOut` 显式打标
进入（可信边界）。`FrozenThreshold` 构造器 private，模块外唯一来源是
`freezeThreshold : CalibrationSet → (List Causet → Panel) → FrozenThreshold`
——校准程序本身任意（常数程序也行），协议约束的是它的**输入类型**。
`verdict` 只接受 `FrozenThreshold`，不接受裸 `Panel`；`HeldOutSet`
只能 `evaluate`（算 f_cont），`DiscoverySet` 只能 `explore`，模块内
不存在 HeldOut/Discovery → Calibration 或 Panel → FrozenThreshold
的任何转换函数。另有 `freezeThreshold_panel`（冻结面板恰为校准程序
对校准集的输出）、`verdict_false_of_dInt_undefined`（第 3 环的
强制 finite d_int 规则在冻结后仍成立）。

**2. f_cont。** 有限加权系综上 `fCont = passWeight / totalWeight`
（权重为自然数：计数或整数化的 MCMC 权重；要求总权重 > 0）。
定理：`passWeight_le_totalWeight`、`zero_le_fCont`、`fCont_le_one`
（即 0 ≤ f_cont ≤ 1）、`passWeight_eq_zero_of_none_pass`
（无一通过 ⇒ 分子为 0）、`passWeight_eq_totalWeight_of_all_pass`
（全部通过 ⇒ 分子 = 分母），及留出评估版 `evaluate_mem`。
可计算示例：权重 2/3/5、奇数通过 ⇒ f_cont = 7/10（`decide` 验证）。

**3. 零事件上界，常数恰为 3，且不用 exp。**
`zero_event_bound`：设每块通过概率 p = a/d、B 块、零事件概率
(1-p)^B ≥ 1/20（整数化：`d^B ≤ 20 * (d-a)^B`），则 `B * a ≤ 3 * d`，
即 p ≤ 3/B。逆否形式 `zero_event_lt_of_gt`：B·p > 3 ⇒ 零事件概率
< 1/20（零事件在 5% 水平拒绝）；`zero_event_bound_frac` 是有理数版
a/d ≤ 3/B。证法不用解析的 (1-p)^B ≤ exp(-pB)，而用初等有理不等式
`(1-p)^B * (1 + B*p/K)^K ≤ 1`（任意 K；`key_ineq`，由 Bernoulli
不等式 `bernoulli` + 对 B 归纳证明，中间步 `core_ineq` 即
(1-p)(1+p/K)^K ≤ 1）。取 K = 1100 使 (1 + 3/K)^K ≥ 20——有限整数
不等式 `20 * 1100^1100 ≤ 1103^1100` 由 `decide` 核查。常数 3 的
来源仍是 -ln 0.05 ≈ 2.996 < 3，但证明里没有 exp/log，也没有把
解析事实当假设。

### 没证什么

- 三个数据集在真实实验中确实不交 / 独立、块间近似独立——这是实验
  设计与物理假设，不在形式化范围；物理结论（流形相存在与否等）
  同样不在范围内。
- 打标诚实性：`declare*` 是可信边界，把留出数据标成校准数据在
  类型上无法阻止（任何类型系统都如此）；保证的是打标**之后**的
  数据流——下游代码无法把 HeldOut/Discovery 路由进阈值构造。
  另注意 Lean 的 `private` 是模块级：`Protocol.lean` 文件内部的
  代码仍可访问私有构造器，约束针对的是模块的公开接口。
- 校准程序的统计合理性（阈值取得对不对）；f_cont 与 Python
  平衡系综权重的逐项对账（目前是定义 + 性质，权重如何从 MCMC
  样本算出未形式化）；p 本身的估计（零事件界把 p 当给定量）。

### 如何演示「违规写不出来」

合法流程示例在 `Protocol.lean` 内（`exampleCalibration` →
`freezeThreshold` → `exampleHeldOut` 上 `evaluate`，`#eval` 输出
f_cont 分子 0、分母 5，toy 构型太小 d_int 未定义故全拒绝）。
五种违规写法以注释形式列在文件里，并已实测：在 import Protocol
的独立文件里逐个编译，全部报错——

1. `freezeThreshold held exampleCalibrate`（用留出集定阈值）：
   `application type mismatch … held has type HeldOutSet but is
   expected to have type CalibrationSet`；
2. 同理用发现集：`DiscoverySet` vs `CalibrationSet` 类型不匹配；
3. `⟨p⟩ : FrozenThreshold`（裸 Panel 绕过校准）：
   `constructor for Protocol.FrozenThreshold is marked as private`；
4. `verdict p c`（裸 Panel 判定）：`Panel` vs `FrozenThreshold`
   类型不匹配；
5. `held.ensemble`（把留出构型读出来重新打标）：
   `field 'ensemble' from structure Protocol.HeldOutSet is private`。

即违规不是「不许写」，是写出来过不了类型检查。
