# 关卡数据与校验

> **Status**: Approved
> **Approved**: 2026-12-21 — 按用户当前 goal 的明确指令（继续 /design-review、更新评审记录与 systems-index，直至阶段门可重检），当前版本 design-review（lean）PASS，0 BLOCKER / 0 WARNING；主代理 + 只读代理复核，未经专家签核。
> **Approval history**: 2026-12-21 曾按修补后的版本获用户批准；随后 #7 续审发现“初始堆序”措辞与 #7 R3b 归位排序冲突，本行已澄清，旧批准不再覆盖当前版本；用户确认修订后的当前版本并批准。之后 #1 fresh review 发现 D2 只列 `branches[].grip`、#1 SL12 的 `id/pos/angle/length/anchor` 全嵌套必填缺失，本轮据 #1 对齐补全 R2/D2/AC；内容变化使旧批准只覆盖旧哈希并失效，按用户当前 goal 指令完成当前版本 lean 复核 PASS，更新为 Approved。
> **Author**: systems-designer（lead 代笔）
> **Last Updated**: 2026-12-21
> **Revision**: 2026-12-21 — v3.4 与 #1 fresh review 对齐：D1 独占 `schema_version` 的存在且 `==1`、缺失/未知不报 `LVL_MISSING`，D2 不再列它为必填；D2 将 `branches[].id/pos/angle/length/grip/anchor` 列为嵌套必填键（逐键报 `branches[i].<key>`，不默认、不进几何校验）；撤回 `LVL_BRANCH_PILE`；同步依赖/AC。v3.3 lean 续审修订（未经专家代理复核）：新增 #5 R12 纯 `offline_structural_check` 调用（不触运行时 #5）；候选自有 ChainModel/版本/缓存与 wind_active；R6 `--write` 只修 optimal mismatch 且受语义/负例前提约束；R7/R8 验收、退出码、assert 包含语义、solution schema 与严格 RFC 8259 JSON/D1、D2 已知键、D8 全局序号、D14 pool id 与 V9 界同步。v3.2 的 `ports_at`/`layout_chain`、V10/UNKNOWN_PORT 映射仍有效。
> **Implements Pillar**: Pillar 1（物理要真，但不折磨）+ 制作安全网（`optimal` 必须可验证）
> **Source**: `docs/game-design/02-设计方案.md` §8、`docs/game-design/03-Godot技术方案.md` §9、`design/gdd/scene-and-level-structure.md`（SL12 / LVL_*）、`design/gdd/load-solver.md`

## Summary

一关一 JSON；本文定**数据契约**与**离线校验器**。契约部分声明 `LevelDef` 的字段、单位、默认值与夹具键，并规定「几何/契约检查（段一）归 `#1` 的 `LVL_*`，数据完整性归本文 `D*`，可达性归本文 `R1–R11`」三段分工，避免三处各写一份。校验器是一个 headless 脚本：跑 `#1` 的契约 + 本文的数据规则 + `#3` 的真实求解，用 `optimal` 的**实测最小值**回填/比对，失败以**进程退出码**表达以保证 CI 能判。玩家的“3★ 拿不到”是这类游戏最伤人的缺陷，本系统就是它的唯一防线。

**Quick reference:**

- 数据：一关一 JSON，`schema_version: 1`，单位**格**（`1 格 = 100px`），`+y 向上`（`parse()` 不翻 y；仅在视图建节点时换算到 Godot 显示坐标）。
- 三段：`LVL_*`（#1 几何/树契约，本文只调用）→ `D1–D14`（数据完整性）→ `R1–R11`（可达性搜索，真求解）。
- 回填：`optimal` 以校验器实测最小值为准；设计师填的值不一致 → FAIL，不许两边都“大概对”。
- 退出码：`0` PASS / `1` FAIL / `2` 参数或 IO 错 / `3` 超预算未完成（同样阻断合并）。
- 夹具：`fixture: true` 的文件豁免教学节奏类规则，但**不豁免**可达性。

---

## Overview

**是什么**：关卡数据的唯一格式定义 + 一个 headless 校验器。前者是设计师与程序之间唯一的交换面（`02 §8.4` 的表、`.json` 文件、运行时 `LevelDef` 三者必须逐格一致）；后者是“3★ 可达”的唯一自动化证明。

**为什么独立成系统**：`optimal` 是玩家看得见的承诺（`02 §5.9.1` 把 3★ 绑死在 `used ≤ optimal`）。设计师手算不可靠：一条链的容量取决于**前序累加**与**剪切项**，`#3` 的数值一旦动，关卡表就可能悄悄失效。因此“数据格式”和“验证它是否自洽”必须由同一份代码执行、同一个人负责，且**永远和运行时共用同一个解析器**（否则校验的是 A、跑的是 B）。

**不做的事**：不设计关卡内容；不决定星级画面；不在运行时做重搜索（校验器只离线跑）。

---

## Player Fantasy

玩家永远看不到本系统；他看到的只是「这关的 3★ 我信」。因此它的幻想是**“设计师不会骗我”**——每一条 `optimal` 都是机器跑出来的，而不是 Excel 里估出来的。校验器 FAIL 时玩家的世界不会变好，但会坏得更慢。

---

## Detailed Design

### Core Rules

**R1 — 数据契约（唯一格式）**

一关一个 `.json`（`data/levels/<act>/<id>.json`），字段如下；**`LevelDef` 定义在 `#1` 的 SL12 与本文件之间只允许一份**，运行时与校验器共用 `LevelDef.from_dict()`。

```jsonc
{
  "schema_version": 1,
  "id": "A1-01", "act": 1, "index": 1, "title": "字段示例（非关卡数据）",
  "teaches": ["tutorial_01"],
  "branches": [
    { "id": "B1", "pos": [-1.8, 3.2], "angle": -8.0, "length": 2.0, "grip": 4.0, "anchor": "hand" }
  ],
  "pool": [
    { "id": "m01", "kind": "normal", "sick": false, "decoy": false }
  ],
  "moon_type": "reflection",
  "moon_pos": [0.0, -9.0], "moon_radius": 0.6,
  "water_y": -8.8, "wind": 0.0,
  "env": { "rain": false, "moon_phase": 1.0 },
  "tutorial": null,
  "par": 1, "optimal": 1
}
```

> 上面只是字段形状示例（`par/optimal` 取值只演示类型，不是 A1-01 或任何正式关卡数值）；正式关卡数值只以 `data/levels/` 的最终 JSON 与校验结果为准。

- 坐标系：`LevelDef` **永远是数据空间**（`#1 SL1+SL2`：**格**、原点树干根、**`+y` 向上**）。`parse()` **不翻符号、不做 ×100**；`y_engine = -y_json` 与 px 缩放只发生在 `LevelView` 建节点时（`#1 SL3`/`F1`）。段一/段二/段三全部在数据空间判定——「校验器验 A、运行时跑 B」是明确禁止的。
- `branches[].length` 是**枝条长度**（握点 = `pos + (cosθ, sinθ)·length`）；`02 §8.5` 的旧字段名 `len` 作废（Q2 已裁）。
- `branches[].grip` = 该枝**根关节**承重上限，`0` = 不限（`#3 R2`）。
- `pool[].id` 可省略；解析期由 `kind + 序号` 生成稳定 id（`normal#1`）。`pool[]` 数组序是**初始堆序**，解析不改排；运行期归位补齐的排序不沿用该次序，按 `#7 R3b` 的 `String(id)` 升序（仅用于排水，不重排初始堆）。
- **不写进文件**：`camera`（`#1` 用 `water_y` + 包围盒推导）、`pond.depth`、`hints`、`stars`、`pool_size`（= `pool.size()`）。

**R2 — 解析与规范化（一次解析，两处共用）**
```
parse(bytes, kind_db: Dictionary[StringName, MonkeyKind]) -> ParseResult { level: LevelDef, issues: Array[Issue] }
```
- 运行时与校验器**必须**调同一份 `parse()`；校验器不允许自己写 `JSON.parse` 的旁路。
- 解析期完成：默认 id 生成、`teaches` 缺省 `[]`/去重、`wind` 缺省 `0.0`、`env` 缺省 `{}`、`tutorial` 缺省 `null`；**`branches[]` 的 `id/pos/angle/length/grip/anchor` 全部必填，不设默认值**（缺键按 D2，不用缺省值静默补）；`kind` 字符串经 `kind_db` 解析成 `MonkeyKind`（未知 → `D10`；`sick` 只允许 `normal` → `D11`）。**不做 y 翻转、不做数值四舍五入。** 可选缺省值以 `#1 E10` 为准。
- 解析失败不抛异常：返回 `issues` 全集（校验器一次报全，不要只报第一条）。`Issue = { code, level_id, field, message }`，`code` 是规则 id（`D*` / `R*` / `LVL_*` / `V*`）；`#1 ports_at` 的契约码 `UNKNOWN_PORT` 原码报告。

**R3 — 三段校验的分工（唯一 owner 表）**

| 段 | 内容 | owner | 示例 |
|---|---|---|---|
| 段零 | 版本与结构 | **本文** `D1`、`D2` | 未知 `schema_version`、缺键（读**原始字典**，不经 `#1`） |
| 段一 | 几何 / 场景契约 | **`#1`** `LVL_*`（`scene-and-level-structure.md` §Detailed Design 的校验规则表） | `LVL_BRANCH_Y`、`LVL_BRANCH_UNDER_WATER`、`LVL_MOON_SIDE` |
| 段二 | 数据完整性 | **本文** `D3–D14` | `par ≥ optimal`、`sick_count` 节奏、`decoy` 覆盖、`moon_type` |
| 段三 | 可达性 | **本文** `R1–R11`（调 `#3`） | `optimal` 可达、`par` 可达、搜索规模 |

- `#6` **不得复写** `LVL_*` 的判定：调 `#1` 的 `validate_geometry(level: LevelDef, viewport_grid: Vector2) -> Array[ValidationIssue]`（`viewport_grid` 供 `LVL_MOON_UI` 用；签名已入 `#1` 契约，实现待落地，见 §Gaps）。`LVL_BRANCH_PILE` 已由 `#1` 撤回（合法几何的枝包围盒永不相交猴山/栖架）；`#6` 不发布该码。
- **`VIEWPORT_GRID = Vector2(10.8, 19.2)`**（9:16 基准），`#6` 固定传入，不依赖调用方；更宽视宽按 `#1 E6` 判宽屏遮罩（`#13 R12`），不在本校验器范围。
- **severity 约定**：`#1` 的 `ValidationIssue` 不带 `severity`；`#6` 维护一张 `LVL_*` 白名单，其中 `LVL_CHAIN_BAND` 判 **WARN**（`#1` 规则表 / `E14` 已定为 warning），其余 `LVL_*` 一律 FAIL。`#1` 日后若加 `severity` 字段，本白名单即可删除。
- **段零先于段一**：`D1`（`schema_version`）与 `D2`（必填键）必须最先跑；版本不明或版本不支持的关卡直接终止，不进入 `LVL_*`（否则会按 v1 语义解析出一堆无意义错误）。
- 段一 FAIL 时**不进入段二/段三**（回显 `E-code` 即可，避免在坏几何上跑搜索）。
- 所有 issue 统一结构 `{ code, level_id, field, message }`，`code` 就是规则 id（`D3`/`R5`/`LVL_BRANCH_Y`）。

**R4 — 数据完整性与结构规则 `D1–D14`**

| 规则 | 检查 | 违反后果 |
|---|---|---|
| D1 | 文件必须是严格 RFC 8259 标准 JSON（语法错、注释/尾逗号等解析失败即 D1 FAIL），且 `schema_version` 存在并 `== 1`；D1 是它「存在且等于 1」的唯一 owner（缺失、非 1 或未知版本均拒绝，不报 `LVL_MISSING`） | 静默错读 |
| D2 | 必填键齐全：顶层 `id/act/index/title/branches/pool/moon_type/moon_pos/moon_radius/water_y/par/optimal`（`schema_version` 的存在与值只由 D1 负责，D2 不列）；**每个 `branches[]` 条目的 `id/pos/angle/length/grip/anchor` 也全部必填**（缺键与其余必填键一样由 D2 唯一发射 `LVL_MISSING`，不用缺省 0 充当“不限”；见 `#1 SL12` 与本稿 D2）（**读原始字典及每个 branch 条目**）；`teaches` 可省略（缺省 `[]`，与 `#1 E10` 一致）、`wind` 缺省 `0.0`、`env` 缺省 `{}`、`tutorial` 缺省 `null`（由 D13 校验）；未知顶层键记 `D2_UNKNOWN_KEY` **WARN**，在 R11 中按已知键之后原样保留 | 运行时空引用；缺键与“显式给 `-1`”必须可区分，所以不能用 `@export` 默认值判定 |
| D3 | `par ≥ optimal ≥ 1` 且 `optimal ≤ pool.size()` | 门槛自相矛盾（`02 §8.6 R10`） |
| D4 | `pool.size() ≤ 9` | 翻找过久（`02 §8.6 R4`） |
| D5 | `sick_count == 0` 当**全局** `n = act_offset(act) + index < D5_SICK_FREE_INDEX`（`act_offset(1)=0, (2)=24, (3)=72`，按 `02 §8.3` 三幕 1–24 / 25–72 / 73–120；`fixture: true` 豁免） | 违反教学节奏（`02 §8.6 R6`） |
| D6 | `sick_count ≤ D6_SICK_MAX`（默认 `3`，范围 `1–4`，见 Tuning）任意关 | 玩家信任崩塌（`02 §8.6 R7`） |
| D7 | 仅检查 `sick == false && decoy == false` 的猴：每只都必须出现在至少一条 `|used| == min_used` 的合法终态解中。`evidence_used` = R5 收集的这些最小层终态解的 `used` 并集，要求 `non-sick/non-decoy ⊆ evidence_used`；`sick`（含 sick∧decoy）**不要求入解、不进证据集**，由 D5/D6/D11/D12b 管；搜索无解时 R1 先 FAIL，D7 不单独报 | 无效内容（`02 §8.6 R5`） |
| D8 | `teaches` 里的机制必须已被**本关或前序**教过：用全局关序 `ord(level)=act_offset(act)+index`（与 D5 同一函数）比较，`ord(first(机制)) ≤ ord(level)`；`ord(first)==ord(level)` 即“本关是首次教学关”，合法。**不要拿两个 act 内的局部 index 互比**。词表 = `design/registry/teaches.yaml`（`#6 Q8` 的落地物）；`fixture` 豁免；词表缺失时本规则降为 WARN | 教学跳跃 |
| D9 | `id` 目录/文件/字段三处一致，`act/index` 与 `02 §8.4` 一致（只对 1–16 关做表比对；17+ 只查自洽） | 加载到错关 |
| D9b | `02 §8.4` 表中每关的 `title/teaches/pool/par/optimal` 与对应 JSON 一致（R10 的表驱动 CI；只离线查，不参与运行时加载） | 文档表与真数据漂移 |
| D10 | `pool[].kind` 必须存在于 `kind_db`（未知 kind） | 运行时 `null` 崩溃 |
| D11 | `sick` 只允许 `normal`（`#2` 的 AC） | 数值被病态倍率污染 |
| D12 | `moon_type ∈ {reflection, water, real}`；`water` 的判定圆必须整体在 `water_y` 之上，否则无意义 | 拼写错误、水面陷阱退化成真月亮（`#1 E2 / LVL_MOON_SIDE`） |
| D12b | 同一关不得同时出现 `decoy: true` 与**非诱饵** `sick: true` 的猴子（`#2` 的诱饵投放契约，`monkey-data-model.md:43-45`） | 两套“别用它”的暗示互相打架 |
| D13 | 前 4 关（A1-01..A1-04）的 `tutorial.step` 必须依次为 `1/2/3/4`；其余关的 `tutorial` 必须为 `null` 或省略 | 教学断档（`#17 R7/F4`） |
| D14 | 完成 R2 的默认 id 生成后，`pool[].id` 必须是**非空字符串**且**全池唯一**（显式 id 与自动生成的 `kind#序号` 相撞同样 FAIL）；报 issue `code=D14`，`field=pool[i].id`，message 同时指出冲突的两个池下标。冲突是数据错误（不进入 R5，不算 V10）；不自动改名改 id | `"mn:"+pool_id` 身份重复，BFS 的 child 键碰撞、BAD_EDGE 被误报成内部 bug |

- **D2 的缺键 issue code 固定为 `LVL_MISSING`**（不是字面 `D2`）：D2 是检查规则名，`LVL_MISSING` 是唯一发布码；#1 `validate_geometry` 在 D1/D2 未过时不运行，故同一缺键不双重报码。`branches` 字段整项缺键或其条目缺任一必填嵌套键（`id/pos/angle/length/grip/anchor`）→ D2 / `LVL_MISSING`；字段存在但为空数组 → 段一 `LVL_BRANCH_COUNT`。`field` 对嵌套缺键写 `branches[i].<key>`。
- `D7` 的证据只取 R5 已收集的**所有** `|used| == min_used` 终态解（不增一次搜索、不只取第一条）；非 sick/non-decoy 猴必须在并集中出现。
- `D3` 的 `par ≥ optimal` 是**硬约束**；`par < optimal` 在语义上不可能（标准解比理论最少还少）。

**R5 — 可达性搜索（唯一实现）**

搜索模型沿用 `03 §9.2`，状态显式化为「已用猴子集合 + 已建立的挂载边集合」：

```
State = { used: BitSet(pool), edges: Array[MountEdge] }
MountEdge = { child: "mn:"+pool_id, parent: "mn:"+pool_id | "br:"+branch_id, port: StringName }
```

- `port` 是 `#1` 的 `Port.id`，只取 HAND/TAIL_A/TAIL_B；LIFT 端口不是链连接，不进 State。每个 `(parent, port)` 至多一条边；端口本身就是唯一槽位，**不再有 `port_index`**。规范化排序的 `port_rank` 为 HAND 0 / TAIL_A 1 / TAIL_B 2（只用于 tie-break，不表示槽位数）。
- 状态对应的几何是派生的 `layout: ChainLayout`：对当前 `edges` 调 `#4 R16` 的 `layout_chain(level, edges)` 的成功结果（初始态也调；`nodes={}`, `joints={}`）；不进 `State`/去重键。候选端口 = `#1:184 ports_at(level, layout.nodes)` 返回的 `PortSpec`，去掉 State 已占用 `(owner_id, port.id)` 后只取 HAND/TAIL_A/TAIL_B（不含 LIFT）；`#6` 不调用运行时 `all_ports()`，也不复制锚点几何。`ports_at` 返回空数组（缺失 kind/锚点资源）→ 直接 `UNKNOWN_PORT` FAIL，不估算端口。
- 动作：从池中取一只**可入解**的未用猴（`decoy` 与 `sick` **不入解**，`02 §8.6 R3/R3b`），取上一条任一候选端口。先以 `#5.is_legal(port_spec, piece.kind)` 作结构预筛，再调纯函数 `#5 R12 offline_structural_check(level, edges, parent_key, piece_key, piece.kind, port_spec)`；**只有 `ok == true` 才接受**。这里不得调用依赖运行时状态的 `#5.commit_check`；`#6` 的 `can_attach` 仅是 `port.accepts` 预筛，不得作最终判定。通过后才以 `edges + 新边` 调 `#4 R16 layout_chain`；`#6` 不往 `offline_structural_check` 之前调 `evaluate_all`。
- 接受并取得 `layout_chain.ok==true` 后仍须以成功布局的 `nodes/joints` 构造**本次候选独有的** chain：`chain.wind_active = (level.wind > 0.0)`（与 `#3 R2` 的 `β_eff` 倍率口径一致），并给该 chain 独立的本地 `chain_version`（初始 0，每加一条候选边本地 +1）与空求值缓存；**不得读写运行时 `#5.chain_version`、`#5.evaluate_all` 缓存或 `used`/窗口状态**。随后调纯函数 `#3.evaluate_all(chain) -> Array[JointEval]` 求全链，任一 `overloaded==true` 即剪枝（无解时 `min_used=-1` → R1 FAIL）。离线没有 `OVERLOAD_WARN`：过载状态就是不可入解，不允许用 `offline_structural_check` 的 ok 代替超载判断。
- **搜索态不建模托举**（`supporter` 不入 `State`，也不建 LIFT 端口）：托举只发生在玩家手里，因此 `optimal` **不得依赖托举**；某关若只有靠托举才成立，`R1` FAIL 并提示改几何，不得「搜不到就放宽」。
- 无解时 `min_used = -1`（哨兵，`R1` FAIL 的消息读它）。
- 终止：直接复用 `#9 F4` 的 `can_reach_any`（与 `#9 F1/F2` 同一套常量与逆变换）：存在 `#9` 定义的合格 terminal anchor（owner 为该候选内已放置的 `ChainNode`；纯 `ChainNode` 没有运行时 `state` 字段，#9 的 `state∈{PRE_PLACED,MOUNTED}` 条件在离线等价于“仅枚举本解已放下的节点”，不读运行时状态；`port.type ∈ {HAND, TAIL_A, TAIL_B}`、端口无子且非托举者）使 `d ≤ moon_radius + REACH_EPS` 即终态；`REACH_HALF_BODY=0.5`、`REACH_EPS=0.02`。`#6` 不重写 `p_reach`/常数，不设 `fits_moon()`，不调用 `#9.check(now_frame) -> WinEvent`。**终态只证明最小合法用猴数**，不产生 `WinEvent`、不碰 `terminal_won`。
- **几何（#4 R16/F7 与 #1 ports_at 已定义）**：`#6` 不另造坐标。对每个状态用当前 `edges` 调 `#4.layout_chain(level, edges) -> ChainLayout`：成功时 `nodes`（猴体中心数据格）用来调 `#1 ports_at(level, nodes)` 取得后续候选 `PortSpec`，`joints[child]` 的 `parent_anchor/child_anchor` 用来构造 `#3.evaluate_all(chain)` 的链几何。`#6` 只消费这两个纯函数的返回值，不读运行时 `all_ports()`/`ghost_pos`，不另算 `snap_pose`；`PortSpec.id` 是 `MountEdge.port` 的唯一来源（`PortSpec.anchor_pos` 仍是世界 px）。初始态 `edges=[]` 的 `layout_chain` 成功且 `nodes={}`，枝根端口由 `level.branches` 经 `ports_at` 给出。
- **layout error 映射（必须报 issue 并 FAIL，不静默剪枝/不当作 R1 无解）**：`layout_chain.ok==false` 时 `nodes/joints` 为空，`segments.reach.status = FAIL`、退出码 `1`：`error ∈ {BAD_EDGE, UNKNOWN_PARENT, CYCLE}` 与“端口来自 #1、父已知、#5 已接受且单父无环”的候选不变量冲突 → 报 `V10`（内部自检 bug）；`error == UNKNOWN_PORT` → 按 `#1` 契约码报 `UNKNOWN_PORT`（缺失 kind/锚点资源时不估算）；`ports_at` 直接返回空数组也走 `UNKNOWN_PORT`。上述失败都不得继续搜成 `R1 no reachable solution`，不得改走近似坐标/缺省端口。`ok==true` 时才继续 `evaluate_all`。
- 目标：`min_used = min |used|`。按 `|used|` 分层做确定性 BFS；某层首次出现合法终态时记 `best=L`。为满足 D7，**只剪 `|used| > best`，不剪 `== best`**：继续收集所有第 L 层合法终态的 `used` 并集，再停止；因此 `min_used` 是**最小层的最小用猴数**，不是第一条解。
- 去重键：`(used_bitset, edges 规范化排序串)`；`edges` 按 `(parent_key, port_rank, port.id, child_key)` 字典序（全序），BFS 同层按该 canonical key 排序，故无需 RNG/seed 也确定。`states_explored` = 去重后**入队状态数（含初始态）**。
- 上界剪枝：**去重后**状态数超 `SEARCH_STATE_CAP` → 记 `V8` FAIL 并停止该关搜索（不静默截断、不降级成“无解”），先于 `VALIDATE_TIMEOUT_MS` 判定。
- `V9` 自检：`states_explored > F1 的界` → FAIL（说明去重键漏字段，是代码 bug 不是关卡问题；与 V8 是两把尺）。

**R6 — `optimal` / `par` 的判定与回填**
- `--check`（默认）里 `optimal_declared` 与 `min_used` 必须**相等**；不等 → `R6` FAIL，消息写清 `declared=X found=Y`。`--write` 时**唯一允许自动修复的失败**正是这一项，且必须同时满足：文件可解析为标准 JSON 对象（RFC 8259，语法正确即可，**不要求输入已 canonical**；键序/空白在写入时按 R11 规范化；**不接受 `//`/`/* */` 注释或尾逗号**，这类输入在 D1 即语法失败，`--write` 不得先清洗）；除该 R6 项外所有规则性检查 PASS（WARN 允许），包括 `par ≥ min_used`、`min_used > 0`（无解 -1 不得写）与 D3 的 `optimal_declared ≤ par`；该文件**不是** `assert.expect == "FAIL"` 的负例（负例永不改写）。任一前提不满足 → 拒写、退出码 1、文件字节不变。写后重跑 `--check` 必须 PASS，否则本次写入无效。
- `par` 不参与可达性证明（`02 §8.4` 注）：只要求 `par ≥ min_used`。WARN 两类，只提示不 FAIL：`PAR_SLACK_WARN`（`par − optimal > 1`）与 `TWO_STAR_UNREACHABLE`（判据是 `pool == optimal`，**不是** `par == optimal`；`02 §5.9.1` 的已知小关现象）。
- **回填只走显式 `--write`**（默认 `--check` 只读）：`--check` 不等 → FAIL 退出码 1、不写文件。`--write` 只豁免/修复 `optimal_declared != min_used` 这一项，并且只有上一 bullet 的全部前提成立时才写：**只把 `optimal` 写成实测 `min_used`，不改 `par`，也不改其他语义字段**；整文件按 R11 canonical 重写（规范化空白/双引号/2 空格/LF/无 BOM；输入本来就是标准 JSON）。写后必须重跑 `--check`。`par < found`、`optimal_declared > par`（D3 FAIL）、无解或任何别的 FAIL 都拒绝写并保持原字节不变（退出码 1）；`assert.expect=="FAIL"` 的负例直接跳过写入（不是错误，其断言仍按 R8 判定）。`--write` 不要声称“只改几个字节”。
- 序列化必须 canonical：键序按 R11（不是 `03 §4.2` 的旧声明序）、浮点最短往返（`3` 不写 `3.0`）、2 空格缩进、LF、无 BOM、无注释（文件后缀统一 `.json`，弃用 `.jsonc`）；同输入两次 `--write` 字节相同（AC12）。

**R7 — CLI 与退出码**
```
node tools/validate-levels.mjs --levels data/levels --json out/report.json   # CI 只调 wrapper
# wrapper 内部：godot --headless --path . --script res://scripts/tools/validate_all.gd -- --levels data/levels --json out/report.json
```
- wrapper 职责：探测 Godot 二进制（缺失 → 退出码 `2` + stderr `godot not found`）、透传子进程退出码、透传超时。**CI 不直接调 godot**（否则缺失时是 shell 的 127，不是 2）。
- 退出码（按 R8 的验收结果）：`0` 全部记录的验收为 PASS/WARN（可含已满足断言的预期 FAIL）；`1` 任一验收 FAIL、断言不符或夹具 assert 结构无效；`2` 参数或 IO 失败（含 wrapper 找不到 Godot；不再有“硬依赖未就绪”这一路径）；`3` 超预算未完成。
- 逐关一行 stdout，形状为 `[<id>] pool=<N> par=<N> optimal=<N> OK|FAIL(...)`（例如仅演示格式的 `[A1-01] pool=1 par=1 optimal=1 OK`，并非实际关卡数值）；验收通过写 OK（预期 FAIL 已满足时也要 OK，可追加 `(expected FAIL)`），只有验收 FAIL 才写 FAIL(...)。JSON 报告供工具与 CI 注释。
- 必须 `extends SceneTree`（`03 §9.4`）；`--json` 缺省时只打印 stdout。
- 参数全集：`--levels <dir>`（默认 `data/levels`）、`--check`（默认行为，不写文件）、`--write`（仅当其余检查全过时修 `R6 optimal` 不等，只写回实测 `optimal`，**不改 `par`**）、`--json <path>`、`--state-cap <n>`（覆盖 `SEARCH_STATE_CAP`，测试用）、`--timeout-ms <n>`。wrapper `node tools/validate-levels.mjs` 透传参数；Godot 进程超时 → wrapper 映射为退出码 `3`。

**R8 — 夹具**
- 夹具文件：`data/levels/fixtures/*.json`，必带 `fixture: true`，可带 `solution`（声明可达解，可用 `minimal:true` 断言最小；schema/校验见下）与 `assert`（object `{expect: "PASS"|"FAIL", codes:["..."]}`，期望判定见下）。
- 夹具**按规则白名单豁免**：`D5`、`D7`、`D8`、`D9`、`D9b`；**不豁免** `D1–D4`、`D6`、`R1–R11`、`LVL_*`。负例统一放 `data/levels/negative/`（规则全跑、只按 `assert` 吞预期 FAIL），不要靠 `fixture: true` 豁免被测规则。
- `assert` 必须是 JSON object：`expect` 恰为字符串 `"PASS"` 或 `"FAIL"`；`codes` 必须是字符串数组（只有 FAIL 时要求非空且每个码是实际规则码；PASS 时省略或空数组）。结构缺字段/类型错误/FAIL 的 codes 为空 → 夹具协议 `BAD_ASSERT`，验收 FAIL、退出码 1，不当作关卡规则。
- **断言判定（验收与原始规则问题分开）**：`expect=="PASS"` 要求实际 issues **不含任何 FAIL**（WARN 允许）→ 满足，否则断言不符。`expect=="FAIL"` 要求断言非空且实际 issues 的 `code` 集合**包含** `assert.codes` 的每一个（允许顺带多出别的 FAIL/WARN 码；「必须完全一致」做不出来，因为 `LVL_BRANCH_UNDER_WATER` 被 `LVL_BRANCH_Y` 的下界完全包含）→ 满足，缺任一码或完全没有 FAIL → 不符。断言满足的预期 FAIL **不改变原始 issues**（报告仍保留实际 FAIL issue），但该记录的验收 status 为 PASS（若同时有 WARN 则 WARN）；断言不符或 `BAD_ASSERT` 的验收 status 为 FAIL。无 assert 的普通关卡同 expect PASS 口径。`solution` 可带 `minimal: true` 断言其确为最小解。
- **`solution` 的 schema 与校验**：只允许 JSON object，键仅为 `edges`（必填，`MountEdge[]`，每项 `{child,parent,port}`，字段与 R5 相同）与 `minimal`（可选 bool，缺省 `false`）；出现其他键、类型不对或 child 重复 → 夹具协议 `BAD_SOLUTION`（验收 FAIL、退出码 1，不当作关卡规则 issue，也不改写关卡）。`edges` 按集合语义校验，与数组顺序无关：每个 child 必须是本关池中 `decoy==false ∧ sick==false` 的 `"mn:"+id` 且最多出现一次；parent 是枝条根 `"br:"+id` 或已入解的另一只猴；从枝根按任意拓扑序逐条加边，每步用当前边集调 `#4 layout_chain(level, current_edges)`，用成功布局的 `nodes` 调 `#1 ports_at(level, layout.nodes)` 找到指定 port，再以 #5 R12 `offline_structural_check(...)` 判断（先排除已经重复的 child）；未知 id、坏端口、NOT_MOUNTED、CYCLE、PORT_TAKEN、BAD_EDGE 或 UNKNOWN_PORT 均为 `BAD_SOLUTION`。全部边建成后，用成功 `layout_chain` 的 `nodes/joints` 构造该解独有的 `ChainModel`（`wind_active=(level.wind>0.0)`、本地版本、空缓存），调 `#3 evaluate_all(chain)`：任一 `overloaded` → `BAD_SOLUTION`；终态必须按 `#9 F4 can_reach_any` 可达，否则 `BAD_SOLUTION`。结构/负载/可达均合法后，若 `minimal==true`：`|edges| > found_min_used` → `SOLUTION_NOT_MINIMAL`（同为夹具协议失败）；`|edges| == min_used` 通过；`|edges| < min_used` 与 R1 最小性矛盾，是求解器自检错误 `V10`、不得当合法解。`minimal` 省略/为 `false` 时只要求解可达且不超载，不要求最小。`solution` 校验只对 `fixture:true` 文件运行，且其失败不因 `assert.expect=="FAIL"` 被豁免。
- “正式关卡目录”指 `data/levels/<act>/` 下的文件；`fixtures/`、`negative/`、`*.sample` 三类不算正式目录，可带 `fixture: true`。正式目录里出现 `fixture: true` → `D1` FAIL。

**R9 — 与运行时的共用及独立离线边界**
- 运行时加载走同一 `parse()` + `LevelDef`；运行时**不做**可达性校验（性能），只做 `D1–D4` 的轻量版（`#1` 的加载期契约）。`D9`（目录/文件/字段三处一致 + 与 `02` 表比对）是**离线专属**，运行时既没有全量关卡表也不需要它。
- **独立离线**：本校验器只读关卡 JSON 与静态契约，不实例化运行时场景、不订阅 `BreakEvent/WinEvent`、不调用 `#5 R13` 的 `check(now_frame) -> WinEvent`，也不读写 `terminal_won`/`window_left`/运行时 `used`。`#5 R13` 的“胜 vs 断同帧唯一裁决”只归运行时；`#6` 的“终态”仅指静态搜索找到 `#9 F4` 可达终态（最小合法用猴数），不产生 `WinEvent`。
- `#6` 与 `#3` 的接口：只调 `evaluate_all(chain) -> Array[JointEval]`（`#3 R9`）；末端判定直接复用 `#9 F4` 的 `can_reach_any`（定义/常量见 `#9 F1/F2`），`#6` 不另算、不设 `fits_moon()`。节点/关节几何只经 `#4 layout_chain`（见 R5）。

**R10 — 与 `02` 文档的表格同步**
- `02 §8.4` 的详表（`title/teaches/pool/par/optimal`）与 JSON 必须一致；不一致由 `D9` 之外的 `D9b` 检查（表驱动 CI：读 markdown 表 → 比对 JSON）。
- 本节暂只要求“JSON 为唯一数据源，02 表由生成器写出”（Q1）；生成器未落地前由 `D9b` 人工对照。

**R11 — canonical 键序与序列化（`--write` 的唯一产物）**

`--write` 是**整文件 canonical 重写**：除 R6 允许修复的 `optimal_declared != min_used` 外，其余检查全部通过（含 `par ≥ found`）后，按固定键序与规范格式输出；不是“只改 `optimal` 那几个字节”。**语义值只允许 `optimal` 一处改变**（R6），其余字段和值不变。

固定顶层键序（存在的键依次输出；可选字段缺省时**不补键**；未知顶层键已在 D2 WARN，原样**追加**在最后一个已知键之后）：

```
schema_version, id, act, index, title, teaches, branches, pool, moon_type, moon_pos, moon_radius, water_y, wind, env, tutorial, par, optimal, fixture, solution, assert
```

- 可选字段缺省不落盘：`teaches` 缺省 `[]`、`wind` 缺省 `0.0`、`env` 缺省 `{}`、`tutorial` 缺省 `null`；`fixture/solution/assert` 无值也不落盘。不得把默认值静默写成语义字段（D2）。**D2 的已知键集合**是 R11 表中全部顶层键（含可选 `teaches/wind/env/tutorial/fixture/solution/assert`）；只有不在这个集合的键才是 `D2_UNKNOWN_KEY`。
- 标准 JSON：双引号、无注释、2 空格缩进、LF、无 BOM、单个末尾换行；数字最短往返（`3` 不写 `3.0`）。顶层键按本表；嵌套对象键按键名字典序（UTF-8 码点）排序；`branches`、`pool` 等数组保持输入顺序。同输入重复 `--write` 字节相同（AC12）。
- `--check` 不改文件。`--write` 仅允许修复 R6 的 `optimal_declared != min_used`；若 `par < found`、R1 无解或还存在任何其他 FAIL（非这一项）即**拒绝写**且字节不变；写后必须重跑 `--check` 并 PASS。
- `03 §4.2` 的旧声明序（缺 `schema_version` 与可选字段）作废；`#1` 新增字段时两处同步，以当前 `#1` 字段契约 + 本表为唯一键序。

---

## Formulas

### F1 搜索规模上界

> 状态 = `(used: BitSet(pool), edges: MountEdge[])`（R5）。去重键 `(used_bitset, edges 规范化串)` **不含挂载顺序**；状态数由三件事决定：选了哪 k 只、谁挂在谁身上、每条边用父节点的哪个端口。

```
states ≤ 1 + Σ_{k=1..pool} C(pool, k) · b · (k + b)^{k−1} · 3^k
```

- `k` = 本解用到的猴数（`|used|`）；`pool` = 池内猴数（`D4` ≤ 9）；`b` = 枝条数（≤ 3）；`3^k` = k 条边各选父节点一个端口；开头的 `1` = 空状态。
- `C(pool, k)`：从池里选哪 k 只。`used` 是 BitSet，同一集合只有一种状态——旧式 `pool!` 丢掉的就是这一维。
- `b · (k + b)^{k−1}`：k 只猴 + b 个枝条根，每分量恰一根本、每只猴恰一父、无环的**标号森林数**（Cayley 公式的森林推广：n 个标号点、指定 r 个根时森林数 = `r · n^{n−r−1}`）。
- `3^k`：每条边选父节点的一个端口；`#1` 每个可挂载节点/枝根至多 3 个端口（`HAND`、`TAIL_A`、`TAIL_B`，PortType），故 3 是保守上界（枝根通常只有 1–2 个）。这个因子故意计入无效情形（多个子占同一端口等），不会少算。
- **没有乘进来、只会让真实状态更少的约束**：每 `(parent, port.id)` 至多一子（#5 `PORT_TAKEN`）、`#5.is_legal(port_spec, kind)` 结构预筛、`#5.offline_structural_check(...).ok` 与 `#3.evaluate_all(chain)` 超载剪枝、`|used| > best` 剪枝、`decoy`/`sick` 不入解。`can_attach` 不是独立约束（它只是 `port.accepts` 预筛）。所以上式是**安全上界**。
- 松上界（仅粗估）：`states ≤ 2^pool · (pool + b)^pool`。

| `pool`（b=3） | F1 界 | 占 `SEARCH_STATE_CAP`（250 000） |
|---:|---:|---:|
| 1 | 10 | 0.0% |
| 2 | 154 | 0.1% |
| 3 | 3 349 | 1.3% |
| 4 | 95 860 | 38.3% |
| 5 | 3 433 285 | 13.7× |
| 6 | 148 366 702 | 593.5× |
| 7 | 7 530 707 979 | 30 122.8× |
| 8 | 439 843 128 040 | 1.76×10^6× |
| 9 | 29 089 513 807 777 | 1.16×10^10× |

- **F1 与 cap 的关系**：`b=3` 时 `pool ≥ 5` 的界已越过 cap（实际 `pool` 通常在 4–9）。两个数分开用：`SEARCH_STATE_CAP` 判**实测去重状态数**；F1 的界只用于估预算、报告的 `states_explored / bound`，以及当**断言**用（实测 > 界 ⇒ 去重键漏字段，见 `V9`）。**F1 界超过 cap 本身不 FAIL、不产生 rule code**，不得因此拒绝合法关卡。
- 实测超 cap（不是 F1 界超 cap）：`V8` FAIL（确定性、先于超时、`--write` 拒写），不静默截断；`V9` 是另一把尺（`states_explored > F1 界` ⇒ FAIL）。


### F2 最小用猴数
```
min_used = min { |used| : reach(used, edges) }
optimal  = min_used                      # 校验器回填
（星级不在此计算：`#11 F1` 是唯一实现，本校验器只验证 `min_used == optimal` 与 `optimal` 存在性。）
```
- 示例：`min_used = 4` → `optimal = 4`（星级换算见 `#11 F1`：用 4 只 3★、5 只 2★、6 只 1★）。
- `par` 只用于“标准解参考值”，不进星级（`02 §8.4` 注）。

### F3 教学节奏检查（D5/D8）
```
sick_forbidden = act_offset(act) + index < D5_SICK_FREE_INDEX   # D5，<< 全局关号；fixture 豁免
ord(level)     = act_offset(act) + index            # D5 同一全局关序
ord(first)     = act_offset(first.act) + first.index  # first = teaches.yaml 中机制首次出现的关
ord_ok         = ord(first) ≤ ord(level)            # D8：本关或前序已教（同关首次教学合法）
teaches_ok     = ∀m ∈ teaches: ord(first(m)) ≤ ord(level)
```
- 示例：`A1-12` 首次出现病猴 → `n = 0 + 12 = 12`，`sick_count ≤ 3` 时合法；`A1-06`（`n=6<12`）若含病猴 → `D5` FAIL（`02 §8.2` 的教学序）。跨幕例：`A2-01`（act=2，index=1）的 `ord=24+1=25`，若某机制 `first=A1-12`（ord=12），则 12≤25 合法；**不得**用局部 index 判 12≤1。另一幕的首次教学关例如 `A2-02` 的 `first=A2-03` 则 ord 26>25 → D8 FAIL。

---

## Edge Cases

- **If 关卡 JSON 的 `y` 为正（水面之上）但 `water_y` 也正**：按 `#1 E8` 判 `LVL_BRANCH_UNDER_WATER`；`#6` 只转述。
- **If `pool` 空**：`D3` FAIL（`optimal ≥ 1` 不可满足），不进搜索。
- **If `branches` 字段存在但为空数组**：段一 `LVL_BRANCH_COUNT` FAIL（没有挂点的关不可通关）；**缺整个 `branches` 键**则由段零 `D2` 发 `LVL_MISSING`（见 R4 D2 与 R3 段零先于段一）。
- **If 搜索在 `SEARCH_STATE_CAP` 内找到解但 `optimal=0`**：`D3` FAIL（`optimal ≥ 1`）。
- **If 解存在但会超载**：不算解（`R5` 剪枝在挂上那一瞬判，`#3` 的真实函数）。
- **If 同一关同时 `fixture: true` 且在正式目录**：`D1` FAIL。
- **If `--levels` 目录里有非 `.json` 文件**：跳过并 WARN（不 FAIL，避免 `out/` 混入）。
- **If 关卡的 `optimal` 在 JSON 里缺失**：`D2` FAIL，且**不**自动回填（自动回填会掩盖“没验证过”的历史关卡）。
- **If 文件编码非 UTF-8 或 BOM**：`parse()` 去 BOM 后解析；仍失败 → `D1` FAIL 并报字节偏移。
- **If CI 没装 Godot**：`R7` 退出码 `2`，流水线明确失败而不是“跳过”。

---

## Dependencies

**本系统依赖**（硬）：

- `#1 场景与关卡结构`：`SL1/SL2` 数据坐标与单位、`validate_geometry(level, viewport_grid) -> Array[ValidationIssue]`、`VIEWPORT_GRID`、`LVL_*`、`Port`/`PortType`/`Port.id`/`PortSpec`、`ports_at(level, placements) -> Array[PortSpec]`（`#1:184`，离线纯投影，R5 候选端口的唯一来源）、运行时 `all_ports()`（`#6` 不调用）与 `PortSpec.anchor_pos`（世界 px，转数据空间由 `#4 R16/F7 snap_pose` 做，R5 不另算）；`LIFT` 端口不入链。
- `#2 猴子数据模型与图鉴`：`kind`、`sick`、`decoy`、`w/C/L`（有效值用 `w_eff/C_eff/L_eff`）；不依赖不存在的 `hand_anchors/tail_anchors` 数组。
- `#3 承重求解器`：`evaluate_all(chain) -> Array[JointEval]`（唯一签名）与 `band_of_lc(l_t, c_t) -> int`（整数十分位）；`#6` 是 `#3` 的离线调用方。`preview_ratio` 是运行时预览接口（由 `#4` 读 `#5` 候选准入后调用，具体调用方归 #4），`#6` 不调用。
- `#4 拖拽与吸附`：硬依赖 `R16/F7` 的离线纯函数 `layout_chain(level, edges) -> ChainLayout`（已定义：`ok/error/nodes/joints`，`error ∈ {BAD_EDGE, UNKNOWN_PARENT, UNKNOWN_PORT, CYCLE}`；`nodes/joints` 与运行时同一摆放核、同输入确定）；`#4` 的依赖表已回填 `#6` 为下游。`R4` 的吸附几何与 `R6` 的 `ghost_pos` 只供运行时/预览，不能当离线布局。R5 仅在 `#5.offline_structural_check.ok` 后调用它；错误映射见 R5（`V10` / `UNKNOWN_PORT`，不退化成 `SKIPPED`）。
- `#5 挂载与节点状态`：离线只调 `#5 R12` 的 `is_legal(port_spec, kind)` 预筛与纯函数 `offline_structural_check(level, edges, parent_key, piece_key, kind, port_spec) -> OfflineCheck { ok, reason }` 作为唯一接受/拒绝；离线 `PORT_TAKEN`/`CYCLE` 等语义。**不调用**依赖运行时状态的 `commit_check`，不用其 `OVERLOAD_WARN`（离线过载由 `#3.evaluate_all` 剪枝）。`R13` 的 `check/WinEvent/terminal_won` 只由运行时 `#5` 裁决，`#6` 不调用；离线不建模托举。
- `#9 够月判定`：`F1` 的 `p_reach` / `REACH_HALF_BODY=0.5` / `REACH_EPS=0.02` 与 `F4` 的 `can_reach_any` 为权威；`#6` 的 R5 终止直接复用（合格 terminal anchor 定义照 `#9`），不重写公式、不设 `fits_moon()`。

**依赖本系统**（硬）：

- `#1 场景与关卡结构`：`E10` 已统一把所有 **D2** 必填键（含 `par/optimal`、`moon_radius` 与 `branches[].id/pos/angle/length/grip/anchor`）的缺键判定交给 `#6 D2`（`schema_version` 例外：仅由 D1 检查存在且 `==1`，不报 `LVL_MISSING`），`#1 validate_geometry` 在 D1/D2 不过时不运行；`LVL_MISSING` 只在 #1 接口词典留条目，owner 是 #6 D2；`teaches` 可选缺省 `[]`。
- `#7 猴池与翻找`：`D4` 的 `pool ≤ 9`、`D2/D3` 的 `pool/optimal`，以及 `D7`（非 sick、非 decoy 的猴必须出现在最小层解的证据集）。
- `#11 星级与结算`：`optimal` 是 3★ 门槛（`#11 F1`），星只读 `#6` 的 `optimal` 与 `pool`。
- `#13` HUD 与结算界面：读当前关 `optimal` 与 `pool` 用于显示（只读，**不是消耗/修改** `#6` 的数据）；`#13 R11` 已把 `#6` 列为本系统的硬依赖。
- `#19 每日挑战`：只从通过本校验器的合格关卡池抽取。

**非硬读取**：`#18` 等统计读取已打包关卡；它们不阻塞 `#6` 的规则，也不反向修改 `#6` 的数据。


## Tuning Knobs

| 参数 | 默认 | 安全范围 | 影响 |
|---|---:|---|---|
| `SEARCH_STATE_CAP` | `250_000`（每关，去重后入队状态数上限；**不判 F1 的界**，F1 界超 cap 只报告、不 FAIL、无 rule code） | `1e4–1e6` | 实测去重后入队状态数超了 `V8` FAIL；GDScript 下状态必须打包成 int 去重，别用 `Array[MountEdge]` 深拷贝（会先 OOM） |
| `VALIDATE_TIMEOUT_MS` | `120_000`（整次运行） | `30e3–600e3` | 到点退出码 `3`；`V8` 先于超时判定，保证可复现 |
| `PAR_SLACK_WARN` | `1` | `0–2` | `par − optimal` 大于它时 WARN（仅提示，不 FAIL） |
| `D5_SICK_FREE_INDEX` | `12` | `8–12` | 病猴从全局第 12 关起才允许（`n = act_offset(act) + index`）；上限取 `12` 是因为 `02 §8.2` 把第 12 关定为首个病猴教学关，调大就把该关判死；下限 `8` 保证不早于晚段 |
| `D6_SICK_MAX` | `3` | `1–4` | 单关病猴上限 |

---

## Acceptance Criteria

- **GIVEN** `data/levels/**`、`data/levels/fixtures/**` 与 `data/levels/negative/**` 全部就位且满足本文件 R1–R11 的契约（#1 旧 A1-05 算例已降格为非关卡几何示例，不作正式关卡数据），**WHEN** 运行 `node tools/validate-levels.mjs --levels data/levels --json out/report.json`，**THEN** 退出码 `0`；报告 schema 固定为每关 `{id, path, status, segments: {static, data, reach}, issues: [{code, field, message}], declared_optimal, found_min_used, states_explored, elapsed_ms}`，`status ∈ {PASS, WARN, FAIL}`；`segments.*.status ∈ {PASS, WARN, FAIL, SKIPPED}`。
- **GIVEN** 一份 `optimal` 故意改成 `+1` 的关卡拷贝，**WHEN** 跑 `--check`，**THEN** `R6` FAIL，消息为 `optimal declared=X found=Y`，退出码 `1`。
- **GIVEN** 夹具：`water_y=-3.0`、`branch pos(0,6)/angle 0/length 2/grip 不限`（枝根握点 `(2,6)`）、`moon_pos=(1.5,-2.5)/moon_radius=0.5/moon_type="real"`（或 `water`）、`pile_rect`（x∈[2.2,5.0], y∈[-6.6,-3.6]）与 `shelf_rect`（x∈[-5.0,-2.2]）及顶部 1.5 格 HUD 带均不交判定圆（`x∈[1,2], y∈[-3,-2]`）；`pool` = 4×normal（`w1/C3/L2`）、`par=4`、`optimal` 声明 3。`LVL_MOON_X`：`1.5+0.5=2.0≤4.5`；`LVL_MOON_SIDE`（real/water）：`−2.5−0.5=−3.0≥water_y`；`LVL_BRANCH_Y`：`6∈[0,10]`。**WHEN** 校验，**THEN** `found=4`、`R6` FAIL、退出码 `1`：3 只时末端锚点 `(2,0)`，`p_reach=(2,−0.5)`，与月心距 `√(0.5²+2²)=2.06>0.52` 不可达；4 只时末锚点 `(2,−2)`，`p_reach=(2,−2.5)` 距月心 `0.5≤0.52`，可达且各猴关节负载为 `3/2/1 ≤ C_eff=3`（枝根关节 4 但 grip 不限）。不得被 `LVL_MOON_UI`/`LVL_MISSING` 提前拦掉。
- **GIVEN** `index=6` 且含 1 只病猴的负例（放 `data/levels/negative/`，`assert: { "expect": "FAIL", "codes": ["D5"] }`），**WHEN** 校验，**THEN** issues 里出现 `code == "D5"`；另有一条第 12 关（首个病猴教学关）的完整正式关，**WHEN** 校验，**THEN** PASS（不是靠改 `index` 蒙过 D9）。
- **GIVEN** 一份 `fixture: true` 且含 2 只病猴的夹具，**WHEN** 校验，**THEN** `D5` 豁免、`R1–R11` 仍执行；带 `solution` 时按 R8 的 schema 检查（结构/不超载/可达；`minimal:true` 时还须等于最小用猴数）。**GIVEN** `solution` 的 `edges` 含未知 port、重复 child、decoy/sick child、成环、过载或不可达之一，**WHEN** 校验，**THEN** 夹具协议 `BAD_SOLUTION`、验收 FAIL、退出码 1，不作为关卡规则码；**GIVEN** 合法可达的 `solution` 用 4 只且 `minimal:true` 而 `found_min_used=3`，**THEN** `SOLUTION_NOT_MINIMAL`、验收 FAIL；**GIVEN** `minimal` 省略或 false，同一合法非最小解通过。
- **GIVEN** 一份 `branches: []` 的关卡，**WHEN** 校验，**THEN** 段一 FAIL 且**不**进入搜索；字段缺键是 `LVL_MISSING`、字段存在但为空是 `LVL_BRANCH_COUNT`（两条各留一个夹具），报告里 `segments.reach.status == "SKIPPED"`。**GIVEN** `branches[0]` 分别缺 `id/pos/angle/length/grip/anchor` 中任一键，**WHEN** 校验，**THEN** D2 唯一报告 `LVL_MISSING`（`field=branches[0].<key>`），不运行 `validate_geometry`，不静默补默认值。
- **GIVEN** 一条 `branch.pos.y ≤ water_y` 的枝条，**WHEN** 校验，**THEN** 码集**包含** `LVL_BRANCH_UNDER_WATER`（允许同时出现 `LVL_BRANCH_Y` 的下界码；断言按“包含”而非“完全一致”，见 `R8`）。
- **GIVEN** 一份 `pool.size()=10` 的关卡，**WHEN** 校验，**THEN** `D4` FAIL（≤9）。
- **GIVEN** 同一份 JSON 在运行时与校验器分别加载，**WHEN** 比较 `LevelDef` 的 `branches/pool/par/optimal`，**THEN** 逐字段相等（同一 `parse()` 的唯一性证明）。
- **GIVEN** 状态数将越过 `SEARCH_STATE_CAP` 的夹具（测试用 `--state-cap=100` 覆盖默认值），**WHEN** 校验，**THEN** 规则码 `V8` FAIL（确定性，先于超时判定），不是长时间挂起；退出码 `1`。
- **GIVEN** `godot` 不在 PATH，**WHEN** 跑 `node tools/validate-levels.mjs`，**THEN** 退出码 `2`，stderr 含 `godot not found`，CI 视为失败而非跳过。
- **GIVEN** 只含 `decoy` 猴、无任何解可达的关卡，**WHEN** 校验，**THEN** `R1` FAIL（`min_used == -1`），消息含 `"no reachable solution"`。
- **GIVEN** 跑一次 `--write` 后再跑 `--check`、再跑一次 `--write`，**WHEN** 比较两次 `--write` 的产物，**THEN** 字节完全相同（canonical 序列化），且 `--check` 不改动文件。
- **GIVEN** 一关 `par ≥ found`、`par ≥ optimal`（D3 有效）且 `optimal` 声明不等于 found、后面还有未知顶层键、无 `assert.expect=="FAIL"`；**WHEN** `--write`，**THEN** 只 `optimal` 语义值改变，canonical 键序中未知键保留在已知键之后，写后 `--check` PASS。**GIVEN** `par < found` 或 `optimal_declared > par` 的同类关，**WHEN** `--write`，**THEN** 退出码 `1` 且文件字节未变（拒写）。**GIVEN** 文件是 `assert.expect=="FAIL"` 负例且 `optimal` 不等，**WHEN** `--write`，**THEN** 不改写文件、断言按 R8 判定。
- **GIVEN** 非 canonical 的合法标准 JSON（不同键序、额外空白，无注释）且仅有 R6 `optimal` 不等，**WHEN** `--write`，**THEN** 可写入而非因非 canonical 拒写，写后按 R11 canonical 输出且 `--check` PASS。**GIVEN** 输入带 `//` 注释或尾逗号，**WHEN** `--write`，**THEN** 按 D1 语法失败、退出码 1、字节不变（不得先剥注释再写）。
- **GIVEN** 断言 `expect:"FAIL", codes:["D5"]` 的负例实际有 D5 与额外 D7 FAIL，**WHEN** 校验，**THEN** issues 保留两者、断言语义满足、记录验收 status 非 FAIL、退出码 `0`（若还有 WARN 则记录 status=WARN）；**GIVEN** 实际只有 D7 而无 D5，**THEN** 断言不符、验收 FAIL、退出码 `1`。`expect:"PASS"` 的文件有 WARN 时仍满足（WARN 允许），有任意 FAIL 时断言不符。
- **GIVEN** 两个跨幕教学样例：`A2-01`（act_offset(2)=24、index=1）的 teaches 为 `first=A1-12`，**WHEN** 查 D8，**THEN** 24+1=25 ≥ 0+12 通过（不得用 12>1 误杀）；**GIVEN** `A2-01` teaches 首次列为 `A2-03`（ord=26>25）则 D8 FAIL。
- **GIVEN** `pool` 有显式 `id="normal#2"` 且自动生成也给同一 id（或两个显式 id 相同/含空串），**WHEN** 校验，**THEN** 在 R5 之前 `D14` FAIL 并指出冲突下标，不报告 `V10`、不自动改名。
- **GIVEN** `level.wind>0` 的离线候选，**WHEN** 构造候选 chain，**THEN** 施加 `wind_active=true` 的 `#3 β_eff×1.5` 口径；该候选的缓存/版本从本地空值开始，不读写运行时 `#5.chain_version`；`wind==0` 则 `wind_active=false`。
- **GIVEN** 最小层 L 有两个合法终态 `used={1,2}` 与 `{1,3}`（池内只有这 3 只非 sick、非 decoy 的猴），**WHEN** D7 校验，**THEN** 通过（`evidence_used` 是全部 L 层终态的并集）；若池中还有非 sick、非 decoy 的 4 号且不出现在任何 L 层终态（只在 |used|>L 的终态），**THEN** `D7` FAIL。
- **GIVEN** 求解器报告中 `states_explored > F1 的界`（测试注入该值或去重漏字段夹具），**WHEN** 校验，**THEN** `V9` FAIL；只出现 F1 界 > `SEARCH_STATE_CAP` 而实测去重状态数未超限时，**THEN** 不 FAIL、不产生规则码，只在报告写该界与 cap 的比例。
- **GIVEN** 测试桩让 `#5 R13` 的 `check(now_frame) -> WinEvent` 被调用即报错，**WHEN** 跑 `#6 --check`/`--write`，**THEN** 测试桩不被触发：离线校验不读 `terminal_won`/`window_left`/运行时 `used`，`found_min_used` 仅来自独立状态搜索。
- **GIVEN** `#1 ports_at` 与 `#4 R16/F7 layout_chain` 已按当前契约实现，**WHEN** 一份段零/段一/段二全 PASS 的关卡跑 `--check`，**THEN** 正常进入 R5 并给出 PASS/FAIL（`segments.reach.status` 不因“接口未就绪”为 SKIPPED，退出码不为 2；退出码 2 只保留给 R7 的普通参数/IO 工具失败）；R5 只用 `#1 ports_at(level, layout.nodes)` 枚举候选并只用 `layout_chain` 的 `nodes/joints` 取几何。
- **GIVEN** `#5.offline_structural_check(...).ok == true` 的候选边集，**WHEN** 测试桩让 `#4.layout_chain` 返回 `BAD_EDGE` / `UNKNOWN_PARENT` / `CYCLE`，**THEN** `V10` FAIL、`segments.reach.status = FAIL`、退出码 1；不得把该错误当作 `R1 no reachable solution`、静默剪枝或 `SKIPPED`；**WHEN** 返回 `UNKNOWN_PORT`（或 `ports_at` 因缺失 kind/锚点资源返回空），**THEN** issues 的 `code == "UNKNOWN_PORT"`、同样 FAIL/退出码 1，不估算坐标/端口。

---

## Open Questions

| ID | 问题 | 状态 | 负责人 | 目标 |
|---|---|---|---|---|
| Q1 | `02 §8.4` 的详表由 JSON 生成器写出，还是 `D9b` 人工对照 | 待定 | 主设计师 | 写 #19 前 |
| Q2 | 双尾猴三挂点在搜索里的“端口顺序”是否影响最优解（可能需对称性剪枝） | 待定 | 技术 | 写 #7 前 |
| Q3 | `fixture` 文件的 `assert: FAIL(code)` 是否允许“预期失败”参与 CI（反向用例） | **已裁**：允许，按 R8 断言语义；断言满足的 FAIL 不改原始 issues，但记录的验收 status 非 FAIL、不计入退出码 | — | — |
| Q4 | `optimal` 回填时是否同时更新 `02` 表格（含 Q1） | 待定 | 主设计师 | 与 Q1 合并 |
| Q5 | `pool` 内同 kind 多于 3 只时翻找成本是否另设上限（`#7` 的体验问题，非数据问题） | **已转**：`#7 Q6` | 主设计师 | 写 #7 时裁 |
| Q6 | 三段编号要统一：`#1:40/89` 与 `03:668` 仍写两段式 | **待改** | 技术 | 一次同步 |
| Q7 | `#1` 的 `validate_geometry(level, viewport_grid)` 与 `ValidationIssue` 需在 `#1` 落地 | **待改** | 技术 | 首次实现校验器前 |
| Q8 | `teaches` 的动作 id 无枚举，建 `design/registry/teaches.yaml` | **已落地**（2026-12-10，首版 15 个机制；`够月/拆除/双枝` 仍 NEEDS SOURCE） | 主设计师 | 已闭合 |
| Q9 | `02 §8.6 R2`（par 可证明）与本文 R6（par 只做参考值）冲突，需在 `02` 侧降级措辞 | **待改** | 主设计师 | 下一次 `02` 修订 |

---

## Gaps & Crosswalk（2026-12-21 lean 自查修订）

**本稿规则码（实现与报告只用这些）**

- `D1–D14`（含 `D9b`、`D12b`）：结构与数据完整性（段零 + 段二）。
- `R1–R11`：段三可达性与 CLI/夹具/canonical 流程。
- `V8`：实测去重状态数 > `SEARCH_STATE_CAP`；`V9`：`states_explored` > F1 界（自检，说明去重键漏字段）；`V10`：内部自检/候选不变量矛盾（含 layout 不应失败、solution 声称比最小值更小）。`UNKNOWN_PORT` 是 #1 的契约码，在 #6 的路由与报告中按原名出现。
- 旧 `V1–V8` 聚合写法、`S1–S10` 流程码不再产生：流程由 R6–R11 承载。`02 §8.6` 的 R1–R10 是另一套历史别名，引用时必须带来源（如 `02 R5`），不得与 `#6 R*` 混用。

**本轮已对齐（closed）**

- `#1`：当前已有 `validate_geometry`、`VIEWPORT_GRID`、`Port/PortType/Port.id/Port.anchor_pos`、`all_ports()`（运行时）、`ports_at(level, placements) -> Array[PortSpec]`（`#1:184`，离线纯投影，R5 候选端口来源）、`E10` 可选字段缺省；`E10` 的 `teaches` 已改为可选缺省 `[]`，旧缺键文案已删。本稿 `E2/LVL_MOON_SIDE`、`LVL_MOON_X`、`LVL_CHAIN_BAND`（警告）引用已换当前编号。
- `#2`：`w_eff/C_eff/L_eff` 与 `sick/decoy` 契约；本稿不再引用不存在的 `hand_anchors/tail_anchors`。
- `#3`：`evaluate_all(chain) -> Array[JointEval]` 唯一签名、`band_of_lc(l_t,c_t) -> int` 整数十分位；`#6` 只用离线求值，`preview_ratio` 不属于离线契约。
- `#5`：`#5 R12` 的离线 `is_legal(port_spec,kind)` 预筛 + `offline_structural_check(...).ok/reason` 唯一接受，绝不调用运行时 `commit_check`/`OVERLOAD_WARN`；离线过载由 `#3.evaluate_all` 剪枝；`R13` 的 `check/WinEvent/terminal_won` 属运行时，#6 不调用；`R14` 归位规则只约束 #7/运行时不改本离线校验。
- `#9`：`p_reach` / `REACH_HALF_BODY=0.5` / `REACH_EPS=0.02` 与 `F4 can_reach_any` 已是 R5 的权威，无 `fits_moon()`。

**文档残留（非 R5 接口阻塞）**

- `#4` 的旧 G8 待办已删（2026-12-21）；当前生效的 `#4 R16/F7` 与 `#1 ports_at` 均已定义并回填，不阻塞 `#6 R5`。
- `02 §8.6` 的旧 solver 伪码和 `03 §9.2–9.3` 的旧码保留为历史记录，并已带 `superseded` 横幅；当前口径以本文 R5/D7 及 `#4/#3/#9` 为准，不能把旧伪码当实现规范。
- `03 §4.2` 的 `schema_version`/`fixture` 属于 parser 层字段，`LevelDef` 不声明；不是 R5 阻塞项。
- `02 §8.2` 与 `§8.4` 的“双枝首现”关号冲突（`teaches.yaml` 的 `双枝` NEEDS SOURCE）与 D 规则无关，不阻塞本文件。



## Review Log

| 日期 | 事件 | 结论 / 动作 |
|---|---|---|
| 2026-12-10 v1 | 独立评审（level-designer + qa-lead） | FAIL：坐标系、D2/D7、F1 上界、Port、断言一致性等 7 blocking + 多个 high |
| 2026-12-10 v2.1 | 独立复评（同角色） | FAIL：段零缺失、D7 与 sick 冲突、V8/V9、F1 森林上界、Port 枚举、断言“包含”、canonical 键序；**已按 19 条修正，未再复评** |
| 2026-12-21 v3 | lead lean 自查（未经专家代理复核） | NEEDS REVISION → 已修订待复审：对齐 #1/#2/#3/#5/#9 当前契约；修 D2 可选缺省、D7 证据集（sick 不进证据）、F1 端口加权界、R5 mount edge/接受与剪枝、--write/canonical、依赖、夹具数值；**仍开放**：#4 离线 `layout_chain`、#4 依赖回填、02/03 旧稿同步、#1 E10 `teaches` 缺键文案 |
| 2026-12-21 v3.1 | lead lean 自查（未经专家代理复核） | NEEDS REVISION → 已修订待复审：R5 终止复用 `#9 F4`、R9 明写独立离线且不调用 `#5 R13`；`#4 layout_chain` 列为硬依赖并写明接口未就绪时 `SKIPPED`/退出码 `2`；关闭 `#1 E10 teaches` 旧文案待办；**仍开放**：`#4 layout_chain` 与依赖回填、02/03 旧稿同步、`03 §4.2` 字段分层、双枝首现关号 |
| 2026-12-21 v3.2 | lead lean 自查（未经专家代理复核） | NEEDS REVISION → 已修订待复审：接入已定义的 `#1 ports_at` 与 `#4 R16/F7 layout_chain`，新增 `V10`/`UNKNOWN_PORT` error→issue FAIL 映射与对应 AC；删除“接口未就绪→SKIPPED/exit2”旧闸和 #4 未回填旧句（普通工具失败仍 exit 2）；同步依赖与已闭合清单，留下 #4 旧 G8 文案/02/03 旧稿等文档残留。 |
| 2026-12-21 v3.3 | lead lean 续审修订 + 只读代理复核（未经专家代理复核） | 校验/写入/夹具契约补全，待复审：R5 改调 #5 R12 纯 `offline_structural_check`、候选自有 chain/version/wind/cache、不触运行时 #5；R6 `--write` 限 R6 mismatch 且语义/负例前提收严；R7/R8 验收/退出码/assert 包含语义统一；D1 严格 RFC 8259 JSON；D2 已知键含可选字段；D8/F3 全局序号；补 D14 pool id、solution schema 与 BAD_SOLUTION/SOLUTION_NOT_MINIMAL、V9 上界修正；删除“接口未就绪”旧门；#4 调用点改为 `offline_structural_check`。 |
| 2026-12-21 v3.4 | lead lean 自查 + 只读代理复核（未经专家代理复核） | 与 #1 fresh review 对齐：D1 独占 `schema_version` 存在且 `==1`（缺失/未知不报 `LVL_MISSING`），D2 不再把它列为必填；补全 `branches[].id/pos/angle/length/grip/anchor` 六键嵌套必填并由 D2 逐键报 `branches[i].<key>`；不设默认、不进几何校验；撤回 `LVL_BRANCH_PILE`；D2 的必填字段契约权威改指 `#1 SL12` 与本稿 D2。 |
