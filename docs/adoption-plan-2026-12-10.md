# Adoption Plan

> **Generated**: 2026-12-10
> **Project phase**: Systems Design
> **Engine**: Godot 4.7 / GDScript（Compatibility 渲染，Godot Physics 2D）
> **Template version**: v1.0+

按顺序做，做完一项勾一项。可随时重跑 `/adopt` 复查剩余缺口。

> **关于工时**：HIGH 第 2b 项（设计文档迁移）不是格式微调，是把 ~1900 行中文全案
> 重新分配到模板 GDD 的八段结构里，预计 2–3 个工作会话；其余各项合计约 1 小时。
> 审计阶段的"总计 2 小时"只覆盖格式性条目，不含重写设计文档本身。

---

## Step 1: Fix Blocking Gaps

无。本项目阻塞级问题为零：无 systems-index 括号状态值、无缺 `## Status` 的 ADR、
`project.yaml` 已存在故非 v1.0 待迁移项目。

---

## Step 2: Fix High-Priority Gaps

### 2a. 建立 systems-index.md（所有下游技能的前置）
`design/gdd/` 里目前只有概念稿，框架不知道这个游戏有几个系统，`/create-epics`、
`/gate-check`、`/design-system` 都无从下手。
修复：`/map-systems`，输入为 `docs/game-design/02-设计方案.md`（玩法全案）。
产出：`design/gdd/systems-index.md`（系统名 / Layer / Priority / Status，Status 只写
`Not Started`/`In Progress`/`In Review`/`Designed`/`Approved`/`Needs Revision`）。
**时间**：30 min
- [ ] systems-index.md 建立，Status 无括号后缀

### 2b. 把 3 份野生设计文档迁移为模板 GDD
`docs/game-design/01-项目报告.md`、`02-设计方案.md`、`03-Godot技术方案.md` 的八段
（Overview / Player Fantasy / Detailed Rules / Formulas / Edge Cases / Dependencies /
Tuning Knobs / Acceptance Criteria）全部缺席，`/design-review` 与 `/create-stories`
读不到任何一段。
修复：按 systems-index 拆出的系统，逐个跑
`/design-system retrofit design/gdd/[system].md`，把 02 的规则/数值、03 的接口契约
搬进对应系统 GDD。**保留 `docs/game-design/` 原件不动**，它们是唯一权威来源。
迁移时必须顺手修正以下内容缺陷（否则会照抄进验收标准）：
- A1-07 的 optimal 写 4 只，但 3 只即可够到（2×1.2+3.5+2.0=7.9≥7.8 按图口径；按公式口径更短）
- A3-01 的月亮 `y=-220` 位于树枝 `b1 y=-760` 上方，链子抓不到
- 星级"公式口径（used≤optimal→3★）"与"图中剩余数口径（0 个→1★）"二选一
- `par == optimal` 的样例使 2★ 档永远不可达（8/9 关如此）
- 教学节奏冲突：GDD §6.2.3 说 1–9 关病猴为 0，但样例 A1-06 有 sick 猴、A1-05 有诱饵
- `grip` 字段在任何模型/校验器里都未被使用
- ChainNode 单 `parent_joint` 无法表达双尾分叉/双枝教学（关 8/13/16、A1-08、A3-01）
- 03 的代码骨架不自洽：`joint.position` 不存在、`JointState.PRE` 未定义、
  `joints_postorder()`/`subtree()`/`has_load()` 未实现、`preview_load()` 忽略下方已有载荷
**时间**：2–3 个工作会话
- [ ] 每个系统 GDD 八段齐全且无 `[To be designed]` 占位
- [ ] 上述 9 项内容缺陷在处理对应系统时逐项关闭

### 2c. 补齐 ADR（架构层现为 0）
技术决策目前只以散文形式存在于 `03-Godot技术方案.md`，框架的 ADR 管道（状态机、
依赖、引擎兼容性校验）完全空转。
修复：`/architecture-decision retrofit docs/architecture/adr-[NNNN]-[slug].md`，
至少覆盖：单摆链物理求解、节点与 DOM 解耦、数据驱动关卡 JSON schema、
Compatibility 渲染路径、对象池与回收、存档与设置持久化。
**时间**：每份 30 min
- [ ] ADR 覆盖 02/03 中的全部"我们选了 X 而不是 Y"决策
- [ ] 每份 ADR 含 Status / ADR Dependencies / Engine Compatibility / GDD Requirements Addressed

### 2d. TR 注册表只有表头
`docs/architecture/tr-registry.yaml` 无任何条目，`/create-stories` 拿不到稳定需求 ID。
修复：在 Step 3a 的 `/architecture-review` 中一并 bootstrap（依赖 2b 的 GDD 已成型）。
**时间**：包含在 3a
- [ ] 注册表有 TR-*-NNN 条目且与 GDD 一一对应

### 2e. 无控制清单
`docs/architecture/control-manifest.md` 不存在，程序员没有"必做/禁做"平铺规则表。
修复：`/create-control-manifest`（Step 3b）。
**时间**：30 min
- [ ] control-manifest.md 建立并带 `Manifest Version:` 日期戳

---

## Step 3: Bootstrap Infrastructure

按此顺序（前一项的产物是后一项的输入）：

### 3a. 注册需求
`/architecture-review` — 读 2b 的 GDD 与 2c 的 ADR，产出 `tr-registry.yaml` 条目，
并刷新追溯矩阵 `docs/architecture/requirements-traceability.md`。
**时间**：1 个工作会话
- [ ] tr-registry.yaml 有真实条目
- [ ] requirements-traceability.md 生成

### 3b. 控制清单
`/create-control-manifest`
**时间**：30 min
- [ ] control-manifest.md + 版本戳

### 3c. 冲刺跟踪文件
`/sprint-plan update`
**时间**：5–15 min
- [ ] `production/sprint-status.yaml` 生成

### 3d. 固化权威阶段
`/gate-check`（进当前阶段 Systems Design 的门；Concept 阶段本无门可过）
**时间**：5 min
- [ ] `project.yaml` 的 `stage` 与 `production/stage.txt` 一致确认
- [ ] 门禁结论（PASS/CONCERNS/FAIL）记录在案

---

## Step 4: Medium-Priority Gaps

### 4a. 性能预算未配置
`project.yaml` 无 `performance:` 块，`.dsh/docs/technical-preferences.md` 仍是 34 处
`[TO BE CONFIGURED]`。`/perf-profile`、`/gate-check` 的性能判定没有对照值。
修复：把 02 的目标（1080×1920 竖屏、60fps、低端机）写进 `project.yaml` 的
`performance` 与 `platform`，例如：
`/project-settings performance.target_fps=60`
**时间**：15 min
- [ ] performance.* 与 platform.* 有真实值

### 4b. 追溯矩阵缺失
由 3a 顺带产出；若 `/architecture-review` 未生成则手动创建。
- [ ] requirements-traceability.md 存在并可读

### 4c. 冲刺状态文件缺失
由 3c 覆盖。
- [ ] sprint-status.yaml 存在

---

## Step 5: Optional Improvements

### 5a. 工程命令尚不可执行
`project.yaml` 的 `commands.build` 因缺 `export_presets.cfg` 无法解析预设，
`commands.test` 指向尚未安装的 `addons/gdUnit4/`（`/setup-engine` 一致性检查已报
2 项 DIFFERS）。写好导出预设并装 gdUnit4 后，这两条命令才真正可用。
**时间**：30 min
- [ ] commands.build / commands.test 实测可跑

### 5b. 模板禁止项与依赖白名单为空
`technical-preferences.md` 的 Forbidden Patterns / Allowed Libraries 按设计就是空的，
只在确实想约束时填。
- [ ] （可选）填入项目级禁用模式

---

## What to Expect from Existing Stories

本仓库目前没有 story（0 个），不存在"旧 story 兼容"问题。后续用模板生成的 story
从一开始就带 TR-ID 与 Manifest Version。

---

## Review Mode

Review mode 解析为 **lean**（来自 `modes.rigor: standard`，当前无任何来源钉住它）。
若要换深度，改 `modes.rigor`，或有意用 `/settings --local modes.review_mode=<full|lean|solo>`
做个人覆盖。

---

## Re-run

Step 3 完成后重跑 `/adopt`：新结果应显示 HIGH 归零、只剩 Step 5 的可选项。
