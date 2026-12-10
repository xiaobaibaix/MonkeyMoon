# Review Log — 承重求解器

> 追加式记录，不要改写历史条目。哈希行由 `.dsh/scripts/review-receipts.mjs` 解析。

## Review — 2026-12-10 — Verdict: NEEDS REVISION
Scope signal: L
Specialists: none — 本运行时无 `subagent` 工具，按根 `AGENTS.md` §0 用 `workflow` 起独立上下文子代理代行（2 名：Godot 主程 / systems-designer）
Blocking items: 8 | High: 9 | Minor: 8
Summary: 公式本体可复算，但与 `03 §5.1–§5.3`、`#2 F1/F2` 三份文档的契约互不一致：`Joint` 双定义、`shear_factor` 归属矛盾、`C_eff` 取整纪律缺位、枝根 `grip` 语义缺失、`preview_ratio` 与提交不同源。当天已按评审结论修订：`C_eff` 立即 `round1` 并用十分位整数比较（与 `#2 F2/F8` 对齐）、`grip ≤ 0 → INF`、`shear_factor` 裁决为 child 口径（`#2 F1` 已同批改）、`preview_ratio` 改为 4 参并返回 `{target, parent, worst}` 且要求吸附位姿输入、`JointEval` 增 `overloaded`/`band`。修订后哈希 `00c6f9fcb87bcd765e8e1c6d5148f4015fa038d3`，systems-index 保持 `In Review` 待复审。
Prior verdict resolved: First review
Findings:
- [BLOCKING] 数据结构: `Joint` 在 `03 §5.1`（内嵌）与 §5.3（全局 `class_name Joint`）有两份定义，字段互不包含；`ChainModel` / `JointEval` / `Branch` / `JointState` 等符号在 03 中未定义。
- [BLOCKING] Formula F2: `C_eff` 三份文档三个值（`#2` 2.0 / `#3` 2.01 / `03` 2.00999…），直接决定档位边界；已裁决以 `#2 F2/F8` 为准。
- [BLOCKING] 数据结构: 枝根关节 `C = parent_branch.grip`，但 `grip` 默认 0.0 被 `03` 当 `C_eff=0`，`maxf(C,0.001)` 兜底后 ratio 爆表，首只猴上枝即进 STRAINING → BROKEN；已改为 `grip ≤ 0 → INF`。
- [BLOCKING] Formula F1: `shear_factor` 取 parent（`#2`）还是 child（`#3`/`03`）互斥；已裁决 child（可落地、根关节无需额外字段）。
- [BLOCKING] R4 预告: `preview_ratio` 与提交不同源（预告主体、β 取值、Δx 取值、托举折算、取整五处不一致），可出现预告 1.111（咬牙）而提交 0.833（吃力）。
- [BLOCKING] R7/R10: 缓存与 `chain_version` 在 03 中零实现，`preview_ratio` 每帧全量重建后缀和，违反 ≤5µs 红线。
- [BLOCKING] 比较纪律: `03` 用 `ratio > 1.0 + 1e-9` 与 `+1e-4` 两套容差，与 `#2 F4` 的十分位整数比较冲突。
- [BLOCKING] 托举: `03` 只做 `L_eff ×= 0.5`，没有把 `0.5×目标值` 记到托举者自己的关节 → 托举零成本，推翻 `#2 F6`/`#3 AC7`。
- [RECOMMENDED] 根关节在 `#3` 无承载路径；`Joint.id` 无生成规则；`children()` 未定义（按 `child_joints` 直译会让 `subs` 全 miss）；`evaluate(joint)` 单关节接口缺失；双枝关多根未定义；`wind` 三处口径不一；`maxf(c_eff,0.001)` 吞掉断言。
- [RECOMMENDED] 窗口 `1.2 s` 落在不可救区间：`F5` 在比值 ≥2.15 才夹到 1.2s，而托举减半只能救 ≤2.0 的比值——(2.0, 2.15] 是必断区，`#5` 未写明。
Reviewed-Content-Hash: design/gdd/load-solver.md 00c6f9fcb87bcd765e8e1c6d5148f4015fa038d3
