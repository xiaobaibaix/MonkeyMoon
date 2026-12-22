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

## Review — 2026-12-21 — Verdict: NEEDS REVISION
Scope signal: L
Specialists: none (lean mode — 本轮为主代理自审，未经专家代理复核)
Blocking items: 4
Summary: 2026-12-21 已核对当前版本：#2/#3/#5 的 F6 同批对齐方向正确，但 #3 的预告返回形状、整数档位/容差残留、F1 公式命名，以及托举者是否成为已挂节点仍与消费者矛盾。按评审技能规定，本次先记录当前版本 NEEDS REVISION，再逐项修订。
Prior verdict resolved: 2026-12-10 的八项阻塞已部分落实（C_eff 取整、child 口径、grip INF、tenths 比较）；当前还需以下收口。
Findings:
- [BLOCKING] R4 / 契约: 同一函数先返回 `{target,parent,worst,joint_id}` 后返回 `{target_tenths,parent_tenths,target_c_tenths,parent_c_tenths,worst,joint_id}`；#4 R6 仍按浮点 ratio / `band_of(base)` 消费，#5 R11b 的两个 float 字段也与其声称的整数同源不一致。预告刻意只重算目标与直接承重方（#15 R2），不得再写成“整链最坏”；字段名与范围需统一，其他祖先的档位只在提交后的 `evaluate_all` 结果中可见。
- [BLOCKING] R5/R6/F3: R5 的文字已要求十分位整数，但 R5 公式块与 F3 仍用浮点 ratio 阈值，常量表还保留 `EPS=1e-9`；照公式实现会与 R6 的禁止浮点容差冲突。
- [BLOCKING] F1: `L_eff = Σw_eff + β·Δx` 漏掉 A 和 0.5 的托举折算，应标为未取整的 `L_base`。
- [BLOCKING] R7 / 托举: #5 R7 同时写“托举不新增树节点、仍是栖架里的一只”和“有自己的上方关节 S=joint_of(supporter)”；#3 的 Joint 又要求 child_node 已在单父树里，并说 child_joints 可有托举挂点。必须先确定托举者落到上方锚点后是否是真实链节点（才有 S 的子树和、Capacity 与状态），否则 F6 的 A(S)/链式救援无法实现。
Reviewed-Content-Hash: design/gdd/load-solver.md e0b0b6c1acba5c1cf2f168ab68565558a6093e6b8145ee16f56462bd77bd7391
Reviewed-Content-Hash: design/registry/entities.yaml 1e66a9024e5c2b8fe56002cf4b8fb6e3035f910ffbd485aba08b56f16c2b248f
Reviewed-Content-Hash: design/gdd/monkey-data-model.md 762dd9f8e1bc0a8e19fcc5f97bd7b66b501e7e2e001d401a71f35f57be2aedf6
Reviewed-Content-Hash: design/gdd/mounting-state-machine.md 3a240c55ff92fd002a689f3e118b407951b3d2ad8e700e10d857d261fc9f91e1
Reviewed-Content-Hash: design/gdd/drag-and-snap.md acd0062512dc713125d2445c46c31fb155cb630dbace3cbe5cfd3a26571e2258

## Review — 2026-12-21（续审）— Verdict: NEEDS REVISION
Scope signal: L
Specialists: none（lean 模式；主代理复核，未经专家代理复核）
Blocking items: 1
Summary: 当前 #3 的预告、整数档位、共享负载核及链式托举已与 #2/#4/#5 一致。续审发现一处单位契约未写清：F1 的 Δx 以数据格计，但 R1 把 `Joint.parent_anchor` 注为世界坐标，#1 的 `Port.anchor_pos` 又是世界 px；必须明确传入 #3 的关节锚点已是 #4 F7 换算后的数据格坐标。本次先记录该阻塞，再修订并及时复审。
Prior verdict resolved: 2026-12-21 首轮四项阻塞（预告返回形状、整数档位、L_base 命名、真实托举者关节）已改；本轮仅为坐标单位收口。
Findings:
- [BLOCKING] R1/R2 单位: `Joint.parent_anchor` 注为“世界坐标”，Δx 却以格计并直接减去 `parent_anchor.x`；#4 F7 才把 #1 的 px 锚点转成数据格，需明确 #3 的输入已是转换后的格坐标，并把 Dependencies #1 的“世界坐标”改为同义的格坐标口径。
Reviewed-Content-Hash: design/gdd/load-solver.md a0aa1871831a735fccb1f9ada08626e23cbb7273
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4

## 2026-12-21 — 修订后待复审（非批准；SHA-1 回执修正）
Scope signal: L
Specialists: none（lean 模式；主代理与只读代理复核，未经专家代理复核）
Summary: 上一节的阻塞项已按对应修订处理；此处仅追加当前内容与规范 SHA-1 回执，状态仍为 In Review、等待用户确认。此前记录中的 64 位 sha256 不是 review-receipts 使用的哈希格式，不作为有效回执。
Reviewed-Content-Hash: design/gdd/load-solver.md d80e61426166a5c96a7b434636bde013274db53d
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4

## Review — 2026-12-21（续审与跨 GDD 同步后）— Verdict: APPROVED
Scope signal: L
Specialists: none（lean 模式；主代理自审+只读协查，未经专家代理复核）
Blocking items: 0 | Recommended: 0
Summary: 续审的坐标单位阻塞及后续坐标分解、链版本/纯求值、同帧断链同步均已落盘；只读复核未留 blocker。用户在看完 #2–#5 当前状态后明确选择“批准 #2、#3、#4、#5，并继续 #6”，批准当前版本；状态 Approved、systems-index 计入。
Prior verdict resolved: Yes
Findings:
- none
Reviewed-Content-Hash: design/gdd/load-solver.md e6da0efa20c9bbcaaf6bee1b31064d56ed35333e
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4

## Review — 2026-12-21（#6 复审引发 F9 几何同步后）— Verdict: NEEDS REVISION
Scope signal: L
Specialists: none（lean 模式：主代理复核，未经专家代理复核）
Blocking items: 1（跨文档，根因在 #2 F9）
Summary: #6 AC298 证实 HAND 朝上会让向下链完全重叠；#2 F9 改 HAND=(0,−L/2)、normal=(0,−1)，#4 F7 snap_pose=P−(0,L/2) 不变。本文件随之改 R1 的 Joint.child_anchor 注释与坐标口径：child_anchor 是下家上端接触点 P，不是孩子自己的 HAND 出端口。内容变更使原批准失效，回退 In Review 待重新确认。
Prior verdict resolved: Yes（旧批准仅覆盖哈希 e6da0efa…）
Findings:
- [BLOCKING] 跨文档：F9 HAND 朝上 → HAND 链重叠、#6 AC298 无解；本文件的两处“下家 HAND 接触点/孩子用 HAND 偏移朝上”必须改为“上端接触点 P”，snap_pose 仍 P−L/2。
Reviewed-Content-Hash: design/gdd/load-solver.md e6da0efa20c9bbcaaf6bee1b31064d56ed35333e
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4

## Review — 2026-12-21（#6 续审：实例隔离后，待重新确认）— 非批准
Scope signal: L
Specialists: none（lead 自审 + gdd4-5/gdd6-7 只读复核，未经专家代理复核）
Summary: 离线候选的 chain_version/缓存改为按 ChainModel 实例隔离，并同步 #6 的本地候选契约；#6/#5 纯离线 API 亦已跨文档对齐。仍 In Review，待用户确认当前版本。
Reviewed-Content-Hash: design/gdd/load-solver.md b55e9c6ea16b902af9e0fa83a9d692fbb58e988e
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4

## Review — 2026-12-21（当前版本重新批准）— Verdict: APPROVED
Scope signal: L
Specialists: none（lean 模式：主代理 + 只读代理复核；未经专家代理复核）
Blocking items: 0 | Recommended: 0
Summary: 用户明确选择“批准 #2–#6 当前版本，并继续 #7”，按当前内容批准。此批准覆盖本条目所列当前内容哈希；旧批准条目仅为历史。
Prior verdict resolved: Yes
Findings:
- none
Reviewed-Content-Hash: design/gdd/load-solver.md c39e30e33d7108f97af8680f3c988c5759149b8a
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4
