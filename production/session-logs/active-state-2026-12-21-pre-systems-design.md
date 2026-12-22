# Session State — active

> 这是会话检查点（记忆，不是对话）。压缩/崩溃/`/clear` 之后先读这里。

## 当前状态

- **阶段**: Systems Design（`project.yaml: stage`，`production/stage.txt` 同值）
- **引擎**: Godot 4.7 / GDScript（Compatibility 渲染，Godot Physics 2D）
- **配置**: `rigor: standard` → `review_mode: lean`、`workflow: standard`、`docs.density: balanced`、`automation: guided`

## 最近完成

| 日期 | 事项 | 产物 |
|---|---|---|
| 2026-12-10 | `/start` 引导（阶段判定 Systems Design） | `project.yaml` modes + stage、`production/stage.txt` |
| 2026-12-10 | `/setup-engine godot`（4.7.1 本机二进制） | `AGENTS.md:30-33`、`project.yaml` engine/specialists/naming/commands、`docs/engine-reference/godot/VERSION.md:6` |
| 2026-12-10 | `/adopt` 审计（0 BLOCKING / 5 HIGH / 3 MEDIUM / 1 LOW） | `docs/adoption-plan-2026-12-10.md` |
| 2026-12-10 | 系统 #2 GDD（猴子数据模型）：骨架→全节→自查 | `design/gdd/monkey-data-model.md`、`design/registry/entities.yaml`（新建） |
| 2026-12-10 | 系统 #4 GDD（拖拽与吸附）v1→v2：三方评审判 FAIL×2，按缺陷重写 | `design/gdd/drag-and-snap.md`（In Review，AC1–AC19、G1–G7 缺口表）、`systems-index.md:50` |
| 2026-12-10 | `03 §5.1–5.3` 按 #3 GDD 回改：单父树 / 后缀和 / C 归承重方 / `update_state` 离队 | `03-Godot技术方案.md:188-330`（G8/G8b/G8c 全部收口） |
| 2026-12-10 | 系统 #3 GDD（承重求解器）v1：纯计算无状态、单父树、C 归承重方、preview_ratio | `design/gdd/load-solver.md`（新建，In Design）、`systems-index.md:49` |
| 2026-12-10 | #4 评审缺口的上游小补丁 | `03-Godot技术方案.md:550` DragLayer→CanvasLayer(layer=2)、`02-设计方案.md:248` 补挂→托举、`mounting-state-machine.md:145` F3 降为纯谓词 |
| 2026-12-10 | #5 四条裁决落盘（锁定/托举/used/补挂） | `mounting-state-machine.md` v2.1（AC14 加 used 定义、Open Q 收口 Q1–Q4）、`02-设计方案.md:216/219` 补挂→托举唯一救援 |
| 2026-12-10 | 系统 #5 GDD v2（挂载状态机）：三方 workflow 评审后重写 | `design/gdd/mounting-state-machine.md`；`systems-index.md`：#5 → In Review、started 3 / MVP 3/13 |
| 2026-12-10 | 系统 #1 GDD v2（场景与关卡结构）：经 3 个 workflow 代理评审后重写 | `design/gdd/scene-and-level-structure.md`；同步 `02-设计方案.md`（`len` 字段）、`03-Godot技术方案.md`（`length`/`DragLayer`/`Shelf`/吸附换算/校验器退出码/§15 风险改写）、`levels.sample.jsonc`（`anchor` 枚举 hand/tail） |
| 2026-12-10 | `/map-systems` 系统枚举（20 系统，MVP 13） | `design/gdd/systems-index.md` |
| 2026-12-10 | `/design-review` #2（NEEDS REVISION，7 BLOCKING / 11 RECOMMENDED，Scope L） | `design/gdd/reviews/monkey-data-model-review-log.md` |
| 2026-12-10 | #2 GDD 阻塞项修订（字段契约/Δx 质心/托举运行期/取整纪律/病猴诱饵节奏/缺字段校验）+ 补 Tuning Knobs | `design/gdd/monkey-data-model.md`（377 行，哈希 `240e7c6c`）、`design/gdd/systems-index.md:48` 状态 `In Review` |
| 2026-12-10 | #3/#4 定稿评审（workflow 4 代理）+#3/#4 契约修订 | `design/gdd/reviews/load-solver-review-log.md`、`design/gdd/reviews/drag-and-snap-review-log.md`；`load-solver.md`（round1/grip INF/shear child/preview 4 参）、`drag-and-snap.md`（intersect_shape 参数、score 选取、松手重选、看门狗 5s、HUD 常驻 IGNORE）、`monkey-data-model.md` F1 shear 口径 |
| 2026-12-10 | 系统 #6 GDD（关卡数据与校验）v1 | `design/gdd/level-data-and-validation.md`（新建，In Design）、`design/registry/entities.yaml`（LevelDef + 4 常量）、`systems-index.md`（#6 → In Design；#2/#3/#4/#5 → In Review；counts 6/4/6-13） |
| 2026-12-10 | #6/#7 独立复评（两票 FAIL）→ 按缺陷修订；缺口三项落地 | `level-data-and-validation.md` v2（段零/D2 读原始字典/V8 拆层/F1 森林上界/port 三分/AC 夹具）、`monkey-pool.md` v2.1（堆叠塌落/五态/栖架=F7 左下 2×3）、`scene-and-level-structure.md` Port、`03 §9.3` superseded 标注；`02 §6.3.1`（诱饵 `used`）、`design/registry/teaches.yaml`（17 键）、`#7 → In Review` |
| 2026-12-10 | #3 复核修订 v2.1（F1–F3 伪代码/字段/乘法纪律/C 约束链/`detach`/`evaluate_start_bounds`） | `design/gdd/load-solver.md` |
| 2026-12-10 | 系统 #8 GDD（断链与坠落）v1 Draft | `design/gdd/chain-break-and-fall.md`（新建，In Design，R1–R13/F1–F5/9 Edge/8 AC）、`entities.yaml`（+4 常量）、`systems-index.md:54`、`monkey-data-model.md` 反向依赖补行 |
| 2026-12-10 | 系统 #9 GDD（够月判定）v1 Draft | `design/gdd/moon-reach.md`（新建，In Design，R1–R12/F1–F4/9 Edge/8 AC）、`systems-index.md:55`、`entities.yaml`（+2 常量）；**契约回填**：`#5 R13+AC14`（同帧胜优先）、`#8 R13`（收 `WinEvent` 取消坠落）、`#6 R5`（判定点改引 `#9 F1`）、`#2` 反向依赖表加 `#9` 行 |

## 进行中

- 2026-12-21 最新：阶段 Systems Design；MVP 13 个 GDD 已逐本 lean 修订；实际状态以 `design/gdd/systems-index.md` 与各 GDD 头为准。
- **2026-12-21 最新批准状态**：用户此前明确批准 #2/#4/#5/#6/#7/#8 当前版本并继续 #9（#3 此前仍 Approved）。随后 #9 fresh review 的三个阻断修复改了 #5 与 #9 契约：#5 的旧批准哈希失效，已回退 **In Review**（systems-index approved 7→6、篇 #15 依赖同步补 #8/#9）；现 **#2/#3/#4/#6/#7/#8 共 6 本 Approved，#1/#5/#9–#13 In Review**，#14–#20 Draft。`Design docs approved = 6`。本轮已写入待复审回执（非批准）：`#5 8696c9bbcceaa36dfc0145dcf68b93df184ec77d`、`#9 e54f001ffd49e2886b31739e9fd2994b2784a758`、`systems-index 0a5da6462baca8895a2fe2522c9c90c1ea2f165a`、registry `cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4`；两本 review-receipts 检查 UNCHANGED，但日志最新条目是待用户批准。gdd-structure-check exit0；git diff --check -- design docs exit0。
- **#7 fresh review 的 blocker 已修**：#5 R6b 取下后重算首次超载窗口也已按 gdd6-7 回信修正并确认（旧 STABLE→完整 window_of；旧 STRAINING→保留原窗；未超载→STABLE+0；AC32；v5.8）。链尖取下缺 API → 新增 #5 R6b `detach_tip`、#7 `record_detach_to_pool`，#7 `shelf_drop` 对 Mounted 先 detach 后 Staged；#4 R14 两条取下路由；EMPTY_SUBTREE 快照同帧冻结；托举者 s 与被托举 T 都 protected，`can_pick` false / `commit_check` PROTECTED，不能绕过取下。gdd7-fresh / gdd4-5 / gdd6-7 只读复核确认 0 BLOCKING（未经专家代理复核）；warning 已清理，#7 v2.9、#5 v5.8。
- **#8 fresh review 已完成（0 blocker，lean 自查）**：R11/AC 取消位置改为 BROKEN 子树→Restoring，非 BROKEN 回拖前原位；R8/边缘/AC 补上 #5 R8 的一次性 supporter 失效清理例外，T 可写 STABLE/0 或 STRAINING+完整新窗，#8 仍无写权；同一例外同步 #2 规则8并删“后续帧逐段掉”，改为挂起期间不再断第二个关节，直到 #5 R14.RestoreFinished/reset_attempt。gdd8-10 只读确认 #8/#2 无 blocker（未经专家代理复核）。
- **下一步**：#9 fresh review 的 3 个阻断已修（#5 is_supporter/R11b parent guard/#9 reset_attempt 调用链/#9 合法 TAIL_A 几何），已发 gdd9-fresh、gdd4-5、gdd6-7 只读复核；#10 fail-and-restore 的 fresh review 已派 gdd10-fresh 与 gdd8-10 只读复读。等待复核后，向用户呈报并请求批准当前 #5/#9（及未批 #1/#10–#13）；随后继续 #10–#13 fresh review，最后 /review-all-gdds 同步与重跑 Systems Design 门禁。未改 Godot 代码、未提交 git。
- 最近门禁：`production/gate-checks/2026-12-21-systems-design-rerun.md` FAIL（当时 0 Approved）；之后内容继续修缮，尚未重跑通过。
- 当前未提交 git；改动主要为 design/gdd/*、reviews/*、registry、03/02 superseded、cross-review 报告、gate 报告与 session logs。未改 Godot 运行时代码。

## 已裁决的内容冲突（2026-12-10，已落地到设计文档）

| # | 冲突 | 裁决 | 落点 |
|---|---|---|---|
| 1 | 星级公式 vs 画面剩余口径；`par==optimal` 使 2★ 不可达 | 公式口径：3★ `used ≤ optimal`、2★ `used ≤ optimal+1`、1★ 其余；`par` 退出星级 | `02 §5.9.1/§5.9.2`、`02 §8.4` 注 |
| 2 | 关卡 schema（`02 §8.5` 嵌套 vs `03 LevelDef` 扁平） | 以 `03 LevelDef` 为准重写 `02 §8.5`；补 `index/moon_radius/BranchDef/PieceDef/env`；单位格=100px、+y 向上 | `02 §8.5`、`03 §4.2` |
| 3 | 教学节奏 vs 样例夹具（诱饵/病猴提前） | 样例定性为 fixture，R6/§8.2 只约束正式关卡表 | `02 §8.6 R6`、`data/levels.sample.jsonc` |
| 3b | 双尾/双枝无法表达（单 `parent_joint`） | 挂载结构改为关节图：`parent_joints: Array[Joint]`、DAG 拓扑序、校验器状态键改 `(used_bitset, occupied_anchors)` | `03 §5.1/§5.2/§9.2` |
| 4 | 双尾猴下家数 2 vs 3；字段契约与 `03 §4.1` 不符 | **以 GDD 锚点模型为准**（`hand_anchors`/`tail_anchors`/`shear_factor`/`display_name`，`max_children` 派生；双尾上限 3；`lift_only` 移出种类字段=运行期托举） | `monkey-data-model.md` Core Rule 6、Q1、Q5 |
| 5 | 挂载结构树 vs 图（**反转 3b**） | **树**：尾=下家、每关节单父、双枝=多根、三角靠托举 → `03` 的 `parent_joints`/DAG 需回退为单父 `parent_joint` + 多根 + 后序 | `monkey-data-model.md` Core Rule 8、Q1、Cross-References |
| 6 | 病猴诱饵是否成立；`02 §6.3`「不与病猴同关」与「病猴诱饵」矛盾 | 成立；「不与病猴同关」→「不与*非诱饵*病猴同关」 | `monkey-data-model.md` Core Rule 4、Q6 |

## 待办（来自 adoption plan）

- [ ] 2a systems-index（本条已完成，计划文件可勾掉）
- [ ] 2b 3 份 `docs/game-design/` 设计文档迁移为模板 GDD（含 9 项内容缺陷修正）
- [ ] 2c 补 ADR（当前 0 份）
- [ ] 3a `/architecture-review`（bootstrap TR 注册表 + 追溯矩阵）
- [ ] 3b `/create-control-manifest`
- [ ] 3c `/sprint-plan update`
- [ ] 3d `/gate-check`
- [ ] 4a `performance.*` / `platform.*` 写入 `project.yaml`
- [ ] 5a `export_presets.cfg` + gdUnit4（`commands.build/test` 尚不可跑）

## 未提交改动

`AGENTS.md`、`project.yaml`、`docs/engine-reference/godot/VERSION.md`、`production/stage.txt`、
`docs/adoption-plan-2026-12-10.md`、`design/gdd/systems-index.md`、`design/gdd/monkey-data-model.md`、
`design/gdd/reviews/`（新增）、`production/session-state/active.md`、
`design/gdd/scene-and-level-structure.md`（新增）、`design/registry/entities.yaml`（新增）、
`docs/game-design/02-设计方案.md`、`docs/game-design/03-Godot技术方案.md`、`docs/game-design/data/levels.sample.jsonc`，
以及 DSGS 初始化产生的大量未跟踪文件。**没有用户指令不要提交。**

## Session 2026-12-10 (第 10 轮)

- **A 复评已做**（两票 FAIL，共 7 blocking）：`#6` 段零/ D7 / V8+V9 / F1 森林上界 / Port 枚举 / 断言“包含” / canonical 键序 / AC 夹具已修；`#7` 堆叠+`blocked_by` / 栖架左下 2×3 / 五态对齐 / `used` 单一来源 / 归位 vs 重开 / 权重标示例 / Q5 闭合已修。两文均加 Review Log，标注**修正后未再复评**。
- **B 缺口已收**：`#6 F1` 换森林上界（pool=9,b=3 → 1.9e9；cap 只判实测）、`02 §6.3.1` 补诱饵封顶口径 + `§5.9.1` 星级公式同步 + `§8.6 R3b`、新建 `design/registry/teaches.yaml`（17 键，3 条 NEEDS SOURCE）、`03 §9.3` 旧上界标 superseded。
- **C 已做**：`#3 load-solver.md` v2.1（n≤9、缓存键、`evaluate(joint) -> JointEval`、十分位整数、默认值列）。
- **索引**：`#7` → In Review。`#3`/`#4`/`#5`/`#6`/`#7` 五份 GDD 均 In Review。
- **仍未闭环**：`teaches.yaml` 的 `够月/拆除/双枝`（NEEDS SOURCE）；`02 §8.2` vs `§8.4` 的双枝关号冲突；`#1` 的 `LVL_*` 白名单依赖 `LVL_CHAIN_BAND` 的 warning 定性；`A1-05` 几何需重出题后才过 `#6 AC1`。

## Session 2026-12-10 (第 11 轮)

- **20 篇 GDD 全部落盘**（`design/gdd/`：#1–#20，含 #2–#9 既有版与 #10–#20 本轮新写）。
- **独立评审**：`#14–#20` 由 4 个 workflow 代理只读评审（单 prompt、无 schema），前三份 FAIL 后已按缺陷重写定稿；`#10–#13` 由独立 workflow `gdd-review-10-13` 判定 FAIL（硬伤已修：`#10` docstring 关系方向、`#11` R7 未定义、12★ 无状态、`#13` 三口径自指、面板时序、帧序、F4 越界）；`#13` 的“省猴”口径改为 `optimal − used`。
- **对齐修正**：`#12` 设置键清单；`#11` #16 升硬依赖；`#13 R3` 省猴口径；`#14 R11` 教学动作；`#17` 与 `02 §8.2` 教学序列对齐（`tutorial` 字段进 `#6 D2/D13`）；`#18` 解锁 0 基/F3 可用性/F2 上限；`#19`/`#20` 按 `#12 R9` schema、`02 §11` 定价与禁令重写。
- **索引**：`systems-index.md` 计数 → started/reviewed 20、MVP 13/13、VS 7/7，状态全 `In Review`；`entities.yaml` 补 11 个标量；`#5` 删去与 `#4` 双主的两个旋钮行。
- **未闭环**：20 篇均“未人工定稿”；`#13 Q1`（结算面板是否恢复三星）、`#17 Q3`（教学关跳关）、`#20 Q3`（体检包）待用户裁决；`git` 仍**未提交**（等用户指令）。

## Session 2026-12-11

- **用户裁决**：#13 Q1 恢复“三星动画”——结算面板 = 三行 + 本局点亮三星 + 上枝剩余猴；`02 §5.9.2` 已同步改口径。
- **提交**：`6078344`（20 篇 GDD + 评审日志 + 索引/注册表）→ `47f24cb`（DSGS 框架与初始化产物入库，`.verify-logs/` 已忽略）→ 已推送 `origin/main`。
- **仓库状态**：20 篇 GDD 全部 `In Review`，等人工定稿；下一步候选：`/design-review`（逐篇复审）或 `/architecture-review`。

## Session 2026-12-11（续）

- **三轮阻塞项复核**（workflow 只读代理）：`gdd-recheck-2/3/4/5` 共报 60+ 条，已修复其中约 55 条（#5 R3/R5/R11b、#7 池/状态、#11 used/幂等、#12 字段、#13 面板与触发、#14 迟滞/病猴阈值/呼吸、#15 窗口/时序、#16 时序/Foley、#17 零文字边界/tutorial、#18 F3/AC、#19 确定性/星级/seed、#20 价格/频控）。
- **口径统一**：`used` = 已提交猴数（含链尖与诱饵，诱饵只算一次）已在 #11/02 §5.9.1 对齐；病猴现形阈值 `SICK_REVEAL_RATIO = 0.30`；结算面板失败态填 ① 结果 / ② used / ③ —；回 STABLE 唯一路径 = 托举（#5 Q4）。
- **剩余**：复核代理每轮仍会提新细节（部分属风格/精度边界）；已知未改完的：`#6` 性能夹具“链≤3”无出处、`#14` 呼吸倍率仅引 02。待人工 `/design-review` 定稿。

## Session 2026-12-11 (续)

- **垂直切片 v0.1 完成**：`prototypes/monkeymoon-vertical-slice/`，4 项测试全 PASS；报告 `REPORT.md` 裁决 PROCEED；索引 `prototypes/index.md` 已登记。
- **用户反馈已闭环**：可拖动、能通关、要红色受压表现、要断链下坠打散 + 落水后结算、要左右晃（已加占位）、圆形是美术占位。
- **待办**：提交切片；决定“提交上限 1.2 vs 1.5”并回写；下一步（第 2 关 / 正式生产骨架 / 美术第一版）。

## Session 2026-12-14（agent 自验证抢鼠标 → 装 KimiCU 插件）

- **需求**：agent 用 MCP 点/拖游戏窗口时会抢用户鼠标。
- **根因**：`addons/godot_mcp/runtime_bridge.gd:379`、`:391` 的 `Input.warp_mouse`（`_sim_mouse` / `_sim_mouse_move`）；`simulate_sequence` 复用这两个函数。
- **已装**：`dsh-kimi-computer-use` 0.1.6 → profile `desktop`（`plugin_manager` 的 `install_bundle`，`applied`，无需重启）；`cu` MCP 行与 `kimi-computer-use` 技能已注册。
- **已连接**（2026-12-14 11:14）：KimiCU.app 0.7.10 装到 `/Applications`（Moonshot 签名），`kimi-cu service` 进程运行；把 `include:computer-use-kimi-cu` 关/开一次让 MCP 重连，`cu` 现为 connected。
- **已验证（2026-12-14 11:20，实测通过）**：对**被遮挡**的 Godot 编辑器窗口后台点击 ×2 + `drag_paths` 拖动，`used_backend: background_targeted`，真实光标位置 `1292.3,1007.6` 前后**完全一致**，前台应用始终是 DeepSeek Harness；期间无 `user_intervened` 标记。结论：该插件在原生窗口上点/拖不移动指针、不抢前台。
- **以后验游戏的标准姿势**：`run_project` 后用 `mcp__cu__get_window_state` / `click` / `drag_paths`（窗口 id + 截图 id），不再用 `simulate_*`（那条路仍走 `Input.warp_mouse`）。
- **遗留**：桥里的 `Input.warp_mouse` 两处未动（默认不启用新路线的项目无感）；若要彻底去除，删 `runtime_bridge.gd:379`、`:391` 两行。`.tmp/mcp-probe.mjs` 是一次性探针，可删。
- **小坑**：`~/.npm` 有 root 属主缓存文件，`npm view/install` 报 EPERM（需 `sudo chown -R 501:20 ~/.npm`）；GitHub 仓库 `dshapp/dsh-kimi-computer-use` 404（npm 包可正常装）。

## 2026-12-16 当前状态（覆盖上面 12-10 的阶段性描述）

- **阶段**：Systems Design 的收尾 + 预制作验证。20 篇系统 GDD 全部写完（`design/gdd/`，多为 `In Review` / `In Design`，尚未人工定稿）；竖切原型已跑通并做过一轮可玩性验证；当前在方块-桁架物理原型上打磨手感与应力表现。
- **GDD**：#10–#20 已补齐（失败归位、星级、存档、HUD、表情、预挂预告、音频、新手引导、章节解锁、每日挑战、商业化），评审日志在 `design/gdd/reviews/`。
- **竖切**：`godot/prototypes/monkeymoon-vertical-slice/`，9 条验收全过；修过灰屏、鼠标过滤、链长、多子级联解除等 bug；玩家反馈已记录在 `REPORT.md`。
- **当前原型**：`godot/src/game/`（主场景 `board.tscn`）——方块可拖动、自动吸附上枝、PinJoint 物理悬挂、真实链式承重、断裂/坠落/归位、桁架 FEM 应力着色与抖动。
- **目录**：Godot 工程整体在 `godot/`；根目录只留 DSGS 文档与配置；`project.yaml` 增 `engine.project_dir`，框架脚本已适配。
- **测试**：`test_board`、`test_stress` 均 PASS；`check-dsh` 0 error；`project-coherence` 仅剩“无导出预设”这一已知差异。
- **下一步候选**（需用户选）：① 人工复审 GDD → `/architecture-review`；② 继续原型（两独立块、桁架/受力精度、更多关卡元素）；③ 进 Production 前的 `/gate-check`。

## Session 2026-12-17（方块物理手感修复）

- 用户报“碰撞失效、挂点会卡、不自然”。已修 `board.gd`：挂接清 `quiet` 并唤醒双方、`joint.disable_collision=true`、`_overlaps` 用旋转多边形并纳入目标块、`_build_parent_map` 锚点索引交换、`_stress_tick` 3000us 预算放进循环内；`piece.gd` 默认 `网格细度` 4→2；新增 `test_joint.gd`；`README.md` 同步测试清单与参数。
- 验证：headless 5 测试全 PASS（board/settle/stress/attach_perf/joint）；改后单块求解 3–4.5ms（改前 65–100ms），最大帧间隔约 15ms（改前 58–88ms）。
- 遗留：摆动峰值铰点拉开 46px（静止 11.8px）；相连块不互碰，摆动时可叠进父块（945px²）；`solver_iterations=64`、`default_constraint_bias=0.8` 实测无改善，已还原。树枝碰撞体仍未做。未提交。

## Session 2026-12-17（续：弹簧轴铰点，碰撞恢复）

- 用户打回“相连块穿模”（disable_collision=true 的后果），并提出“挂点应是稍硬的弹簧轴，有一点容错空间”。
- 实验结论：碰撞 ON + `PinJoint2D.softness=0` 时相接块被接缝碰撞顶死（相对角 0.011 rad）；`softness=1` 时相对摆动峰值 0.274 rad、静止 0.192 rad，锚点真实间隙峰值 9.6px、静止 7.4px，格面积重叠 ≤1.8px²（改前 945px²），约 1.4s 入睡。`softness=2/5` 更软（0.5/1.0 rad）；`bias` 无效（≥3 炸）；`WeldJoint2D` 本 Godot build 没有；DampedSpring 实测不理想。
- `board.gd`：新增导出 `铰点软度 := 1.0`（仅块间铰点用 softness，树枝挂点仍 0 刚性）；`joint.disable_collision = false` 恢复相连块碰撞。
- `test_joint.gd` 改断言：保留碰撞、softness 生效、相对角 >0.15、格重叠 <5px²、锚点最大间隙 <16px；5 个 headless 测试全 PASS。
- 三段链 I→T→L 实测：稳态重叠 0.5px²、最大锚点间隙 8.5px、60 帧内入睡。未提交。

## Session 2026-12-17（续：重力垂摆恢复 + 后续加入能带动整链）

- 用户反馈“没有受到重力垂摆的效果，动了以后再也不动，不受后续加入影响”。
- 根因：`_attach` 只唤醒新块与直接 target，链上睡着的上游块（如 I）仍 sleeping；且 `_physics_process` 自管休眠阈值太狠（<40px/s + <2rad/s 连续 60 帧就强睡，慢时 linear_damp=6/angular_damp=12），新挂 T 162 帧就睡死。
- 修：`board.gd` 新增 `_wake_component(p)`，`_attach` 后沿 `connections_info` 无向 BFS，唤醒整条连通链并 `quiet=0`；静置阈值改为 `静置线速度 12.0 / 静置角速度 0.5 / 静置帧数 120`（120Hz→1s），阻尼改慢时 4/8、摆动时 0.3/0.8。
- 实测：T 挂 I 后 rel range 0.273 rad、峰值 ω 1.26 rad/s、sleep@813 帧（6.8s；原 162）；睡后自然下挂 L：整链立即 awake（原 I 仍睡），T 重新摆 0.094 rad、峰值ω 0.52、sleep@334。
- 测试：重写 `test_settle.gd`（要求前 60 帧不睡且 early_peak>0.3、最终 ≤1200 帧睡，`early_peak=1.262 slept_at=813` PASS）；`test_joint.gd` 追加“等 I+T 睡后合法挂 L 唤醒整链并重新摆 >0.02 rad”回归；5/5 headless PASS。
- 未提交。

## Session 2026-12-17（续：单块 L 垂落——自定义质心）

- 用户贴图：把 L 挂在最左 Slot5 顶部锚点，竖直不动、没有垂落。复现：挂上 60 帧就 sleep，转角只有 0.022°。
- 根因：Godot 4.7 的 `center_of_mass_mode=AUTO` 对 `CollisionPolygon2D` 算出 (0,0)（控制实验：RectangleShape2D 偏移能给 (0,120)，CollisionPolygon2D 的 L 形状给 (0,0)）→ 重力线过质心没有力矩，L 的锚点正好在 COM 正上方，直挂。
- 修：`piece.gd` `_ready()` 里按 `cells` 格心平均算质心并设 `CENTER_OF_MASS_MODE_CUSTOM`（L=(20,20)，T=(0,20)，I=(0,-40)，W=(0,-40)，X=(0,0)）。
- 实测：L 挂上后摆到峰值 14.14°，停在 8.10°（理论 atan(20/140)=8.1°），sleep@522 帧；新增 `test_hang.gd`、全部 6 个 headless 测试 PASS（test_settle 的 early_peak 变 1.186、slept_at 827）。未提交。


## Session 2026-12-18（续：睡眠语义 + 碰撞唤醒）

- 用户问“最终悬垂都会睡眠？直到新的碰到它才醒？”。答：是。线速<12、角速<0.5 rad/s 连续 120 帧（120Hz→1s）→ 清零速度并 sleeping=true；`_attach` 经 `_wake_component` 唤醒整条连通链。
- 实测漏洞：让未连接的 PieceX 自由落到已睡的 L（挂 Slot5，sleep@522）上，X 直接穿过，L 一直 sleeping。接触有记录（x.get_colliding_bodies=1，body_entered 发出）但 Godot 不自动唤醒带 PinJoint 的 sleeping body（最小对照：无关节的两矩形 sleeping 会被撞醒）。
- 修：`board.gd` `_ready()` 给每个 piece 设 `contact_monitor=true`、`max_contacts_reported=4`、连 `body_entered` → `_on_piece_body_entered(other, p)`：other sleeping → `_wake_component(other)`；p sleeping → `_wake_component(p)`。只在“进入接触”瞬间唤醒，不每帧强醒；安静满 1s 仍会再睡。
- 新增 `test_contact_wake.gd`：L 挂睡→落 X：woke_at=6、rot 8.10→peak 20.52°、peak ω=0.68，之后 slept_again=true、rot_end=8.11 → CONTACT TEST: PASS。7/7 headless 测试 PASS（board/settle/stress/attach_perf/joint/hang/contact_wake）。README 清单已更新。未提交。


## Session 2026-12-18（续：休眠判据改成状态+秒）

- 用户质疑“固定帧数、耗时长的摇摆会炸”：先澄清原 `quiet` 是连续达标计数（`slow=false` 立刻归零），不是挂上后的固定 120 帧；test_settle 睡在 827 帧、L 在 522 帧，都远大于 120。
- 承认两个真问题并改：① 帧数依赖 120Hz tick；② 只有瞬时速度和帧计数，判据太单一。
- `board.gd`：删 `静置帧数`，加 `静置时长 1.0`（`delta` 秒累计）、`静置位移 1.5` px、`静置转角 0.5°`；`quiet_time/quiet_pos/quiet_rot`（`_reset_quiet` 新建窗口）；窗口速度超标或位姿漂移超标任何一项清零重计；睡着跳过循环，外部唤醒给新窗口。`_attach`/`_wake_component` 都改调 `_reset_quiet`。
- 新 `test_sleep_state.gd`：漂移 1° 时 q 0.99→0 且不睡；无漂移 q0.995+delta 到 1.0 才睡；4×delta0.25s 也能睡（不是 120 帧）→ PASS。`test_settle` 断言收紧为 `slept_at > 120`。
- 复测 8/8 PASS：test_settle slept_at 925（原827），test_hang slept_at 583/final 8.20°（原522/8.10°），test_contact_wake woke_at 1/slept_again true，其余 board/stress/attach_perf/joint 全 PASS。README 参数说明与测试清单已更新。未提交。

## Session 2026-12-18（运行时物理调参面板）

- 用户要求把控制猴子块的全部物理参数做成运行时滑杆。新增 `piece.gd` 的“重力倍数/摩擦” setter（旧 per-piece 线性/角阻尼被 Board 全局覆盖，已注明）；`board.gd` 的 13 个全局项导出为 `@export_range`，`wake_all()`、`_apply_joint_softness()`、F1 切换调参面板。新增 `tuning_row.gd/.tscn`、`tuning_panel.gd/.tscn`（19 行滑杆，目标下拉：全部 5 只或单块；滑杆即时写回+唤醒）。`board.tscn` 加入 TuneButton/TuningPanel、Hint 加 F1；UI 都是静态场景节点（场景优先）。
- 新增 `test_tuning_ui.gd`，全量 9/9 headless PASS（board/settle/stress/attach_perf/joint/hang/contact_wake/sleep_state/tuning_ui）；test_tuning_ui PASS `{rows:19, targets:6}`。README 更新。未提交。
- 截图验证坑：用户编辑器的 Godot 61376/61418 在跑 `prototypes/monkey-frame/frame_main.tscn`，占着 7777 端口；此时 mcp__godot__run_project 的截图可能是那个场景。别杀用户的编辑器进程。可靠截图用自写 `godot/.tmp/shot_tuning.gd`，经 `root.get_texture().get_image().save_png` 存 `.tmp/tuning_ui_final_ok.png`（曾看到 `GodotMCP: failed to bind port 7777` 警告但脚本仍 exit0）。

## 未决（2026-12-18）：用户指出“受力框架”始终是固定形状

- 用户贴 `prototypes/monkey-frame/frame_main.tscn` 的变形截图，质问为什么主线不出现这种从规整变变形。已定位根因：主线只接了应力读数层，没接原型里产生变形的 PBD。
  - `godot/src/game/lattice.gd:3-5` 自述“物理仍是刚性块，这里只负责外观网格与受力读数”；`piece.gd:3` 是 RigidBody2D，`piece.gd:186-192` 的 `set_lattice` 只存静止节点/杆/应力比并 `queue_redraw()`，`piece.gd:204-225` `_draw` 始终画 `cells` 的固定矩形 + 静止 `lattice_nodes`。
  - `board.gd:401-406` 只在参数改时标脏、`board.gd:450-495` 分帧用 `PieceLattice.build` 重算；返回的 `nodes` 是初始 `pos`（`lattice.gd:169-170`）。`build` 在 `lattice.gd:145` 解出位移 `u`，但只在 `lattice.gd:158-162` 用它算轴力，未返回也未用于绘制；EA=4e6 下位移量级太小（约 1e-5–1e-4 px），也不该直接拿它当可见变形。
  - 原型真正变形的是 `godot/prototypes/monkey-frame/frame_main.gd:273-305` 的 PBD（`pos/prev`、重力、距离约束、stiff/iterations），`frame_main.gd:480-491` 用实时 `pos` 画。主线没有这段，所以调“抗拉刚度/迭代次数/屈服轴力”只改应力读数/颜色，不会改形状。
- 已向用户说明：不是碰撞回归或调参不对，是只接了“应力显示”没接“变形求解”。待用户选方向：A 保留刚体碰撞/吸附、内部 PBD 只做可见软框（快，但外形与碰撞轮廓可能不一致）；B 真软体（节点/节点碰撞/焊点，玩法代码大改）；C 不建议直接把 FEM 位移画出来（当前刚度下几乎看不见）。在用户确认前不要直接写代码。

## Session 2026-12-18（真软体框架：PBD 节点 + 随形变碰撞）

- 用户选 B，主线接上真正的形变求解，不再只算 FEM 应力读数。`piece.gd` 的 `lattice_nodes` 现在每 1/60 秒做一次局部系 PBD：重力乘 `soft_load_scale`（子树重量 / 自身格数）、线性阻尼、`抗拉刚度` 映射 `0.3*EA/4e6`（默认 12e6 到上限 1）、`迭代次数` 6；再用实时杆长算 `lattice_ratio/cell_ratio`。
- 形变与碰撞同源：`_update_collision_polygon()` 把 `CollisionPolygon2D.polygon` 每个顶点设为 `lattice_nodes[soft_boundary_ids[i]]`；`_cell_draw_points()` / `_draw()` 画同一批节点，杆网可叠加显示。`anchor_world()`、`board.gd::_draw` 白点都用焊后的节点。used 挂点钉最近的真实桁架节点，另钉 >12px 的最近邻居当夹具（单点固定是机构）；`pin_used_anchors()` 保留挂接时位置，同拓扑 FEM 重算不再把 PBD 节点拽回静止点。
- `board.gd`：`_build_lattice` 把子树重量摊进 `soft_load_scale`；`_component_all_ready` 要求整条相连醒链的全部块都静置达标才一起睡（等待时 `quiet_time` 可以停在门槛，不能每帧清零）；软体速度 `soft_motion` 也作静置入口。真实软体+夹具改变铰点手感，`铰点软度` 默认 1.0→2.0（实测间隙约 19.2px、相对峰值 0.211rad），`test_joint` 间隙门槛 16→24px。另修 `test_stress`：挂接后要等 PBD 推进再取峰值（180 帧），此前在 `_stress_queue` 清空瞬间读旧 ratio 是假失败。
- 新增 `test_soft_body.gd`（已入 README 清单）：挂 I 到 slot0 → `disp=30.30px`、主焊点/夹具漂移 `0.0000`、碰撞顶点位移 `17.60px`、绘制格角位移 `9.55px`、逐点跟随误差 <0.01，`slept=true`；证明节点、外形、碰撞一起变。测试：10/10 headless PASS（含该新测试及 stress .06→2.03、joint max_rel .2113 overlap0 gap19.246、tuning 19 rows/6 targets）；`mcp__godot__validate_project` success（errors0 warnings0）。README 已同步软体求解/碰撞、默认值、整链休眠语义；删除 `probe_*.gd`；未提交，未碰用户编辑器/原型进程。

## 2026-12-21 — GDD 一致性修订、跨 GDD 评审与门禁状态

- 触发：`/gate-check`（Systems Design）2026-12-21 FAIL 后，用户授权按修复路径继续。已对 13 本 MVP GDD 做 lean 自审修订（未经专家代理复核）。2026-12-21 12:50 状态：用户明确批准 **#2 → Approved**；#3 续审待用户批准；#1、#4–#13 为 In Review。
- 主要修复：L_base/A/L_in/L_eff 统一；#3 `evaluate_all(chain)->Array[JointEval]` 与十分位整数；preview_ratio 八字段/枚举；#4 单次提交 API 与取消回原位；#5 R13 同帧胜/断仲裁（terminal_won/break_pending）、R14 归位清链；#7 位置态唯一写者/拖起-取消-挂载回调；#10 RestoreState 唯一所有者/R8b 每日超时；#8/#9/#10 断链坠落冻结与归位交接；#11/#12/#13 used/decoy/最佳记录/HUD 收口。
- 跨系统设计缺陷修复：关卡数 MVP 12 / v1.0 20；坠落中不能补挂翻盘；首次 BROKEN 冻结 #7 快照；托举者限于池/栖架。MVP 边界已写清：#14/#15/#16 可见反馈与病猴、#18/#19 关卡选择/每日挑战不属 MVP；MVP `sick_revealed` 恒空。
- 产出：`design/gdd/gdd-cross-review-2026-12-21.md`，Verdict **CONCERNS**：0 个未解决 blocking 一致性问题；W1 过载贴月立即获胜为有意张力待平衡调参；W4/W7/W8 范围/注意力提醒；真实 `data/levels` JSON 为空，数值难度曲线 **NOT ASSESSED**。不要把它当专家签核。
- 校验：`node .dsh/scripts/gdd-structure-check.mjs` exit 0（23 本必需结构+Formulas 齐；#1 advisory Player Fantasy/Tuning Knobs 仍缺）；`git diff --check -- design docs` exit 0。未改 Godot 代码、未提交。
- 下一步：用户需明确批准剩余 GDD 为 Approved（逐本/批量，更新 systems-index + 各 GDD/批准记录），然后重跑 `/gate-check`。旧数值夹具均已标 Superseded；真实关卡数据尚未生成。
- 复检结果：`production/gate-checks/2026-12-21-systems-design-rerun.md`，TD/Producer 均 NOT READY；Verdict FAIL，唯一阻断是 13 本仍 In Review/0 Approved 与缺少正式的 current-hash 签收。内容/依赖问题已消除；需用户明确批准后才能转 Approved 并重跑。
- 2026-12-21 续：#2 已按用户“批准 #2 并继续 #3”记录 APPROVED（systems-index + 评审日志），最终 GDD hash `2ae4d497…`、registry `1e66a902…`，receipts UNCHANGED。继续 #3 承重求解器续审，发现并修正 1 个阻塞：`Joint.parent_anchor` 曾注“世界坐标”，但 Δx 以格计且 #1 `Port.anchor_pos` 是 px；现已明确经 `#4 F7 snap_pose` 换算为数据格才进入 #3，补 AC14，更新依赖口径。`gdd-structure-check` exit0，`git diff --check -- design docs` exit0；#3 仍 In Review，询问批准超时未获许可，**不能**记 APPROVED。未提交。
- 工作区未提交：大量 design/docs 修改、新增审阅日志、`production/gate-checks/`、上一门禁报告、自动 session-logs。
- 2026-12-21 续二：#3 单位阻塞已修（现 hash `699017ac…`），另发现并修正 #4 的 1 个几何 blocker（`anchor_grid(port)` 接触点 P 与 `snap_pose(port, child_kind)` 孩子中心 P−L/2 混同），同步 #4 F7/R3/R6/F3/R16/AC22、#3 R1/R4/AC14、#1 交互/AC4；#4 现 hash `fcb802a6…`，#1 `71cf9306…`，registry `1e66a902…`。只读复核 gdd4-5：CONFIRMED 0 BLOCKING（lean，未经专家签核）；gdd-structure-check exit0、git diff --check -- design docs exit0。已向用户询问批准 #3/#4，等待超时，**未获批准、两本仍 In Review**；不能记 APPROVED。下一步等用户明确批准后同步三处状态/最终哈希，再续审 #5。

## 2026-12-21 续三 — #5 续审修复与批准回退

- **#2 的批准已回退为 In Review（重要）**：用户曾批准的版本之后，跨 GDD 评审又改过文件（Player Fantasy、Pillar 指向、MVP 边界），#5 续审又要求其多断排序补 joint.id 第三个决胜键。旧 APPROVED 哈希不再覆盖当前内容，已同步 systems-index（approved=0）并追加评审日志说明；不得把 #2 当作当前仍 Approved。
- #5 8 个阻塞项已修：新增/明确 #5 为 chain_version 唯一写者且先版本++再 #3.evaluate_all；A/L_in/L_eff 只由 #3 纯求值输出，#5 只写 supporter/结构/版本；R8 三键全序 (window_left, depth, String(joint.id))；统一 frozen := terminal_won ∨ break_pending ∨ timeout_closed ∨ input_locked；重置 API（#10 R1b reload、#19 timeout 离开按 #5.reset_attempt → #7.reset_attempt）；entry B null 的先写断链再冻结例外；BROKEN 关节/整子树 state 保留只读到 R14、移出求值树；生效托举者 PROTECTED/can_pick false；AC18 不可达断言改掉，新增 AC21–26。
- 同步：#3 R7/R8 版本写者/读 JointEval；#8 R2/R3/R8/edge/AC 三键序、BROKEN 保留、supporter 失效重算；#10 R1b/R8b+AC14 reset 调用；#19 R11/AC124 timeout 离开 reset 调用；#7 reset_attempt 定义/回调列；#2 line83 三键序；#3 原“#5 F5 记账规则”转指 #2 F6/R2。
- 审查回执哈希格式更正：review-receipts 用 git 风格 SHA-1（40位），不是 sha256。当前有效：#2 05bf4c72301ecbd36b81a077b3a08a303791503d；#3 d80e61426166a5c96a7b434636bde013274db53d；#4 02841757a0bc349ffab9ee4491b67bbe86895209；#5 8bbe2897e1706b1e958aa06536186b0bc9b5e26a；registry cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4（SHA-1）。已追加修订后待复审的 SHA-1 回执，四本 #2–#5 回执均 UNCHANGED 但状态 In Review，待用户重新确认。
- gdd-structure-check exit 0；git diff --check -- design docs exit 0。已请 gdd4-5 只读复核 #5 是否 0 blocker，尚未收回复；不得声称已通过。
- 下一步：收 #5 复核 → 把 #2–#5 In Review 提交用户批准（此前询问均超时，未获批准）；批准后按最终 SHA-1 写 APPROVED 回执；然后继续 #6–#13 逐本 fresh review。未提交 git。
- 2026-12-21 收尾：#5 最后 blocker（break_pending 冻结排除同帧 supporter 失效清理）修正；只读 gdd4-5 再指出“T 也是零窗候选但未中选、与其余候选不重置冲突”，已明确 R8 一次性清理优先于无重置条款（超载按重读 #3 给新完整窗口，不算第二次断链）。只读复核最终 **CONFIRMED 0 BLOCKER**（非专家）；#5 最终 review-receipts SHA-1 `7e8730e30efb52e534b4780fb8c7757fd9d7bbab`，追加 review-log v5.1/v5.2 与修订说明。当前 #2–#5 的 review-receipts 均 UNCHANGED、结构/`git diff --check` exit0；**但 #1–#13 全部 In Review，0 Approved**。待用户明确批准 #2–#5（及后续），才能写 APPROVED 并重跑门禁。
- **2026-12-21 13:19 用户明确选择“批准 #2、#3、#4、#5，并继续 #6”**：已将 #2–#5 的 Status/Approved 行、各自评审日志 APPROVED 条目与 systems-index 行/计数更新，当前 Approved 4 本（#2–#5），#1、#6–#13 仍 In Review。批准后最终 SHA-1：#2 `3eefd10e84b8615311b4403937e8f15f31bb1d4d`；#3 `e6da0efa20c9bbcaaf6bee1b31064d56ed35333e`；#4 `e32a31b385529102f9d6e8e5ad2caa1912268687`；#5 `cad84161da07fd41689a13b56da7c2efc9dbc991`；registry `cb9c77c8d5fb33eda8ddfd84479d203c471a2fe4`。四本 review-receipts 均 UNCHANGED；结构检查 exit0。现在按用户指令进入 #6 fresh review。

