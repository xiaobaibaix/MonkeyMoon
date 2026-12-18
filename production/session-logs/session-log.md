## Session End: 20261210_153614
### Commits
e41db4e docs: 加入游戏设计与调研文档
### Uncommitted Changes
.gitignore
"docs/game-design/03-Godot\346\212\200\346\234\257\346\226\271\346\241\210.md"
---

## Archived Session State: 20261210_155548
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
| 2026-12-10 | `/map-systems` 系统枚举（20 系统，MVP 13） | `design/gdd/systems-index.md` |

## 进行中

- 用户决策：设计范围先锁 **MVP 13 个系统**（14–20 保留清单，暂不排设计顺序）
- 下一步按设计顺序第 1 个：**猴子数据模型与图鉴**（`/design-system`）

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

## 需要裁决的内容冲突（写对应 GDD 时必须先定）

- 星级口径：公式 vs 图中剩余数（→ 星级与结算 GDD）
- 关卡 schema：`02 §8.5` vs `03 LevelDef`、`grip` 未使用、分叉不可表达（→ 关卡数据与校验 GDD）
- 教学节奏：`02 §6.2.3`（1–9 关病猴=0）与样例 A1-05/A1-06 冲突
- `par == optimal` 使 2★ 档不可达（8/9 样例关卡）

## 未提交改动

`AGENTS.md`、`project.yaml`、`docs/engine-reference/godot/VERSION.md`、`production/stage.txt`、
`docs/adoption-plan-2026-12-10.md`、`design/gdd/systems-index.md`、`production/session-state/active.md`，
以及 DSGS 初始化产生的大量未跟踪文件。**没有用户指令不要提交。**

---

## Archived Session State: 20261210_160708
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
| 2026-12-10 | `/map-systems` 系统枚举（20 系统，MVP 13） | `design/gdd/systems-index.md` |
| 2026-12-10 | `/design-system` #2 猴子数据模型与图鉴（GDD 完成，待独立评审） | `design/gdd/monkey-data-model.md` |

## 进行中

- 用户决策：设计范围先锁 **MVP 13 个系统**（14–20 保留清单，暂不排设计顺序）
- #2 已写完；下一步按设计顺序第 2 个：**承重求解器**（设计 #3）；#2 的独立评审须在**新会话**跑 `/design-review design/gdd/monkey-data-model.md`
- #2 的待定项：Q1 双尾猴下家数 3 vs 2（工程暂按 3）、Q2 体长与几何换算归属拖拽/关卡结构

## 已裁决的内容冲突（2026-12-10，已落地到设计文档）

| # | 冲突 | 裁决 | 落点 |
|---|---|---|---|
| 1 | 星级公式 vs 画面剩余口径；`par==optimal` 使 2★ 不可达 | 公式口径：3★ `used ≤ optimal`、2★ `used ≤ optimal+1`、1★ 其余；`par` 退出星级 | `02 §5.9.1/§5.9.2`、`02 §8.4` 注 |
| 2 | 关卡 schema（`02 §8.5` 嵌套 vs `03 LevelDef` 扁平） | 以 `03 LevelDef` 为准重写 `02 §8.5`；补 `index/moon_radius/BranchDef/PieceDef/env`；单位格=100px、+y 向上 | `02 §8.5`、`03 §4.2` |
| 3 | 教学节奏 vs 样例夹具（诱饵/病猴提前） | 样例定性为 fixture，R6/§8.2 只约束正式关卡表 | `02 §8.6 R6`、`data/levels.sample.jsonc` |
| 3b | 双尾/双枝无法表达（单 `parent_joint`） | 挂载结构改为关节图：`parent_joints: Array[Joint]`、DAG 拓扑序、校验器状态键改 `(used_bitset, occupied_anchors)` | `03 §5.1/§5.2/§9.2` |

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
`docs/adoption-plan-2026-12-10.md`、`design/gdd/systems-index.md`、`production/session-state/active.md`、
`docs/game-design/02-设计方案.md`、`docs/game-design/03-Godot技术方案.md`、`docs/game-design/data/levels.sample.jsonc`，
以及 DSGS 初始化产生的大量未跟踪文件。**没有用户指令不要提交。**

---

## Session End: 20261210_160708
### Commits
e41db4e docs: 加入游戏设计与调研文档
### Uncommitted Changes
.gitignore
"docs/game-design/02-\350\256\276\350\256\241\346\226\271\346\241\210.md"
"docs/game-design/03-Godot\346\212\200\346\234\257\346\226\271\346\241\210.md"
docs/game-design/data/levels.sample.jsonc
---

## Archived Session State: 20261210_161045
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
| 2026-12-10 | `/map-systems` 系统枚举（20 系统，MVP 13） | `design/gdd/systems-index.md` |
| 2026-12-10 | `/design-system` #2 猴子数据模型与图鉴（GDD 完成，待独立评审） | `design/gdd/monkey-data-model.md` |

## 进行中

- 用户决策：设计范围先锁 **MVP 13 个系统**（14–20 保留清单，暂不排设计顺序）
- #2 已写完（`Designed`，未评审）；下一步按设计顺序第 2 个：**场景与关卡结构**；#2 的独立评审须在**新会话**跑 `/design-review design/gdd/monkey-data-model.md`
- #2 的待定项：Q1 双尾猴下家数 3 vs 2（工程暂按 3）、Q2 体长与几何换算归属拖拽/关卡结构

## 已裁决的内容冲突（2026-12-10，已落地到设计文档）

| # | 冲突 | 裁决 | 落点 |
|---|---|---|---|
| 1 | 星级公式 vs 画面剩余口径；`par==optimal` 使 2★ 不可达 | 公式口径：3★ `used ≤ optimal`、2★ `used ≤ optimal+1`、1★ 其余；`par` 退出星级 | `02 §5.9.1/§5.9.2`、`02 §8.4` 注 |
| 2 | 关卡 schema（`02 §8.5` 嵌套 vs `03 LevelDef` 扁平） | 以 `03 LevelDef` 为准重写 `02 §8.5`；补 `index/moon_radius/BranchDef/PieceDef/env`；单位格=100px、+y 向上 | `02 §8.5`、`03 §4.2` |
| 3 | 教学节奏 vs 样例夹具（诱饵/病猴提前） | 样例定性为 fixture，R6/§8.2 只约束正式关卡表 | `02 §8.6 R6`、`data/levels.sample.jsonc` |
| 3b | 双尾/双枝无法表达（单 `parent_joint`） | 挂载结构改为关节图：`parent_joints: Array[Joint]`、DAG 拓扑序、校验器状态键改 `(used_bitset, occupied_anchors)` | `03 §5.1/§5.2/§9.2` |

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
`docs/adoption-plan-2026-12-10.md`、`design/gdd/systems-index.md`、`production/session-state/active.md`、
`docs/game-design/02-设计方案.md`、`docs/game-design/03-Godot技术方案.md`、`docs/game-design/data/levels.sample.jsonc`，
以及 DSGS 初始化产生的大量未跟踪文件。**没有用户指令不要提交。**

---

## Archived Session State: 20261210_162804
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
| 2026-12-10 | `/map-systems` 系统枚举（20 系统，MVP 13） | `design/gdd/systems-index.md` |
| 2026-12-10 | `/design-review` #2（NEEDS REVISION，7 BLOCKING / 11 RECOMMENDED，Scope L） | `design/gdd/reviews/monkey-data-model-review-log.md` |
| 2026-12-10 | #2 GDD 阻塞项修订（字段契约/Δx 质心/托举运行期/取整纪律/病猴诱饵节奏/缺字段校验）+ 补 Tuning Knobs | `design/gdd/monkey-data-model.md`（377 行，哈希 `240e7c6c`）、`design/gdd/systems-index.md:48` 状态 `In Review` |

## 进行中

- 用户决策：设计范围先锁 **MVP 13 个系统**（14–20 保留清单，暂不排设计顺序）
- #2 已修订完、状态 `In Review`，**尚未复审**：`node tools/...` 无；复审要 `/design-review design/gdd/monkey-data-model.md`（哈希已变，会跑全文）
- 下一步按设计顺序第 2 个：**场景与关卡结构**（`systems-index.md:155`，S）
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
`docs/game-design/02-设计方案.md`、`docs/game-design/03-Godot技术方案.md`、`docs/game-design/data/levels.sample.jsonc`，
以及 DSGS 初始化产生的大量未跟踪文件。**没有用户指令不要提交。**

---

## Archived Session State: 20261210_163542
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
| 2026-12-10 | `/map-systems` 系统枚举（20 系统，MVP 13） | `design/gdd/systems-index.md` |
| 2026-12-10 | `/design-review` #2（NEEDS REVISION，7 BLOCKING / 11 RECOMMENDED，Scope L） | `design/gdd/reviews/monkey-data-model-review-log.md` |
| 2026-12-10 | #2 GDD 阻塞项修订（字段契约/Δx 质心/托举运行期/取整纪律/病猴诱饵节奏/缺字段校验）+ 补 Tuning Knobs | `design/gdd/monkey-data-model.md`（377 行，哈希 `240e7c6c`）、`design/gdd/systems-index.md:48` 状态 `In Review` |

## 进行中

- 用户决策：设计范围先锁 **MVP 13 个系统**（14–20 保留清单，暂不排设计顺序）
- #2 已修订完、状态 `In Review`，**尚未复审**；复审命令：`/design-review design/gdd/monkey-data-model.md`（哈希已变，会跑全文）
- 下一步按设计顺序第 2 个：**场景与关卡结构**（`systems-index.md:155`，S）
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
`docs/game-design/02-设计方案.md`、`docs/game-design/03-Godot技术方案.md`、`docs/game-design/data/levels.sample.jsonc`，
以及 DSGS 初始化产生的大量未跟踪文件。**没有用户指令不要提交。**

---

## Archived Session State: 20261210_165444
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
| 2026-12-10 | 系统 #1 GDD v2（场景与关卡结构）：经 3 个 workflow 代理评审后重写 | `design/gdd/scene-and-level-structure.md`；同步 `02-设计方案.md`（`len` 字段）、`03-Godot技术方案.md`（`length`/`DragLayer`/`Shelf`/吸附换算/校验器退出码/§15 风险改写）、`levels.sample.jsonc`（`anchor` 枚举 hand/tail） |
| 2026-12-10 | `/map-systems` 系统枚举（20 系统，MVP 13） | `design/gdd/systems-index.md` |
| 2026-12-10 | `/design-review` #2（NEEDS REVISION，7 BLOCKING / 11 RECOMMENDED，Scope L） | `design/gdd/reviews/monkey-data-model-review-log.md` |
| 2026-12-10 | #2 GDD 阻塞项修订（字段契约/Δx 质心/托举运行期/取整纪律/病猴诱饵节奏/缺字段校验）+ 补 Tuning Knobs | `design/gdd/monkey-data-model.md`（377 行，哈希 `240e7c6c`）、`design/gdd/systems-index.md:48` 状态 `In Review` |

## 进行中

- 用户决策：设计范围先锁 **MVP 13 个系统**（14–20 保留清单，暂不排设计顺序）
- #2 已修订完、状态 `In Review`，**尚未复审**；复审命令：`/design-review design/gdd/monkey-data-model.md`（哈希已变，会跑全文）
- #1 已写 v2（`Designed`）并经三方 workflow 代理评审闭环；**仍未人工定稿**，待裁决的 Q：Q6 横屏/平板、Q7 水位轴、Q8 样例关卡不可解
- 下一步按设计顺序第 3 个：**挂载状态机**（`systems-index.md` 设计顺序第 3 位，S）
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

---

## Archived Session State: 20261210_171117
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
| 2026-12-10 | 系统 #4 GDD（拖拽与吸附）v1：拾取/跟随/双查询/预告/提交 | `design/gdd/drag-and-snap.md`（新建，In Design）、`systems-index.md:50` |
| 2026-12-10 | #5 四条裁决落盘（锁定/托举/used/补挂） | `mounting-state-machine.md` v2.1（AC14 加 used 定义、Open Q 收口 Q1–Q4）、`02-设计方案.md:216/219` 补挂→托举唯一救援 |
| 2026-12-10 | 系统 #5 GDD v2（挂载状态机）：三方 workflow 评审后重写 | `design/gdd/mounting-state-machine.md`；`systems-index.md`：#5 → In Review、started 3 / MVP 3/13 |
| 2026-12-10 | 系统 #1 GDD v2（场景与关卡结构）：经 3 个 workflow 代理评审后重写 | `design/gdd/scene-and-level-structure.md`；同步 `02-设计方案.md`（`len` 字段）、`03-Godot技术方案.md`（`length`/`DragLayer`/`Shelf`/吸附换算/校验器退出码/§15 风险改写）、`levels.sample.jsonc`（`anchor` 枚举 hand/tail） |
| 2026-12-10 | `/map-systems` 系统枚举（20 系统，MVP 13） | `design/gdd/systems-index.md` |
| 2026-12-10 | `/design-review` #2（NEEDS REVISION，7 BLOCKING / 11 RECOMMENDED，Scope L） | `design/gdd/reviews/monkey-data-model-review-log.md` |
| 2026-12-10 | #2 GDD 阻塞项修订（字段契约/Δx 质心/托举运行期/取整纪律/病猴诱饵节奏/缺字段校验）+ 补 Tuning Knobs | `design/gdd/monkey-data-model.md`（377 行，哈希 `240e7c6c`）、`design/gdd/systems-index.md:48` 状态 `In Review` |

## 进行中

- 用户决策：设计范围先锁 **MVP 13 个系统**（14–20 保留清单，暂不排设计顺序）
- #2 已修订完、状态 `In Review`，**尚未复审**；复审命令：`/design-review design/gdd/monkey-data-model.md`（哈希已变，会跑全文）
- #1 已写 v2（`Designed`）并经三方 workflow 代理评审闭环；**仍未人工定稿**，待裁决的 Q：Q6 横屏/平板、Q7 水位轴、Q8 样例关卡不可解
- #5 已写 v2.1（In Review），Q1–Q4 已裁决落盘；剩 Q5（`03 §5.1` 单父树回退，技术评审）、Q6（枝根槽位/链宽，转 #4）
- #4 已写 v1（In Design），**未评审**；Open Q1–Q4（点按信息/第二指/枝根槽位归属/`preview_load` 接口不存在）
- 下一步：评审 #4，或按设计顺序第 4 个 **承重求解器**（`systems-index.md:49`）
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

---

## Archived Session State: 20261210_171734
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

## 进行中

- 用户决策：设计范围先锁 **MVP 13 个系统**（14–20 保留清单，暂不排设计顺序）
- #2 已修订完、状态 `In Review`，**尚未复审**；复审命令：`/design-review design/gdd/monkey-data-model.md`（哈希已变，会跑全文）
- #1 已写 v2（`Designed`）并经三方 workflow 代理评审闭环；**仍未人工定稿**，待裁决的 Q：Q6 横屏/平板、Q7 水位轴、Q8 样例关卡不可解
- #5 已写 v2.1（In Review），Q1–Q4 已裁决落盘；剩 Q5（`03 §5.1` 单父树回退，技术评审）、Q6（枝根槽位/链宽，转 #4）
- #4 已写 v2（In Review）：`PICK_RADIUS` shape 拾取、迟滞唯一 owner、预告只在档位变化时播表情、补托举拖拽（R13）与栖架暂存（R14）、AC1–AC19
- #4 遗留 **G1–G7 跨文档缺口**（见 GDD「跨文档缺口」表）：Port 无主(#1)、`can_commit`/`RejectReason` 无签名(#5)、`preview_ratio` 不存在(#3)、HUD 遮挡(G4)、02§7.4/03§6.2 时序冲突(G6)
- 下一步：按设计顺序第 4 个 **承重求解器**（`systems-index.md:49`），或先修 G1–G3 接口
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

---

## Archived Session State: 20261210_172746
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

## 进行中

- 用户决策：设计范围先锁 **MVP 13 个系统**（14–20 保留清单，暂不排设计顺序）
- #2/#3/#4/#5 均为 `In Review`；#2 待复审（哈希已变）、#3/#4 已按评审修订待复审
- #1 已写 v2（`Designed`）并经三方 workflow 代理评审闭环；**仍未人工定稿**，待裁决的 Q：Q6 横屏/平板、Q7 水位轴、Q8 样例关卡不可解
- #5 已写 v2.1（In Review），Q1–Q4 已裁决落盘；剩 Q5（`03 §5.1` 单父树回退，技术评审）、Q6（枝根槽位/链宽，转 #4）
- #4 已写 v2（In Review）：`PICK_RADIUS` shape 拾取、迟滞唯一 owner、预告只在档位变化时播表情、补托举拖拽（R13）与栖架暂存（R14）、AC1–AC19
- #4 遗留 **G1–G7 跨文档缺口**（见 GDD「跨文档缺口」表）：Port 无主(#1)、`can_commit`/`RejectReason` 无签名(#5)、`preview_ratio` 不存在(#3)、HUD 遮挡(G4)、02§7.4/03§6.2 时序冲突(G6)
- #6 刚写 v1（In Design），下一步：评审 #6，或继续设计顺序第 6 个 **猴池与翻找**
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

---

## Archived Session State: 20261210_175515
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

## 进行中

- 用户决策：设计范围先锁 **MVP 13 个系统**（14–20 保留清单，暂不排设计顺序）
- #2/#3/#4/#5 均为 `In Review`；#2 待复审（哈希已变）、#3/#4 已按评审修订待复审
- #1 已写 v2（`Designed`）并经三方 workflow 代理评审闭环；**仍未人工定稿**，待裁决的 Q：Q6 横屏/平板、Q7 水位轴、Q8 样例关卡不可解
- #5 已写 v2.1（In Review），Q1–Q4 已裁决落盘；剩 Q5（`03 §5.1` 单父树回退，技术评审）、Q6（枝根槽位/链宽，转 #4）
- #4 已写 v2（In Review）：`PICK_RADIUS` shape 拾取、迟滞唯一 owner、预告只在档位变化时播表情、补托举拖拽（R13）与栖架暂存（R14）、AC1–AC19
- #4 遗留 **G1–G7 跨文档缺口**（见 GDD「跨文档缺口」表）：Port 无主(#1)、`can_commit`/`RejectReason` 无签名(#5)、`preview_ratio` 不存在(#3)、HUD 遮挡(G4)、02§7.4/03§6.2 时序冲突(G6)
- #6 刚写 v1（In Design），下一步：评审 #6，或继续设计顺序第 6 个 **猴池与翻找**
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


---

## Archived Session State: 20261210_175853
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
| 2026-12-10 | 系统 #8 GDD（断链与坠落）v1 Draft | `design/gdd/chain-break-and-fall.md`（新建，In Design，R1–R12/F1–F5/9 Edge/8 AC）、`entities.yaml`（+4 常量）、`systems-index.md:54`、`monkey-data-model.md` 反向依赖补行 |

## 进行中

- 用户决策：设计范围先锁 **MVP 13 个系统**（14–20 保留清单，暂不排设计顺序）
- #2/#3/#4/#5 均为 `In Review`；#2 待复审（哈希已变）、#3/#4 已按评审修订待复审
- #1 已写 v2（`Designed`）并经三方 workflow 代理评审闭环；**仍未人工定稿**，待裁决的 Q：Q6 横屏/平板、Q7 水位轴、Q8 样例关卡不可解
- #5 已写 v2.1（In Review），Q1–Q4 已裁决落盘；剩 Q5（`03 §5.1` 单父树回退，技术评审）、Q6（枝根槽位/链宽，转 #4）
- #4 已写 v2（In Review）：`PICK_RADIUS` shape 拾取、迟滞唯一 owner、预告只在档位变化时播表情、补托举拖拽（R13）与栖架暂存（R14）、AC1–AC19
- #4 遗留 **G1–G7 跨文档缺口**（见 GDD「跨文档缺口」表）：Port 无主(#1)、`can_commit`/`RejectReason` 无签名(#5)、`preview_ratio` 不存在(#3)、HUD 遮挡(G4)、02§7.4/03§6.2 时序冲突(G6)
- #3/#6/#7 均 `In Review`（#6、#7 为 v2/v2.1 修订后待复审）；#8 已写 v1 Draft（In Design），未评审
- #8 待裁决：Q1 slip 语义、Q2 落地 dust、Q3 大子树分段坠落、Q4 系统级“减少动态效果”
- 计数：已启动 10/20，MVP 已设计 7/13；剩余按骨架顺序：**#9 够月判定 → #10 失败与归位 → #11 星级与结算 → #12 存档 → #13 HUD → #15 预挂预告 → #14 表情 → #16 音频**（#14–#16 为 Vertical Slice）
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


---

## Archived Session State: 20261210_180040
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


---

## Archived Session State: 20261211_090124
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

---

## Session End: 20261211_090124
### Commits
f0e7507 docs: 记录 Q1 裁决与提交推送状态
47f24cb chore: 入库 DSGS 工作室框架与本项目初始化产物
### Uncommitted Changes
production/session-logs/.active-state.hash
production/session-logs/session-log.md
---

## Session End: 20261211_090633
### Commits
f0e7507 docs: 记录 Q1 裁决与提交推送状态
47f24cb chore: 入库 DSGS 工作室框架与本项目初始化产物
### Uncommitted Changes
production/session-logs/.active-state.hash
production/session-logs/.session-end.hash
production/session-logs/session-log.md
---

## Session End: 20261211_090827
### Commits
f0e7507 docs: 记录 Q1 裁决与提交推送状态
47f24cb chore: 入库 DSGS 工作室框架与本项目初始化产物
### Uncommitted Changes
production/session-logs/.active-state.hash
production/session-logs/.session-end.hash
production/session-logs/session-cost.md
production/session-logs/session-log.md
---

## Session End: 20261211_091717
### Commits
f0e7507 docs: 记录 Q1 裁决与提交推送状态
47f24cb chore: 入库 DSGS 工作室框架与本项目初始化产物
### Uncommitted Changes
design/gdd/acts-and-progress.md
design/gdd/audio-system.md
design/gdd/chain-break-and-fall.md
design/gdd/daily-challenge.md
design/gdd/expression-and-posture.md
design/gdd/fail-and-restore.md
design/gdd/hud-and-results.md
design/gdd/level-data-and-validation.md
design/gdd/load-solver.md
design/gdd/monetization-and-ads.md
design/gdd/monkey-pool.md
design/gdd/mounting-state-machine.md
design/gdd/onboarding.md
design/gdd/pre-snap-preview.md
design/gdd/save-and-data-safety.md
design/gdd/scene-and-level-structure.md
design/gdd/stars-and-results.md
production/session-logs/.active-state.hash
production/session-logs/.session-end.hash
production/session-logs/session-cost.md
production/session-logs/session-log.md
---

## Session End: 20261211_092814
### Commits
f0e7507 docs: 记录 Q1 裁决与提交推送状态
47f24cb chore: 入库 DSGS 工作室框架与本项目初始化产物
### Uncommitted Changes
design/gdd/acts-and-progress.md
design/gdd/audio-system.md
design/gdd/chain-break-and-fall.md
design/gdd/daily-challenge.md
design/gdd/expression-and-posture.md
design/gdd/fail-and-restore.md
design/gdd/hud-and-results.md
design/gdd/level-data-and-validation.md
design/gdd/load-solver.md
design/gdd/monetization-and-ads.md
design/gdd/monkey-pool.md
design/gdd/mounting-state-machine.md
design/gdd/onboarding.md
design/gdd/pre-snap-preview.md
design/gdd/save-and-data-safety.md
design/gdd/scene-and-level-structure.md
design/gdd/stars-and-results.md
design/gdd/systems-index.md
production/session-logs/.active-state.hash
production/session-logs/.session-end.hash
production/session-logs/session-cost.md
production/session-logs/session-log.md
---

## Session End: 20261211_094608
### Commits
f0e7507 docs: 记录 Q1 裁决与提交推送状态
47f24cb chore: 入库 DSGS 工作室框架与本项目初始化产物
### Uncommitted Changes
design/gdd/acts-and-progress.md
design/gdd/audio-system.md
design/gdd/chain-break-and-fall.md
design/gdd/daily-challenge.md
design/gdd/expression-and-posture.md
design/gdd/fail-and-restore.md
design/gdd/hud-and-results.md
design/gdd/level-data-and-validation.md
design/gdd/load-solver.md
design/gdd/monetization-and-ads.md
design/gdd/monkey-pool.md
design/gdd/mounting-state-machine.md
design/gdd/onboarding.md
design/gdd/pre-snap-preview.md
design/gdd/save-and-data-safety.md
design/gdd/scene-and-level-structure.md
design/gdd/stars-and-results.md
design/gdd/systems-index.md
"docs/game-design/02-\350\256\276\350\256\241\346\226\271\346\241\210.md"
production/session-logs/.active-state.hash
production/session-logs/.session-end.hash
production/session-logs/session-cost.md
production/session-logs/session-log.md
---

## Archived Session State: 20261211_100435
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

---

## Session End: 20261211_100435
### Commits
6758026 docs(gdd): 修 #10-#20 多轮复核发现的阻塞项并统一 used/病猴/结算口径
f0e7507 docs: 记录 Q1 裁决与提交推送状态
47f24cb chore: 入库 DSGS 工作室框架与本项目初始化产物
### Uncommitted Changes
production/session-logs/.active-state.hash
production/session-logs/session-log.md
---

## Session End: 20261211_100627
### Commits
6758026 docs(gdd): 修 #10-#20 多轮复核发现的阻塞项并统一 used/病猴/结算口径
f0e7507 docs: 记录 Q1 裁决与提交推送状态
47f24cb chore: 入库 DSGS 工作室框架与本项目初始化产物
### Uncommitted Changes
production/session-logs/.active-state.hash
production/session-logs/.session-end.hash
production/session-logs/session-cost.md
production/session-logs/session-log.md
---

## Session End: 20261211_100943
### Commits
7eba3f4 docs(reviews): 记录第 6 轮复核与残余项
e5312ce docs(gdd): 第六轮复核修复：托举叠加、病猴阈值、豁免路径、每日口径与价格区间
6758026 docs(gdd): 修 #10-#20 多轮复核发现的阻塞项并统一 used/病猴/结算口径
f0e7507 docs: 记录 Q1 裁决与提交推送状态
47f24cb chore: 入库 DSGS 工作室框架与本项目初始化产物
---

## Session End: 20261211_101038
### Commits
7eba3f4 docs(reviews): 记录第 6 轮复核与残余项
e5312ce docs(gdd): 第六轮复核修复：托举叠加、病猴阈值、豁免路径、每日口径与价格区间
6758026 docs(gdd): 修 #10-#20 多轮复核发现的阻塞项并统一 used/病猴/结算口径
f0e7507 docs: 记录 Q1 裁决与提交推送状态
47f24cb chore: 入库 DSGS 工作室框架与本项目初始化产物
### Uncommitted Changes
production/session-logs/.session-end.hash
production/session-logs/session-log.md
---

## Session End: 20261211_105517
### Commits
7eba3f4 docs(reviews): 记录第 6 轮复核与残余项
e5312ce docs(gdd): 第六轮复核修复：托举叠加、病猴阈值、豁免路径、每日口径与价格区间
6758026 docs(gdd): 修 #10-#20 多轮复核发现的阻塞项并统一 used/病猴/结算口径
f0e7507 docs: 记录 Q1 裁决与提交推送状态
47f24cb chore: 入库 DSGS 工作室框架与本项目初始化产物
### Uncommitted Changes
production/session-logs/.session-end.hash
production/session-logs/session-cost.md
production/session-logs/session-log.md
---

## Session End: 20261211_112149
### Commits
7eba3f4 docs(reviews): 记录第 6 轮复核与残余项
e5312ce docs(gdd): 第六轮复核修复：托举叠加、病猴阈值、豁免路径、每日口径与价格区间
6758026 docs(gdd): 修 #10-#20 多轮复核发现的阻塞项并统一 used/病猴/结算口径
f0e7507 docs: 记录 Q1 裁决与提交推送状态
47f24cb chore: 入库 DSGS 工作室框架与本项目初始化产物
### Uncommitted Changes
production/session-logs/.session-end.hash
production/session-logs/session-cost.md
production/session-logs/session-log.md
project.godot
---

## Session End: 20261211_112751
### Commits
7eba3f4 docs(reviews): 记录第 6 轮复核与残余项
e5312ce docs(gdd): 第六轮复核修复：托举叠加、病猴阈值、豁免路径、每日口径与价格区间
6758026 docs(gdd): 修 #10-#20 多轮复核发现的阻塞项并统一 used/病猴/结算口径
f0e7507 docs: 记录 Q1 裁决与提交推送状态
47f24cb chore: 入库 DSGS 工作室框架与本项目初始化产物
### Uncommitted Changes
production/session-logs/.session-end.hash
production/session-logs/session-cost.md
production/session-logs/session-log.md
---

## Archived Session State: 20261211_131301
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

---

## Session End: 20261211_131301
### Commits
0278fd9 prototype: 第 2 关树枝机位与双尾分叉（TreeState + 测试）
045cd01 prototype: MonkeyMoon 垂直切片 v0.1（拖拽/承重/断链/归位 + 报告）
7eba3f4 docs(reviews): 记录第 6 轮复核与残余项
e5312ce docs(gdd): 第六轮复核修复：托举叠加、病猴阈值、豁免路径、每日口径与价格区间
6758026 docs(gdd): 修 #10-#20 多轮复核发现的阻塞项并统一 used/病猴/结算口径
f0e7507 docs: 记录 Q1 裁决与提交推送状态
47f24cb chore: 入库 DSGS 工作室框架与本项目初始化产物
### Uncommitted Changes
production/session-logs/.active-state.hash
production/session-logs/session-log.md
---

## Session End: 20261211_131350
### Commits
0278fd9 prototype: 第 2 关树枝机位与双尾分叉（TreeState + 测试）
045cd01 prototype: MonkeyMoon 垂直切片 v0.1（拖拽/承重/断链/归位 + 报告）
7eba3f4 docs(reviews): 记录第 6 轮复核与残余项
e5312ce docs(gdd): 第六轮复核修复：托举叠加、病猴阈值、豁免路径、每日口径与价格区间
6758026 docs(gdd): 修 #10-#20 多轮复核发现的阻塞项并统一 used/病猴/结算口径
f0e7507 docs: 记录 Q1 裁决与提交推送状态
47f24cb chore: 入库 DSGS 工作室框架与本项目初始化产物
### Uncommitted Changes
production/session-logs/.active-state.hash
production/session-logs/.session-end.hash
production/session-logs/session-log.md
---

## Session End: 20261211_135210
### Commits
0278fd9 prototype: 第 2 关树枝机位与双尾分叉（TreeState + 测试）
045cd01 prototype: MonkeyMoon 垂直切片 v0.1（拖拽/承重/断链/归位 + 报告）
7eba3f4 docs(reviews): 记录第 6 轮复核与残余项
e5312ce docs(gdd): 第六轮复核修复：托举叠加、病猴阈值、豁免路径、每日口径与价格区间
6758026 docs(gdd): 修 #10-#20 多轮复核发现的阻塞项并统一 used/病猴/结算口径
f0e7507 docs: 记录 Q1 裁决与提交推送状态
47f24cb chore: 入库 DSGS 工作室框架与本项目初始化产物
### Uncommitted Changes
production/session-logs/.active-state.hash
production/session-logs/.session-end.hash
production/session-logs/session-cost.md
production/session-logs/session-log.md
---

## Session End: 20261211_140103
### Commits
7224bfe prototype: 超重改为照常挂上，窗口内加速下坠后手滑断链
0278fd9 prototype: 第 2 关树枝机位与双尾分叉（TreeState + 测试）
045cd01 prototype: MonkeyMoon 垂直切片 v0.1（拖拽/承重/断链/归位 + 报告）
7eba3f4 docs(reviews): 记录第 6 轮复核与残余项
e5312ce docs(gdd): 第六轮复核修复：托举叠加、病猴阈值、豁免路径、每日口径与价格区间
6758026 docs(gdd): 修 #10-#20 多轮复核发现的阻塞项并统一 used/病猴/结算口径
f0e7507 docs: 记录 Q1 裁决与提交推送状态
47f24cb chore: 入库 DSGS 工作室框架与本项目初始化产物
---

## Session End: 20261211_140205
### Commits
7224bfe prototype: 超重改为照常挂上，窗口内加速下坠后手滑断链
0278fd9 prototype: 第 2 关树枝机位与双尾分叉（TreeState + 测试）
045cd01 prototype: MonkeyMoon 垂直切片 v0.1（拖拽/承重/断链/归位 + 报告）
7eba3f4 docs(reviews): 记录第 6 轮复核与残余项
e5312ce docs(gdd): 第六轮复核修复：托举叠加、病猴阈值、豁免路径、每日口径与价格区间
6758026 docs(gdd): 修 #10-#20 多轮复核发现的阻塞项并统一 used/病猴/结算口径
f0e7507 docs: 记录 Q1 裁决与提交推送状态
47f24cb chore: 入库 DSGS 工作室框架与本项目初始化产物
### Uncommitted Changes
production/session-logs/.session-end.hash
production/session-logs/session-log.md
---

## Session End: 20261211_140658
### Commits
7224bfe prototype: 超重改为照常挂上，窗口内加速下坠后手滑断链
0278fd9 prototype: 第 2 关树枝机位与双尾分叉（TreeState + 测试）
045cd01 prototype: MonkeyMoon 垂直切片 v0.1（拖拽/承重/断链/归位 + 报告）
7eba3f4 docs(reviews): 记录第 6 轮复核与残余项
e5312ce docs(gdd): 第六轮复核修复：托举叠加、病猴阈值、豁免路径、每日口径与价格区间
6758026 docs(gdd): 修 #10-#20 多轮复核发现的阻塞项并统一 used/病猴/结算口径
f0e7507 docs: 记录 Q1 裁决与提交推送状态
47f24cb chore: 入库 DSGS 工作室框架与本项目初始化产物
### Uncommitted Changes
production/session-logs/.session-end.hash
production/session-logs/session-cost.md
production/session-logs/session-log.md
---

## Session End: 20261211_141620
### Commits
d9da896 prototype: 拖动悬停压力预览；docs: 超重改为 OVERLOAD_WARN 非拒绝口径
7224bfe prototype: 超重改为照常挂上，窗口内加速下坠后手滑断链
0278fd9 prototype: 第 2 关树枝机位与双尾分叉（TreeState + 测试）
045cd01 prototype: MonkeyMoon 垂直切片 v0.1（拖拽/承重/断链/归位 + 报告）
7eba3f4 docs(reviews): 记录第 6 轮复核与残余项
e5312ce docs(gdd): 第六轮复核修复：托举叠加、病猴阈值、豁免路径、每日口径与价格区间
6758026 docs(gdd): 修 #10-#20 多轮复核发现的阻塞项并统一 used/病猴/结算口径
f0e7507 docs: 记录 Q1 裁决与提交推送状态
47f24cb chore: 入库 DSGS 工作室框架与本项目初始化产物
---

## Session End: 20261211_141702
### Commits
d9da896 prototype: 拖动悬停压力预览；docs: 超重改为 OVERLOAD_WARN 非拒绝口径
7224bfe prototype: 超重改为照常挂上，窗口内加速下坠后手滑断链
0278fd9 prototype: 第 2 关树枝机位与双尾分叉（TreeState + 测试）
045cd01 prototype: MonkeyMoon 垂直切片 v0.1（拖拽/承重/断链/归位 + 报告）
7eba3f4 docs(reviews): 记录第 6 轮复核与残余项
e5312ce docs(gdd): 第六轮复核修复：托举叠加、病猴阈值、豁免路径、每日口径与价格区间
6758026 docs(gdd): 修 #10-#20 多轮复核发现的阻塞项并统一 used/病猴/结算口径
f0e7507 docs: 记录 Q1 裁决与提交推送状态
47f24cb chore: 入库 DSGS 工作室框架与本项目初始化产物
### Uncommitted Changes
production/session-logs/.session-end.hash
production/session-logs/session-log.md
---

## Session End: 20261211_144442
### Commits
c89c1db fix(prototype): 多临界时断链级联，避免兄弟支越界却无人再判
d9da896 prototype: 拖动悬停压力预览；docs: 超重改为 OVERLOAD_WARN 非拒绝口径
7224bfe prototype: 超重改为照常挂上，窗口内加速下坠后手滑断链
0278fd9 prototype: 第 2 关树枝机位与双尾分叉（TreeState + 测试）
045cd01 prototype: MonkeyMoon 垂直切片 v0.1（拖拽/承重/断链/归位 + 报告）
7eba3f4 docs(reviews): 记录第 6 轮复核与残余项
e5312ce docs(gdd): 第六轮复核修复：托举叠加、病猴阈值、豁免路径、每日口径与价格区间
6758026 docs(gdd): 修 #10-#20 多轮复核发现的阻塞项并统一 used/病猴/结算口径
f0e7507 docs: 记录 Q1 裁决与提交推送状态
47f24cb chore: 入库 DSGS 工作室框架与本项目初始化产物
### Uncommitted Changes
production/session-logs/.session-end.hash
production/session-logs/session-cost.md
production/session-logs/session-log.md
---

## Session End: 20261211_145356
### Commits
e4a02bd prototype: 断链改为先整段下坠再错开打散
c89c1db fix(prototype): 多临界时断链级联，避免兄弟支越界却无人再判
d9da896 prototype: 拖动悬停压力预览；docs: 超重改为 OVERLOAD_WARN 非拒绝口径
7224bfe prototype: 超重改为照常挂上，窗口内加速下坠后手滑断链
0278fd9 prototype: 第 2 关树枝机位与双尾分叉（TreeState + 测试）
045cd01 prototype: MonkeyMoon 垂直切片 v0.1（拖拽/承重/断链/归位 + 报告）
7eba3f4 docs(reviews): 记录第 6 轮复核与残余项
e5312ce docs(gdd): 第六轮复核修复：托举叠加、病猴阈值、豁免路径、每日口径与价格区间
6758026 docs(gdd): 修 #10-#20 多轮复核发现的阻塞项并统一 used/病猴/结算口径
f0e7507 docs: 记录 Q1 裁决与提交推送状态
47f24cb chore: 入库 DSGS 工作室框架与本项目初始化产物
### Uncommitted Changes
production/session-logs/.session-end.hash
production/session-logs/session-cost.md
production/session-logs/session-log.md
---

## Session End: 20261211_145649
### Commits
b36512d prototype: 断链整段同速下落，打散只靠横向漂移与旋转
e4a02bd prototype: 断链改为先整段下坠再错开打散
c89c1db fix(prototype): 多临界时断链级联，避免兄弟支越界却无人再判
d9da896 prototype: 拖动悬停压力预览；docs: 超重改为 OVERLOAD_WARN 非拒绝口径
7224bfe prototype: 超重改为照常挂上，窗口内加速下坠后手滑断链
0278fd9 prototype: 第 2 关树枝机位与双尾分叉（TreeState + 测试）
045cd01 prototype: MonkeyMoon 垂直切片 v0.1（拖拽/承重/断链/归位 + 报告）
7eba3f4 docs(reviews): 记录第 6 轮复核与残余项
e5312ce docs(gdd): 第六轮复核修复：托举叠加、病猴阈值、豁免路径、每日口径与价格区间
6758026 docs(gdd): 修 #10-#20 多轮复核发现的阻塞项并统一 used/病猴/结算口径
f0e7507 docs: 记录 Q1 裁决与提交推送状态
47f24cb chore: 入库 DSGS 工作室框架与本项目初始化产物
### Uncommitted Changes
production/session-logs/.session-end.hash
production/session-logs/session-cost.md
production/session-logs/session-log.md
---

## Session End: 20261211_150517
### Commits
9cfff86 prototype: 手滑按关节整段子树同步下坠
b36512d prototype: 断链整段同速下落，打散只靠横向漂移与旋转
e4a02bd prototype: 断链改为先整段下坠再错开打散
c89c1db fix(prototype): 多临界时断链级联，避免兄弟支越界却无人再判
d9da896 prototype: 拖动悬停压力预览；docs: 超重改为 OVERLOAD_WARN 非拒绝口径
7224bfe prototype: 超重改为照常挂上，窗口内加速下坠后手滑断链
0278fd9 prototype: 第 2 关树枝机位与双尾分叉（TreeState + 测试）
045cd01 prototype: MonkeyMoon 垂直切片 v0.1（拖拽/承重/断链/归位 + 报告）
7eba3f4 docs(reviews): 记录第 6 轮复核与残余项
e5312ce docs(gdd): 第六轮复核修复：托举叠加、病猴阈值、豁免路径、每日口径与价格区间
6758026 docs(gdd): 修 #10-#20 多轮复核发现的阻塞项并统一 used/病猴/结算口径
f0e7507 docs: 记录 Q1 裁决与提交推送状态
47f24cb chore: 入库 DSGS 工作室框架与本项目初始化产物
### Uncommitted Changes
production/session-logs/.session-end.hash
production/session-logs/session-cost.md
production/session-logs/session-log.md
---

## Session End: 20261211_150734
### Commits
1260ee3 prototype: 落水溅水、下沉变慢、水面更明显、失败面板延后到全部入水
9cfff86 prototype: 手滑按关节整段子树同步下坠
b36512d prototype: 断链整段同速下落，打散只靠横向漂移与旋转
e4a02bd prototype: 断链改为先整段下坠再错开打散
c89c1db fix(prototype): 多临界时断链级联，避免兄弟支越界却无人再判
d9da896 prototype: 拖动悬停压力预览；docs: 超重改为 OVERLOAD_WARN 非拒绝口径
7224bfe prototype: 超重改为照常挂上，窗口内加速下坠后手滑断链
0278fd9 prototype: 第 2 关树枝机位与双尾分叉（TreeState + 测试）
045cd01 prototype: MonkeyMoon 垂直切片 v0.1（拖拽/承重/断链/归位 + 报告）
7eba3f4 docs(reviews): 记录第 6 轮复核与残余项
e5312ce docs(gdd): 第六轮复核修复：托举叠加、病猴阈值、豁免路径、每日口径与价格区间
6758026 docs(gdd): 修 #10-#20 多轮复核发现的阻塞项并统一 used/病猴/结算口径
f0e7507 docs: 记录 Q1 裁决与提交推送状态
47f24cb chore: 入库 DSGS 工作室框架与本项目初始化产物
### Uncommitted Changes
production/session-logs/.session-end.hash
production/session-logs/session-cost.md
production/session-logs/session-log.md
---

## Session End: 20261211_151039
### Commits
23b92e2 prototype: 落水不淡出——染色下沉后游回托盘
1260ee3 prototype: 落水溅水、下沉变慢、水面更明显、失败面板延后到全部入水
9cfff86 prototype: 手滑按关节整段子树同步下坠
b36512d prototype: 断链整段同速下落，打散只靠横向漂移与旋转
e4a02bd prototype: 断链改为先整段下坠再错开打散
c89c1db fix(prototype): 多临界时断链级联，避免兄弟支越界却无人再判
d9da896 prototype: 拖动悬停压力预览；docs: 超重改为 OVERLOAD_WARN 非拒绝口径
7224bfe prototype: 超重改为照常挂上，窗口内加速下坠后手滑断链
0278fd9 prototype: 第 2 关树枝机位与双尾分叉（TreeState + 测试）
045cd01 prototype: MonkeyMoon 垂直切片 v0.1（拖拽/承重/断链/归位 + 报告）
7eba3f4 docs(reviews): 记录第 6 轮复核与残余项
e5312ce docs(gdd): 第六轮复核修复：托举叠加、病猴阈值、豁免路径、每日口径与价格区间
6758026 docs(gdd): 修 #10-#20 多轮复核发现的阻塞项并统一 used/病猴/结算口径
f0e7507 docs: 记录 Q1 裁决与提交推送状态
47f24cb chore: 入库 DSGS 工作室框架与本项目初始化产物
### Uncommitted Changes
production/session-logs/.session-end.hash
production/session-logs/session-cost.md
production/session-logs/session-log.md
---

## Session End: 20261211_151644
### Commits
1f20e09 prototype: 水改为半透明覆盖层，进水变色来自遮挡而非直接染色
23b92e2 prototype: 落水不淡出——染色下沉后游回托盘
1260ee3 prototype: 落水溅水、下沉变慢、水面更明显、失败面板延后到全部入水
9cfff86 prototype: 手滑按关节整段子树同步下坠
b36512d prototype: 断链整段同速下落，打散只靠横向漂移与旋转
e4a02bd prototype: 断链改为先整段下坠再错开打散
c89c1db fix(prototype): 多临界时断链级联，避免兄弟支越界却无人再判
d9da896 prototype: 拖动悬停压力预览；docs: 超重改为 OVERLOAD_WARN 非拒绝口径
7224bfe prototype: 超重改为照常挂上，窗口内加速下坠后手滑断链
0278fd9 prototype: 第 2 关树枝机位与双尾分叉（TreeState + 测试）
045cd01 prototype: MonkeyMoon 垂直切片 v0.1（拖拽/承重/断链/归位 + 报告）
7eba3f4 docs(reviews): 记录第 6 轮复核与残余项
e5312ce docs(gdd): 第六轮复核修复：托举叠加、病猴阈值、豁免路径、每日口径与价格区间
6758026 docs(gdd): 修 #10-#20 多轮复核发现的阻塞项并统一 used/病猴/结算口径
f0e7507 docs: 记录 Q1 裁决与提交推送状态
47f24cb chore: 入库 DSGS 工作室框架与本项目初始化产物
### Uncommitted Changes
production/session-logs/.session-end.hash
production/session-logs/session-cost.md
production/session-logs/session-log.md
---

## Session End: 20261211_152028
### Commits
943385c prototype: 月亮改单路径月牙；落水归位错峰逐只浮回
1f20e09 prototype: 水改为半透明覆盖层，进水变色来自遮挡而非直接染色
23b92e2 prototype: 落水不淡出——染色下沉后游回托盘
1260ee3 prototype: 落水溅水、下沉变慢、水面更明显、失败面板延后到全部入水
9cfff86 prototype: 手滑按关节整段子树同步下坠
b36512d prototype: 断链整段同速下落，打散只靠横向漂移与旋转
e4a02bd prototype: 断链改为先整段下坠再错开打散
c89c1db fix(prototype): 多临界时断链级联，避免兄弟支越界却无人再判
d9da896 prototype: 拖动悬停压力预览；docs: 超重改为 OVERLOAD_WARN 非拒绝口径
7224bfe prototype: 超重改为照常挂上，窗口内加速下坠后手滑断链
0278fd9 prototype: 第 2 关树枝机位与双尾分叉（TreeState + 测试）
045cd01 prototype: MonkeyMoon 垂直切片 v0.1（拖拽/承重/断链/归位 + 报告）
7eba3f4 docs(reviews): 记录第 6 轮复核与残余项
e5312ce docs(gdd): 第六轮复核修复：托举叠加、病猴阈值、豁免路径、每日口径与价格区间
6758026 docs(gdd): 修 #10-#20 多轮复核发现的阻塞项并统一 used/病猴/结算口径
f0e7507 docs: 记录 Q1 裁决与提交推送状态
47f24cb chore: 入库 DSGS 工作室框架与本项目初始化产物
### Uncommitted Changes
production/session-logs/.session-end.hash
production/session-logs/session-cost.md
production/session-logs/session-log.md
---

## Session End: 20261211_152907
### Commits
6205b54 prototype: 月亮恢复双圆月牙，挖洞色与背景一致
943385c prototype: 月亮改单路径月牙；落水归位错峰逐只浮回
1f20e09 prototype: 水改为半透明覆盖层，进水变色来自遮挡而非直接染色
23b92e2 prototype: 落水不淡出——染色下沉后游回托盘
1260ee3 prototype: 落水溅水、下沉变慢、水面更明显、失败面板延后到全部入水
9cfff86 prototype: 手滑按关节整段子树同步下坠
b36512d prototype: 断链整段同速下落，打散只靠横向漂移与旋转
e4a02bd prototype: 断链改为先整段下坠再错开打散
c89c1db fix(prototype): 多临界时断链级联，避免兄弟支越界却无人再判
d9da896 prototype: 拖动悬停压力预览；docs: 超重改为 OVERLOAD_WARN 非拒绝口径
7224bfe prototype: 超重改为照常挂上，窗口内加速下坠后手滑断链
0278fd9 prototype: 第 2 关树枝机位与双尾分叉（TreeState + 测试）
045cd01 prototype: MonkeyMoon 垂直切片 v0.1（拖拽/承重/断链/归位 + 报告）
7eba3f4 docs(reviews): 记录第 6 轮复核与残余项
e5312ce docs(gdd): 第六轮复核修复：托举叠加、病猴阈值、豁免路径、每日口径与价格区间
6758026 docs(gdd): 修 #10-#20 多轮复核发现的阻塞项并统一 used/病猴/结算口径
f0e7507 docs: 记录 Q1 裁决与提交推送状态
47f24cb chore: 入库 DSGS 工作室框架与本项目初始化产物
### Uncommitted Changes
production/session-logs/.session-end.hash
production/session-logs/session-cost.md
production/session-logs/session-log.md
---

## Session End: 20261211_154453
### Commits
ab07841 chore: 接入 godot-mcp（运行时桥+画布拉伸设置）
6205b54 prototype: 月亮恢复双圆月牙，挖洞色与背景一致
943385c prototype: 月亮改单路径月牙；落水归位错峰逐只浮回
1f20e09 prototype: 水改为半透明覆盖层，进水变色来自遮挡而非直接染色
23b92e2 prototype: 落水不淡出——染色下沉后游回托盘
1260ee3 prototype: 落水溅水、下沉变慢、水面更明显、失败面板延后到全部入水
9cfff86 prototype: 手滑按关节整段子树同步下坠
b36512d prototype: 断链整段同速下落，打散只靠横向漂移与旋转
e4a02bd prototype: 断链改为先整段下坠再错开打散
c89c1db fix(prototype): 多临界时断链级联，避免兄弟支越界却无人再判
d9da896 prototype: 拖动悬停压力预览；docs: 超重改为 OVERLOAD_WARN 非拒绝口径
7224bfe prototype: 超重改为照常挂上，窗口内加速下坠后手滑断链
0278fd9 prototype: 第 2 关树枝机位与双尾分叉（TreeState + 测试）
045cd01 prototype: MonkeyMoon 垂直切片 v0.1（拖拽/承重/断链/归位 + 报告）
7eba3f4 docs(reviews): 记录第 6 轮复核与残余项
e5312ce docs(gdd): 第六轮复核修复：托举叠加、病猴阈值、豁免路径、每日口径与价格区间
6758026 docs(gdd): 修 #10-#20 多轮复核发现的阻塞项并统一 used/病猴/结算口径
f0e7507 docs: 记录 Q1 裁决与提交推送状态
47f24cb chore: 入库 DSGS 工作室框架与本项目初始化产物
### Uncommitted Changes
production/session-logs/.session-end.hash
production/session-logs/session-cost.md
production/session-logs/session-log.md
---

## Session End: 20261211_160229
### Commits
c9e0db7 fix(prototype): 手滑下坠改为平滑收敛，窗口结束不再瞬移回原位
ab07841 chore: 接入 godot-mcp（运行时桥+画布拉伸设置）
6205b54 prototype: 月亮恢复双圆月牙，挖洞色与背景一致
943385c prototype: 月亮改单路径月牙；落水归位错峰逐只浮回
1f20e09 prototype: 水改为半透明覆盖层，进水变色来自遮挡而非直接染色
23b92e2 prototype: 落水不淡出——染色下沉后游回托盘
1260ee3 prototype: 落水溅水、下沉变慢、水面更明显、失败面板延后到全部入水
9cfff86 prototype: 手滑按关节整段子树同步下坠
b36512d prototype: 断链整段同速下落，打散只靠横向漂移与旋转
e4a02bd prototype: 断链改为先整段下坠再错开打散
c89c1db fix(prototype): 多临界时断链级联，避免兄弟支越界却无人再判
d9da896 prototype: 拖动悬停压力预览；docs: 超重改为 OVERLOAD_WARN 非拒绝口径
7224bfe prototype: 超重改为照常挂上，窗口内加速下坠后手滑断链
0278fd9 prototype: 第 2 关树枝机位与双尾分叉（TreeState + 测试）
045cd01 prototype: MonkeyMoon 垂直切片 v0.1（拖拽/承重/断链/归位 + 报告）
7eba3f4 docs(reviews): 记录第 6 轮复核与残余项
e5312ce docs(gdd): 第六轮复核修复：托举叠加、病猴阈值、豁免路径、每日口径与价格区间
6758026 docs(gdd): 修 #10-#20 多轮复核发现的阻塞项并统一 used/病猴/结算口径
f0e7507 docs: 记录 Q1 裁决与提交推送状态
47f24cb chore: 入库 DSGS 工作室框架与本项目初始化产物
### Uncommitted Changes
production/session-logs/.session-end.hash
production/session-logs/session-cost.md
production/session-logs/session-log.md
---

## Session End: 20261211_161303
### Commits
0360468 fix(prototype): 断链改为从根向下取首个超限关节，下方整树一次带走
c9e0db7 fix(prototype): 手滑下坠改为平滑收敛，窗口结束不再瞬移回原位
ab07841 chore: 接入 godot-mcp（运行时桥+画布拉伸设置）
6205b54 prototype: 月亮恢复双圆月牙，挖洞色与背景一致
943385c prototype: 月亮改单路径月牙；落水归位错峰逐只浮回
1f20e09 prototype: 水改为半透明覆盖层，进水变色来自遮挡而非直接染色
23b92e2 prototype: 落水不淡出——染色下沉后游回托盘
1260ee3 prototype: 落水溅水、下沉变慢、水面更明显、失败面板延后到全部入水
9cfff86 prototype: 手滑按关节整段子树同步下坠
b36512d prototype: 断链整段同速下落，打散只靠横向漂移与旋转
e4a02bd prototype: 断链改为先整段下坠再错开打散
c89c1db fix(prototype): 多临界时断链级联，避免兄弟支越界却无人再判
d9da896 prototype: 拖动悬停压力预览；docs: 超重改为 OVERLOAD_WARN 非拒绝口径
7224bfe prototype: 超重改为照常挂上，窗口内加速下坠后手滑断链
0278fd9 prototype: 第 2 关树枝机位与双尾分叉（TreeState + 测试）
045cd01 prototype: MonkeyMoon 垂直切片 v0.1（拖拽/承重/断链/归位 + 报告）
7eba3f4 docs(reviews): 记录第 6 轮复核与残余项
e5312ce docs(gdd): 第六轮复核修复：托举叠加、病猴阈值、豁免路径、每日口径与价格区间
6758026 docs(gdd): 修 #10-#20 多轮复核发现的阻塞项并统一 used/病猴/结算口径
f0e7507 docs: 记录 Q1 裁决与提交推送状态
47f24cb chore: 入库 DSGS 工作室框架与本项目初始化产物
### Uncommitted Changes
production/session-logs/.session-end.hash
production/session-logs/session-cost.md
production/session-logs/session-log.md
---

## Session End: 20261211_161638
### Commits
d4501ca fix(prototype): 整串坠落改为匀速直线，队形不再被拉开
0360468 fix(prototype): 断链改为从根向下取首个超限关节，下方整树一次带走
c9e0db7 fix(prototype): 手滑下坠改为平滑收敛，窗口结束不再瞬移回原位
ab07841 chore: 接入 godot-mcp（运行时桥+画布拉伸设置）
6205b54 prototype: 月亮恢复双圆月牙，挖洞色与背景一致
943385c prototype: 月亮改单路径月牙；落水归位错峰逐只浮回
1f20e09 prototype: 水改为半透明覆盖层，进水变色来自遮挡而非直接染色
23b92e2 prototype: 落水不淡出——染色下沉后游回托盘
1260ee3 prototype: 落水溅水、下沉变慢、水面更明显、失败面板延后到全部入水
9cfff86 prototype: 手滑按关节整段子树同步下坠
b36512d prototype: 断链整段同速下落，打散只靠横向漂移与旋转
e4a02bd prototype: 断链改为先整段下坠再错开打散
c89c1db fix(prototype): 多临界时断链级联，避免兄弟支越界却无人再判
d9da896 prototype: 拖动悬停压力预览；docs: 超重改为 OVERLOAD_WARN 非拒绝口径
7224bfe prototype: 超重改为照常挂上，窗口内加速下坠后手滑断链
0278fd9 prototype: 第 2 关树枝机位与双尾分叉（TreeState + 测试）
045cd01 prototype: MonkeyMoon 垂直切片 v0.1（拖拽/承重/断链/归位 + 报告）
7eba3f4 docs(reviews): 记录第 6 轮复核与残余项
e5312ce docs(gdd): 第六轮复核修复：托举叠加、病猴阈值、豁免路径、每日口径与价格区间
6758026 docs(gdd): 修 #10-#20 多轮复核发现的阻塞项并统一 used/病猴/结算口径
f0e7507 docs: 记录 Q1 裁决与提交推送状态
47f24cb chore: 入库 DSGS 工作室框架与本项目初始化产物
### Uncommitted Changes
production/session-logs/.session-end.hash
production/session-logs/session-cost.md
production/session-logs/session-log.md
---

## Session End: 20261211_161934
### Commits
cce70dd fix(prototype): 整串下落改为真正的自由落体
d4501ca fix(prototype): 整串坠落改为匀速直线，队形不再被拉开
0360468 fix(prototype): 断链改为从根向下取首个超限关节，下方整树一次带走
c9e0db7 fix(prototype): 手滑下坠改为平滑收敛，窗口结束不再瞬移回原位
ab07841 chore: 接入 godot-mcp（运行时桥+画布拉伸设置）
6205b54 prototype: 月亮恢复双圆月牙，挖洞色与背景一致
943385c prototype: 月亮改单路径月牙；落水归位错峰逐只浮回
1f20e09 prototype: 水改为半透明覆盖层，进水变色来自遮挡而非直接染色
23b92e2 prototype: 落水不淡出——染色下沉后游回托盘
1260ee3 prototype: 落水溅水、下沉变慢、水面更明显、失败面板延后到全部入水
9cfff86 prototype: 手滑按关节整段子树同步下坠
b36512d prototype: 断链整段同速下落，打散只靠横向漂移与旋转
e4a02bd prototype: 断链改为先整段下坠再错开打散
c89c1db fix(prototype): 多临界时断链级联，避免兄弟支越界却无人再判
d9da896 prototype: 拖动悬停压力预览；docs: 超重改为 OVERLOAD_WARN 非拒绝口径
7224bfe prototype: 超重改为照常挂上，窗口内加速下坠后手滑断链
0278fd9 prototype: 第 2 关树枝机位与双尾分叉（TreeState + 测试）
045cd01 prototype: MonkeyMoon 垂直切片 v0.1（拖拽/承重/断链/归位 + 报告）
7eba3f4 docs(reviews): 记录第 6 轮复核与残余项
e5312ce docs(gdd): 第六轮复核修复：托举叠加、病猴阈值、豁免路径、每日口径与价格区间
6758026 docs(gdd): 修 #10-#20 多轮复核发现的阻塞项并统一 used/病猴/结算口径
f0e7507 docs: 记录 Q1 裁决与提交推送状态
47f24cb chore: 入库 DSGS 工作室框架与本项目初始化产物
### Uncommitted Changes
production/session-logs/.session-end.hash
production/session-logs/session-cost.md
production/session-logs/session-log.md
---

## Session End: 20261211_162629
### Commits
c6d806b fix(prototype): 回收同样按距离匀速，错峰收窄
cce70dd fix(prototype): 整串下落改为真正的自由落体
d4501ca fix(prototype): 整串坠落改为匀速直线，队形不再被拉开
0360468 fix(prototype): 断链改为从根向下取首个超限关节，下方整树一次带走
c9e0db7 fix(prototype): 手滑下坠改为平滑收敛，窗口结束不再瞬移回原位
ab07841 chore: 接入 godot-mcp（运行时桥+画布拉伸设置）
6205b54 prototype: 月亮恢复双圆月牙，挖洞色与背景一致
943385c prototype: 月亮改单路径月牙；落水归位错峰逐只浮回
1f20e09 prototype: 水改为半透明覆盖层，进水变色来自遮挡而非直接染色
23b92e2 prototype: 落水不淡出——染色下沉后游回托盘
1260ee3 prototype: 落水溅水、下沉变慢、水面更明显、失败面板延后到全部入水
9cfff86 prototype: 手滑按关节整段子树同步下坠
b36512d prototype: 断链整段同速下落，打散只靠横向漂移与旋转
e4a02bd prototype: 断链改为先整段下坠再错开打散
c89c1db fix(prototype): 多临界时断链级联，避免兄弟支越界却无人再判
d9da896 prototype: 拖动悬停压力预览；docs: 超重改为 OVERLOAD_WARN 非拒绝口径
7224bfe prototype: 超重改为照常挂上，窗口内加速下坠后手滑断链
0278fd9 prototype: 第 2 关树枝机位与双尾分叉（TreeState + 测试）
045cd01 prototype: MonkeyMoon 垂直切片 v0.1（拖拽/承重/断链/归位 + 报告）
7eba3f4 docs(reviews): 记录第 6 轮复核与残余项
e5312ce docs(gdd): 第六轮复核修复：托举叠加、病猴阈值、豁免路径、每日口径与价格区间
6758026 docs(gdd): 修 #10-#20 多轮复核发现的阻塞项并统一 used/病猴/结算口径
f0e7507 docs: 记录 Q1 裁决与提交推送状态
47f24cb chore: 入库 DSGS 工作室框架与本项目初始化产物
### Uncommitted Changes
production/session-logs/.session-end.hash
production/session-logs/session-cost.md
production/session-logs/session-log.md
---

## Session End: 20261211_163531
### Commits
b0f2d88 feat(prototype): 新增低头看湖的伪俯视构图预览
c6d806b fix(prototype): 回收同样按距离匀速，错峰收窄
cce70dd fix(prototype): 整串下落改为真正的自由落体
d4501ca fix(prototype): 整串坠落改为匀速直线，队形不再被拉开
0360468 fix(prototype): 断链改为从根向下取首个超限关节，下方整树一次带走
c9e0db7 fix(prototype): 手滑下坠改为平滑收敛，窗口结束不再瞬移回原位
ab07841 chore: 接入 godot-mcp（运行时桥+画布拉伸设置）
6205b54 prototype: 月亮恢复双圆月牙，挖洞色与背景一致
943385c prototype: 月亮改单路径月牙；落水归位错峰逐只浮回
1f20e09 prototype: 水改为半透明覆盖层，进水变色来自遮挡而非直接染色
23b92e2 prototype: 落水不淡出——染色下沉后游回托盘
1260ee3 prototype: 落水溅水、下沉变慢、水面更明显、失败面板延后到全部入水
9cfff86 prototype: 手滑按关节整段子树同步下坠
b36512d prototype: 断链整段同速下落，打散只靠横向漂移与旋转
e4a02bd prototype: 断链改为先整段下坠再错开打散
c89c1db fix(prototype): 多临界时断链级联，避免兄弟支越界却无人再判
d9da896 prototype: 拖动悬停压力预览；docs: 超重改为 OVERLOAD_WARN 非拒绝口径
7224bfe prototype: 超重改为照常挂上，窗口内加速下坠后手滑断链
0278fd9 prototype: 第 2 关树枝机位与双尾分叉（TreeState + 测试）
045cd01 prototype: MonkeyMoon 垂直切片 v0.1（拖拽/承重/断链/归位 + 报告）
7eba3f4 docs(reviews): 记录第 6 轮复核与残余项
e5312ce docs(gdd): 第六轮复核修复：托举叠加、病猴阈值、豁免路径、每日口径与价格区间
6758026 docs(gdd): 修 #10-#20 多轮复核发现的阻塞项并统一 used/病猴/结算口径
f0e7507 docs: 记录 Q1 裁决与提交推送状态
47f24cb chore: 入库 DSGS 工作室框架与本项目初始化产物
### Uncommitted Changes
production/session-logs/.session-end.hash
production/session-logs/session-cost.md
production/session-logs/session-log.md
---

## Session End: 20261211_165306
### Commits
d3dbc66 feat(prototype): 豆包 Seedream 生成场景图，并接入预览验证
b0f2d88 feat(prototype): 新增低头看湖的伪俯视构图预览
c6d806b fix(prototype): 回收同样按距离匀速，错峰收窄
cce70dd fix(prototype): 整串下落改为真正的自由落体
d4501ca fix(prototype): 整串坠落改为匀速直线，队形不再被拉开
0360468 fix(prototype): 断链改为从根向下取首个超限关节，下方整树一次带走
c9e0db7 fix(prototype): 手滑下坠改为平滑收敛，窗口结束不再瞬移回原位
ab07841 chore: 接入 godot-mcp（运行时桥+画布拉伸设置）
6205b54 prototype: 月亮恢复双圆月牙，挖洞色与背景一致
943385c prototype: 月亮改单路径月牙；落水归位错峰逐只浮回
1f20e09 prototype: 水改为半透明覆盖层，进水变色来自遮挡而非直接染色
23b92e2 prototype: 落水不淡出——染色下沉后游回托盘
1260ee3 prototype: 落水溅水、下沉变慢、水面更明显、失败面板延后到全部入水
9cfff86 prototype: 手滑按关节整段子树同步下坠
b36512d prototype: 断链整段同速下落，打散只靠横向漂移与旋转
e4a02bd prototype: 断链改为先整段下坠再错开打散
c89c1db fix(prototype): 多临界时断链级联，避免兄弟支越界却无人再判
d9da896 prototype: 拖动悬停压力预览；docs: 超重改为 OVERLOAD_WARN 非拒绝口径
7224bfe prototype: 超重改为照常挂上，窗口内加速下坠后手滑断链
0278fd9 prototype: 第 2 关树枝机位与双尾分叉（TreeState + 测试）
045cd01 prototype: MonkeyMoon 垂直切片 v0.1（拖拽/承重/断链/归位 + 报告）
7eba3f4 docs(reviews): 记录第 6 轮复核与残余项
e5312ce docs(gdd): 第六轮复核修复：托举叠加、病猴阈值、豁免路径、每日口径与价格区间
6758026 docs(gdd): 修 #10-#20 多轮复核发现的阻塞项并统一 used/病猴/结算口径
f0e7507 docs: 记录 Q1 裁决与提交推送状态
47f24cb chore: 入库 DSGS 工作室框架与本项目初始化产物
### Uncommitted Changes
production/session-logs/.session-end.hash
production/session-logs/session-cost.md
production/session-logs/session-log.md
---

## Session End: 20261211_165709
### Commits
a1df944 feat(preview): 追加三张卡通风格测试图
d3dbc66 feat(prototype): 豆包 Seedream 生成场景图，并接入预览验证
b0f2d88 feat(prototype): 新增低头看湖的伪俯视构图预览
c6d806b fix(prototype): 回收同样按距离匀速，错峰收窄
cce70dd fix(prototype): 整串下落改为真正的自由落体
d4501ca fix(prototype): 整串坠落改为匀速直线，队形不再被拉开
0360468 fix(prototype): 断链改为从根向下取首个超限关节，下方整树一次带走
c9e0db7 fix(prototype): 手滑下坠改为平滑收敛，窗口结束不再瞬移回原位
ab07841 chore: 接入 godot-mcp（运行时桥+画布拉伸设置）
6205b54 prototype: 月亮恢复双圆月牙，挖洞色与背景一致
943385c prototype: 月亮改单路径月牙；落水归位错峰逐只浮回
1f20e09 prototype: 水改为半透明覆盖层，进水变色来自遮挡而非直接染色
23b92e2 prototype: 落水不淡出——染色下沉后游回托盘
1260ee3 prototype: 落水溅水、下沉变慢、水面更明显、失败面板延后到全部入水
9cfff86 prototype: 手滑按关节整段子树同步下坠
b36512d prototype: 断链整段同速下落，打散只靠横向漂移与旋转
e4a02bd prototype: 断链改为先整段下坠再错开打散
c89c1db fix(prototype): 多临界时断链级联，避免兄弟支越界却无人再判
d9da896 prototype: 拖动悬停压力预览；docs: 超重改为 OVERLOAD_WARN 非拒绝口径
7224bfe prototype: 超重改为照常挂上，窗口内加速下坠后手滑断链
0278fd9 prototype: 第 2 关树枝机位与双尾分叉（TreeState + 测试）
045cd01 prototype: MonkeyMoon 垂直切片 v0.1（拖拽/承重/断链/归位 + 报告）
7eba3f4 docs(reviews): 记录第 6 轮复核与残余项
e5312ce docs(gdd): 第六轮复核修复：托举叠加、病猴阈值、豁免路径、每日口径与价格区间
6758026 docs(gdd): 修 #10-#20 多轮复核发现的阻塞项并统一 used/病猴/结算口径
f0e7507 docs: 记录 Q1 裁决与提交推送状态
47f24cb chore: 入库 DSGS 工作室框架与本项目初始化产物
### Uncommitted Changes
production/session-logs/.session-end.hash
production/session-logs/session-cost.md
production/session-logs/session-log.md
---

## Session End: 20261211_170632
### Commits
78b599a feat(preview): L 型岸线构图三版测试图
a1df944 feat(preview): 追加三张卡通风格测试图
d3dbc66 feat(prototype): 豆包 Seedream 生成场景图，并接入预览验证
b0f2d88 feat(prototype): 新增低头看湖的伪俯视构图预览
c6d806b fix(prototype): 回收同样按距离匀速，错峰收窄
cce70dd fix(prototype): 整串下落改为真正的自由落体
d4501ca fix(prototype): 整串坠落改为匀速直线，队形不再被拉开
0360468 fix(prototype): 断链改为从根向下取首个超限关节，下方整树一次带走
c9e0db7 fix(prototype): 手滑下坠改为平滑收敛，窗口结束不再瞬移回原位
ab07841 chore: 接入 godot-mcp（运行时桥+画布拉伸设置）
6205b54 prototype: 月亮恢复双圆月牙，挖洞色与背景一致
943385c prototype: 月亮改单路径月牙；落水归位错峰逐只浮回
1f20e09 prototype: 水改为半透明覆盖层，进水变色来自遮挡而非直接染色
23b92e2 prototype: 落水不淡出——染色下沉后游回托盘
1260ee3 prototype: 落水溅水、下沉变慢、水面更明显、失败面板延后到全部入水
9cfff86 prototype: 手滑按关节整段子树同步下坠
b36512d prototype: 断链整段同速下落，打散只靠横向漂移与旋转
e4a02bd prototype: 断链改为先整段下坠再错开打散
c89c1db fix(prototype): 多临界时断链级联，避免兄弟支越界却无人再判
d9da896 prototype: 拖动悬停压力预览；docs: 超重改为 OVERLOAD_WARN 非拒绝口径
7224bfe prototype: 超重改为照常挂上，窗口内加速下坠后手滑断链
0278fd9 prototype: 第 2 关树枝机位与双尾分叉（TreeState + 测试）
045cd01 prototype: MonkeyMoon 垂直切片 v0.1（拖拽/承重/断链/归位 + 报告）
7eba3f4 docs(reviews): 记录第 6 轮复核与残余项
e5312ce docs(gdd): 第六轮复核修复：托举叠加、病猴阈值、豁免路径、每日口径与价格区间
6758026 docs(gdd): 修 #10-#20 多轮复核发现的阻塞项并统一 used/病猴/结算口径
### Uncommitted Changes
production/session-logs/.session-end.hash
production/session-logs/session-cost.md
production/session-logs/session-log.md
---

## Session End: 20261211_171257
### Commits
1cd32c0 feat(preview): 按标注调整——树枝抬高、岸线圆滑、保留沙滩
78b599a feat(preview): L 型岸线构图三版测试图
a1df944 feat(preview): 追加三张卡通风格测试图
d3dbc66 feat(prototype): 豆包 Seedream 生成场景图，并接入预览验证
b0f2d88 feat(prototype): 新增低头看湖的伪俯视构图预览
c6d806b fix(prototype): 回收同样按距离匀速，错峰收窄
cce70dd fix(prototype): 整串下落改为真正的自由落体
d4501ca fix(prototype): 整串坠落改为匀速直线，队形不再被拉开
0360468 fix(prototype): 断链改为从根向下取首个超限关节，下方整树一次带走
c9e0db7 fix(prototype): 手滑下坠改为平滑收敛，窗口结束不再瞬移回原位
ab07841 chore: 接入 godot-mcp（运行时桥+画布拉伸设置）
6205b54 prototype: 月亮恢复双圆月牙，挖洞色与背景一致
943385c prototype: 月亮改单路径月牙；落水归位错峰逐只浮回
1f20e09 prototype: 水改为半透明覆盖层，进水变色来自遮挡而非直接染色
23b92e2 prototype: 落水不淡出——染色下沉后游回托盘
1260ee3 prototype: 落水溅水、下沉变慢、水面更明显、失败面板延后到全部入水
9cfff86 prototype: 手滑按关节整段子树同步下坠
b36512d prototype: 断链整段同速下落，打散只靠横向漂移与旋转
e4a02bd prototype: 断链改为先整段下坠再错开打散
c89c1db fix(prototype): 多临界时断链级联，避免兄弟支越界却无人再判
d9da896 prototype: 拖动悬停压力预览；docs: 超重改为 OVERLOAD_WARN 非拒绝口径
7224bfe prototype: 超重改为照常挂上，窗口内加速下坠后手滑断链
0278fd9 prototype: 第 2 关树枝机位与双尾分叉（TreeState + 测试）
045cd01 prototype: MonkeyMoon 垂直切片 v0.1（拖拽/承重/断链/归位 + 报告）
7eba3f4 docs(reviews): 记录第 6 轮复核与残余项
e5312ce docs(gdd): 第六轮复核修复：托举叠加、病猴阈值、豁免路径、每日口径与价格区间
6758026 docs(gdd): 修 #10-#20 多轮复核发现的阻塞项并统一 used/病猴/结算口径
### Uncommitted Changes
production/session-logs/.session-end.hash
production/session-logs/session-cost.md
production/session-logs/session-log.md
---

## Session End: 20261211_172804
### Commits
1cd32c0 feat(preview): 按标注调整——树枝抬高、岸线圆滑、保留沙滩
78b599a feat(preview): L 型岸线构图三版测试图
a1df944 feat(preview): 追加三张卡通风格测试图
d3dbc66 feat(prototype): 豆包 Seedream 生成场景图，并接入预览验证
b0f2d88 feat(prototype): 新增低头看湖的伪俯视构图预览
c6d806b fix(prototype): 回收同样按距离匀速，错峰收窄
cce70dd fix(prototype): 整串下落改为真正的自由落体
d4501ca fix(prototype): 整串坠落改为匀速直线，队形不再被拉开
0360468 fix(prototype): 断链改为从根向下取首个超限关节，下方整树一次带走
c9e0db7 fix(prototype): 手滑下坠改为平滑收敛，窗口结束不再瞬移回原位
ab07841 chore: 接入 godot-mcp（运行时桥+画布拉伸设置）
6205b54 prototype: 月亮恢复双圆月牙，挖洞色与背景一致
943385c prototype: 月亮改单路径月牙；落水归位错峰逐只浮回
1f20e09 prototype: 水改为半透明覆盖层，进水变色来自遮挡而非直接染色
23b92e2 prototype: 落水不淡出——染色下沉后游回托盘
1260ee3 prototype: 落水溅水、下沉变慢、水面更明显、失败面板延后到全部入水
9cfff86 prototype: 手滑按关节整段子树同步下坠
b36512d prototype: 断链整段同速下落，打散只靠横向漂移与旋转
e4a02bd prototype: 断链改为先整段下坠再错开打散
c89c1db fix(prototype): 多临界时断链级联，避免兄弟支越界却无人再判
d9da896 prototype: 拖动悬停压力预览；docs: 超重改为 OVERLOAD_WARN 非拒绝口径
7224bfe prototype: 超重改为照常挂上，窗口内加速下坠后手滑断链
0278fd9 prototype: 第 2 关树枝机位与双尾分叉（TreeState + 测试）
045cd01 prototype: MonkeyMoon 垂直切片 v0.1（拖拽/承重/断链/归位 + 报告）
7eba3f4 docs(reviews): 记录第 6 轮复核与残余项
e5312ce docs(gdd): 第六轮复核修复：托举叠加、病猴阈值、豁免路径、每日口径与价格区间
6758026 docs(gdd): 修 #10-#20 多轮复核发现的阻塞项并统一 used/病猴/结算口径
### Uncommitted Changes
production/session-logs/.session-end.hash
production/session-logs/session-cost.md
production/session-logs/session-log.md
prototypes/monkeymoon-vertical-slice/core/tree_state.gd
prototypes/monkeymoon-vertical-slice/main/main2.gd
---

## Session End: 20261211_173428
### Commits
f4cd63f chore: 提交原型/生成图/3D 尝试，补环境说明书与 Godot MCP 安装脚本
1cd32c0 feat(preview): 按标注调整——树枝抬高、岸线圆滑、保留沙滩
78b599a feat(preview): L 型岸线构图三版测试图
a1df944 feat(preview): 追加三张卡通风格测试图
d3dbc66 feat(prototype): 豆包 Seedream 生成场景图，并接入预览验证
b0f2d88 feat(prototype): 新增低头看湖的伪俯视构图预览
c6d806b fix(prototype): 回收同样按距离匀速，错峰收窄
cce70dd fix(prototype): 整串下落改为真正的自由落体
d4501ca fix(prototype): 整串坠落改为匀速直线，队形不再被拉开
0360468 fix(prototype): 断链改为从根向下取首个超限关节，下方整树一次带走
c9e0db7 fix(prototype): 手滑下坠改为平滑收敛，窗口结束不再瞬移回原位
ab07841 chore: 接入 godot-mcp（运行时桥+画布拉伸设置）
6205b54 prototype: 月亮恢复双圆月牙，挖洞色与背景一致
943385c prototype: 月亮改单路径月牙；落水归位错峰逐只浮回
1f20e09 prototype: 水改为半透明覆盖层，进水变色来自遮挡而非直接染色
23b92e2 prototype: 落水不淡出——染色下沉后游回托盘
1260ee3 prototype: 落水溅水、下沉变慢、水面更明显、失败面板延后到全部入水
9cfff86 prototype: 手滑按关节整段子树同步下坠
b36512d prototype: 断链整段同速下落，打散只靠横向漂移与旋转
e4a02bd prototype: 断链改为先整段下坠再错开打散
c89c1db fix(prototype): 多临界时断链级联，避免兄弟支越界却无人再判
d9da896 prototype: 拖动悬停压力预览；docs: 超重改为 OVERLOAD_WARN 非拒绝口径
7224bfe prototype: 超重改为照常挂上，窗口内加速下坠后手滑断链
0278fd9 prototype: 第 2 关树枝机位与双尾分叉（TreeState + 测试）
045cd01 prototype: MonkeyMoon 垂直切片 v0.1（拖拽/承重/断链/归位 + 报告）
7eba3f4 docs(reviews): 记录第 6 轮复核与残余项
e5312ce docs(gdd): 第六轮复核修复：托举叠加、病猴阈值、豁免路径、每日口径与价格区间
6758026 docs(gdd): 修 #10-#20 多轮复核发现的阻塞项并统一 used/病猴/结算口径
---

## Session End: 20261214_104516
### Commits
2494f37 feat(prototype): 代码场景跑通全流程（拖拽→悬挂→超载断链→归位→重开）
---

## Session End: 20261214_105515
### Commits
a753849 feat(prototype): 分叉连线、病猴/诱饵提示、星级结算
2494f37 feat(prototype): 代码场景跑通全流程（拖拽→悬挂→超载断链→归位→重开）
---

## Archived Session State: 20261214_105557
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
- **现状**：`cu` 显示 disconnected —— 该插件 spawn `/Applications/KimiCU.app/Contents/MacOS/kimi-cu mcp`，而 KimiCU.app 尚未安装。
- **下一步（用户已选 [A]）**：从 kimi.com 装 KimiCU.app（本机 Apple Silicon / macOS 26.7.3 满足），登录后开「辅助功能」「屏幕录制」并保持运行；然后重启 DSH 或新开会话让 MCP 重连，实测 `mcp__cu__list_apps` → Godot 窗口后台点/拖是否不抢光标。不适用则回退方案 A：删两处 `warp_mouse`。
- **小坑**：`~/.npm` 有 root 属主缓存文件，`npm view/install` 报 EPERM（需 `sudo chown -R 501:20 ~/.npm`）；GitHub 仓库 `dshapp/dsh-kimi-computer-use` 404（npm 包可正常装）。

---

## Session End: 20261214_105557
### Commits
a753849 feat(prototype): 分叉连线、病猴/诱饵提示、星级结算
2494f37 feat(prototype): 代码场景跑通全流程（拖拽→悬挂→超载断链→归位→重开）
### Uncommitted Changes
production/session-logs/.active-state.hash
production/session-logs/.session-end.hash
production/session-logs/session-log.md
production/session-state/active.md
---

## Session End: 20261214_105846
### Commits
26b6e92 feat(prototype): 第二关分叉枝 + 关卡切换 + 病猴/诱饵按关配置
a753849 feat(prototype): 分叉连线、病猴/诱饵提示、星级结算
2494f37 feat(prototype): 代码场景跑通全流程（拖拽→悬挂→超载断链→归位→重开）
---

## Session End: 20261214_110148
### Commits
26b6e92 feat(prototype): 第二关分叉枝 + 关卡切换 + 病猴/诱饵按关配置
a753849 feat(prototype): 分叉连线、病猴/诱饵提示、星级结算
2494f37 feat(prototype): 代码场景跑通全流程（拖拽→悬挂→超载断链→归位→重开）
### Uncommitted Changes
production/session-logs/.session-end.hash
production/session-logs/session-log.md
---

## Session End: 20261214_110610
### Commits
717843f feat(prototype): 第三关 + 结算三星弹出 + 下一关按钮样式
26b6e92 feat(prototype): 第二关分叉枝 + 关卡切换 + 病猴/诱饵按关配置
a753849 feat(prototype): 分叉连线、病猴/诱饵提示、星级结算
2494f37 feat(prototype): 代码场景跑通全流程（拖拽→悬挂→超载断链→归位→重开）
---

## Session End: 20261214_111001
### Commits
29354f1 feat(prototype): 够月判胜最小验证
717843f feat(prototype): 第三关 + 结算三星弹出 + 下一关按钮样式
26b6e92 feat(prototype): 第二关分叉枝 + 关卡切换 + 病猴/诱饵按关配置
a753849 feat(prototype): 分叉连线、病猴/诱饵提示、星级结算
2494f37 feat(prototype): 代码场景跑通全流程（拖拽→悬挂→超载断链→归位→重开）
---

## Session End: 20261214_111454
### Commits
b098de5 feat(prototype): 够月判定按 F1/F2 锚点公式实现
29354f1 feat(prototype): 够月判胜最小验证
717843f feat(prototype): 第三关 + 结算三星弹出 + 下一关按钮样式
26b6e92 feat(prototype): 第二关分叉枝 + 关卡切换 + 病猴/诱饵按关配置
a753849 feat(prototype): 分叉连线、病猴/诱饵提示、星级结算
2494f37 feat(prototype): 代码场景跑通全流程（拖拽→悬挂→超载断链→归位→重开）
---

## Session End: 20261214_111643
### Commits
c7bf98c feat(prototype): 尾巴锚点表 + 双尾判定点
b098de5 feat(prototype): 够月判定按 F1/F2 锚点公式实现
29354f1 feat(prototype): 够月判胜最小验证
717843f feat(prototype): 第三关 + 结算三星弹出 + 下一关按钮样式
26b6e92 feat(prototype): 第二关分叉枝 + 关卡切换 + 病猴/诱饵按关配置
a753849 feat(prototype): 分叉连线、病猴/诱饵提示、星级结算
2494f37 feat(prototype): 代码场景跑通全流程（拖拽→悬挂→超载断链→归位→重开）
---

## Session End: 20261214_111913
### Commits
abf6a1d feat(prototype): 手锚点 + 叶子末端锚点集合 + F3 排序
c7bf98c feat(prototype): 尾巴锚点表 + 双尾判定点
b098de5 feat(prototype): 够月判定按 F1/F2 锚点公式实现
29354f1 feat(prototype): 够月判胜最小验证
717843f feat(prototype): 第三关 + 结算三星弹出 + 下一关按钮样式
26b6e92 feat(prototype): 第二关分叉枝 + 关卡切换 + 病猴/诱饵按关配置
a753849 feat(prototype): 分叉连线、病猴/诱饵提示、星级结算
2494f37 feat(prototype): 代码场景跑通全流程（拖拽→悬挂→超载断链→归位→重开）
---

## Archived Session State: 20261214_112051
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

---

## Session End: 20261214_112051
### Commits
abf6a1d feat(prototype): 手锚点 + 叶子末端锚点集合 + F3 排序
c7bf98c feat(prototype): 尾巴锚点表 + 双尾判定点
b098de5 feat(prototype): 够月判定按 F1/F2 锚点公式实现
29354f1 feat(prototype): 够月判胜最小验证
717843f feat(prototype): 第三关 + 结算三星弹出 + 下一关按钮样式
26b6e92 feat(prototype): 第二关分叉枝 + 关卡切换 + 病猴/诱饵按关配置
a753849 feat(prototype): 分叉连线、病猴/诱饵提示、星级结算
2494f37 feat(prototype): 代码场景跑通全流程（拖拽→悬挂→超载断链→归位→重开）
### Uncommitted Changes
production/session-logs/.active-state.hash
production/session-logs/.session-end.hash
production/session-logs/session-log.md
production/session-state/active.md
---

## Session End: 20261214_112327
### Commits
8c26a6d feat(prototype): 判胜冻结 + 命中锚点记录 + 分叉测试重写
abf6a1d feat(prototype): 手锚点 + 叶子末端锚点集合 + F3 排序
c7bf98c feat(prototype): 尾巴锚点表 + 双尾判定点
b098de5 feat(prototype): 够月判定按 F1/F2 锚点公式实现
29354f1 feat(prototype): 够月判胜最小验证
717843f feat(prototype): 第三关 + 结算三星弹出 + 下一关按钮样式
26b6e92 feat(prototype): 第二关分叉枝 + 关卡切换 + 病猴/诱饵按关配置
a753849 feat(prototype): 分叉连线、病猴/诱饵提示、星级结算
2494f37 feat(prototype): 代码场景跑通全流程（拖拽→悬挂→超载断链→归位→重开）
---

## Session End: 20261214_112942
### Commits
8c26a6d feat(prototype): 判胜冻结 + 命中锚点记录 + 分叉测试重写
abf6a1d feat(prototype): 手锚点 + 叶子末端锚点集合 + F3 排序
c7bf98c feat(prototype): 尾巴锚点表 + 双尾判定点
b098de5 feat(prototype): 够月判定按 F1/F2 锚点公式实现
29354f1 feat(prototype): 够月判胜最小验证
717843f feat(prototype): 第三关 + 结算三星弹出 + 下一关按钮样式
26b6e92 feat(prototype): 第二关分叉枝 + 关卡切换 + 病猴/诱饵按关配置
a753849 feat(prototype): 分叉连线、病猴/诱饵提示、星级结算
2494f37 feat(prototype): 代码场景跑通全流程（拖拽→悬挂→超载断链→归位→重开）
### Uncommitted Changes
production/session-logs/.session-end.hash
production/session-logs/session-log.md
---

## Session End: 20261214_114505
### Commits
8322451 prototype(monkey-shapes): 多锚点拼块猴玩具原型
8c26a6d feat(prototype): 判胜冻结 + 命中锚点记录 + 分叉测试重写
abf6a1d feat(prototype): 手锚点 + 叶子末端锚点集合 + F3 排序
c7bf98c feat(prototype): 尾巴锚点表 + 双尾判定点
b098de5 feat(prototype): 够月判定按 F1/F2 锚点公式实现
29354f1 feat(prototype): 够月判胜最小验证
717843f feat(prototype): 第三关 + 结算三星弹出 + 下一关按钮样式
26b6e92 feat(prototype): 第二关分叉枝 + 关卡切换 + 病猴/诱饵按关配置
a753849 feat(prototype): 分叉连线、病猴/诱饵提示、星级结算
2494f37 feat(prototype): 代码场景跑通全流程（拖拽→悬挂→超载断链→归位→重开）
---

## Session End: 20261214_115132
### Commits
1ce5ba9 prototype(monkey-shapes): 吸附高亮 + 重叠拒绝 + 过载掰弯
8322451 prototype(monkey-shapes): 多锚点拼块猴玩具原型
8c26a6d feat(prototype): 判胜冻结 + 命中锚点记录 + 分叉测试重写
abf6a1d feat(prototype): 手锚点 + 叶子末端锚点集合 + F3 排序
c7bf98c feat(prototype): 尾巴锚点表 + 双尾判定点
b098de5 feat(prototype): 够月判定按 F1/F2 锚点公式实现
29354f1 feat(prototype): 够月判胜最小验证
717843f feat(prototype): 第三关 + 结算三星弹出 + 下一关按钮样式
26b6e92 feat(prototype): 第二关分叉枝 + 关卡切换 + 病猴/诱饵按关配置
a753849 feat(prototype): 分叉连线、病猴/诱饵提示、星级结算
2494f37 feat(prototype): 代码场景跑通全流程（拖拽→悬挂→超载断链→归位→重开）
---

## Session End: 20261214_131411
### Commits
c4b401e prototype(monkey-shapes): 加受重力
1ce5ba9 prototype(monkey-shapes): 吸附高亮 + 重叠拒绝 + 过载掰弯
8322451 prototype(monkey-shapes): 多锚点拼块猴玩具原型
8c26a6d feat(prototype): 判胜冻结 + 命中锚点记录 + 分叉测试重写
abf6a1d feat(prototype): 手锚点 + 叶子末端锚点集合 + F3 排序
c7bf98c feat(prototype): 尾巴锚点表 + 双尾判定点
b098de5 feat(prototype): 够月判定按 F1/F2 锚点公式实现
29354f1 feat(prototype): 够月判胜最小验证
717843f feat(prototype): 第三关 + 结算三星弹出 + 下一关按钮样式
26b6e92 feat(prototype): 第二关分叉枝 + 关卡切换 + 病猴/诱饵按关配置
a753849 feat(prototype): 分叉连线、病猴/诱饵提示、星级结算
2494f37 feat(prototype): 代码场景跑通全流程（拖拽→悬挂→超载断链→归位→重开）
---

## Session End: 20261214_131628
### Commits
5931079 prototype(monkey-shapes): 悬挂改为质心力矩钟摆
c4b401e prototype(monkey-shapes): 加受重力
1ce5ba9 prototype(monkey-shapes): 吸附高亮 + 重叠拒绝 + 过载掰弯
8322451 prototype(monkey-shapes): 多锚点拼块猴玩具原型
8c26a6d feat(prototype): 判胜冻结 + 命中锚点记录 + 分叉测试重写
abf6a1d feat(prototype): 手锚点 + 叶子末端锚点集合 + F3 排序
c7bf98c feat(prototype): 尾巴锚点表 + 双尾判定点
b098de5 feat(prototype): 够月判定按 F1/F2 锚点公式实现
29354f1 feat(prototype): 够月判胜最小验证
717843f feat(prototype): 第三关 + 结算三星弹出 + 下一关按钮样式
26b6e92 feat(prototype): 第二关分叉枝 + 关卡切换 + 病猴/诱饵按关配置
a753849 feat(prototype): 分叉连线、病猴/诱饵提示、星级结算
2494f37 feat(prototype): 代码场景跑通全流程（拖拽→悬挂→超载断链→归位→重开）
---

## Session End: 20261215_090438
### Commits
ed75ccf fix(monkey-shapes): 用 canvas 坐标取鼠标，修复 540 窗口下挂不上
---

## Session End: 20261215_091952
### Commits
904254e fix(monkey-shapes): 开局不落、整块丢上枝也能挂
ed75ccf fix(monkey-shapes): 用 canvas 坐标取鼠标，修复 540 窗口下挂不上
---

## Session End: 20261215_092843
### Commits
af0bf55 feat(monkey-shapes): 改用真物理刚体 + PinJoint2D 关节
904254e fix(monkey-shapes): 开局不落、整块丢上枝也能挂
ed75ccf fix(monkey-shapes): 用 canvas 坐标取鼠标，修复 540 窗口下挂不上
---

## Session End: 20261215_093115
### Commits
e4315f2 fix(monkey-shapes): 关节两端保持碰撞，防止穿模
af0bf55 feat(monkey-shapes): 改用真物理刚体 + PinJoint2D 关节
904254e fix(monkey-shapes): 开局不落、整块丢上枝也能挂
ed75ccf fix(monkey-shapes): 用 canvas 坐标取鼠标，修复 540 窗口下挂不上
---

## Session End: 20261215_094018
### Commits
b584bda chore(monkey-shapes): 文案同步 80px
25a4568 chore(monkey-shapes): 单位格 80px，五块完整放进托盘
27fb769 fix(monkey-shapes): has_meta 替代 get_meta 默认值，避免报错
3f66771 feat(monkey-shapes): 猴块改为单位方格拼成（俄罗斯方块式）
e4315f2 fix(monkey-shapes): 关节两端保持碰撞，防止穿模
af0bf55 feat(monkey-shapes): 改用真物理刚体 + PinJoint2D 关节
904254e fix(monkey-shapes): 开局不落、整块丢上枝也能挂
ed75ccf fix(monkey-shapes): 用 canvas 坐标取鼠标，修复 540 窗口下挂不上
---

## Session End: 20261215_094252
### Commits
d8149a9 fix(monkey-shapes): 去掉同色不能连的规则，任意挂点可互连
b584bda chore(monkey-shapes): 文案同步 80px
25a4568 chore(monkey-shapes): 单位格 80px，五块完整放进托盘
27fb769 fix(monkey-shapes): has_meta 替代 get_meta 默认值，避免报错
3f66771 feat(monkey-shapes): 猴块改为单位方格拼成（俄罗斯方块式）
e4315f2 fix(monkey-shapes): 关节两端保持碰撞，防止穿模
af0bf55 feat(monkey-shapes): 改用真物理刚体 + PinJoint2D 关节
904254e fix(monkey-shapes): 开局不落、整块丢上枝也能挂
ed75ccf fix(monkey-shapes): 用 canvas 坐标取鼠标，修复 540 窗口下挂不上
---

## Session End: 20261215_095410
### Commits
22f699f fix(monkey-shapes): 加阻尼 + 120Hz 物理，缓解挂上抖动
d8149a9 fix(monkey-shapes): 去掉同色不能连的规则，任意挂点可互连
b584bda chore(monkey-shapes): 文案同步 80px
25a4568 chore(monkey-shapes): 单位格 80px，五块完整放进托盘
27fb769 fix(monkey-shapes): has_meta 替代 get_meta 默认值，避免报错
3f66771 feat(monkey-shapes): 猴块改为单位方格拼成（俄罗斯方块式）
e4315f2 fix(monkey-shapes): 关节两端保持碰撞，防止穿模
af0bf55 feat(monkey-shapes): 改用真物理刚体 + PinJoint2D 关节
904254e fix(monkey-shapes): 开局不落、整块丢上枝也能挂
ed75ccf fix(monkey-shapes): 用 canvas 坐标取鼠标，修复 540 窗口下挂不上
---

## Session End: 20261215_095517
### Commits
fc5f6ec fix(monkey-shapes): 挂点带法线，仅允许面对面连接
22f699f fix(monkey-shapes): 加阻尼 + 120Hz 物理，缓解挂上抖动
d8149a9 fix(monkey-shapes): 去掉同色不能连的规则，任意挂点可互连
b584bda chore(monkey-shapes): 文案同步 80px
25a4568 chore(monkey-shapes): 单位格 80px，五块完整放进托盘
27fb769 fix(monkey-shapes): has_meta 替代 get_meta 默认值，避免报错
3f66771 feat(monkey-shapes): 猴块改为单位方格拼成（俄罗斯方块式）
e4315f2 fix(monkey-shapes): 关节两端保持碰撞，防止穿模
af0bf55 feat(monkey-shapes): 改用真物理刚体 + PinJoint2D 关节
904254e fix(monkey-shapes): 开局不落、整块丢上枝也能挂
ed75ccf fix(monkey-shapes): 用 canvas 坐标取鼠标，修复 540 窗口下挂不上
---

## Session End: 20261215_095708
### Commits
fc5f6ec fix(monkey-shapes): 挂点带法线，仅允许面对面连接
22f699f fix(monkey-shapes): 加阻尼 + 120Hz 物理，缓解挂上抖动
d8149a9 fix(monkey-shapes): 去掉同色不能连的规则，任意挂点可互连
b584bda chore(monkey-shapes): 文案同步 80px
25a4568 chore(monkey-shapes): 单位格 80px，五块完整放进托盘
27fb769 fix(monkey-shapes): has_meta 替代 get_meta 默认值，避免报错
3f66771 feat(monkey-shapes): 猴块改为单位方格拼成（俄罗斯方块式）
e4315f2 fix(monkey-shapes): 关节两端保持碰撞，防止穿模
af0bf55 feat(monkey-shapes): 改用真物理刚体 + PinJoint2D 关节
904254e fix(monkey-shapes): 开局不落、整块丢上枝也能挂
ed75ccf fix(monkey-shapes): 用 canvas 坐标取鼠标，修复 540 窗口下挂不上
### Uncommitted Changes
production/session-logs/.session-end.hash
production/session-logs/session-log.md
---

## Session End: 20261215_100833
### Commits
e6fb087 feat(monkey-shapes): 虚拟杆网受力染色与抖动
fc5f6ec fix(monkey-shapes): 挂点带法线，仅允许面对面连接
22f699f fix(monkey-shapes): 加阻尼 + 120Hz 物理，缓解挂上抖动
d8149a9 fix(monkey-shapes): 去掉同色不能连的规则，任意挂点可互连
b584bda chore(monkey-shapes): 文案同步 80px
25a4568 chore(monkey-shapes): 单位格 80px，五块完整放进托盘
27fb769 fix(monkey-shapes): has_meta 替代 get_meta 默认值，避免报错
3f66771 feat(monkey-shapes): 猴块改为单位方格拼成（俄罗斯方块式）
e4315f2 fix(monkey-shapes): 关节两端保持碰撞，防止穿模
af0bf55 feat(monkey-shapes): 改用真物理刚体 + PinJoint2D 关节
904254e fix(monkey-shapes): 开局不落、整块丢上枝也能挂
ed75ccf fix(monkey-shapes): 用 canvas 坐标取鼠标，修复 540 窗口下挂不上
---

## Session End: 20261215_101109
### Commits
2f063ef feat(monkey-shapes): D 键杆网调试视图（纯绘制）
e6fb087 feat(monkey-shapes): 虚拟杆网受力染色与抖动
fc5f6ec fix(monkey-shapes): 挂点带法线，仅允许面对面连接
22f699f fix(monkey-shapes): 加阻尼 + 120Hz 物理，缓解挂上抖动
d8149a9 fix(monkey-shapes): 去掉同色不能连的规则，任意挂点可互连
b584bda chore(monkey-shapes): 文案同步 80px
25a4568 chore(monkey-shapes): 单位格 80px，五块完整放进托盘
27fb769 fix(monkey-shapes): has_meta 替代 get_meta 默认值，避免报错
3f66771 feat(monkey-shapes): 猴块改为单位方格拼成（俄罗斯方块式）
e4315f2 fix(monkey-shapes): 关节两端保持碰撞，防止穿模
af0bf55 feat(monkey-shapes): 改用真物理刚体 + PinJoint2D 关节
904254e fix(monkey-shapes): 开局不落、整块丢上枝也能挂
ed75ccf fix(monkey-shapes): 用 canvas 坐标取鼠标，修复 540 窗口下挂不上
---

## Session End: 20261215_101417
### Commits
2f063ef feat(monkey-shapes): D 键杆网调试视图（纯绘制）
e6fb087 feat(monkey-shapes): 虚拟杆网受力染色与抖动
fc5f6ec fix(monkey-shapes): 挂点带法线，仅允许面对面连接
22f699f fix(monkey-shapes): 加阻尼 + 120Hz 物理，缓解挂上抖动
d8149a9 fix(monkey-shapes): 去掉同色不能连的规则，任意挂点可互连
b584bda chore(monkey-shapes): 文案同步 80px
25a4568 chore(monkey-shapes): 单位格 80px，五块完整放进托盘
27fb769 fix(monkey-shapes): has_meta 替代 get_meta 默认值，避免报错
3f66771 feat(monkey-shapes): 猴块改为单位方格拼成（俄罗斯方块式）
e4315f2 fix(monkey-shapes): 关节两端保持碰撞，防止穿模
af0bf55 feat(monkey-shapes): 改用真物理刚体 + PinJoint2D 关节
904254e fix(monkey-shapes): 开局不落、整块丢上枝也能挂
ed75ccf fix(monkey-shapes): 用 canvas 坐标取鼠标，修复 540 窗口下挂不上
### Uncommitted Changes
production/session-logs/.session-end.hash
production/session-logs/session-log.md
---

## Session End: 20261215_101825
### Commits
8e05e62 fix(monkey-shapes): 受力改为树形静力学，加负载必须更红
2f063ef feat(monkey-shapes): D 键杆网调试视图（纯绘制）
e6fb087 feat(monkey-shapes): 虚拟杆网受力染色与抖动
fc5f6ec fix(monkey-shapes): 挂点带法线，仅允许面对面连接
22f699f fix(monkey-shapes): 加阻尼 + 120Hz 物理，缓解挂上抖动
d8149a9 fix(monkey-shapes): 去掉同色不能连的规则，任意挂点可互连
b584bda chore(monkey-shapes): 文案同步 80px
25a4568 chore(monkey-shapes): 单位格 80px，五块完整放进托盘
27fb769 fix(monkey-shapes): has_meta 替代 get_meta 默认值，避免报错
3f66771 feat(monkey-shapes): 猴块改为单位方格拼成（俄罗斯方块式）
e4315f2 fix(monkey-shapes): 关节两端保持碰撞，防止穿模
af0bf55 feat(monkey-shapes): 改用真物理刚体 + PinJoint2D 关节
904254e fix(monkey-shapes): 开局不落、整块丢上枝也能挂
ed75ccf fix(monkey-shapes): 用 canvas 坐标取鼠标，修复 540 窗口下挂不上
---

## Session End: 20261215_102557
### Commits
fb06536 feat(monkey-shapes): 塔吊式框架视图，挂点并入框架
8e05e62 fix(monkey-shapes): 受力改为树形静力学，加负载必须更红
2f063ef feat(monkey-shapes): D 键杆网调试视图（纯绘制）
e6fb087 feat(monkey-shapes): 虚拟杆网受力染色与抖动
fc5f6ec fix(monkey-shapes): 挂点带法线，仅允许面对面连接
22f699f fix(monkey-shapes): 加阻尼 + 120Hz 物理，缓解挂上抖动
d8149a9 fix(monkey-shapes): 去掉同色不能连的规则，任意挂点可互连
b584bda chore(monkey-shapes): 文案同步 80px
25a4568 chore(monkey-shapes): 单位格 80px，五块完整放进托盘
27fb769 fix(monkey-shapes): has_meta 替代 get_meta 默认值，避免报错
3f66771 feat(monkey-shapes): 猴块改为单位方格拼成（俄罗斯方块式）
e4315f2 fix(monkey-shapes): 关节两端保持碰撞，防止穿模
af0bf55 feat(monkey-shapes): 改用真物理刚体 + PinJoint2D 关节
904254e fix(monkey-shapes): 开局不落、整块丢上枝也能挂
ed75ccf fix(monkey-shapes): 用 canvas 坐标取鼠标，修复 540 窗口下挂不上
---

## Session End: 20261215_105053
### Commits
fb06536 feat(monkey-shapes): 塔吊式框架视图，挂点并入框架
8e05e62 fix(monkey-shapes): 受力改为树形静力学，加负载必须更红
2f063ef feat(monkey-shapes): D 键杆网调试视图（纯绘制）
e6fb087 feat(monkey-shapes): 虚拟杆网受力染色与抖动
fc5f6ec fix(monkey-shapes): 挂点带法线，仅允许面对面连接
22f699f fix(monkey-shapes): 加阻尼 + 120Hz 物理，缓解挂上抖动
d8149a9 fix(monkey-shapes): 去掉同色不能连的规则，任意挂点可互连
b584bda chore(monkey-shapes): 文案同步 80px
25a4568 chore(monkey-shapes): 单位格 80px，五块完整放进托盘
27fb769 fix(monkey-shapes): has_meta 替代 get_meta 默认值，避免报错
3f66771 feat(monkey-shapes): 猴块改为单位方格拼成（俄罗斯方块式）
e4315f2 fix(monkey-shapes): 关节两端保持碰撞，防止穿模
af0bf55 feat(monkey-shapes): 改用真物理刚体 + PinJoint2D 关节
904254e fix(monkey-shapes): 开局不落、整块丢上枝也能挂
ed75ccf fix(monkey-shapes): 用 canvas 坐标取鼠标，修复 540 窗口下挂不上
### Uncommitted Changes
production/session-logs/.session-end.hash
production/session-logs/session-log.md
---

## Session End: 20261215_105458
### Commits
f95a4f8 feat(monkey-frame): PBD 软框架原型
fb06536 feat(monkey-shapes): 塔吊式框架视图，挂点并入框架
8e05e62 fix(monkey-shapes): 受力改为树形静力学，加负载必须更红
2f063ef feat(monkey-shapes): D 键杆网调试视图（纯绘制）
e6fb087 feat(monkey-shapes): 虚拟杆网受力染色与抖动
fc5f6ec fix(monkey-shapes): 挂点带法线，仅允许面对面连接
22f699f fix(monkey-shapes): 加阻尼 + 120Hz 物理，缓解挂上抖动
d8149a9 fix(monkey-shapes): 去掉同色不能连的规则，任意挂点可互连
b584bda chore(monkey-shapes): 文案同步 80px
25a4568 chore(monkey-shapes): 单位格 80px，五块完整放进托盘
27fb769 fix(monkey-shapes): has_meta 替代 get_meta 默认值，避免报错
3f66771 feat(monkey-shapes): 猴块改为单位方格拼成（俄罗斯方块式）
e4315f2 fix(monkey-shapes): 关节两端保持碰撞，防止穿模
af0bf55 feat(monkey-shapes): 改用真物理刚体 + PinJoint2D 关节
904254e fix(monkey-shapes): 开局不落、整块丢上枝也能挂
ed75ccf fix(monkey-shapes): 用 canvas 坐标取鼠标，修复 540 窗口下挂不上
---

## Session End: 20261215_105557
### Commits
f95a4f8 feat(monkey-frame): PBD 软框架原型
fb06536 feat(monkey-shapes): 塔吊式框架视图，挂点并入框架
8e05e62 fix(monkey-shapes): 受力改为树形静力学，加负载必须更红
2f063ef feat(monkey-shapes): D 键杆网调试视图（纯绘制）
e6fb087 feat(monkey-shapes): 虚拟杆网受力染色与抖动
fc5f6ec fix(monkey-shapes): 挂点带法线，仅允许面对面连接
22f699f fix(monkey-shapes): 加阻尼 + 120Hz 物理，缓解挂上抖动
d8149a9 fix(monkey-shapes): 去掉同色不能连的规则，任意挂点可互连
b584bda chore(monkey-shapes): 文案同步 80px
25a4568 chore(monkey-shapes): 单位格 80px，五块完整放进托盘
27fb769 fix(monkey-shapes): has_meta 替代 get_meta 默认值，避免报错
3f66771 feat(monkey-shapes): 猴块改为单位方格拼成（俄罗斯方块式）
e4315f2 fix(monkey-shapes): 关节两端保持碰撞，防止穿模
af0bf55 feat(monkey-shapes): 改用真物理刚体 + PinJoint2D 关节
904254e fix(monkey-shapes): 开局不落、整块丢上枝也能挂
ed75ccf fix(monkey-shapes): 用 canvas 坐标取鼠标，修复 540 窗口下挂不上
### Uncommitted Changes
production/session-logs/.session-end.hash
production/session-logs/session-log.md
---

## Session End: 20261215_110157
### Commits
f2a2ae4 feat(monkey-frame): 第二块 L 用吊耳对接挂到 T 下
f95a4f8 feat(monkey-frame): PBD 软框架原型
fb06536 feat(monkey-shapes): 塔吊式框架视图，挂点并入框架
8e05e62 fix(monkey-shapes): 受力改为树形静力学，加负载必须更红
2f063ef feat(monkey-shapes): D 键杆网调试视图（纯绘制）
e6fb087 feat(monkey-shapes): 虚拟杆网受力染色与抖动
fc5f6ec fix(monkey-shapes): 挂点带法线，仅允许面对面连接
22f699f fix(monkey-shapes): 加阻尼 + 120Hz 物理，缓解挂上抖动
d8149a9 fix(monkey-shapes): 去掉同色不能连的规则，任意挂点可互连
b584bda chore(monkey-shapes): 文案同步 80px
25a4568 chore(monkey-shapes): 单位格 80px，五块完整放进托盘
27fb769 fix(monkey-shapes): has_meta 替代 get_meta 默认值，避免报错
3f66771 feat(monkey-shapes): 猴块改为单位方格拼成（俄罗斯方块式）
e4315f2 fix(monkey-shapes): 关节两端保持碰撞，防止穿模
af0bf55 feat(monkey-shapes): 改用真物理刚体 + PinJoint2D 关节
904254e fix(monkey-shapes): 开局不落、整块丢上枝也能挂
ed75ccf fix(monkey-shapes): 用 canvas 坐标取鼠标，修复 540 窗口下挂不上
---

## Session End: 20261215_110504
### Commits
1ef4a21 feat(monkey-frame): 框架密度加倍，挂点落回格点
f2a2ae4 feat(monkey-frame): 第二块 L 用吊耳对接挂到 T 下
f95a4f8 feat(monkey-frame): PBD 软框架原型
fb06536 feat(monkey-shapes): 塔吊式框架视图，挂点并入框架
8e05e62 fix(monkey-shapes): 受力改为树形静力学，加负载必须更红
2f063ef feat(monkey-shapes): D 键杆网调试视图（纯绘制）
e6fb087 feat(monkey-shapes): 虚拟杆网受力染色与抖动
fc5f6ec fix(monkey-shapes): 挂点带法线，仅允许面对面连接
22f699f fix(monkey-shapes): 加阻尼 + 120Hz 物理，缓解挂上抖动
d8149a9 fix(monkey-shapes): 去掉同色不能连的规则，任意挂点可互连
b584bda chore(monkey-shapes): 文案同步 80px
25a4568 chore(monkey-shapes): 单位格 80px，五块完整放进托盘
27fb769 fix(monkey-shapes): has_meta 替代 get_meta 默认值，避免报错
3f66771 feat(monkey-shapes): 猴块改为单位方格拼成（俄罗斯方块式）
e4315f2 fix(monkey-shapes): 关节两端保持碰撞，防止穿模
af0bf55 feat(monkey-shapes): 改用真物理刚体 + PinJoint2D 关节
904254e fix(monkey-shapes): 开局不落、整块丢上枝也能挂
ed75ccf fix(monkey-shapes): 用 canvas 坐标取鼠标，修复 540 窗口下挂不上
---

## Session End: 20261215_110908
### Commits
b5c970c feat(monkey-frame): 只在挂点附近加密，外侧保持 1x1
1ef4a21 feat(monkey-frame): 框架密度加倍，挂点落回格点
f2a2ae4 feat(monkey-frame): 第二块 L 用吊耳对接挂到 T 下
f95a4f8 feat(monkey-frame): PBD 软框架原型
fb06536 feat(monkey-shapes): 塔吊式框架视图，挂点并入框架
8e05e62 fix(monkey-shapes): 受力改为树形静力学，加负载必须更红
2f063ef feat(monkey-shapes): D 键杆网调试视图（纯绘制）
e6fb087 feat(monkey-shapes): 虚拟杆网受力染色与抖动
fc5f6ec fix(monkey-shapes): 挂点带法线，仅允许面对面连接
22f699f fix(monkey-shapes): 加阻尼 + 120Hz 物理，缓解挂上抖动
d8149a9 fix(monkey-shapes): 去掉同色不能连的规则，任意挂点可互连
b584bda chore(monkey-shapes): 文案同步 80px
25a4568 chore(monkey-shapes): 单位格 80px，五块完整放进托盘
27fb769 fix(monkey-shapes): has_meta 替代 get_meta 默认值，避免报错
3f66771 feat(monkey-shapes): 猴块改为单位方格拼成（俄罗斯方块式）
e4315f2 fix(monkey-shapes): 关节两端保持碰撞，防止穿模
af0bf55 feat(monkey-shapes): 改用真物理刚体 + PinJoint2D 关节
904254e fix(monkey-shapes): 开局不落、整块丢上枝也能挂
ed75ccf fix(monkey-shapes): 用 canvas 坐标取鼠标，修复 540 窗口下挂不上
---

## Session End: 20261215_111047
### Commits
a9fe634 feat(monkey-frame): LOD 密度与范围可调
b5c970c feat(monkey-frame): 只在挂点附近加密，外侧保持 1x1
1ef4a21 feat(monkey-frame): 框架密度加倍，挂点落回格点
f2a2ae4 feat(monkey-frame): 第二块 L 用吊耳对接挂到 T 下
f95a4f8 feat(monkey-frame): PBD 软框架原型
fb06536 feat(monkey-shapes): 塔吊式框架视图，挂点并入框架
8e05e62 fix(monkey-shapes): 受力改为树形静力学，加负载必须更红
2f063ef feat(monkey-shapes): D 键杆网调试视图（纯绘制）
e6fb087 feat(monkey-shapes): 虚拟杆网受力染色与抖动
fc5f6ec fix(monkey-shapes): 挂点带法线，仅允许面对面连接
22f699f fix(monkey-shapes): 加阻尼 + 120Hz 物理，缓解挂上抖动
d8149a9 fix(monkey-shapes): 去掉同色不能连的规则，任意挂点可互连
b584bda chore(monkey-shapes): 文案同步 80px
25a4568 chore(monkey-shapes): 单位格 80px，五块完整放进托盘
27fb769 fix(monkey-shapes): has_meta 替代 get_meta 默认值，避免报错
3f66771 feat(monkey-shapes): 猴块改为单位方格拼成（俄罗斯方块式）
e4315f2 fix(monkey-shapes): 关节两端保持碰撞，防止穿模
af0bf55 feat(monkey-shapes): 改用真物理刚体 + PinJoint2D 关节
904254e fix(monkey-shapes): 开局不落、整块丢上枝也能挂
ed75ccf fix(monkey-shapes): 用 canvas 坐标取鼠标，修复 540 窗口下挂不上
---

## Session End: 20261215_111149
### Commits
6d1daf9 feat(monkey-frame): 密度连续可调，去掉固定 2x/环数
a9fe634 feat(monkey-frame): LOD 密度与范围可调
b5c970c feat(monkey-frame): 只在挂点附近加密，外侧保持 1x1
1ef4a21 feat(monkey-frame): 框架密度加倍，挂点落回格点
f2a2ae4 feat(monkey-frame): 第二块 L 用吊耳对接挂到 T 下
f95a4f8 feat(monkey-frame): PBD 软框架原型
fb06536 feat(monkey-shapes): 塔吊式框架视图，挂点并入框架
8e05e62 fix(monkey-shapes): 受力改为树形静力学，加负载必须更红
2f063ef feat(monkey-shapes): D 键杆网调试视图（纯绘制）
e6fb087 feat(monkey-shapes): 虚拟杆网受力染色与抖动
fc5f6ec fix(monkey-shapes): 挂点带法线，仅允许面对面连接
22f699f fix(monkey-shapes): 加阻尼 + 120Hz 物理，缓解挂上抖动
d8149a9 fix(monkey-shapes): 去掉同色不能连的规则，任意挂点可互连
b584bda chore(monkey-shapes): 文案同步 80px
25a4568 chore(monkey-shapes): 单位格 80px，五块完整放进托盘
27fb769 fix(monkey-shapes): has_meta 替代 get_meta 默认值，避免报错
3f66771 feat(monkey-shapes): 猴块改为单位方格拼成（俄罗斯方块式）
e4315f2 fix(monkey-shapes): 关节两端保持碰撞，防止穿模
af0bf55 feat(monkey-shapes): 改用真物理刚体 + PinJoint2D 关节
904254e fix(monkey-shapes): 开局不落、整块丢上枝也能挂
ed75ccf fix(monkey-shapes): 用 canvas 坐标取鼠标，修复 540 窗口下挂不上
---

## Session End: 20261215_111429
### Commits
5b0147c fix(monkey-frame): 密度限定 2 的幂，交界统一共形拆杆
6d1daf9 feat(monkey-frame): 密度连续可调，去掉固定 2x/环数
a9fe634 feat(monkey-frame): LOD 密度与范围可调
b5c970c feat(monkey-frame): 只在挂点附近加密，外侧保持 1x1
1ef4a21 feat(monkey-frame): 框架密度加倍，挂点落回格点
f2a2ae4 feat(monkey-frame): 第二块 L 用吊耳对接挂到 T 下
f95a4f8 feat(monkey-frame): PBD 软框架原型
fb06536 feat(monkey-shapes): 塔吊式框架视图，挂点并入框架
8e05e62 fix(monkey-shapes): 受力改为树形静力学，加负载必须更红
2f063ef feat(monkey-shapes): D 键杆网调试视图（纯绘制）
e6fb087 feat(monkey-shapes): 虚拟杆网受力染色与抖动
fc5f6ec fix(monkey-shapes): 挂点带法线，仅允许面对面连接
22f699f fix(monkey-shapes): 加阻尼 + 120Hz 物理，缓解挂上抖动
d8149a9 fix(monkey-shapes): 去掉同色不能连的规则，任意挂点可互连
b584bda chore(monkey-shapes): 文案同步 80px
25a4568 chore(monkey-shapes): 单位格 80px，五块完整放进托盘
27fb769 fix(monkey-shapes): has_meta 替代 get_meta 默认值，避免报错
3f66771 feat(monkey-shapes): 猴块改为单位方格拼成（俄罗斯方块式）
e4315f2 fix(monkey-shapes): 关节两端保持碰撞，防止穿模
af0bf55 feat(monkey-shapes): 改用真物理刚体 + PinJoint2D 关节
904254e fix(monkey-shapes): 开局不落、整块丢上枝也能挂
ed75ccf fix(monkey-shapes): 用 canvas 坐标取鼠标，修复 540 窗口下挂不上
---

## Session End: 20261215_111854
### Commits
6746276 fix(monkey-frame): 衰减半径改整数圈（按本级格单位），交界连通性断言
5b0147c fix(monkey-frame): 密度限定 2 的幂，交界统一共形拆杆
6d1daf9 feat(monkey-frame): 密度连续可调，去掉固定 2x/环数
a9fe634 feat(monkey-frame): LOD 密度与范围可调
b5c970c feat(monkey-frame): 只在挂点附近加密，外侧保持 1x1
1ef4a21 feat(monkey-frame): 框架密度加倍，挂点落回格点
f2a2ae4 feat(monkey-frame): 第二块 L 用吊耳对接挂到 T 下
f95a4f8 feat(monkey-frame): PBD 软框架原型
fb06536 feat(monkey-shapes): 塔吊式框架视图，挂点并入框架
8e05e62 fix(monkey-shapes): 受力改为树形静力学，加负载必须更红
2f063ef feat(monkey-shapes): D 键杆网调试视图（纯绘制）
e6fb087 feat(monkey-shapes): 虚拟杆网受力染色与抖动
fc5f6ec fix(monkey-shapes): 挂点带法线，仅允许面对面连接
22f699f fix(monkey-shapes): 加阻尼 + 120Hz 物理，缓解挂上抖动
d8149a9 fix(monkey-shapes): 去掉同色不能连的规则，任意挂点可互连
b584bda chore(monkey-shapes): 文案同步 80px
25a4568 chore(monkey-shapes): 单位格 80px，五块完整放进托盘
27fb769 fix(monkey-shapes): has_meta 替代 get_meta 默认值，避免报错
3f66771 feat(monkey-shapes): 猴块改为单位方格拼成（俄罗斯方块式）
e4315f2 fix(monkey-shapes): 关节两端保持碰撞，防止穿模
af0bf55 feat(monkey-shapes): 改用真物理刚体 + PinJoint2D 关节
904254e fix(monkey-shapes): 开局不落、整块丢上枝也能挂
ed75ccf fix(monkey-shapes): 用 canvas 坐标取鼠标，修复 540 窗口下挂不上
---

## Session End: 20261215_112421
### Commits
e1525a8 feat(monkey-frame): 高低密度交界加三角过渡斜撑
6746276 fix(monkey-frame): 衰减半径改整数圈（按本级格单位），交界连通性断言
5b0147c fix(monkey-frame): 密度限定 2 的幂，交界统一共形拆杆
6d1daf9 feat(monkey-frame): 密度连续可调，去掉固定 2x/环数
a9fe634 feat(monkey-frame): LOD 密度与范围可调
b5c970c feat(monkey-frame): 只在挂点附近加密，外侧保持 1x1
1ef4a21 feat(monkey-frame): 框架密度加倍，挂点落回格点
f2a2ae4 feat(monkey-frame): 第二块 L 用吊耳对接挂到 T 下
f95a4f8 feat(monkey-frame): PBD 软框架原型
fb06536 feat(monkey-shapes): 塔吊式框架视图，挂点并入框架
8e05e62 fix(monkey-shapes): 受力改为树形静力学，加负载必须更红
2f063ef feat(monkey-shapes): D 键杆网调试视图（纯绘制）
e6fb087 feat(monkey-shapes): 虚拟杆网受力染色与抖动
fc5f6ec fix(monkey-shapes): 挂点带法线，仅允许面对面连接
22f699f fix(monkey-shapes): 加阻尼 + 120Hz 物理，缓解挂上抖动
d8149a9 fix(monkey-shapes): 去掉同色不能连的规则，任意挂点可互连
b584bda chore(monkey-shapes): 文案同步 80px
25a4568 chore(monkey-shapes): 单位格 80px，五块完整放进托盘
27fb769 fix(monkey-shapes): has_meta 替代 get_meta 默认值，避免报错
3f66771 feat(monkey-shapes): 猴块改为单位方格拼成（俄罗斯方块式）
e4315f2 fix(monkey-shapes): 关节两端保持碰撞，防止穿模
af0bf55 feat(monkey-shapes): 改用真物理刚体 + PinJoint2D 关节
904254e fix(monkey-shapes): 开局不落、整块丢上枝也能挂
ed75ccf fix(monkey-shapes): 用 canvas 坐标取鼠标，修复 540 窗口下挂不上
---

## Session End: 20261215_112604
### Commits
7b614ac fix(monkey-frame): 过渡只连粗格四角
e1525a8 feat(monkey-frame): 高低密度交界加三角过渡斜撑
6746276 fix(monkey-frame): 衰减半径改整数圈（按本级格单位），交界连通性断言
5b0147c fix(monkey-frame): 密度限定 2 的幂，交界统一共形拆杆
6d1daf9 feat(monkey-frame): 密度连续可调，去掉固定 2x/环数
a9fe634 feat(monkey-frame): LOD 密度与范围可调
b5c970c feat(monkey-frame): 只在挂点附近加密，外侧保持 1x1
1ef4a21 feat(monkey-frame): 框架密度加倍，挂点落回格点
f2a2ae4 feat(monkey-frame): 第二块 L 用吊耳对接挂到 T 下
f95a4f8 feat(monkey-frame): PBD 软框架原型
fb06536 feat(monkey-shapes): 塔吊式框架视图，挂点并入框架
8e05e62 fix(monkey-shapes): 受力改为树形静力学，加负载必须更红
2f063ef feat(monkey-shapes): D 键杆网调试视图（纯绘制）
e6fb087 feat(monkey-shapes): 虚拟杆网受力染色与抖动
fc5f6ec fix(monkey-shapes): 挂点带法线，仅允许面对面连接
22f699f fix(monkey-shapes): 加阻尼 + 120Hz 物理，缓解挂上抖动
d8149a9 fix(monkey-shapes): 去掉同色不能连的规则，任意挂点可互连
b584bda chore(monkey-shapes): 文案同步 80px
25a4568 chore(monkey-shapes): 单位格 80px，五块完整放进托盘
27fb769 fix(monkey-shapes): has_meta 替代 get_meta 默认值，避免报错
3f66771 feat(monkey-shapes): 猴块改为单位方格拼成（俄罗斯方块式）
e4315f2 fix(monkey-shapes): 关节两端保持碰撞，防止穿模
af0bf55 feat(monkey-shapes): 改用真物理刚体 + PinJoint2D 关节
904254e fix(monkey-shapes): 开局不落、整块丢上枝也能挂
ed75ccf fix(monkey-shapes): 用 canvas 坐标取鼠标，修复 540 窗口下挂不上
---

## Session End: 20261215_113207
### Commits
40f1fdc fix(monkey-frame): 过渡按三角形对顶点拆分
7b614ac fix(monkey-frame): 过渡只连粗格四角
e1525a8 feat(monkey-frame): 高低密度交界加三角过渡斜撑
6746276 fix(monkey-frame): 衰减半径改整数圈（按本级格单位），交界连通性断言
5b0147c fix(monkey-frame): 密度限定 2 的幂，交界统一共形拆杆
6d1daf9 feat(monkey-frame): 密度连续可调，去掉固定 2x/环数
a9fe634 feat(monkey-frame): LOD 密度与范围可调
b5c970c feat(monkey-frame): 只在挂点附近加密，外侧保持 1x1
1ef4a21 feat(monkey-frame): 框架密度加倍，挂点落回格点
f2a2ae4 feat(monkey-frame): 第二块 L 用吊耳对接挂到 T 下
f95a4f8 feat(monkey-frame): PBD 软框架原型
fb06536 feat(monkey-shapes): 塔吊式框架视图，挂点并入框架
8e05e62 fix(monkey-shapes): 受力改为树形静力学，加负载必须更红
2f063ef feat(monkey-shapes): D 键杆网调试视图（纯绘制）
e6fb087 feat(monkey-shapes): 虚拟杆网受力染色与抖动
fc5f6ec fix(monkey-shapes): 挂点带法线，仅允许面对面连接
22f699f fix(monkey-shapes): 加阻尼 + 120Hz 物理，缓解挂上抖动
d8149a9 fix(monkey-shapes): 去掉同色不能连的规则，任意挂点可互连
b584bda chore(monkey-shapes): 文案同步 80px
25a4568 chore(monkey-shapes): 单位格 80px，五块完整放进托盘
27fb769 fix(monkey-shapes): has_meta 替代 get_meta 默认值，避免报错
3f66771 feat(monkey-shapes): 猴块改为单位方格拼成（俄罗斯方块式）
e4315f2 fix(monkey-shapes): 关节两端保持碰撞，防止穿模
af0bf55 feat(monkey-shapes): 改用真物理刚体 + PinJoint2D 关节
904254e fix(monkey-shapes): 开局不落、整块丢上枝也能挂
ed75ccf fix(monkey-shapes): 用 canvas 坐标取鼠标，修复 540 窗口下挂不上
---

## Session End: 20261215_113522
### Commits
6d69b40 feat(monkey-frame): 过渡按最小三角形顶点（格心）连接
40f1fdc fix(monkey-frame): 过渡按三角形对顶点拆分
7b614ac fix(monkey-frame): 过渡只连粗格四角
e1525a8 feat(monkey-frame): 高低密度交界加三角过渡斜撑
6746276 fix(monkey-frame): 衰减半径改整数圈（按本级格单位），交界连通性断言
5b0147c fix(monkey-frame): 密度限定 2 的幂，交界统一共形拆杆
6d1daf9 feat(monkey-frame): 密度连续可调，去掉固定 2x/环数
a9fe634 feat(monkey-frame): LOD 密度与范围可调
b5c970c feat(monkey-frame): 只在挂点附近加密，外侧保持 1x1
1ef4a21 feat(monkey-frame): 框架密度加倍，挂点落回格点
f2a2ae4 feat(monkey-frame): 第二块 L 用吊耳对接挂到 T 下
f95a4f8 feat(monkey-frame): PBD 软框架原型
fb06536 feat(monkey-shapes): 塔吊式框架视图，挂点并入框架
8e05e62 fix(monkey-shapes): 受力改为树形静力学，加负载必须更红
2f063ef feat(monkey-shapes): D 键杆网调试视图（纯绘制）
e6fb087 feat(monkey-shapes): 虚拟杆网受力染色与抖动
fc5f6ec fix(monkey-shapes): 挂点带法线，仅允许面对面连接
22f699f fix(monkey-shapes): 加阻尼 + 120Hz 物理，缓解挂上抖动
d8149a9 fix(monkey-shapes): 去掉同色不能连的规则，任意挂点可互连
b584bda chore(monkey-shapes): 文案同步 80px
25a4568 chore(monkey-shapes): 单位格 80px，五块完整放进托盘
27fb769 fix(monkey-shapes): has_meta 替代 get_meta 默认值，避免报错
3f66771 feat(monkey-shapes): 猴块改为单位方格拼成（俄罗斯方块式）
e4315f2 fix(monkey-shapes): 关节两端保持碰撞，防止穿模
af0bf55 feat(monkey-shapes): 改用真物理刚体 + PinJoint2D 关节
904254e fix(monkey-shapes): 开局不落、整块丢上枝也能挂
ed75ccf fix(monkey-shapes): 用 canvas 坐标取鼠标，修复 540 窗口下挂不上
---

## Session End: 20261215_113938
### Commits
e58cd6c fix(monkey-frame): 过渡改为共形三角网格
6d69b40 feat(monkey-frame): 过渡按最小三角形顶点（格心）连接
40f1fdc fix(monkey-frame): 过渡按三角形对顶点拆分
7b614ac fix(monkey-frame): 过渡只连粗格四角
e1525a8 feat(monkey-frame): 高低密度交界加三角过渡斜撑
6746276 fix(monkey-frame): 衰减半径改整数圈（按本级格单位），交界连通性断言
5b0147c fix(monkey-frame): 密度限定 2 的幂，交界统一共形拆杆
6d1daf9 feat(monkey-frame): 密度连续可调，去掉固定 2x/环数
a9fe634 feat(monkey-frame): LOD 密度与范围可调
b5c970c feat(monkey-frame): 只在挂点附近加密，外侧保持 1x1
1ef4a21 feat(monkey-frame): 框架密度加倍，挂点落回格点
f2a2ae4 feat(monkey-frame): 第二块 L 用吊耳对接挂到 T 下
f95a4f8 feat(monkey-frame): PBD 软框架原型
fb06536 feat(monkey-shapes): 塔吊式框架视图，挂点并入框架
8e05e62 fix(monkey-shapes): 受力改为树形静力学，加负载必须更红
2f063ef feat(monkey-shapes): D 键杆网调试视图（纯绘制）
e6fb087 feat(monkey-shapes): 虚拟杆网受力染色与抖动
fc5f6ec fix(monkey-shapes): 挂点带法线，仅允许面对面连接
22f699f fix(monkey-shapes): 加阻尼 + 120Hz 物理，缓解挂上抖动
d8149a9 fix(monkey-shapes): 去掉同色不能连的规则，任意挂点可互连
b584bda chore(monkey-shapes): 文案同步 80px
25a4568 chore(monkey-shapes): 单位格 80px，五块完整放进托盘
27fb769 fix(monkey-shapes): has_meta 替代 get_meta 默认值，避免报错
3f66771 feat(monkey-shapes): 猴块改为单位方格拼成（俄罗斯方块式）
e4315f2 fix(monkey-shapes): 关节两端保持碰撞，防止穿模
af0bf55 feat(monkey-shapes): 改用真物理刚体 + PinJoint2D 关节
904254e fix(monkey-shapes): 开局不落、整块丢上枝也能挂
ed75ccf fix(monkey-shapes): 用 canvas 坐标取鼠标，修复 540 窗口下挂不上
---

## Session End: 20261215_114350
### Commits
d15fe6d feat(monkey-frame): 过渡补线恢复为三角形对顶点并黄色高亮
e58cd6c fix(monkey-frame): 过渡改为共形三角网格
6d69b40 feat(monkey-frame): 过渡按最小三角形顶点（格心）连接
40f1fdc fix(monkey-frame): 过渡按三角形对顶点拆分
7b614ac fix(monkey-frame): 过渡只连粗格四角
e1525a8 feat(monkey-frame): 高低密度交界加三角过渡斜撑
6746276 fix(monkey-frame): 衰减半径改整数圈（按本级格单位），交界连通性断言
5b0147c fix(monkey-frame): 密度限定 2 的幂，交界统一共形拆杆
6d1daf9 feat(monkey-frame): 密度连续可调，去掉固定 2x/环数
a9fe634 feat(monkey-frame): LOD 密度与范围可调
b5c970c feat(monkey-frame): 只在挂点附近加密，外侧保持 1x1
1ef4a21 feat(monkey-frame): 框架密度加倍，挂点落回格点
f2a2ae4 feat(monkey-frame): 第二块 L 用吊耳对接挂到 T 下
f95a4f8 feat(monkey-frame): PBD 软框架原型
fb06536 feat(monkey-shapes): 塔吊式框架视图，挂点并入框架
8e05e62 fix(monkey-shapes): 受力改为树形静力学，加负载必须更红
2f063ef feat(monkey-shapes): D 键杆网调试视图（纯绘制）
e6fb087 feat(monkey-shapes): 虚拟杆网受力染色与抖动
fc5f6ec fix(monkey-shapes): 挂点带法线，仅允许面对面连接
22f699f fix(monkey-shapes): 加阻尼 + 120Hz 物理，缓解挂上抖动
d8149a9 fix(monkey-shapes): 去掉同色不能连的规则，任意挂点可互连
b584bda chore(monkey-shapes): 文案同步 80px
25a4568 chore(monkey-shapes): 单位格 80px，五块完整放进托盘
27fb769 fix(monkey-shapes): has_meta 替代 get_meta 默认值，避免报错
3f66771 feat(monkey-shapes): 猴块改为单位方格拼成（俄罗斯方块式）
e4315f2 fix(monkey-shapes): 关节两端保持碰撞，防止穿模
af0bf55 feat(monkey-shapes): 改用真物理刚体 + PinJoint2D 关节
904254e fix(monkey-shapes): 开局不落、整块丢上枝也能挂
ed75ccf fix(monkey-shapes): 用 canvas 坐标取鼠标，修复 540 窗口下挂不上
---

## Session End: 20261215_114951
### Commits
69b7509 feat(monkey-frame): 过渡改为格心扇形，避免补线交叉
92c98b0 exp(monkey-frame): 对角线翻转为 TR→BL 试验
d15fe6d feat(monkey-frame): 过渡补线恢复为三角形对顶点并黄色高亮
e58cd6c fix(monkey-frame): 过渡改为共形三角网格
6d69b40 feat(monkey-frame): 过渡按最小三角形顶点（格心）连接
40f1fdc fix(monkey-frame): 过渡按三角形对顶点拆分
7b614ac fix(monkey-frame): 过渡只连粗格四角
e1525a8 feat(monkey-frame): 高低密度交界加三角过渡斜撑
6746276 fix(monkey-frame): 衰减半径改整数圈（按本级格单位），交界连通性断言
5b0147c fix(monkey-frame): 密度限定 2 的幂，交界统一共形拆杆
6d1daf9 feat(monkey-frame): 密度连续可调，去掉固定 2x/环数
a9fe634 feat(monkey-frame): LOD 密度与范围可调
b5c970c feat(monkey-frame): 只在挂点附近加密，外侧保持 1x1
1ef4a21 feat(monkey-frame): 框架密度加倍，挂点落回格点
f2a2ae4 feat(monkey-frame): 第二块 L 用吊耳对接挂到 T 下
f95a4f8 feat(monkey-frame): PBD 软框架原型
fb06536 feat(monkey-shapes): 塔吊式框架视图，挂点并入框架
8e05e62 fix(monkey-shapes): 受力改为树形静力学，加负载必须更红
2f063ef feat(monkey-shapes): D 键杆网调试视图（纯绘制）
e6fb087 feat(monkey-shapes): 虚拟杆网受力染色与抖动
fc5f6ec fix(monkey-shapes): 挂点带法线，仅允许面对面连接
22f699f fix(monkey-shapes): 加阻尼 + 120Hz 物理，缓解挂上抖动
d8149a9 fix(monkey-shapes): 去掉同色不能连的规则，任意挂点可互连
b584bda chore(monkey-shapes): 文案同步 80px
25a4568 chore(monkey-shapes): 单位格 80px，五块完整放进托盘
27fb769 fix(monkey-shapes): has_meta 替代 get_meta 默认值，避免报错
3f66771 feat(monkey-shapes): 猴块改为单位方格拼成（俄罗斯方块式）
e4315f2 fix(monkey-shapes): 关节两端保持碰撞，防止穿模
af0bf55 feat(monkey-shapes): 改用真物理刚体 + PinJoint2D 关节
904254e fix(monkey-shapes): 开局不落、整块丢上枝也能挂
ed75ccf fix(monkey-shapes): 用 canvas 坐标取鼠标，修复 540 窗口下挂不上
---

## Session End: 20261215_131344
### Commits
9262d5e feat(monkey-frame): 递归四分三角网格（4/16/64）
69b7509 feat(monkey-frame): 过渡改为格心扇形，避免补线交叉
92c98b0 exp(monkey-frame): 对角线翻转为 TR→BL 试验
d15fe6d feat(monkey-frame): 过渡补线恢复为三角形对顶点并黄色高亮
e58cd6c fix(monkey-frame): 过渡改为共形三角网格
6d69b40 feat(monkey-frame): 过渡按最小三角形顶点（格心）连接
40f1fdc fix(monkey-frame): 过渡按三角形对顶点拆分
7b614ac fix(monkey-frame): 过渡只连粗格四角
e1525a8 feat(monkey-frame): 高低密度交界加三角过渡斜撑
6746276 fix(monkey-frame): 衰减半径改整数圈（按本级格单位），交界连通性断言
5b0147c fix(monkey-frame): 密度限定 2 的幂，交界统一共形拆杆
6d1daf9 feat(monkey-frame): 密度连续可调，去掉固定 2x/环数
a9fe634 feat(monkey-frame): LOD 密度与范围可调
b5c970c feat(monkey-frame): 只在挂点附近加密，外侧保持 1x1
1ef4a21 feat(monkey-frame): 框架密度加倍，挂点落回格点
f2a2ae4 feat(monkey-frame): 第二块 L 用吊耳对接挂到 T 下
f95a4f8 feat(monkey-frame): PBD 软框架原型
fb06536 feat(monkey-shapes): 塔吊式框架视图，挂点并入框架
8e05e62 fix(monkey-shapes): 受力改为树形静力学，加负载必须更红
2f063ef feat(monkey-shapes): D 键杆网调试视图（纯绘制）
e6fb087 feat(monkey-shapes): 虚拟杆网受力染色与抖动
fc5f6ec fix(monkey-shapes): 挂点带法线，仅允许面对面连接
22f699f fix(monkey-shapes): 加阻尼 + 120Hz 物理，缓解挂上抖动
d8149a9 fix(monkey-shapes): 去掉同色不能连的规则，任意挂点可互连
b584bda chore(monkey-shapes): 文案同步 80px
25a4568 chore(monkey-shapes): 单位格 80px，五块完整放进托盘
27fb769 fix(monkey-shapes): has_meta 替代 get_meta 默认值，避免报错
3f66771 feat(monkey-shapes): 猴块改为单位方格拼成（俄罗斯方块式）
e4315f2 fix(monkey-shapes): 关节两端保持碰撞，防止穿模
af0bf55 feat(monkey-shapes): 改用真物理刚体 + PinJoint2D 关节
904254e fix(monkey-shapes): 开局不落、整块丢上枝也能挂
ed75ccf fix(monkey-shapes): 用 canvas 坐标取鼠标，修复 540 窗口下挂不上
---

## Session End: 20261215_131805
### Commits
9262d5e feat(monkey-frame): 递归四分三角网格（4/16/64）
69b7509 feat(monkey-frame): 过渡改为格心扇形，避免补线交叉
92c98b0 exp(monkey-frame): 对角线翻转为 TR→BL 试验
d15fe6d feat(monkey-frame): 过渡补线恢复为三角形对顶点并黄色高亮
e58cd6c fix(monkey-frame): 过渡改为共形三角网格
6d69b40 feat(monkey-frame): 过渡按最小三角形顶点（格心）连接
40f1fdc fix(monkey-frame): 过渡按三角形对顶点拆分
7b614ac fix(monkey-frame): 过渡只连粗格四角
e1525a8 feat(monkey-frame): 高低密度交界加三角过渡斜撑
6746276 fix(monkey-frame): 衰减半径改整数圈（按本级格单位），交界连通性断言
5b0147c fix(monkey-frame): 密度限定 2 的幂，交界统一共形拆杆
6d1daf9 feat(monkey-frame): 密度连续可调，去掉固定 2x/环数
a9fe634 feat(monkey-frame): LOD 密度与范围可调
b5c970c feat(monkey-frame): 只在挂点附近加密，外侧保持 1x1
1ef4a21 feat(monkey-frame): 框架密度加倍，挂点落回格点
f2a2ae4 feat(monkey-frame): 第二块 L 用吊耳对接挂到 T 下
f95a4f8 feat(monkey-frame): PBD 软框架原型
fb06536 feat(monkey-shapes): 塔吊式框架视图，挂点并入框架
8e05e62 fix(monkey-shapes): 受力改为树形静力学，加负载必须更红
2f063ef feat(monkey-shapes): D 键杆网调试视图（纯绘制）
e6fb087 feat(monkey-shapes): 虚拟杆网受力染色与抖动
fc5f6ec fix(monkey-shapes): 挂点带法线，仅允许面对面连接
22f699f fix(monkey-shapes): 加阻尼 + 120Hz 物理，缓解挂上抖动
d8149a9 fix(monkey-shapes): 去掉同色不能连的规则，任意挂点可互连
b584bda chore(monkey-shapes): 文案同步 80px
25a4568 chore(monkey-shapes): 单位格 80px，五块完整放进托盘
27fb769 fix(monkey-shapes): has_meta 替代 get_meta 默认值，避免报错
3f66771 feat(monkey-shapes): 猴块改为单位方格拼成（俄罗斯方块式）
e4315f2 fix(monkey-shapes): 关节两端保持碰撞，防止穿模
af0bf55 feat(monkey-shapes): 改用真物理刚体 + PinJoint2D 关节
904254e fix(monkey-shapes): 开局不落、整块丢上枝也能挂
ed75ccf fix(monkey-shapes): 用 canvas 坐标取鼠标，修复 540 窗口下挂不上
### Uncommitted Changes
production/session-logs/.session-end.hash
production/session-logs/session-log.md
---

## Session End: 20261215_133035
### Commits
f132707 feat(monkey-frame): 接入桁架 FEM 静力解与平衡校核
9262d5e feat(monkey-frame): 递归四分三角网格（4/16/64）
69b7509 feat(monkey-frame): 过渡改为格心扇形，避免补线交叉
92c98b0 exp(monkey-frame): 对角线翻转为 TR→BL 试验
d15fe6d feat(monkey-frame): 过渡补线恢复为三角形对顶点并黄色高亮
e58cd6c fix(monkey-frame): 过渡改为共形三角网格
6d69b40 feat(monkey-frame): 过渡按最小三角形顶点（格心）连接
40f1fdc fix(monkey-frame): 过渡按三角形对顶点拆分
7b614ac fix(monkey-frame): 过渡只连粗格四角
e1525a8 feat(monkey-frame): 高低密度交界加三角过渡斜撑
6746276 fix(monkey-frame): 衰减半径改整数圈（按本级格单位），交界连通性断言
5b0147c fix(monkey-frame): 密度限定 2 的幂，交界统一共形拆杆
6d1daf9 feat(monkey-frame): 密度连续可调，去掉固定 2x/环数
a9fe634 feat(monkey-frame): LOD 密度与范围可调
b5c970c feat(monkey-frame): 只在挂点附近加密，外侧保持 1x1
1ef4a21 feat(monkey-frame): 框架密度加倍，挂点落回格点
f2a2ae4 feat(monkey-frame): 第二块 L 用吊耳对接挂到 T 下
f95a4f8 feat(monkey-frame): PBD 软框架原型
fb06536 feat(monkey-shapes): 塔吊式框架视图，挂点并入框架
8e05e62 fix(monkey-shapes): 受力改为树形静力学，加负载必须更红
2f063ef feat(monkey-shapes): D 键杆网调试视图（纯绘制）
e6fb087 feat(monkey-shapes): 虚拟杆网受力染色与抖动
fc5f6ec fix(monkey-shapes): 挂点带法线，仅允许面对面连接
22f699f fix(monkey-shapes): 加阻尼 + 120Hz 物理，缓解挂上抖动
d8149a9 fix(monkey-shapes): 去掉同色不能连的规则，任意挂点可互连
b584bda chore(monkey-shapes): 文案同步 80px
25a4568 chore(monkey-shapes): 单位格 80px，五块完整放进托盘
27fb769 fix(monkey-shapes): has_meta 替代 get_meta 默认值，避免报错
3f66771 feat(monkey-shapes): 猴块改为单位方格拼成（俄罗斯方块式）
e4315f2 fix(monkey-shapes): 关节两端保持碰撞，防止穿模
af0bf55 feat(monkey-shapes): 改用真物理刚体 + PinJoint2D 关节
904254e fix(monkey-shapes): 开局不落、整块丢上枝也能挂
ed75ccf fix(monkey-shapes): 用 canvas 坐标取鼠标，修复 540 窗口下挂不上
---

## Session End: 20261215_133741
### Commits
f132707 feat(monkey-frame): 接入桁架 FEM 静力解与平衡校核
9262d5e feat(monkey-frame): 递归四分三角网格（4/16/64）
69b7509 feat(monkey-frame): 过渡改为格心扇形，避免补线交叉
92c98b0 exp(monkey-frame): 对角线翻转为 TR→BL 试验
d15fe6d feat(monkey-frame): 过渡补线恢复为三角形对顶点并黄色高亮
e58cd6c fix(monkey-frame): 过渡改为共形三角网格
6d69b40 feat(monkey-frame): 过渡按最小三角形顶点（格心）连接
40f1fdc fix(monkey-frame): 过渡按三角形对顶点拆分
7b614ac fix(monkey-frame): 过渡只连粗格四角
e1525a8 feat(monkey-frame): 高低密度交界加三角过渡斜撑
6746276 fix(monkey-frame): 衰减半径改整数圈（按本级格单位），交界连通性断言
5b0147c fix(monkey-frame): 密度限定 2 的幂，交界统一共形拆杆
6d1daf9 feat(monkey-frame): 密度连续可调，去掉固定 2x/环数
a9fe634 feat(monkey-frame): LOD 密度与范围可调
b5c970c feat(monkey-frame): 只在挂点附近加密，外侧保持 1x1
1ef4a21 feat(monkey-frame): 框架密度加倍，挂点落回格点
f2a2ae4 feat(monkey-frame): 第二块 L 用吊耳对接挂到 T 下
f95a4f8 feat(monkey-frame): PBD 软框架原型
fb06536 feat(monkey-shapes): 塔吊式框架视图，挂点并入框架
8e05e62 fix(monkey-shapes): 受力改为树形静力学，加负载必须更红
2f063ef feat(monkey-shapes): D 键杆网调试视图（纯绘制）
e6fb087 feat(monkey-shapes): 虚拟杆网受力染色与抖动
fc5f6ec fix(monkey-shapes): 挂点带法线，仅允许面对面连接
22f699f fix(monkey-shapes): 加阻尼 + 120Hz 物理，缓解挂上抖动
d8149a9 fix(monkey-shapes): 去掉同色不能连的规则，任意挂点可互连
b584bda chore(monkey-shapes): 文案同步 80px
25a4568 chore(monkey-shapes): 单位格 80px，五块完整放进托盘
27fb769 fix(monkey-shapes): has_meta 替代 get_meta 默认值，避免报错
3f66771 feat(monkey-shapes): 猴块改为单位方格拼成（俄罗斯方块式）
e4315f2 fix(monkey-shapes): 关节两端保持碰撞，防止穿模
af0bf55 feat(monkey-shapes): 改用真物理刚体 + PinJoint2D 关节
904254e fix(monkey-shapes): 开局不落、整块丢上枝也能挂
ed75ccf fix(monkey-shapes): 用 canvas 坐标取鼠标，修复 540 窗口下挂不上
### Uncommitted Changes
production/session-logs/.session-end.hash
production/session-logs/session-log.md
---

## Session End: 20261215_135116
### Commits
73ee485 feat(monkey-frame): 反向密度开关，挂点可粗、远处可细
f132707 feat(monkey-frame): 接入桁架 FEM 静力解与平衡校核
9262d5e feat(monkey-frame): 递归四分三角网格（4/16/64）
69b7509 feat(monkey-frame): 过渡改为格心扇形，避免补线交叉
92c98b0 exp(monkey-frame): 对角线翻转为 TR→BL 试验
d15fe6d feat(monkey-frame): 过渡补线恢复为三角形对顶点并黄色高亮
e58cd6c fix(monkey-frame): 过渡改为共形三角网格
6d69b40 feat(monkey-frame): 过渡按最小三角形顶点（格心）连接
40f1fdc fix(monkey-frame): 过渡按三角形对顶点拆分
7b614ac fix(monkey-frame): 过渡只连粗格四角
e1525a8 feat(monkey-frame): 高低密度交界加三角过渡斜撑
6746276 fix(monkey-frame): 衰减半径改整数圈（按本级格单位），交界连通性断言
5b0147c fix(monkey-frame): 密度限定 2 的幂，交界统一共形拆杆
6d1daf9 feat(monkey-frame): 密度连续可调，去掉固定 2x/环数
a9fe634 feat(monkey-frame): LOD 密度与范围可调
b5c970c feat(monkey-frame): 只在挂点附近加密，外侧保持 1x1
1ef4a21 feat(monkey-frame): 框架密度加倍，挂点落回格点
f2a2ae4 feat(monkey-frame): 第二块 L 用吊耳对接挂到 T 下
f95a4f8 feat(monkey-frame): PBD 软框架原型
fb06536 feat(monkey-shapes): 塔吊式框架视图，挂点并入框架
8e05e62 fix(monkey-shapes): 受力改为树形静力学，加负载必须更红
2f063ef feat(monkey-shapes): D 键杆网调试视图（纯绘制）
e6fb087 feat(monkey-shapes): 虚拟杆网受力染色与抖动
fc5f6ec fix(monkey-shapes): 挂点带法线，仅允许面对面连接
22f699f fix(monkey-shapes): 加阻尼 + 120Hz 物理，缓解挂上抖动
d8149a9 fix(monkey-shapes): 去掉同色不能连的规则，任意挂点可互连
b584bda chore(monkey-shapes): 文案同步 80px
25a4568 chore(monkey-shapes): 单位格 80px，五块完整放进托盘
27fb769 fix(monkey-shapes): has_meta 替代 get_meta 默认值，避免报错
3f66771 feat(monkey-shapes): 猴块改为单位方格拼成（俄罗斯方块式）
e4315f2 fix(monkey-shapes): 关节两端保持碰撞，防止穿模
af0bf55 feat(monkey-shapes): 改用真物理刚体 + PinJoint2D 关节
904254e fix(monkey-shapes): 开局不落、整块丢上枝也能挂
ed75ccf fix(monkey-shapes): 用 canvas 坐标取鼠标，修复 540 窗口下挂不上
### Uncommitted Changes
production/session-logs/.session-end.hash
production/session-logs/session-log.md
---

## Session End: 20261215_140637
### Commits
3c9f219 feat(monkey-frame): 细度改为 2→8→32→128（矩形先切 2 个三角形）
73ee485 feat(monkey-frame): 反向密度开关，挂点可粗、远处可细
f132707 feat(monkey-frame): 接入桁架 FEM 静力解与平衡校核
9262d5e feat(monkey-frame): 递归四分三角网格（4/16/64）
69b7509 feat(monkey-frame): 过渡改为格心扇形，避免补线交叉
92c98b0 exp(monkey-frame): 对角线翻转为 TR→BL 试验
d15fe6d feat(monkey-frame): 过渡补线恢复为三角形对顶点并黄色高亮
e58cd6c fix(monkey-frame): 过渡改为共形三角网格
6d69b40 feat(monkey-frame): 过渡按最小三角形顶点（格心）连接
40f1fdc fix(monkey-frame): 过渡按三角形对顶点拆分
7b614ac fix(monkey-frame): 过渡只连粗格四角
e1525a8 feat(monkey-frame): 高低密度交界加三角过渡斜撑
6746276 fix(monkey-frame): 衰减半径改整数圈（按本级格单位），交界连通性断言
5b0147c fix(monkey-frame): 密度限定 2 的幂，交界统一共形拆杆
6d1daf9 feat(monkey-frame): 密度连续可调，去掉固定 2x/环数
a9fe634 feat(monkey-frame): LOD 密度与范围可调
b5c970c feat(monkey-frame): 只在挂点附近加密，外侧保持 1x1
1ef4a21 feat(monkey-frame): 框架密度加倍，挂点落回格点
f2a2ae4 feat(monkey-frame): 第二块 L 用吊耳对接挂到 T 下
f95a4f8 feat(monkey-frame): PBD 软框架原型
fb06536 feat(monkey-shapes): 塔吊式框架视图，挂点并入框架
8e05e62 fix(monkey-shapes): 受力改为树形静力学，加负载必须更红
2f063ef feat(monkey-shapes): D 键杆网调试视图（纯绘制）
e6fb087 feat(monkey-shapes): 虚拟杆网受力染色与抖动
fc5f6ec fix(monkey-shapes): 挂点带法线，仅允许面对面连接
22f699f fix(monkey-shapes): 加阻尼 + 120Hz 物理，缓解挂上抖动
d8149a9 fix(monkey-shapes): 去掉同色不能连的规则，任意挂点可互连
b584bda chore(monkey-shapes): 文案同步 80px
25a4568 chore(monkey-shapes): 单位格 80px，五块完整放进托盘
27fb769 fix(monkey-shapes): has_meta 替代 get_meta 默认值，避免报错
3f66771 feat(monkey-shapes): 猴块改为单位方格拼成（俄罗斯方块式）
e4315f2 fix(monkey-shapes): 关节两端保持碰撞，防止穿模
af0bf55 feat(monkey-shapes): 改用真物理刚体 + PinJoint2D 关节
904254e fix(monkey-shapes): 开局不落、整块丢上枝也能挂
ed75ccf fix(monkey-shapes): 用 canvas 坐标取鼠标，修复 540 窗口下挂不上
---

## Session End: 20261215_142715
### Commits
3c9f219 feat(monkey-frame): 细度改为 2→8→32→128（矩形先切 2 个三角形）
73ee485 feat(monkey-frame): 反向密度开关，挂点可粗、远处可细
f132707 feat(monkey-frame): 接入桁架 FEM 静力解与平衡校核
9262d5e feat(monkey-frame): 递归四分三角网格（4/16/64）
69b7509 feat(monkey-frame): 过渡改为格心扇形，避免补线交叉
92c98b0 exp(monkey-frame): 对角线翻转为 TR→BL 试验
d15fe6d feat(monkey-frame): 过渡补线恢复为三角形对顶点并黄色高亮
e58cd6c fix(monkey-frame): 过渡改为共形三角网格
6d69b40 feat(monkey-frame): 过渡按最小三角形顶点（格心）连接
40f1fdc fix(monkey-frame): 过渡按三角形对顶点拆分
7b614ac fix(monkey-frame): 过渡只连粗格四角
e1525a8 feat(monkey-frame): 高低密度交界加三角过渡斜撑
6746276 fix(monkey-frame): 衰减半径改整数圈（按本级格单位），交界连通性断言
5b0147c fix(monkey-frame): 密度限定 2 的幂，交界统一共形拆杆
6d1daf9 feat(monkey-frame): 密度连续可调，去掉固定 2x/环数
a9fe634 feat(monkey-frame): LOD 密度与范围可调
b5c970c feat(monkey-frame): 只在挂点附近加密，外侧保持 1x1
1ef4a21 feat(monkey-frame): 框架密度加倍，挂点落回格点
f2a2ae4 feat(monkey-frame): 第二块 L 用吊耳对接挂到 T 下
f95a4f8 feat(monkey-frame): PBD 软框架原型
fb06536 feat(monkey-shapes): 塔吊式框架视图，挂点并入框架
8e05e62 fix(monkey-shapes): 受力改为树形静力学，加负载必须更红
2f063ef feat(monkey-shapes): D 键杆网调试视图（纯绘制）
e6fb087 feat(monkey-shapes): 虚拟杆网受力染色与抖动
fc5f6ec fix(monkey-shapes): 挂点带法线，仅允许面对面连接
22f699f fix(monkey-shapes): 加阻尼 + 120Hz 物理，缓解挂上抖动
d8149a9 fix(monkey-shapes): 去掉同色不能连的规则，任意挂点可互连
b584bda chore(monkey-shapes): 文案同步 80px
25a4568 chore(monkey-shapes): 单位格 80px，五块完整放进托盘
27fb769 fix(monkey-shapes): has_meta 替代 get_meta 默认值，避免报错
3f66771 feat(monkey-shapes): 猴块改为单位方格拼成（俄罗斯方块式）
e4315f2 fix(monkey-shapes): 关节两端保持碰撞，防止穿模
af0bf55 feat(monkey-shapes): 改用真物理刚体 + PinJoint2D 关节
904254e fix(monkey-shapes): 开局不落、整块丢上枝也能挂
ed75ccf fix(monkey-shapes): 用 canvas 坐标取鼠标，修复 540 窗口下挂不上
### Uncommitted Changes
production/session-logs/.session-end.hash
production/session-logs/session-log.md
---

## Session End: 20261215_143242
### Commits
fce05e4 perf(monkey-frame): 物理循环内强制 60Hz
e46069e perf(monkey-frame): 修复卡顿
3c9f219 feat(monkey-frame): 细度改为 2→8→32→128（矩形先切 2 个三角形）
73ee485 feat(monkey-frame): 反向密度开关，挂点可粗、远处可细
f132707 feat(monkey-frame): 接入桁架 FEM 静力解与平衡校核
9262d5e feat(monkey-frame): 递归四分三角网格（4/16/64）
69b7509 feat(monkey-frame): 过渡改为格心扇形，避免补线交叉
92c98b0 exp(monkey-frame): 对角线翻转为 TR→BL 试验
d15fe6d feat(monkey-frame): 过渡补线恢复为三角形对顶点并黄色高亮
e58cd6c fix(monkey-frame): 过渡改为共形三角网格
6d69b40 feat(monkey-frame): 过渡按最小三角形顶点（格心）连接
40f1fdc fix(monkey-frame): 过渡按三角形对顶点拆分
7b614ac fix(monkey-frame): 过渡只连粗格四角
e1525a8 feat(monkey-frame): 高低密度交界加三角过渡斜撑
6746276 fix(monkey-frame): 衰减半径改整数圈（按本级格单位），交界连通性断言
5b0147c fix(monkey-frame): 密度限定 2 的幂，交界统一共形拆杆
6d1daf9 feat(monkey-frame): 密度连续可调，去掉固定 2x/环数
a9fe634 feat(monkey-frame): LOD 密度与范围可调
b5c970c feat(monkey-frame): 只在挂点附近加密，外侧保持 1x1
1ef4a21 feat(monkey-frame): 框架密度加倍，挂点落回格点
f2a2ae4 feat(monkey-frame): 第二块 L 用吊耳对接挂到 T 下
f95a4f8 feat(monkey-frame): PBD 软框架原型
fb06536 feat(monkey-shapes): 塔吊式框架视图，挂点并入框架
8e05e62 fix(monkey-shapes): 受力改为树形静力学，加负载必须更红
2f063ef feat(monkey-shapes): D 键杆网调试视图（纯绘制）
e6fb087 feat(monkey-shapes): 虚拟杆网受力染色与抖动
fc5f6ec fix(monkey-shapes): 挂点带法线，仅允许面对面连接
22f699f fix(monkey-shapes): 加阻尼 + 120Hz 物理，缓解挂上抖动
d8149a9 fix(monkey-shapes): 去掉同色不能连的规则，任意挂点可互连
b584bda chore(monkey-shapes): 文案同步 80px
25a4568 chore(monkey-shapes): 单位格 80px，五块完整放进托盘
27fb769 fix(monkey-shapes): has_meta 替代 get_meta 默认值，避免报错
3f66771 feat(monkey-shapes): 猴块改为单位方格拼成（俄罗斯方块式）
e4315f2 fix(monkey-shapes): 关节两端保持碰撞，防止穿模
af0bf55 feat(monkey-shapes): 改用真物理刚体 + PinJoint2D 关节
904254e fix(monkey-shapes): 开局不落、整块丢上枝也能挂
ed75ccf fix(monkey-shapes): 用 canvas 坐标取鼠标，修复 540 窗口下挂不上
---

## Session End: 20261215_145207
### Commits
07a0e6f perf(monkey-frame): 用 Packed 数组重写 FEM，实测定位瓶颈
fce05e4 perf(monkey-frame): 物理循环内强制 60Hz
e46069e perf(monkey-frame): 修复卡顿
3c9f219 feat(monkey-frame): 细度改为 2→8→32→128（矩形先切 2 个三角形）
73ee485 feat(monkey-frame): 反向密度开关，挂点可粗、远处可细
f132707 feat(monkey-frame): 接入桁架 FEM 静力解与平衡校核
9262d5e feat(monkey-frame): 递归四分三角网格（4/16/64）
69b7509 feat(monkey-frame): 过渡改为格心扇形，避免补线交叉
92c98b0 exp(monkey-frame): 对角线翻转为 TR→BL 试验
d15fe6d feat(monkey-frame): 过渡补线恢复为三角形对顶点并黄色高亮
e58cd6c fix(monkey-frame): 过渡改为共形三角网格
6d69b40 feat(monkey-frame): 过渡按最小三角形顶点（格心）连接
40f1fdc fix(monkey-frame): 过渡按三角形对顶点拆分
7b614ac fix(monkey-frame): 过渡只连粗格四角
e1525a8 feat(monkey-frame): 高低密度交界加三角过渡斜撑
6746276 fix(monkey-frame): 衰减半径改整数圈（按本级格单位），交界连通性断言
5b0147c fix(monkey-frame): 密度限定 2 的幂，交界统一共形拆杆
6d1daf9 feat(monkey-frame): 密度连续可调，去掉固定 2x/环数
a9fe634 feat(monkey-frame): LOD 密度与范围可调
b5c970c feat(monkey-frame): 只在挂点附近加密，外侧保持 1x1
1ef4a21 feat(monkey-frame): 框架密度加倍，挂点落回格点
f2a2ae4 feat(monkey-frame): 第二块 L 用吊耳对接挂到 T 下
f95a4f8 feat(monkey-frame): PBD 软框架原型
fb06536 feat(monkey-shapes): 塔吊式框架视图，挂点并入框架
8e05e62 fix(monkey-shapes): 受力改为树形静力学，加负载必须更红
2f063ef feat(monkey-shapes): D 键杆网调试视图（纯绘制）
e6fb087 feat(monkey-shapes): 虚拟杆网受力染色与抖动
fc5f6ec fix(monkey-shapes): 挂点带法线，仅允许面对面连接
22f699f fix(monkey-shapes): 加阻尼 + 120Hz 物理，缓解挂上抖动
d8149a9 fix(monkey-shapes): 去掉同色不能连的规则，任意挂点可互连
b584bda chore(monkey-shapes): 文案同步 80px
25a4568 chore(monkey-shapes): 单位格 80px，五块完整放进托盘
27fb769 fix(monkey-shapes): has_meta 替代 get_meta 默认值，避免报错
3f66771 feat(monkey-shapes): 猴块改为单位方格拼成（俄罗斯方块式）
e4315f2 fix(monkey-shapes): 关节两端保持碰撞，防止穿模
af0bf55 feat(monkey-shapes): 改用真物理刚体 + PinJoint2D 关节
904254e fix(monkey-shapes): 开局不落、整块丢上枝也能挂
ed75ccf fix(monkey-shapes): 用 canvas 坐标取鼠标，修复 540 窗口下挂不上
---

## Session End: 20261215_153057
### Commits
e78d6b6 feat(monkey-shapes): 桁架 FEM 正式替换启发式应力
07a0e6f perf(monkey-frame): 用 Packed 数组重写 FEM，实测定位瓶颈
fce05e4 perf(monkey-frame): 物理循环内强制 60Hz
e46069e perf(monkey-frame): 修复卡顿
3c9f219 feat(monkey-frame): 细度改为 2→8→32→128（矩形先切 2 个三角形）
73ee485 feat(monkey-frame): 反向密度开关，挂点可粗、远处可细
f132707 feat(monkey-frame): 接入桁架 FEM 静力解与平衡校核
9262d5e feat(monkey-frame): 递归四分三角网格（4/16/64）
69b7509 feat(monkey-frame): 过渡改为格心扇形，避免补线交叉
92c98b0 exp(monkey-frame): 对角线翻转为 TR→BL 试验
d15fe6d feat(monkey-frame): 过渡补线恢复为三角形对顶点并黄色高亮
e58cd6c fix(monkey-frame): 过渡改为共形三角网格
6d69b40 feat(monkey-frame): 过渡按最小三角形顶点（格心）连接
40f1fdc fix(monkey-frame): 过渡按三角形对顶点拆分
7b614ac fix(monkey-frame): 过渡只连粗格四角
e1525a8 feat(monkey-frame): 高低密度交界加三角过渡斜撑
6746276 fix(monkey-frame): 衰减半径改整数圈（按本级格单位），交界连通性断言
5b0147c fix(monkey-frame): 密度限定 2 的幂，交界统一共形拆杆
6d1daf9 feat(monkey-frame): 密度连续可调，去掉固定 2x/环数
a9fe634 feat(monkey-frame): LOD 密度与范围可调
b5c970c feat(monkey-frame): 只在挂点附近加密，外侧保持 1x1
1ef4a21 feat(monkey-frame): 框架密度加倍，挂点落回格点
f2a2ae4 feat(monkey-frame): 第二块 L 用吊耳对接挂到 T 下
f95a4f8 feat(monkey-frame): PBD 软框架原型
fb06536 feat(monkey-shapes): 塔吊式框架视图，挂点并入框架
8e05e62 fix(monkey-shapes): 受力改为树形静力学，加负载必须更红
2f063ef feat(monkey-shapes): D 键杆网调试视图（纯绘制）
e6fb087 feat(monkey-shapes): 虚拟杆网受力染色与抖动
fc5f6ec fix(monkey-shapes): 挂点带法线，仅允许面对面连接
22f699f fix(monkey-shapes): 加阻尼 + 120Hz 物理，缓解挂上抖动
d8149a9 fix(monkey-shapes): 去掉同色不能连的规则，任意挂点可互连
b584bda chore(monkey-shapes): 文案同步 80px
25a4568 chore(monkey-shapes): 单位格 80px，五块完整放进托盘
27fb769 fix(monkey-shapes): has_meta 替代 get_meta 默认值，避免报错
3f66771 feat(monkey-shapes): 猴块改为单位方格拼成（俄罗斯方块式）
e4315f2 fix(monkey-shapes): 关节两端保持碰撞，防止穿模
af0bf55 feat(monkey-shapes): 改用真物理刚体 + PinJoint2D 关节
904254e fix(monkey-shapes): 开局不落、整块丢上枝也能挂
ed75ccf fix(monkey-shapes): 用 canvas 坐标取鼠标，修复 540 窗口下挂不上
---

## Session End: 20261215_153401
### Commits
f5f85aa feat(monkey-frame): 参数面板挪到 CanvasLayer，加 0-9 键盘调参
e78d6b6 feat(monkey-shapes): 桁架 FEM 正式替换启发式应力
07a0e6f perf(monkey-frame): 用 Packed 数组重写 FEM，实测定位瓶颈
fce05e4 perf(monkey-frame): 物理循环内强制 60Hz
e46069e perf(monkey-frame): 修复卡顿
3c9f219 feat(monkey-frame): 细度改为 2→8→32→128（矩形先切 2 个三角形）
73ee485 feat(monkey-frame): 反向密度开关，挂点可粗、远处可细
f132707 feat(monkey-frame): 接入桁架 FEM 静力解与平衡校核
9262d5e feat(monkey-frame): 递归四分三角网格（4/16/64）
69b7509 feat(monkey-frame): 过渡改为格心扇形，避免补线交叉
92c98b0 exp(monkey-frame): 对角线翻转为 TR→BL 试验
d15fe6d feat(monkey-frame): 过渡补线恢复为三角形对顶点并黄色高亮
e58cd6c fix(monkey-frame): 过渡改为共形三角网格
6d69b40 feat(monkey-frame): 过渡按最小三角形顶点（格心）连接
40f1fdc fix(monkey-frame): 过渡按三角形对顶点拆分
7b614ac fix(monkey-frame): 过渡只连粗格四角
e1525a8 feat(monkey-frame): 高低密度交界加三角过渡斜撑
6746276 fix(monkey-frame): 衰减半径改整数圈（按本级格单位），交界连通性断言
5b0147c fix(monkey-frame): 密度限定 2 的幂，交界统一共形拆杆
6d1daf9 feat(monkey-frame): 密度连续可调，去掉固定 2x/环数
a9fe634 feat(monkey-frame): LOD 密度与范围可调
b5c970c feat(monkey-frame): 只在挂点附近加密，外侧保持 1x1
1ef4a21 feat(monkey-frame): 框架密度加倍，挂点落回格点
f2a2ae4 feat(monkey-frame): 第二块 L 用吊耳对接挂到 T 下
f95a4f8 feat(monkey-frame): PBD 软框架原型
fb06536 feat(monkey-shapes): 塔吊式框架视图，挂点并入框架
8e05e62 fix(monkey-shapes): 受力改为树形静力学，加负载必须更红
2f063ef feat(monkey-shapes): D 键杆网调试视图（纯绘制）
e6fb087 feat(monkey-shapes): 虚拟杆网受力染色与抖动
fc5f6ec fix(monkey-shapes): 挂点带法线，仅允许面对面连接
22f699f fix(monkey-shapes): 加阻尼 + 120Hz 物理，缓解挂上抖动
d8149a9 fix(monkey-shapes): 去掉同色不能连的规则，任意挂点可互连
b584bda chore(monkey-shapes): 文案同步 80px
25a4568 chore(monkey-shapes): 单位格 80px，五块完整放进托盘
27fb769 fix(monkey-shapes): has_meta 替代 get_meta 默认值，避免报错
3f66771 feat(monkey-shapes): 猴块改为单位方格拼成（俄罗斯方块式）
e4315f2 fix(monkey-shapes): 关节两端保持碰撞，防止穿模
af0bf55 feat(monkey-shapes): 改用真物理刚体 + PinJoint2D 关节
904254e fix(monkey-shapes): 开局不落、整块丢上枝也能挂
ed75ccf fix(monkey-shapes): 用 canvas 坐标取鼠标，修复 540 窗口下挂不上
---

## Session End: 20261215_161502
### Commits
8e1238d feat(monkey-frame): 参数改为 @export，可在编辑器细节面板直接调
f5f85aa feat(monkey-frame): 参数面板挪到 CanvasLayer，加 0-9 键盘调参
e78d6b6 feat(monkey-shapes): 桁架 FEM 正式替换启发式应力
07a0e6f perf(monkey-frame): 用 Packed 数组重写 FEM，实测定位瓶颈
fce05e4 perf(monkey-frame): 物理循环内强制 60Hz
e46069e perf(monkey-frame): 修复卡顿
3c9f219 feat(monkey-frame): 细度改为 2→8→32→128（矩形先切 2 个三角形）
73ee485 feat(monkey-frame): 反向密度开关，挂点可粗、远处可细
f132707 feat(monkey-frame): 接入桁架 FEM 静力解与平衡校核
9262d5e feat(monkey-frame): 递归四分三角网格（4/16/64）
69b7509 feat(monkey-frame): 过渡改为格心扇形，避免补线交叉
92c98b0 exp(monkey-frame): 对角线翻转为 TR→BL 试验
d15fe6d feat(monkey-frame): 过渡补线恢复为三角形对顶点并黄色高亮
e58cd6c fix(monkey-frame): 过渡改为共形三角网格
6d69b40 feat(monkey-frame): 过渡按最小三角形顶点（格心）连接
40f1fdc fix(monkey-frame): 过渡按三角形对顶点拆分
7b614ac fix(monkey-frame): 过渡只连粗格四角
e1525a8 feat(monkey-frame): 高低密度交界加三角过渡斜撑
6746276 fix(monkey-frame): 衰减半径改整数圈（按本级格单位），交界连通性断言
5b0147c fix(monkey-frame): 密度限定 2 的幂，交界统一共形拆杆
6d1daf9 feat(monkey-frame): 密度连续可调，去掉固定 2x/环数
a9fe634 feat(monkey-frame): LOD 密度与范围可调
b5c970c feat(monkey-frame): 只在挂点附近加密，外侧保持 1x1
1ef4a21 feat(monkey-frame): 框架密度加倍，挂点落回格点
f2a2ae4 feat(monkey-frame): 第二块 L 用吊耳对接挂到 T 下
f95a4f8 feat(monkey-frame): PBD 软框架原型
fb06536 feat(monkey-shapes): 塔吊式框架视图，挂点并入框架
8e05e62 fix(monkey-shapes): 受力改为树形静力学，加负载必须更红
2f063ef feat(monkey-shapes): D 键杆网调试视图（纯绘制）
e6fb087 feat(monkey-shapes): 虚拟杆网受力染色与抖动
fc5f6ec fix(monkey-shapes): 挂点带法线，仅允许面对面连接
22f699f fix(monkey-shapes): 加阻尼 + 120Hz 物理，缓解挂上抖动
d8149a9 fix(monkey-shapes): 去掉同色不能连的规则，任意挂点可互连
b584bda chore(monkey-shapes): 文案同步 80px
25a4568 chore(monkey-shapes): 单位格 80px，五块完整放进托盘
27fb769 fix(monkey-shapes): has_meta 替代 get_meta 默认值，避免报错
3f66771 feat(monkey-shapes): 猴块改为单位方格拼成（俄罗斯方块式）
e4315f2 fix(monkey-shapes): 关节两端保持碰撞，防止穿模
af0bf55 feat(monkey-shapes): 改用真物理刚体 + PinJoint2D 关节
904254e fix(monkey-shapes): 开局不落、整块丢上枝也能挂
ed75ccf fix(monkey-shapes): 用 canvas 坐标取鼠标，修复 540 窗口下挂不上
---

## Session End: 20261215_170900
### Commits
dc385d7 fix(monkey-shapes): 抖动幅度改用整棵结构最大应力，整片同相位
741f3a9 fix(monkey-shapes): 抖动改为整块同相位，局部过载才变红
8e1238d feat(monkey-frame): 参数改为 @export，可在编辑器细节面板直接调
f5f85aa feat(monkey-frame): 参数面板挪到 CanvasLayer，加 0-9 键盘调参
e78d6b6 feat(monkey-shapes): 桁架 FEM 正式替换启发式应力
07a0e6f perf(monkey-frame): 用 Packed 数组重写 FEM，实测定位瓶颈
fce05e4 perf(monkey-frame): 物理循环内强制 60Hz
e46069e perf(monkey-frame): 修复卡顿
3c9f219 feat(monkey-frame): 细度改为 2→8→32→128（矩形先切 2 个三角形）
73ee485 feat(monkey-frame): 反向密度开关，挂点可粗、远处可细
f132707 feat(monkey-frame): 接入桁架 FEM 静力解与平衡校核
9262d5e feat(monkey-frame): 递归四分三角网格（4/16/64）
69b7509 feat(monkey-frame): 过渡改为格心扇形，避免补线交叉
92c98b0 exp(monkey-frame): 对角线翻转为 TR→BL 试验
d15fe6d feat(monkey-frame): 过渡补线恢复为三角形对顶点并黄色高亮
e58cd6c fix(monkey-frame): 过渡改为共形三角网格
6d69b40 feat(monkey-frame): 过渡按最小三角形顶点（格心）连接
40f1fdc fix(monkey-frame): 过渡按三角形对顶点拆分
7b614ac fix(monkey-frame): 过渡只连粗格四角
e1525a8 feat(monkey-frame): 高低密度交界加三角过渡斜撑
6746276 fix(monkey-frame): 衰减半径改整数圈（按本级格单位），交界连通性断言
5b0147c fix(monkey-frame): 密度限定 2 的幂，交界统一共形拆杆
6d1daf9 feat(monkey-frame): 密度连续可调，去掉固定 2x/环数
a9fe634 feat(monkey-frame): LOD 密度与范围可调
b5c970c feat(monkey-frame): 只在挂点附近加密，外侧保持 1x1
1ef4a21 feat(monkey-frame): 框架密度加倍，挂点落回格点
f2a2ae4 feat(monkey-frame): 第二块 L 用吊耳对接挂到 T 下
f95a4f8 feat(monkey-frame): PBD 软框架原型
fb06536 feat(monkey-shapes): 塔吊式框架视图，挂点并入框架
8e05e62 fix(monkey-shapes): 受力改为树形静力学，加负载必须更红
2f063ef feat(monkey-shapes): D 键杆网调试视图（纯绘制）
e6fb087 feat(monkey-shapes): 虚拟杆网受力染色与抖动
fc5f6ec fix(monkey-shapes): 挂点带法线，仅允许面对面连接
22f699f fix(monkey-shapes): 加阻尼 + 120Hz 物理，缓解挂上抖动
d8149a9 fix(monkey-shapes): 去掉同色不能连的规则，任意挂点可互连
b584bda chore(monkey-shapes): 文案同步 80px
25a4568 chore(monkey-shapes): 单位格 80px，五块完整放进托盘
27fb769 fix(monkey-shapes): has_meta 替代 get_meta 默认值，避免报错
3f66771 feat(monkey-shapes): 猴块改为单位方格拼成（俄罗斯方块式）
e4315f2 fix(monkey-shapes): 关节两端保持碰撞，防止穿模
af0bf55 feat(monkey-shapes): 改用真物理刚体 + PinJoint2D 关节
904254e fix(monkey-shapes): 开局不落、整块丢上枝也能挂
---

## Session End: 20261215_171659
### Commits
dc385d7 fix(monkey-shapes): 抖动幅度改用整棵结构最大应力，整片同相位
741f3a9 fix(monkey-shapes): 抖动改为整块同相位，局部过载才变红
8e1238d feat(monkey-frame): 参数改为 @export，可在编辑器细节面板直接调
f5f85aa feat(monkey-frame): 参数面板挪到 CanvasLayer，加 0-9 键盘调参
e78d6b6 feat(monkey-shapes): 桁架 FEM 正式替换启发式应力
07a0e6f perf(monkey-frame): 用 Packed 数组重写 FEM，实测定位瓶颈
fce05e4 perf(monkey-frame): 物理循环内强制 60Hz
e46069e perf(monkey-frame): 修复卡顿
3c9f219 feat(monkey-frame): 细度改为 2→8→32→128（矩形先切 2 个三角形）
73ee485 feat(monkey-frame): 反向密度开关，挂点可粗、远处可细
f132707 feat(monkey-frame): 接入桁架 FEM 静力解与平衡校核
9262d5e feat(monkey-frame): 递归四分三角网格（4/16/64）
69b7509 feat(monkey-frame): 过渡改为格心扇形，避免补线交叉
92c98b0 exp(monkey-frame): 对角线翻转为 TR→BL 试验
d15fe6d feat(monkey-frame): 过渡补线恢复为三角形对顶点并黄色高亮
e58cd6c fix(monkey-frame): 过渡改为共形三角网格
6d69b40 feat(monkey-frame): 过渡按最小三角形顶点（格心）连接
40f1fdc fix(monkey-frame): 过渡按三角形对顶点拆分
7b614ac fix(monkey-frame): 过渡只连粗格四角
e1525a8 feat(monkey-frame): 高低密度交界加三角过渡斜撑
6746276 fix(monkey-frame): 衰减半径改整数圈（按本级格单位），交界连通性断言
5b0147c fix(monkey-frame): 密度限定 2 的幂，交界统一共形拆杆
6d1daf9 feat(monkey-frame): 密度连续可调，去掉固定 2x/环数
a9fe634 feat(monkey-frame): LOD 密度与范围可调
b5c970c feat(monkey-frame): 只在挂点附近加密，外侧保持 1x1
1ef4a21 feat(monkey-frame): 框架密度加倍，挂点落回格点
f2a2ae4 feat(monkey-frame): 第二块 L 用吊耳对接挂到 T 下
f95a4f8 feat(monkey-frame): PBD 软框架原型
fb06536 feat(monkey-shapes): 塔吊式框架视图，挂点并入框架
8e05e62 fix(monkey-shapes): 受力改为树形静力学，加负载必须更红
2f063ef feat(monkey-shapes): D 键杆网调试视图（纯绘制）
e6fb087 feat(monkey-shapes): 虚拟杆网受力染色与抖动
fc5f6ec fix(monkey-shapes): 挂点带法线，仅允许面对面连接
22f699f fix(monkey-shapes): 加阻尼 + 120Hz 物理，缓解挂上抖动
d8149a9 fix(monkey-shapes): 去掉同色不能连的规则，任意挂点可互连
b584bda chore(monkey-shapes): 文案同步 80px
25a4568 chore(monkey-shapes): 单位格 80px，五块完整放进托盘
27fb769 fix(monkey-shapes): has_meta 替代 get_meta 默认值，避免报错
3f66771 feat(monkey-shapes): 猴块改为单位方格拼成（俄罗斯方块式）
e4315f2 fix(monkey-shapes): 关节两端保持碰撞，防止穿模
af0bf55 feat(monkey-shapes): 改用真物理刚体 + PinJoint2D 关节
904254e fix(monkey-shapes): 开局不落、整块丢上枝也能挂
### Uncommitted Changes
production/session-logs/.session-end.hash
production/session-logs/session-log.md
project.godot
---

## Session End: 20261215_172009
### Commits
dc385d7 fix(monkey-shapes): 抖动幅度改用整棵结构最大应力，整片同相位
741f3a9 fix(monkey-shapes): 抖动改为整块同相位，局部过载才变红
8e1238d feat(monkey-frame): 参数改为 @export，可在编辑器细节面板直接调
f5f85aa feat(monkey-frame): 参数面板挪到 CanvasLayer，加 0-9 键盘调参
e78d6b6 feat(monkey-shapes): 桁架 FEM 正式替换启发式应力
07a0e6f perf(monkey-frame): 用 Packed 数组重写 FEM，实测定位瓶颈
fce05e4 perf(monkey-frame): 物理循环内强制 60Hz
e46069e perf(monkey-frame): 修复卡顿
3c9f219 feat(monkey-frame): 细度改为 2→8→32→128（矩形先切 2 个三角形）
73ee485 feat(monkey-frame): 反向密度开关，挂点可粗、远处可细
f132707 feat(monkey-frame): 接入桁架 FEM 静力解与平衡校核
9262d5e feat(monkey-frame): 递归四分三角网格（4/16/64）
69b7509 feat(monkey-frame): 过渡改为格心扇形，避免补线交叉
92c98b0 exp(monkey-frame): 对角线翻转为 TR→BL 试验
d15fe6d feat(monkey-frame): 过渡补线恢复为三角形对顶点并黄色高亮
e58cd6c fix(monkey-frame): 过渡改为共形三角网格
6d69b40 feat(monkey-frame): 过渡按最小三角形顶点（格心）连接
40f1fdc fix(monkey-frame): 过渡按三角形对顶点拆分
7b614ac fix(monkey-frame): 过渡只连粗格四角
e1525a8 feat(monkey-frame): 高低密度交界加三角过渡斜撑
6746276 fix(monkey-frame): 衰减半径改整数圈（按本级格单位），交界连通性断言
5b0147c fix(monkey-frame): 密度限定 2 的幂，交界统一共形拆杆
6d1daf9 feat(monkey-frame): 密度连续可调，去掉固定 2x/环数
a9fe634 feat(monkey-frame): LOD 密度与范围可调
b5c970c feat(monkey-frame): 只在挂点附近加密，外侧保持 1x1
1ef4a21 feat(monkey-frame): 框架密度加倍，挂点落回格点
f2a2ae4 feat(monkey-frame): 第二块 L 用吊耳对接挂到 T 下
f95a4f8 feat(monkey-frame): PBD 软框架原型
fb06536 feat(monkey-shapes): 塔吊式框架视图，挂点并入框架
8e05e62 fix(monkey-shapes): 受力改为树形静力学，加负载必须更红
2f063ef feat(monkey-shapes): D 键杆网调试视图（纯绘制）
e6fb087 feat(monkey-shapes): 虚拟杆网受力染色与抖动
fc5f6ec fix(monkey-shapes): 挂点带法线，仅允许面对面连接
22f699f fix(monkey-shapes): 加阻尼 + 120Hz 物理，缓解挂上抖动
d8149a9 fix(monkey-shapes): 去掉同色不能连的规则，任意挂点可互连
b584bda chore(monkey-shapes): 文案同步 80px
25a4568 chore(monkey-shapes): 单位格 80px，五块完整放进托盘
27fb769 fix(monkey-shapes): has_meta 替代 get_meta 默认值，避免报错
3f66771 feat(monkey-shapes): 猴块改为单位方格拼成（俄罗斯方块式）
e4315f2 fix(monkey-shapes): 关节两端保持碰撞，防止穿模
af0bf55 feat(monkey-shapes): 改用真物理刚体 + PinJoint2D 关节
### Uncommitted Changes
production/session-logs/.session-end.hash
production/session-logs/session-log.md
project.godot
---

## Session End: 20261215_173137
### Commits
22c5491 feat(monkey-shapes): 整体移植 frame_main 桁架网格
dc385d7 fix(monkey-shapes): 抖动幅度改用整棵结构最大应力，整片同相位
741f3a9 fix(monkey-shapes): 抖动改为整块同相位，局部过载才变红
8e1238d feat(monkey-frame): 参数改为 @export，可在编辑器细节面板直接调
f5f85aa feat(monkey-frame): 参数面板挪到 CanvasLayer，加 0-9 键盘调参
e78d6b6 feat(monkey-shapes): 桁架 FEM 正式替换启发式应力
07a0e6f perf(monkey-frame): 用 Packed 数组重写 FEM，实测定位瓶颈
fce05e4 perf(monkey-frame): 物理循环内强制 60Hz
e46069e perf(monkey-frame): 修复卡顿
3c9f219 feat(monkey-frame): 细度改为 2→8→32→128（矩形先切 2 个三角形）
73ee485 feat(monkey-frame): 反向密度开关，挂点可粗、远处可细
f132707 feat(monkey-frame): 接入桁架 FEM 静力解与平衡校核
9262d5e feat(monkey-frame): 递归四分三角网格（4/16/64）
69b7509 feat(monkey-frame): 过渡改为格心扇形，避免补线交叉
92c98b0 exp(monkey-frame): 对角线翻转为 TR→BL 试验
d15fe6d feat(monkey-frame): 过渡补线恢复为三角形对顶点并黄色高亮
e58cd6c fix(monkey-frame): 过渡改为共形三角网格
6d69b40 feat(monkey-frame): 过渡按最小三角形顶点（格心）连接
40f1fdc fix(monkey-frame): 过渡按三角形对顶点拆分
7b614ac fix(monkey-frame): 过渡只连粗格四角
e1525a8 feat(monkey-frame): 高低密度交界加三角过渡斜撑
6746276 fix(monkey-frame): 衰减半径改整数圈（按本级格单位），交界连通性断言
5b0147c fix(monkey-frame): 密度限定 2 的幂，交界统一共形拆杆
6d1daf9 feat(monkey-frame): 密度连续可调，去掉固定 2x/环数
a9fe634 feat(monkey-frame): LOD 密度与范围可调
b5c970c feat(monkey-frame): 只在挂点附近加密，外侧保持 1x1
1ef4a21 feat(monkey-frame): 框架密度加倍，挂点落回格点
f2a2ae4 feat(monkey-frame): 第二块 L 用吊耳对接挂到 T 下
f95a4f8 feat(monkey-frame): PBD 软框架原型
fb06536 feat(monkey-shapes): 塔吊式框架视图，挂点并入框架
8e05e62 fix(monkey-shapes): 受力改为树形静力学，加负载必须更红
2f063ef feat(monkey-shapes): D 键杆网调试视图（纯绘制）
e6fb087 feat(monkey-shapes): 虚拟杆网受力染色与抖动
fc5f6ec fix(monkey-shapes): 挂点带法线，仅允许面对面连接
22f699f fix(monkey-shapes): 加阻尼 + 120Hz 物理，缓解挂上抖动
d8149a9 fix(monkey-shapes): 去掉同色不能连的规则，任意挂点可互连
b584bda chore(monkey-shapes): 文案同步 80px
25a4568 chore(monkey-shapes): 单位格 80px，五块完整放进托盘
27fb769 fix(monkey-shapes): has_meta 替代 get_meta 默认值，避免报错
3f66771 feat(monkey-shapes): 猴块改为单位方格拼成（俄罗斯方块式）
---

## Session End: 20261215_173303
### Commits
99a1111 tune(monkey-shapes): 加重方块手感（重力 2.4x、质量随格数、低线阻/高角阻、摩擦 1 无弹跳）
22c5491 feat(monkey-shapes): 整体移植 frame_main 桁架网格
dc385d7 fix(monkey-shapes): 抖动幅度改用整棵结构最大应力，整片同相位
741f3a9 fix(monkey-shapes): 抖动改为整块同相位，局部过载才变红
8e1238d feat(monkey-frame): 参数改为 @export，可在编辑器细节面板直接调
f5f85aa feat(monkey-frame): 参数面板挪到 CanvasLayer，加 0-9 键盘调参
e78d6b6 feat(monkey-shapes): 桁架 FEM 正式替换启发式应力
07a0e6f perf(monkey-frame): 用 Packed 数组重写 FEM，实测定位瓶颈
fce05e4 perf(monkey-frame): 物理循环内强制 60Hz
e46069e perf(monkey-frame): 修复卡顿
3c9f219 feat(monkey-frame): 细度改为 2→8→32→128（矩形先切 2 个三角形）
73ee485 feat(monkey-frame): 反向密度开关，挂点可粗、远处可细
f132707 feat(monkey-frame): 接入桁架 FEM 静力解与平衡校核
9262d5e feat(monkey-frame): 递归四分三角网格（4/16/64）
69b7509 feat(monkey-frame): 过渡改为格心扇形，避免补线交叉
92c98b0 exp(monkey-frame): 对角线翻转为 TR→BL 试验
d15fe6d feat(monkey-frame): 过渡补线恢复为三角形对顶点并黄色高亮
e58cd6c fix(monkey-frame): 过渡改为共形三角网格
6d69b40 feat(monkey-frame): 过渡按最小三角形顶点（格心）连接
40f1fdc fix(monkey-frame): 过渡按三角形对顶点拆分
7b614ac fix(monkey-frame): 过渡只连粗格四角
e1525a8 feat(monkey-frame): 高低密度交界加三角过渡斜撑
6746276 fix(monkey-frame): 衰减半径改整数圈（按本级格单位），交界连通性断言
5b0147c fix(monkey-frame): 密度限定 2 的幂，交界统一共形拆杆
6d1daf9 feat(monkey-frame): 密度连续可调，去掉固定 2x/环数
a9fe634 feat(monkey-frame): LOD 密度与范围可调
b5c970c feat(monkey-frame): 只在挂点附近加密，外侧保持 1x1
1ef4a21 feat(monkey-frame): 框架密度加倍，挂点落回格点
f2a2ae4 feat(monkey-frame): 第二块 L 用吊耳对接挂到 T 下
f95a4f8 feat(monkey-frame): PBD 软框架原型
fb06536 feat(monkey-shapes): 塔吊式框架视图，挂点并入框架
8e05e62 fix(monkey-shapes): 受力改为树形静力学，加负载必须更红
2f063ef feat(monkey-shapes): D 键杆网调试视图（纯绘制）
e6fb087 feat(monkey-shapes): 虚拟杆网受力染色与抖动
fc5f6ec fix(monkey-shapes): 挂点带法线，仅允许面对面连接
22f699f fix(monkey-shapes): 加阻尼 + 120Hz 物理，缓解挂上抖动
d8149a9 fix(monkey-shapes): 去掉同色不能连的规则，任意挂点可互连
b584bda chore(monkey-shapes): 文案同步 80px
25a4568 chore(monkey-shapes): 单位格 80px，五块完整放进托盘
27fb769 fix(monkey-shapes): has_meta 替代 get_meta 默认值，避免报错
3f66771 feat(monkey-shapes): 猴块改为单位方格拼成（俄罗斯方块式）
---

## Session End: 20261216_105122
### Uncommitted Changes
production/session-logs/.session-end.hash
production/session-logs/session-log.md
---

## Session End: 20261216_105611
### Commits
e48662b fix: 恢复竖切场景引用的两张背景图，其余截图仍在仓库外
a7bd69c chore: 调试截图移出仓库（改存 ~/Pictures/MonkeyMoon/shots）
---

## Session End: 20261216_110154
### Commits
6d333bc refactor: 游戏代码从 prototypes 移到 src/game，主场景切到 board.tscn
e48662b fix: 恢复竖切场景引用的两张背景图，其余截图仍在仓库外
a7bd69c chore: 调试截图移出仓库（改存 ~/Pictures/MonkeyMoon/shots）
---

## Session End: 20261216_110601
### Commits
ea08f1b chore: 移除误提交的 Godot 编辑器缓存目录
bc2290b refactor: Godot 工程整体移入 godot/，根目录只保留工作室文件
1ced7b8 docs: 根 README 说明 Godot 与 DSGS 目录边界；忽略 .tmp
6d333bc refactor: 游戏代码从 prototypes 移到 src/game，主场景切到 board.tscn
e48662b fix: 恢复竖切场景引用的两张背景图，其余截图仍在仓库外
a7bd69c chore: 调试截图移出仓库（改存 ~/Pictures/MonkeyMoon/shots）
---

## Session End: 20261216_111216
### Commits
81687bb chore: 框架适配 godot/ 子目录（engine.project_dir、parse-check、coherence）
ea08f1b chore: 移除误提交的 Godot 编辑器缓存目录
bc2290b refactor: Godot 工程整体移入 godot/，根目录只保留工作室文件
1ced7b8 docs: 根 README 说明 Godot 与 DSGS 目录边界；忽略 .tmp
6d333bc refactor: 游戏代码从 prototypes 移到 src/game，主场景切到 board.tscn
e48662b fix: 恢复竖切场景引用的两张背景图，其余截图仍在仓库外
a7bd69c chore: 调试截图移出仓库（改存 ~/Pictures/MonkeyMoon/shots）
---

## Archived Session State: 20261216_111406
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

---

## Session End: 20261216_111406
### Commits
5788c1f docs: 更新会话状态（GDD 20 篇、竖切、方块原型与目录重构）
81687bb chore: 框架适配 godot/ 子目录（engine.project_dir、parse-check、coherence）
ea08f1b chore: 移除误提交的 Godot 编辑器缓存目录
bc2290b refactor: Godot 工程整体移入 godot/，根目录只保留工作室文件
1ced7b8 docs: 根 README 说明 Godot 与 DSGS 目录边界；忽略 .tmp
6d333bc refactor: 游戏代码从 prototypes 移到 src/game，主场景切到 board.tscn
e48662b fix: 恢复竖切场景引用的两张背景图，其余截图仍在仓库外
a7bd69c chore: 调试截图移出仓库（改存 ~/Pictures/MonkeyMoon/shots）
### Uncommitted Changes
production/session-logs/.active-state.hash
production/session-logs/.session-end.hash
production/session-logs/session-log.md
---

## Session End: 20261216_113035
### Commits
a47d680 refactor: 猴块/挂点/树枝/地面全部搬进编辑器场景树
5788c1f docs: 更新会话状态（GDD 20 篇、竖切、方块原型与目录重构）
81687bb chore: 框架适配 godot/ 子目录（engine.project_dir、parse-check、coherence）
ea08f1b chore: 移除误提交的 Godot 编辑器缓存目录
bc2290b refactor: Godot 工程整体移入 godot/，根目录只保留工作室文件
1ced7b8 docs: 根 README 说明 Godot 与 DSGS 目录边界；忽略 .tmp
6d333bc refactor: 游戏代码从 prototypes 移到 src/game，主场景切到 board.tscn
e48662b fix: 恢复竖切场景引用的两张背景图，其余截图仍在仓库外
a7bd69c chore: 调试截图移出仓库（改存 ~/Pictures/MonkeyMoon/shots）
### Uncommitted Changes
production/session-logs/.active-state.hash
production/session-logs/.session-end.hash
production/session-logs/session-log.md
---

## Session End: 20261216_113709
### Commits
13374e2 fix: 关节白点改画在块锚点上；记录场景优先原则
a47d680 refactor: 猴块/挂点/树枝/地面全部搬进编辑器场景树
5788c1f docs: 更新会话状态（GDD 20 篇、竖切、方块原型与目录重构）
81687bb chore: 框架适配 godot/ 子目录（engine.project_dir、parse-check、coherence）
ea08f1b chore: 移除误提交的 Godot 编辑器缓存目录
bc2290b refactor: Godot 工程整体移入 godot/，根目录只保留工作室文件
1ced7b8 docs: 根 README 说明 Godot 与 DSGS 目录边界；忽略 .tmp
6d333bc refactor: 游戏代码从 prototypes 移到 src/game，主场景切到 board.tscn
e48662b fix: 恢复竖切场景引用的两张背景图，其余截图仍在仓库外
a7bd69c chore: 调试截图移出仓库（改存 ~/Pictures/MonkeyMoon/shots）
### Uncommitted Changes
production/session-logs/.active-state.hash
production/session-logs/.session-end.hash
production/session-logs/session-log.md
---

## Session End: 20261216_153410
### Commits
add61fc feat: 受力框架参数改中文导出名并补中文说明
13374e2 fix: 关节白点改画在块锚点上；记录场景优先原则
a47d680 refactor: 猴块/挂点/树枝/地面全部搬进编辑器场景树
5788c1f docs: 更新会话状态（GDD 20 篇、竖切、方块原型与目录重构）
81687bb chore: 框架适配 godot/ 子目录（engine.project_dir、parse-check、coherence）
ea08f1b chore: 移除误提交的 Godot 编辑器缓存目录
bc2290b refactor: Godot 工程整体移入 godot/，根目录只保留工作室文件
1ced7b8 docs: 根 README 说明 Godot 与 DSGS 目录边界；忽略 .tmp
6d333bc refactor: 游戏代码从 prototypes 移到 src/game，主场景切到 board.tscn
e48662b fix: 恢复竖切场景引用的两张背景图，其余截图仍在仓库外
a7bd69c chore: 调试截图移出仓库（改存 ~/Pictures/MonkeyMoon/shots）
### Uncommitted Changes
production/session-logs/.active-state.hash
production/session-logs/.session-end.hash
production/session-logs/session-log.md
---

## Session End: 20261216_153745
### Commits
74db4c6 feat: 物理手感与吸附参数改中文属性名；记录中文命名优先规则
add61fc feat: 受力框架参数改中文导出名并补中文说明
13374e2 fix: 关节白点改画在块锚点上；记录场景优先原则
a47d680 refactor: 猴块/挂点/树枝/地面全部搬进编辑器场景树
5788c1f docs: 更新会话状态（GDD 20 篇、竖切、方块原型与目录重构）
81687bb chore: 框架适配 godot/ 子目录（engine.project_dir、parse-check、coherence）
ea08f1b chore: 移除误提交的 Godot 编辑器缓存目录
bc2290b refactor: Godot 工程整体移入 godot/，根目录只保留工作室文件
1ced7b8 docs: 根 README 说明 Godot 与 DSGS 目录边界；忽略 .tmp
6d333bc refactor: 游戏代码从 prototypes 移到 src/game，主场景切到 board.tscn
e48662b fix: 恢复竖切场景引用的两张背景图，其余截图仍在仓库外
a7bd69c chore: 调试截图移出仓库（改存 ~/Pictures/MonkeyMoon/shots）
### Uncommitted Changes
production/session-logs/.active-state.hash
production/session-logs/.session-end.hash
production/session-logs/session-log.md
---

## Session End: 20261216_170715
### Commits
5b35bf3 feat: 把刚度与迭代次数接入新游戏的受力框架参数
74db4c6 feat: 物理手感与吸附参数改中文属性名；记录中文命名优先规则
add61fc feat: 受力框架参数改中文导出名并补中文说明
13374e2 fix: 关节白点改画在块锚点上；记录场景优先原则
a47d680 refactor: 猴块/挂点/树枝/地面全部搬进编辑器场景树
5788c1f docs: 更新会话状态（GDD 20 篇、竖切、方块原型与目录重构）
81687bb chore: 框架适配 godot/ 子目录（engine.project_dir、parse-check、coherence）
ea08f1b chore: 移除误提交的 Godot 编辑器缓存目录
bc2290b refactor: Godot 工程整体移入 godot/，根目录只保留工作室文件
1ced7b8 docs: 根 README 说明 Godot 与 DSGS 目录边界；忽略 .tmp
6d333bc refactor: 游戏代码从 prototypes 移到 src/game，主场景切到 board.tscn
e48662b fix: 恢复竖切场景引用的两张背景图，其余截图仍在仓库外
a7bd69c chore: 调试截图移出仓库（改存 ~/Pictures/MonkeyMoon/shots）
### Uncommitted Changes
production/session-logs/.active-state.hash
production/session-logs/.session-end.hash
production/session-logs/session-log.md
---

## Session End: 20261216_171059
### Commits
887a822 feat: 受力框架参数下放到每只猴子，命名对齐原型
5b35bf3 feat: 把刚度与迭代次数接入新游戏的受力框架参数
74db4c6 feat: 物理手感与吸附参数改中文属性名；记录中文命名优先规则
add61fc feat: 受力框架参数改中文导出名并补中文说明
13374e2 fix: 关节白点改画在块锚点上；记录场景优先原则
a47d680 refactor: 猴块/挂点/树枝/地面全部搬进编辑器场景树
5788c1f docs: 更新会话状态（GDD 20 篇、竖切、方块原型与目录重构）
81687bb chore: 框架适配 godot/ 子目录（engine.project_dir、parse-check、coherence）
ea08f1b chore: 移除误提交的 Godot 编辑器缓存目录
bc2290b refactor: Godot 工程整体移入 godot/，根目录只保留工作室文件
1ced7b8 docs: 根 README 说明 Godot 与 DSGS 目录边界；忽略 .tmp
6d333bc refactor: 游戏代码从 prototypes 移到 src/game，主场景切到 board.tscn
e48662b fix: 恢复竖切场景引用的两张背景图，其余截图仍在仓库外
a7bd69c chore: 调试截图移出仓库（改存 ~/Pictures/MonkeyMoon/shots）
### Uncommitted Changes
production/session-logs/.active-state.hash
production/session-logs/.session-end.hash
production/session-logs/session-log.md
---

## Session End: 20261216_172058
### Commits
4dca9ab fix: 默认不显示受力框架线，开关移到检查器导出项
dac82cd refactor: 去掉自制运行时滑杆，改用编辑器远程检查器调参
887a822 feat: 受力框架参数下放到每只猴子，命名对齐原型
5b35bf3 feat: 把刚度与迭代次数接入新游戏的受力框架参数
74db4c6 feat: 物理手感与吸附参数改中文属性名；记录中文命名优先规则
add61fc feat: 受力框架参数改中文导出名并补中文说明
13374e2 fix: 关节白点改画在块锚点上；记录场景优先原则
a47d680 refactor: 猴块/挂点/树枝/地面全部搬进编辑器场景树
5788c1f docs: 更新会话状态（GDD 20 篇、竖切、方块原型与目录重构）
81687bb chore: 框架适配 godot/ 子目录（engine.project_dir、parse-check、coherence）
ea08f1b chore: 移除误提交的 Godot 编辑器缓存目录
bc2290b refactor: Godot 工程整体移入 godot/，根目录只保留工作室文件
1ced7b8 docs: 根 README 说明 Godot 与 DSGS 目录边界；忽略 .tmp
6d333bc refactor: 游戏代码从 prototypes 移到 src/game，主场景切到 board.tscn
e48662b fix: 恢复竖切场景引用的两张背景图，其余截图仍在仓库外
a7bd69c chore: 调试截图移出仓库（改存 ~/Pictures/MonkeyMoon/shots）
### Uncommitted Changes
production/session-logs/.active-state.hash
production/session-logs/.session-end.hash
production/session-logs/session-log.md
---

## Session End: 20261216_173123
### Commits
204746a chore: 清掉已删 debug_panel 的 .uid 残留
95787df refactor: 删除旧桁架绘制与逐格应力，只保留 FEM 一套可视化
be4738c fix: 打开杆网时隐藏格子描边，避免两版框线叠在一起
4dca9ab fix: 默认不显示受力框架线，开关移到检查器导出项
dac82cd refactor: 去掉自制运行时滑杆，改用编辑器远程检查器调参
887a822 feat: 受力框架参数下放到每只猴子，命名对齐原型
5b35bf3 feat: 把刚度与迭代次数接入新游戏的受力框架参数
74db4c6 feat: 物理手感与吸附参数改中文属性名；记录中文命名优先规则
add61fc feat: 受力框架参数改中文导出名并补中文说明
13374e2 fix: 关节白点改画在块锚点上；记录场景优先原则
a47d680 refactor: 猴块/挂点/树枝/地面全部搬进编辑器场景树
5788c1f docs: 更新会话状态（GDD 20 篇、竖切、方块原型与目录重构）
81687bb chore: 框架适配 godot/ 子目录（engine.project_dir、parse-check、coherence）
ea08f1b chore: 移除误提交的 Godot 编辑器缓存目录
bc2290b refactor: Godot 工程整体移入 godot/，根目录只保留工作室文件
1ced7b8 docs: 根 README 说明 Godot 与 DSGS 目录边界；忽略 .tmp
6d333bc refactor: 游戏代码从 prototypes 移到 src/game，主场景切到 board.tscn
e48662b fix: 恢复竖切场景引用的两张背景图，其余截图仍在仓库外
a7bd69c chore: 调试截图移出仓库（改存 ~/Pictures/MonkeyMoon/shots）
### Uncommitted Changes
production/session-logs/.active-state.hash
production/session-logs/.session-end.hash
production/session-logs/session-log.md
---

## Session End: 20261216_174010
### Commits
48d7e23 fix: 未挂上的块也生成空载杆网，检查器开关随时能显示框架
204746a chore: 清掉已删 debug_panel 的 .uid 残留
95787df refactor: 删除旧桁架绘制与逐格应力，只保留 FEM 一套可视化
be4738c fix: 打开杆网时隐藏格子描边，避免两版框线叠在一起
4dca9ab fix: 默认不显示受力框架线，开关移到检查器导出项
dac82cd refactor: 去掉自制运行时滑杆，改用编辑器远程检查器调参
887a822 feat: 受力框架参数下放到每只猴子，命名对齐原型
5b35bf3 feat: 把刚度与迭代次数接入新游戏的受力框架参数
74db4c6 feat: 物理手感与吸附参数改中文属性名；记录中文命名优先规则
add61fc feat: 受力框架参数改中文导出名并补中文说明
13374e2 fix: 关节白点改画在块锚点上；记录场景优先原则
a47d680 refactor: 猴块/挂点/树枝/地面全部搬进编辑器场景树
5788c1f docs: 更新会话状态（GDD 20 篇、竖切、方块原型与目录重构）
81687bb chore: 框架适配 godot/ 子目录（engine.project_dir、parse-check、coherence）
ea08f1b chore: 移除误提交的 Godot 编辑器缓存目录
bc2290b refactor: Godot 工程整体移入 godot/，根目录只保留工作室文件
1ced7b8 docs: 根 README 说明 Godot 与 DSGS 目录边界；忽略 .tmp
6d333bc refactor: 游戏代码从 prototypes 移到 src/game，主场景切到 board.tscn
e48662b fix: 恢复竖切场景引用的两张背景图，其余截图仍在仓库外
a7bd69c chore: 调试截图移出仓库（改存 ~/Pictures/MonkeyMoon/shots）
### Uncommitted Changes
production/session-logs/.active-state.hash
production/session-logs/.session-end.hash
production/session-logs/session-log.md
---

## Session End: 20261216_174424
### Commits
fc913ef fix: 铰链结构不再无限抖——相连块禁碰撞 + 静置自动休眠
48d7e23 fix: 未挂上的块也生成空载杆网，检查器开关随时能显示框架
204746a chore: 清掉已删 debug_panel 的 .uid 残留
95787df refactor: 删除旧桁架绘制与逐格应力，只保留 FEM 一套可视化
be4738c fix: 打开杆网时隐藏格子描边，避免两版框线叠在一起
4dca9ab fix: 默认不显示受力框架线，开关移到检查器导出项
dac82cd refactor: 去掉自制运行时滑杆，改用编辑器远程检查器调参
887a822 feat: 受力框架参数下放到每只猴子，命名对齐原型
5b35bf3 feat: 把刚度与迭代次数接入新游戏的受力框架参数
74db4c6 feat: 物理手感与吸附参数改中文属性名；记录中文命名优先规则
add61fc feat: 受力框架参数改中文导出名并补中文说明
13374e2 fix: 关节白点改画在块锚点上；记录场景优先原则
a47d680 refactor: 猴块/挂点/树枝/地面全部搬进编辑器场景树
5788c1f docs: 更新会话状态（GDD 20 篇、竖切、方块原型与目录重构）
81687bb chore: 框架适配 godot/ 子目录（engine.project_dir、parse-check、coherence）
ea08f1b chore: 移除误提交的 Godot 编辑器缓存目录
bc2290b refactor: Godot 工程整体移入 godot/，根目录只保留工作室文件
1ced7b8 docs: 根 README 说明 Godot 与 DSGS 目录边界；忽略 .tmp
6d333bc refactor: 游戏代码从 prototypes 移到 src/game，主场景切到 board.tscn
e48662b fix: 恢复竖切场景引用的两张背景图，其余截图仍在仓库外
a7bd69c chore: 调试截图移出仓库（改存 ~/Pictures/MonkeyMoon/shots）
### Uncommitted Changes
production/session-logs/.active-state.hash
production/session-logs/.session-end.hash
production/session-logs/session-log.md
---

## Session End: 20261216_174545
### Commits
51b5d3c refactor: 取消 LOD 分级，整块统一网格细度（可调 1/N 格）
fc913ef fix: 铰链结构不再无限抖——相连块禁碰撞 + 静置自动休眠
48d7e23 fix: 未挂上的块也生成空载杆网，检查器开关随时能显示框架
204746a chore: 清掉已删 debug_panel 的 .uid 残留
95787df refactor: 删除旧桁架绘制与逐格应力，只保留 FEM 一套可视化
be4738c fix: 打开杆网时隐藏格子描边，避免两版框线叠在一起
4dca9ab fix: 默认不显示受力框架线，开关移到检查器导出项
dac82cd refactor: 去掉自制运行时滑杆，改用编辑器远程检查器调参
887a822 feat: 受力框架参数下放到每只猴子，命名对齐原型
5b35bf3 feat: 把刚度与迭代次数接入新游戏的受力框架参数
74db4c6 feat: 物理手感与吸附参数改中文属性名；记录中文命名优先规则
add61fc feat: 受力框架参数改中文导出名并补中文说明
13374e2 fix: 关节白点改画在块锚点上；记录场景优先原则
a47d680 refactor: 猴块/挂点/树枝/地面全部搬进编辑器场景树
5788c1f docs: 更新会话状态（GDD 20 篇、竖切、方块原型与目录重构）
81687bb chore: 框架适配 godot/ 子目录（engine.project_dir、parse-check、coherence）
ea08f1b chore: 移除误提交的 Godot 编辑器缓存目录
bc2290b refactor: Godot 工程整体移入 godot/，根目录只保留工作室文件
1ced7b8 docs: 根 README 说明 Godot 与 DSGS 目录边界；忽略 .tmp
6d333bc refactor: 游戏代码从 prototypes 移到 src/game，主场景切到 board.tscn
e48662b fix: 恢复竖切场景引用的两张背景图，其余截图仍在仓库外
a7bd69c chore: 调试截图移出仓库（改存 ~/Pictures/MonkeyMoon/shots）
### Uncommitted Changes
production/session-logs/.active-state.hash
production/session-logs/.session-end.hash
production/session-logs/session-log.md
---

## Session End: 20261216_175240
### Commits
bd236fe ui: 去掉已删除的 D 键/Debug 面板提示，改为检查器调参
51b5d3c refactor: 取消 LOD 分级，整块统一网格细度（可调 1/N 格）
fc913ef fix: 铰链结构不再无限抖——相连块禁碰撞 + 静置自动休眠
48d7e23 fix: 未挂上的块也生成空载杆网，检查器开关随时能显示框架
204746a chore: 清掉已删 debug_panel 的 .uid 残留
95787df refactor: 删除旧桁架绘制与逐格应力，只保留 FEM 一套可视化
be4738c fix: 打开杆网时隐藏格子描边，避免两版框线叠在一起
4dca9ab fix: 默认不显示受力框架线，开关移到检查器导出项
dac82cd refactor: 去掉自制运行时滑杆，改用编辑器远程检查器调参
887a822 feat: 受力框架参数下放到每只猴子，命名对齐原型
5b35bf3 feat: 把刚度与迭代次数接入新游戏的受力框架参数
74db4c6 feat: 物理手感与吸附参数改中文属性名；记录中文命名优先规则
add61fc feat: 受力框架参数改中文导出名并补中文说明
13374e2 fix: 关节白点改画在块锚点上；记录场景优先原则
a47d680 refactor: 猴块/挂点/树枝/地面全部搬进编辑器场景树
5788c1f docs: 更新会话状态（GDD 20 篇、竖切、方块原型与目录重构）
81687bb chore: 框架适配 godot/ 子目录（engine.project_dir、parse-check、coherence）
ea08f1b chore: 移除误提交的 Godot 编辑器缓存目录
bc2290b refactor: Godot 工程整体移入 godot/，根目录只保留工作室文件
1ced7b8 docs: 根 README 说明 Godot 与 DSGS 目录边界；忽略 .tmp
6d333bc refactor: 游戏代码从 prototypes 移到 src/game，主场景切到 board.tscn
e48662b fix: 恢复竖切场景引用的两张背景图，其余截图仍在仓库外
a7bd69c chore: 调试截图移出仓库（改存 ~/Pictures/MonkeyMoon/shots）
### Uncommitted Changes
production/session-logs/.active-state.hash
production/session-logs/.session-end.hash
production/session-logs/session-log.md
---

## Session End: 20261216_175547
### Commits
60d599d fix: 杆网算完不重绘，导致检查器开关看起来没效果
bd236fe ui: 去掉已删除的 D 键/Debug 面板提示，改为检查器调参
51b5d3c refactor: 取消 LOD 分级，整块统一网格细度（可调 1/N 格）
fc913ef fix: 铰链结构不再无限抖——相连块禁碰撞 + 静置自动休眠
48d7e23 fix: 未挂上的块也生成空载杆网，检查器开关随时能显示框架
204746a chore: 清掉已删 debug_panel 的 .uid 残留
95787df refactor: 删除旧桁架绘制与逐格应力，只保留 FEM 一套可视化
be4738c fix: 打开杆网时隐藏格子描边，避免两版框线叠在一起
4dca9ab fix: 默认不显示受力框架线，开关移到检查器导出项
dac82cd refactor: 去掉自制运行时滑杆，改用编辑器远程检查器调参
887a822 feat: 受力框架参数下放到每只猴子，命名对齐原型
5b35bf3 feat: 把刚度与迭代次数接入新游戏的受力框架参数
74db4c6 feat: 物理手感与吸附参数改中文属性名；记录中文命名优先规则
add61fc feat: 受力框架参数改中文导出名并补中文说明
13374e2 fix: 关节白点改画在块锚点上；记录场景优先原则
a47d680 refactor: 猴块/挂点/树枝/地面全部搬进编辑器场景树
5788c1f docs: 更新会话状态（GDD 20 篇、竖切、方块原型与目录重构）
81687bb chore: 框架适配 godot/ 子目录（engine.project_dir、parse-check、coherence）
ea08f1b chore: 移除误提交的 Godot 编辑器缓存目录
bc2290b refactor: Godot 工程整体移入 godot/，根目录只保留工作室文件
1ced7b8 docs: 根 README 说明 Godot 与 DSGS 目录边界；忽略 .tmp
6d333bc refactor: 游戏代码从 prototypes 移到 src/game，主场景切到 board.tscn
e48662b fix: 恢复竖切场景引用的两张背景图，其余截图仍在仓库外
a7bd69c chore: 调试截图移出仓库（改存 ~/Pictures/MonkeyMoon/shots）
### Uncommitted Changes
production/session-logs/.active-state.hash
production/session-logs/.session-end.hash
production/session-logs/session-log.md
---

## Session End: 20261216_180109
### Commits
5cac990 fix: 恢复相连块之间的碰撞
60d599d fix: 杆网算完不重绘，导致检查器开关看起来没效果
bd236fe ui: 去掉已删除的 D 键/Debug 面板提示，改为检查器调参
51b5d3c refactor: 取消 LOD 分级，整块统一网格细度（可调 1/N 格）
fc913ef fix: 铰链结构不再无限抖——相连块禁碰撞 + 静置自动休眠
48d7e23 fix: 未挂上的块也生成空载杆网，检查器开关随时能显示框架
204746a chore: 清掉已删 debug_panel 的 .uid 残留
95787df refactor: 删除旧桁架绘制与逐格应力，只保留 FEM 一套可视化
be4738c fix: 打开杆网时隐藏格子描边，避免两版框线叠在一起
4dca9ab fix: 默认不显示受力框架线，开关移到检查器导出项
dac82cd refactor: 去掉自制运行时滑杆，改用编辑器远程检查器调参
887a822 feat: 受力框架参数下放到每只猴子，命名对齐原型
5b35bf3 feat: 把刚度与迭代次数接入新游戏的受力框架参数
74db4c6 feat: 物理手感与吸附参数改中文属性名；记录中文命名优先规则
add61fc feat: 受力框架参数改中文导出名并补中文说明
13374e2 fix: 关节白点改画在块锚点上；记录场景优先原则
a47d680 refactor: 猴块/挂点/树枝/地面全部搬进编辑器场景树
5788c1f docs: 更新会话状态（GDD 20 篇、竖切、方块原型与目录重构）
81687bb chore: 框架适配 godot/ 子目录（engine.project_dir、parse-check、coherence）
ea08f1b chore: 移除误提交的 Godot 编辑器缓存目录
bc2290b refactor: Godot 工程整体移入 godot/，根目录只保留工作室文件
1ced7b8 docs: 根 README 说明 Godot 与 DSGS 目录边界；忽略 .tmp
6d333bc refactor: 游戏代码从 prototypes 移到 src/game，主场景切到 board.tscn
e48662b fix: 恢复竖切场景引用的两张背景图，其余截图仍在仓库外
a7bd69c chore: 调试截图移出仓库（改存 ~/Pictures/MonkeyMoon/shots）
### Uncommitted Changes
production/session-logs/.active-state.hash
production/session-logs/.session-end.hash
production/session-logs/session-log.md
---

## Session End: 20261217_141138
### Commits
0f4891c fix: 挂块不再卡帧、铰接块不再互顶
### Uncommitted Changes
production/session-logs/.active-state.hash
production/session-logs/.session-end.hash
production/session-logs/session-log.md
---

## Session End: 20261217_142452
### Commits
62fa663 fix: 铰点恢复刚性（softness=0），避免软铰拉伸看起来像没碰撞
0f4891c fix: 挂块不再卡帧、铰接块不再互顶
### Uncommitted Changes
production/session-logs/.active-state.hash
production/session-logs/.session-end.hash
production/session-logs/session-log.md
---

## Archived Session State: 20261217_161658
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

## Session 2026-12-17（方块物理手感修复）

- 用户报“碰撞失效、挂点会卡、不自然”。已修 `board.gd`：挂接清 `quiet` 并唤醒双方、`joint.disable_collision=true`、`_overlaps` 用旋转多边形并纳入目标块、`_build_parent_map` 锚点索引交换、`_stress_tick` 3000us 预算放进循环内；`piece.gd` 默认 `网格细度` 4→2；新增 `test_joint.gd`；`README.md` 同步测试清单与参数。
- 验证：headless 5 测试全 PASS（board/settle/stress/attach_perf/joint）；改后单块求解 3–4.5ms（改前 65–100ms），最大帧间隔约 15ms（改前 58–88ms）。
- 遗留：摆动峰值铰点拉开 46px（静止 11.8px）；相连块不互碰，摆动时可叠进父块（945px²）；`solver_iterations=64`、`default_constraint_bias=0.8` 实测无改善，已还原。树枝碰撞体仍未做。未提交。

---

## Session End: 20261217_161658
### Commits
62fa663 fix: 铰点恢复刚性（softness=0），避免软铰拉伸看起来像没碰撞
0f4891c fix: 挂块不再卡帧、铰接块不再互顶
### Uncommitted Changes
godot/src/game/README.md
godot/src/game/board.gd
godot/src/game/piece.gd
production/session-logs/.active-state.hash
production/session-logs/.session-end.hash
production/session-logs/session-log.md
production/session-state/active.md
---

## Archived Session State: 20261217_163621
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

---

## Archived Session State: 20261217_181249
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

---

## Session End: 20261217_181249
### Commits
62fa663 fix: 铰点恢复刚性（softness=0），避免软铰拉伸看起来像没碰撞
0f4891c fix: 挂块不再卡帧、铰接块不再互顶
### Uncommitted Changes
godot/src/game/README.md
godot/src/game/board.gd
godot/src/game/piece.gd
godot/src/game/test_settle.gd
production/session-logs/.active-state.hash
production/session-logs/.session-end.hash
production/session-logs/session-log.md
production/session-state/active.md
---

## Archived Session State: 20261217_185740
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

---

## Archived Session State: 20261218_142620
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

---

## Session End: 20261218_142620
### Uncommitted Changes
godot/src/game/README.md
godot/src/game/board.gd
godot/src/game/piece.gd
godot/src/game/test_settle.gd
production/session-logs/.active-state.hash
production/session-logs/.session-end.hash
production/session-logs/session-log.md
production/session-state/active.md
---

## Archived Session State: 20261218_152818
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

---

## Archived Session State: 20261218_155400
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


---

## Session End: 20261218_155400
### Uncommitted Changes
godot/src/game/README.md
godot/src/game/board.gd
godot/src/game/board.tscn
godot/src/game/piece.gd
godot/src/game/test_settle.gd
production/session-logs/.active-state.hash
production/session-logs/.session-end.hash
production/session-logs/session-log.md
production/session-state/active.md
---

## Archived Session State: 20261218_162250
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

---

## Session End: 20261218_162250
### Uncommitted Changes
godot/src/game/README.md
godot/src/game/board.gd
godot/src/game/board.tscn
godot/src/game/piece.gd
godot/src/game/test_settle.gd
godot/src/game/test_stress.gd
production/session-logs/.active-state.hash
production/session-logs/.session-end.hash
production/session-logs/session-log.md
production/session-state/active.md
---

## Session End: 20261218_164005
### Commits
62f0d3c feat: 猴子块改为真软体，节点碰撞随受力形变
---

## Session End: 20261218_164655
### Commits
62f0d3c feat: 猴子块改为真软体，节点碰撞随受力形变
### Uncommitted Changes
production/session-logs/.session-end.hash
production/session-logs/session-log.md
---

