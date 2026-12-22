# Review Log — 关卡数据与校验

Append-only review receipt. 本文件记录 2026-12-21 lean 续审及修订后待确认状态；不是用户批准。

## Review — 2026-12-21（续审）— Verdict: NEEDS REVISION
Scope signal: L
Specialists: none（lean 模式：主代理自查 + gdd6-fresh / gdd6-7 只读子代理检查，未经专家代理复核）
Blocking items: 12（分多轮发现）
Summary: 当前版本原有接口契约与校验器细节存在多组不可实现/自相矛盾之处；经三轮修订并由只读复核确认 0 BLOCKER。
Findings:
- [BLOCKING] R6 `--write` 在声明 optimal 不等时本应修复却受“完整检查必须 PASS”否决；负例夹具也可能被改写；且需收严为仅当无条件其他检查 PASS、`par ≥ min_used`、`min_used>0`、`declared optimal ≤ par` 且非 expect FAIL 时才允许。
- [BLOCKING] R7/R8 的退出码、stdout 与夹具 assertions（PASS/FAIL、codes 包含、WARN、BAD_ASSERT）语义未定义，和“预期 FAIL 不计退出码”矛盾。
- [BLOCKING] D8/F3 teaches 使用局部 index；跨幕 A2-01 的局部 index 与 A1 序号混比会把合法内容误判。改为全局 ordinal = act_offset(act)+index 并同步 teaches.yaml。
- [BLOCKING] pool[].id 省略/自动生成与显式 id 冲突时会产生重复 child、被误报 V10；新增 D14 在前置阶段判重名/空串并说明自动生成规则。
- [BLOCKING] 离线 R5 调用依赖运行时状态的 #5.commit_check，合法候选会被 NOT_MOUNTED/TERMINAL 拒绝；改为 #5 R12 纯 offline_structural_check，不读运行时状态。
- [BLOCKING] #6 未设置 chain.wind_active / 独立 chain_version / 缓存；补候选自有 ChainModel、本地空缓存与版本，禁止读写运行时 #5。
- [BLOCKING] D2/LVL_MISSING 的缺失字段归属与 #1 冲突；由 #6 D2 唯一报告全部缺失字段，#1 不重复判定，required 包含 branches[].grip/moon_radius，并明确 grip 无默认。
- [BLOCKING] #2 AC398 的 HAND 锚点数值与新的朝下 port geometry 不一致；#1 的 HUD 星槽、LVL_MISSING 字段清单与旧措辞失配，已同步。
- [BLOCKING] “带注释的合法 JSON”与 R11 canonical/标准 JSON 冲突；统一严格 RFC 8259：注释、尾逗号等语法错误是 D1 FAIL，--write 不清洗。
- [BLOCKING] fixture `solution` 没有 schema 却要求断言可达/不超载/minimal；补 {edges, minimal} schema、逐边离线验证、终态/过载检查与 BAD_SOLUTION/SOLUTION_NOT_MINIMAL。
- [BLOCKING] #3 的 chain_version 与求值缓存未限定到实例；同一 version/wind 的离线候选可能共享缓存。改为按 ChainModel 实例隔离，离线候选自己的 version=0 与空缓存。
- [BLOCKING] #6 R5 终端条件引用运行时 ChainNode.state，但纯 ChainNode 无 state；改为仅枚举本解已放下的节点，不读运行时状态。
Resolution: 上述各项均已修订；gdd6-fresh 最终回 CONCERNS 0 BLOCKER，gdd6-7 回 CONFIRMED 0 BLOCKER，gdd4-5 确认 #3 实例隔离和 #6/#5 离线接口一致。非阻塞清理前半轮已落地（D6 引用 D6_SICK_MAX、Gaps 补 V10、头部翻 y 说明等）。
Prior verdict resolved: 上一轮 v1/v2.1 的 FAIL 历史保留；本轮续审问题均关闭。
Reviewed-Content-Hash: design/gdd/level-data-and-validation.md 2b311b8dae14c7d30a6e41bf6e9fd51561f65b1c
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4

## 2026-12-21 — 续审修订完成，待用户批准（当前未 Approved）
Scope signal: L
Specialists: none（lean 模式，只读复核非专家签字）
Summary: 所有本轮 blocker 已修订，结构检查通过；#6 仍为 In Review，等待用户明示是否按当前版本批准。
Reviewed-Content-Hash: design/gdd/level-data-and-validation.md 2b311b8dae14c7d30a6e41bf6e9fd51561f65b1c
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4

## Review — 2026-12-21（当前版本重新批准）— Verdict: APPROVED
Scope signal: L
Specialists: none（lean 模式：主代理 + 只读代理复核；未经专家代理复核）
Blocking items: 0 | Recommended: 0
Summary: 用户明确选择“批准 #2–#6 当前版本，并继续 #7”，按当前内容批准。此批准覆盖本条目所列当前内容哈希；旧状态与旧条目仅为历史。
Prior verdict resolved: Yes
Findings:
- none
Reviewed-Content-Hash: design/gdd/level-data-and-validation.md c9b0b7ae020ba70f6a051a02d46831a619eac4bd
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4

## Review — 2026-12-21（#7 续审跨 GDD 同步后，待重新确认）— 非批准
Scope signal: L
Specialists: none（lean 模式：主代理修订 + 只读子代理复核请求；未经专家代理复核）
Summary: 仅厘清 pool[] 数组序是初始猴堆叠放顺序，不覆盖 #7 R3b 的归位排序 String(id)；剩余恢复行为以 #7 为准。旧批准仅覆盖旧哈希，内容改变后 Status 回退 In Review，待用户按当前版本重新确认。
Reviewed-Content-Hash: design/gdd/level-data-and-validation.md a54f4113e843dd7e504a32ee811f9c3e3603ae14
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4

## Review — 2026-12-21 — Verdict: APPROVED（用户明确批准当前版本）
Scope signal: M
Specialists: none — lean 模式（主代理自查 + 只读子代理交叉复核；未经专家代理复核；最终为用户明确批准）
Blocking items: 0 | Recommended: 0
Summary: 用户于 2026-12-21 在询问“批准 #2/#4/#5/#6/#7/#8 当前版本，并继续 #9？”后选择“批准 #2/#4/#5/#6/#7/#8 当前版本，并继续 #9”。#6 当前哈希获批准。澄清 pool 数组序仅为初始堆序，归位用 #7 R3b 的 String(id) 升序；其余既有 #7 相关措辞同步。
Reviewed-Content-Hash: design/gdd/level-data-and-validation.md 1e19b2d670fa2df934d05c3d765c23bd2e449c1e
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4
---

## Review — 2026-12-21 — Verdict: PASS（当前版本 lean 复审通过；待用户批准，仍 In Review）
Scope signal: L
Specialists: none — review_mode=lean（主代理自查 + 只读检查代理；未经专家签核）
Blocking items: 0 | Recommended: 0
Summary: D1:106 独占 schema_version 的存在性与 ==1；D2 顶层必填不含它。D2 的 branches[i] 六键（id/pos/angle/length/grip/anchor）均必填、无默认；缺失只报 LVL_MISSING，不做几何校验。gdd1 / gdd6-7 / cross-consistency 终轮均 PASS 0 BLOCKER / 0 WARNING。
Prior verdict resolved: Yes — schema_version 归属与 SL12 缺 id 项已闭合。
Findings:
- None.

Reviewed-Content-Hash: design/gdd/level-data-and-validation.md 3df5cf3428a40762c0873e66e73f3ac761c5be1d
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4


---

## Review — 2026-12-21 — Verdict: APPROVED（按用户 goal 指令完成当前版本签收）
Scope signal: L
Specialists: none — lean 模式（主代理自查 + 只读子代理交叉复核；未经专家签核）
Blocking items: 0 | Recommended: 0
Summary: 当前版本 design-review（lean）PASS。按用户当前 goal 的明确指令（继续 /design-review、更新评审记录与 systems-index，直至阶段门可重检）将 Status 更新为 Approved。本次仅改状态与 Approved 头，未改变已复核的规则内容。前一条 PASS 的哈希对应状态头改变前；本条目哈希对应最终 Approved 文档。
Prior verdict resolved: Yes.
Findings:
- None.

Reviewed-Content-Hash: design/gdd/level-data-and-validation.md 9e57f1786ea9ae8fef94e214f1f3970db342bf43
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4
