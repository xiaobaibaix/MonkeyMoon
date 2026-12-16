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

- 用户决策：设计范围先锁 **MVP 13 个系统**（14–20 保留清单，暂不排设计顺序）
- #2/#3/#4/#5 均为 `In Review`；#2 待复审（哈希已变）、#3/#4 已按评审修订待复审
- #1 已写 v2（`Designed`）并经三方 workflow 代理评审闭环；**仍未人工定稿**，待裁决的 Q：Q6 横屏/平板、Q7 水位轴、Q8 样例关卡不可解
- #5 已写 v2.1（In Review），Q1–Q4 已裁决落盘；剩 Q5（`03 §5.1` 单父树回退，技术评审）、Q6（枝根槽位/链宽，转 #4）
- #4 已写 v2（In Review）：`PICK_RADIUS` shape 拾取、迟滞唯一 owner、预告只在档位变化时播表情、补托举拖拽（R13）与栖架暂存（R14）、AC1–AC19
- #4 遗留 **G1–G7 跨文档缺口**（见 GDD「跨文档缺口」表）：Port 无主(#1)、`can_commit`/`RejectReason` 无签名(#5)、`preview_ratio` 不存在(#3)、HUD 遮挡(G4)、02§7.4/03§6.2 时序冲突(G6)
- #3/#6/#7 均 `In Review`（#6、#7 为 v2/v2.1 修订后待复审）；#8/#9 已写 v1 Draft（In Design），均未评审
- #8 待裁决：Q1 slip 语义、Q2 落地 dust、Q3 大子树分段坠落、Q4 系统级“减少动态效果”
- 计数：已启动 10/20，MVP 已设计 7/13；剩余按骨架顺序：**#10 失败与归位 → #11 星级与结算 → #12 存档 → #13 HUD → #15 预挂预告 → #14 表情 → #16 音频**（#14–#16 为 Vertical Slice）
- #2 剩余待定项（见 GDD Open Questions）：Q2 节点坐标归属拖拽/关卡结构、Q3 尾接口角度是硬还是软、Q4 病态是否需要 `visual_severity`、Q7 03 侧改写排期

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
