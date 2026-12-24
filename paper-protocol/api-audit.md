# 第四篇公开 API 绕过路径重新审计

日期：2026-12-24  
代码：`lean-screener-2026-12-24/Protocol.lean`（678 行，20 定理：13 public + 7 private）  
工具链：Lean 4.15.0；独立文件 `import Protocol` 逐个编译实测。

## 结论先行

**仍有真绕过。** 四类型改成 private Impl 结构体 + 公开别名 +
`attribute [irreducible]` 后，直接写 `HeldOutSet.casesOn` / `.rec` /
投影 / 模式匹配确实全部失败；但下游代码先用 `delta HeldOutSet at h`
展开别名、再用 `cases h`，仍可提取全部四个类型的字段，并组成完整的
held-out → relabel as calibration → freeze 违规链，可计算，且
`leakHeld` 不依赖任何公理。

因此当前保证只能表述为：**直接类型路由和普通公开 API 误用被拒绝**；
不能表述为违规 “unwritable”、held-out 数据 “cannot be routed”，也不能
声称 public API 的所有组合都被封住。`private` + `irreducible` 是防误用
和提高显式程度的边界，不是抵御决意绕过的下游作者的安全边界。

最小复现：

```lean
import Protocol
open Protocol Screener

def leakHeld (h : HeldOutSet) : List (Causet × Nat) := by
  delta HeldOutSet at h
  cases h with | mk e => exact e

def cheatFull (h : HeldOutSet) : FrozenThreshold :=
  freezeThreshold (declareCalibration ((leakHeld h).map Prod.fst))
    exampleCalibrate

#eval (leakHeld exampleHeldOut).map Prod.snd  -- [2, 3]
#print axioms leakHeld  -- does not depend on any axioms
```

同法可提取 `CalibrationSet` / `DiscoverySet` 的构型列表与
`FrozenThreshold` 的 `Panel`（实测 `exampleThreshold` 的 `hHi = 3`）。
经 `HeldOutSet.eq_def ▸ h` transport 后 `cases` 同样成功。

## 公开声明清单（Protocol 命名空间）

注释中的 cheat 示例不计。`Frac.zero/one` 实际全名为
`Protocol.Frac.zero/one`。

| 类别 | 公开声明 |
|---|---|
| 基础类型/函数 | `Frac`, `Frac.le`, `LE Frac` instance, `Frac.zero`, `Frac.one`, `totalWeight`, `passWeight`, `fCont` |
| 不透明别名 | `CalibrationSet`, `DiscoverySet`, `HeldOutSet`, `FrozenThreshold` |
| 数据入口（trusted boundary） | `declareCalibration`, `declareDiscovery`, `declareHeldOut` |
| 协议操作 | `freezeThreshold`, `verdict`, `explore`, `heldOutWeight`, `evaluate` |
| 示例 | `exampleCalibration`, `exampleCalibrate`, `exampleThreshold`, `exampleHeldOut` |
| public 定理（13） | `Frac.zero_le`, `passWeight_le_totalWeight`, `fCont_le_one`, `zero_le_fCont`, `passWeight_eq_zero_of_none_pass`, `passWeight_eq_totalWeight_of_all_pass`, `verdict_freezeThreshold_const`, `verdict_false_of_dInt_undefined`, `evaluate_mem`, `exampleHeldOut_weight_pos`, `zero_event_bound`, `zero_event_lt_of_gt`, `zero_event_bound_frac` |
| private 定理（7） | `bernoulli`, `prod_le`, `le_of_mul_le_mul_right'`, `pow_lt_pow_left'`, `core_ineq`, `step_ineq`, `key_ineq` |
| private 实现 | `CalibrationImpl`, `DiscoveryImpl`, `HeldOutImpl`, `FrozenImpl`（下游不可按普通名字引用） |

注：旧定理名 `freezeThreshold_panel` 已不存在；现为
`verdict_freezeThreshold_const`，它同时记录平凡校准语义边界。

## 实测表

“失败”指独立文件编译报错；“成功”指编译通过。语义成功项不等于字段提取，
但限制论文措辞。

| 路径 | 结果 | 说明 |
|---|---|---|
| 合法流程 evaluate | ✅ 成功 | 输出分母 5 |
| 违规1 held-out 直接 freeze | ❌ 失败 | type mismatch |
| 违规2 discovery 直接 freeze | ❌ 失败 | type mismatch |
| 违规3 裸构造 FrozenThreshold | ❌ 失败 | 别名非 inductive type |
| 违规4 裸 Panel 调 verdict | ❌ 失败 | type mismatch |
| 违规5 `h.ensemble` 投影重打标 | ❌ 失败 | 无公开字段 |
| 违规6 四类型直接 `.casesOn` | ❌ 失败 | unknown constant |
| `.rec` / `.recOn` / `.noConfusion` | ❌ 失败 | unknown constant |
| 直接 `cases h` | ❌ 失败 | HeldOutSet 非 inductive type（未展开时） |
| 直接模式匹配 `⟨e⟩` | ❌ 失败 | 非 inductive type |
| `delta` 后投影 `h.ensemble` | ❌ 失败 | 字段 private |
| `unfold`/`simp only [HeldOutSet]` 后投影 | ❌ 失败 | 字段 private |
| **`delta` 后 `cases h`** | ⚠️ **成功，真绕过** | 四类型均可提取；完整违规链可编译 |
| **`eq_def ▸ h` 后 `cases`** | ⚠️ **成功，真绕过** | equation lemma 暴露别名等式 |
| `delta` 后模式匹配 `⟨e⟩` | ❌ 失败 | constructor private；但 cases tactic 不受此限 |
| equation lemma 引用 | ⚠️ 成功（信息泄漏） | `HeldOutSet.eq_def` 显示 private Impl 名（带 dagger）；`declareHeldOut.eq_def`/`freezeThreshold.eq_def` 显示结构字段 |
| 数值投影 `h.1`、`t.panel` | ❌ 失败 | 无公开投影 |
| 猜 private 名 `Protocol.HeldOutImpl(.casesOn)` | ❌ 失败 | unknown identifier |
| DecidableEq/Repr/BEq/Hashable/Inhabited 合成 | ❌ 失败 | 无实例 |
| `declareHeldOut.injEq`、injection 反演 | ❌ 失败 | unknown constant / noConfusion 不适用 |
| Classical.choice 取已有 exampleThreshold | ✅ 成功 | 只能得到已存在阈值；公理依赖可见 |
| Quot.mk 包装 | ✅ 成功 | 不提取数据 |
| 改 reducibility（普通/local） | ❌ 失败 | 非本文件定义 / 需 allowUnsafeReducibility |
| `allowUnsafeReducibility` 后投影 | ❌ 失败 | 字段仍 private；该 option 本身应 grep |
| meta 环境枚举 | ⚠️ 成功（信息泄漏） | `import Lean` 后可枚举 `_private.Protocol.0.Protocol.HeldOutImpl.*` 全部常量名 |
| `unsafe def` + `unsafeCast` | ⚠️ 成功 | 语言级逃逸口；CI 应 grep `unsafe` |
| 自加 axiom | ⚠️ 成功 | `#print axioms` 暴露；CI 应 grep `axiom` |
| 平凡校准冻结任意 Panel | ⚠️ 成功，语义边界 | 空校准集 + 常数程序；不保证阈值来源 |
| `Causet.panelPass` 裸判定 | ⚠️ 成功，语义边界 | screener 公开 API；只限定 `Protocol.verdict` 入口 |
| oracle 后选常数 Panel | ⚠️ 成功，语义边界 | evaluate/explore/verdict 输出的人为信息流 |
| `heldOutWeight` | ✅ 成功 | 设计上公开的聚合量（总权重） |
| `exampleThreshold` 复用 | ✅ 成功 | 公开示例值，低风险 |

## 修复前后对比

| 设计 | 直接 casesOn | 投影/模式匹配 | delta+cases | 结论 |
|---|---|---|---|---|
| private 结构体（修复前） | ⚠️ 成功 | ❌ 失败 | ⚠️ 成功 | eliminator 名字公开，违规链直接可写 |
| private Impl + irreducible 别名（当前） | ❌ 失败 | ❌ 失败 | ⚠️ **仍成功** | 直接路径封住；显式展开后 cases 仍提取 |

当前修复提高了绕过的显式程度（必须写 `delta`/`eq_def` + `cases`，
代码审查可见），但没有消除绕过。论文必须按此表述。

## 剩余风险与建议

1. 若要真正封住提取，需要不同编码（如只暴露受限操作闭包的函数式
   ADT）或 opaque + 公理化操作；两者都会改变定理/公理口径，需单独
   设计与审计，不能靠继续加 `private`/`irreducible`。
2. CI 建议 grep：`sorry|admit|axiom|unsafe|allowUnsafeReducibility`
   以及下游文件中的 `delta .*Set|delta FrozenThreshold|eq_def`。
   现有 CI 已查 sorry/admit/axiom；建议补 `unsafe`。
3. 投稿前决定：接受“防直接误用”定位并按本文改论文，或先做编码
   重构再投稿。不得恢复 unwritable/cannot-route/compositions 表述。
