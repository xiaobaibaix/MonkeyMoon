# Review Log — 拖拽与吸附

> 追加式记录，不要改写历史条目。哈希行由 `.dsh/scripts/review-receipts.mjs` 解析。

## Review — 2026-12-10 — Verdict: NEEDS REVISION（v1 → v2 重写）
Scope signal: L
Specialists: none — 本运行时无 `subagent` 工具，按根 `AGENTS.md` §0 用 `workflow` 起独立上下文子代理代行（Godot 主程 / game-designer / qa-lead）
Blocking items: 9 | High: 7 | Minor: 6
Summary: v1 的手感参数可保留，但接口层不可实现——`intersect_point` 无半径、`DragLayer` 是 Node2D 压不过 HUD、`Port/accepts/all_ports` 无主、`RejectReason` 未定义、预告对象选错（提示的是新关节、真正会断的是上方关节）。已重写为 v2：`intersect_shape + CircleShape2D`、`DragLayer` 改 `CanvasLayer(layer=2)`、按原因分流的拒绝表、预告只在档位变化时播表情。
Prior verdict resolved: First review

## Review — 2026-12-10 — Verdict: NEEDS REVISION（v2 复审，workflow 子代理）
Scope signal: L
Specialists: none（同上，workflow 代行：Godot 主程 / qa-lead）
Blocking items: 12 | High: 10 | Minor: 6
Summary: v2 的规则骨架成立，但四处契约仍不可实现：① `intersect_shape` 未显式 `collide_with_areas = true`，永远查不到 Area2D；② `DragLayer` 改 `CanvasLayer` 后没有坐标空间换算（`anchor_pos` 是世界坐标）；③ 松手不重选目标，快速甩手会提交到 81px 外已脱开的端口；④ 看门狗把“静止 1.5s”当超时，会砍掉玩家停在端口上权衡的合法操作。当天已修订：R2 补全查询参数与 `LAYER_MONKEY`/RID 映射要求、R4 补 `score` 选取顺序（粘滞优先）、R6 改为 4 参 `preview_ratio` 并取 `worst` 做档位比较、R7 补“松手同帧重跑选取”、R9 看门狗改为 5s 且静止不取消、R10 HUD 根常驻 `IGNORE` 且拾取走 `_input`。修订后哈希 `dee6b28cddf64bcee27f35c55b3fcdff6dd3960d`，保持 `In Review` 待复审。
Prior verdict resolved: 上一轮 9 条 BLOCKING 中接口与预告对象已修；本轮新发现 12 条，坐标空间与松手重选两条最危险。
Findings:
- [BLOCKING] R2 拾取: `PhysicsShapeQueryParameters2D.collide_with_areas` 默认 `false`，不显式设 true 就查不到任何 Area2D；`monitorable=true` 不是可查询开关。
- [BLOCKING] R3 坐标空间: `DragLayer` 是 `CanvasLayer`，其子节点坐标属图层空间，`port.anchor_pos` 是世界坐标；相机 `cam_y` 偏移 6 格 = 600px，吸附永不命中。
- [BLOCKING] R7 松手: 退出去滞后在“下一帧”，`released` 直接用帧缓存的 `_active_port` 会提交到视觉上已脱开的端口。
- [BLOCKING] R9 看门狗: `DRAG_IDLE_TIMEOUT=1.5s` 把“手指静止”当超时，玩家停在端口上权衡会被取消。
- [BLOCKING] R6 签名: `preview_ratio(parent, ghost)` 2 参与 `#3` 的 4 参不一致，漏传 `child_kind` 算不出 ratio。
- [BLOCKING] R10 输入: 拾取在 `_unhandled_input`，但按下那一刻 HUD 根 Control 默认 STOP，会先消费事件，猴子永远拾取不到。
- [BLOCKING] 范围错配: AC6/AC8/AC16 验收的是 `#15` 预挂预告与 `#14` 表情（均为 Vertical Slice），MVP 构建里必然失败；预告所有权与 `#15` 重叠未裁。
- [BLOCKING] 托举 AC19: `lift_anchor` 的“朝 parent 一侧”无向量定义、无半径、无模式仲裁，不可机械判定。
- [RECOMMENDED] `is_legal` 与 `can_commit` 不同源（重挂时灰点与提交结论相反）；`score`/`ANGLE_BIAS` 在规则正文无背书；`#5` 仍保留 `SNAP_DIST/DRAG_HOLD/FOLLOW_LAG/SHAKE` 四行旧常量；`03 §7.1–§7.3/§12` 仍教 `intersect_point` 与 Mouse 双通道；Band/Port/RejectReason 三个枚举未进 `entities.yaml`。
Reviewed-Content-Hash: design/gdd/drag-and-snap.md dee6b28cddf64bcee27f35c55b3fcdff6dd3960d
