# Review Log — 猴池与翻找（Monkey Pool）

> 追加式记录，不要改写历史条目。哈希行由 `.dsh/scripts/review-receipts.mjs` 解析。

## Review — 2026-12-21 — Verdict: NEEDS REVISION
Scope signal: L
Specialists: none（lean 模式：主代理复核 + 只读子代理交叉检查，未经专家代理复核）
Blocking items: 1
Summary: 当前版本与 #1 几何、#10 归位顺序、#19 超时复位、#11 remaining、#14 decoy_tell 已对齐；但已挂链尖“取下放回栖架/猴山并退款”的承诺没有取下接口和写者。按现行 #4/#7 路径，拖到空栖架会把仍在链上的节点直接写成 Staged，旧关节、负载与 used 均未清。
Prior verdict resolved: 本轮为当前版本首轮正式审阅，无上一轮待收口 blocker。
Findings:
- [BLOCKING] R4/R7 与 #5 R5、#4 R8/R14 接口缺口：链尖可取下并退款，但 #5 只有 can_pick/is_legal/commit_check 等纯查询，没有 detach 写入口；#4 到空栖架槽直接调用 #7.shelf_drop 且明确“不提交关节”，拖回猴山则一概取消回原点；#7.shelf_drop 只校验当前拖拽节点/槽位/容量并写 Staged，不删旧 Joint、不清父引用、不退 used。需补明唯一的取下事务及 #4/#7 回调顺序；失败必须回滚到取消且旧关节保持。
Reviewed-Content-Hash: design/gdd/monkey-pool.md edeb90ded0c28f1dbddf2947757336800cf4090f
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4

## Review — 2026-12-21（修订完成，待重新确认）— 非批准
Scope signal: L
Specialists: none（lean 模式：主代理修订 + 只读子代理复核请求；未经专家代理复核）
Summary: 原 1 项 BLOCKING 已修复：新增 #5 R6b detach_tip 与 #4 两条取下路由；#7 新增 record_detach_to_pool、shelf_drop 内部 detach 后写 Staged、失败零写入回滚。补齐 EMPTY_SUBTREE 快照冻结与回调 AC。当前为 In Review，待用户明确按当前版本批准后才能记 APPROVED。
Prior verdict resolved: Yes（原取下链尖 BLOCKER 已修订；用户尚未对当前版本批准）
Reviewed-Content-Hash: design/gdd/monkey-pool.md 1a7bdf3372b7a6b6bd82da7bb0a732e4b55c6b6d
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4

## 2026-12-21 — warning 清理后复审待确认（非批准）

- 状态：文档仍为 **In Review**；该记录只是待复审回执，不是 APPROVED，用户尚未确认本版内容。
- 清理：v2.8 W1/W3：EMPTY_SUBTREE 快照与 #10 RestoreState 离开 IDLE 同帧冻结，不等到 RestoreFinished；detach 失败取消的 BROKEN 例外明确为 Restoring；v2.7 的取下交易与守卫不变。
- 只读复核（未经专家代理复核）：`gdd7-fresh` / `gdd4-5` 对上一轮修正确认 0 BLOCKING；本轮 warning 文字清理后主代理复核 0 BLOCKING。
Reviewed-Content-Hash: design/gdd/monkey-pool.md 92f530c0c5d2fee98ec2be220c5287a3d6269fbc
- Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4

## 2026-12-21 — 最后一轮复核修订后待确认（非批准）

- 状态：仍 **In Review**；这是最新待复审回执，不是 APPROVED，用户尚未确认当前内容。
- 修订：v2.9：状态图补 Dragging→Available（detach_tip 成功+record_detach_to_pool）与 Dragging→Staged（shelf_drop accepted）取下成功边，仅为非阻断澄清。
- 复核：只读 gdd6-7 指出 #5 R6b 的首次超载窗口歧义；lead 修订并补 AC32，已请其只读确认。
Reviewed-Content-Hash: design/gdd/monkey-pool.md 772d12901bcc65238bea457fddd2f8457a2a82a2
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4

## Review — 2026-12-21 — Verdict: APPROVED（用户明确批准当前版本）
Scope signal: M
Specialists: none — lean 模式（主代理自查 + 只读子代理交叉复核；未经专家代理复核；最终为用户明确批准）
Blocking items: 0 | Recommended: 0
Summary: 用户于 2026-12-21 在询问“批准 #2/#4/#5/#6/#7/#8 当前版本，并继续 #9？”后选择“批准 #2/#4/#5/#6/#7/#8 当前版本，并继续 #9”。#7 当前哈希获批准。当前 v2.9：链尖取下事务（shelf_drop 内部 detach_tip / 猴山 record_detach_to_pool）、EMPTY_SUBTREE 快照冻结、BROKEN 取消例外、状态图边补全。
Reviewed-Content-Hash: design/gdd/monkey-pool.md 674e2ff0d0fe90abdaa04f0287639b910e4e46fa
Reviewed-Content-Hash: design/registry/entities.yaml cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4
