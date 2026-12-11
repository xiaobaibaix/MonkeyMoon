# 关卡数据与校验

> **Status**: Draft
> **Author**: systems-designer（lead 代笔）
> **Last Updated**: 2026-12-10
> **Implements Pillar**: Pillar 1（结构优先）+ 制作安全网（`optimal` 必须可验证）
> **Source**: `docs/game-design/02-设计方案.md` §8、`docs/game-design/03-Godot技术方案.md` §9、`design/gdd/scene-and-level-structure.md`（SL12 / LVL_*）、`design/gdd/load-solver.md`

## Summary

一关一 JSON；本文定**数据契约**与**离线校验器**。契约部分声明 `LevelDef` 的字段、单位、默认值与夹具键，并规定「几何/契约检查（段一）归 `#1` 的 `LVL_*`，数据完整性归本文 `D*`，可达性归本文 `R1–R10`」三段分工，避免三处各写一份。校验器是一个 headless 脚本：跑 `#1` 的契约 + 本文的数据规则 + `#3` 的真实求解，用 `optimal` 的**实测最小值**回填/比对，失败以**进程退出码**表达以保证 CI 能判。玩家的“3★ 拿不到”是这类游戏最伤人的缺陷，本系统就是它的唯一防线。

**Quick reference:**

- 数据：一关一 JSON，`schema_version: 1`，单位**格**（`1 格 = 100px`），`+y 向上`，加载时翻 y。
- 三段：`LVL_*`（#1 几何/树契约，本文只调用）→ `D1–D9`（数据完整性）→ `R1–R10`（可达性搜索，真求解）。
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
  "id": "A1-05", "act": 1, "index": 5, "title": "抖了",
  "teaches": ["overload", "strain_window"],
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
  "par": 3, "optimal": 3
}
```

- 坐标系：`LevelDef` **永远是数据空间**（`#1 SL1+SL2`：**格**、原点树干根、**`+y` 向上**）。`parse()` **不翻符号、不做 ×100**；`y_engine = -y_json` 与 px 缩放只发生在 `LevelView` 建节点时（`#1 SL3`/`F1`）。段一/段二/段三全部在数据空间判定——「校验器验 A、运行时跑 B」是明确禁止的。
- `branches[].length` 是**枝条长度**（握点 = `pos + (cosθ, sinθ)·length`）；`02 §8.5` 的旧字段名 `len` 作废（Q2 已裁）。
- `branches[].grip` = 该枝**根关节**承重上限，`0` = 不限（`#3 R2`）。
- `pool[].id` 可省略；解析期由 `kind + 序号` 生成稳定 id（`normal#1`），排序按 `pool` 数组序，不按 id 字符串。
- **不写进文件**：`camera`（`#1` 用 `water_y` + 包围盒推导）、`pond.depth`、`hints`、`stars`、`pool_size`（= `pool.size()`）。

**R2 — 解析与规范化（一次解析，两处共用）**
```
parse(bytes, kind_db: Dictionary[StringName, MonkeyKind]) -> ParseResult { level: LevelDef, issues: Array[Issue] }
```
- 运行时与校验器**必须**调同一份 `parse()`；校验器不允许自己写 `JSON.parse` 的旁路。
- 解析期完成：默认 id 生成、`grip` 缺省 0、`teaches` 去重、`env` 缺省补齐；`kind` 字符串经 `kind_db` 解析成 `MonkeyKind`（未知 → `D10`；`sick` 只允许 `normal` → `D11`）。**不做 y 翻转、不做数值四舍五入。**
- 解析失败不抛异常：返回 `issues` 全集（校验器一次报全，不要只报第一条）。`Issue = { code, level_id, field, message }`，`code` 是规则 id（`D*` / `R*` / `LVL_*`）。

**R3 — 三段校验的分工（唯一 owner 表）**

| 段 | 内容 | owner | 示例 |
|---|---|---|---|
| 段零 | 版本与结构 | **本文** `D1`、`D2` | 未知 `schema_version`、缺键（读**原始字典**，不经 `#1`） |
| 段一 | 几何 / 场景契约 | **`#1`** `LVL_*`（`scene-and-level-structure.md` §Detailed Design 的校验规则表） | `LVL_BRANCH_Y`、`LVL_BRANCH_UNDER_WATER`、`LVL_MOON_SIDE` |
| 段二 | 数据完整性 | **本文** `D3–D12` | `par ≥ optimal`、`sick_count` 节奏、`decoy` 覆盖、`moon_type` |
| 段三 | 可达性 | **本文** `R1–R10`（调 `#3`） | `optimal` 可达、`par` 可达、搜索规模 |

- `#6` **不得复写** `LVL_*` 的判定：调 `#1` 的 `validate_geometry(level: LevelDef, viewport_grid: Vector2) -> Array[ValidationIssue]`（`viewport_grid` 供 `LVL_MOON_UI`/`LVL_BRANCH_PILE` 用；签名已入 `#1` 契约，实现待落地，见 §Gaps）。
- **`viewport_grid` 由 `#6` 定为 `Vector2(10.8, 19.2)`**（9:16 基准），不依赖调用方；更宽视宽下的可玩性由 `#1 A6`（水面陷阱）与 `#9` 的判定点负责，不在本校验器范围。
- **severity 约定**：`#1` 的 `ValidationIssue` 不带 `severity`；`#6` 维护一张 `LVL_*` 白名单，其中 `LVL_CHAIN_BAND` 判 **WARN**（`#1 A5` 已定为 warning），其余 `LVL_*` 一律 FAIL。`#1` 日后若加 `severity` 字段，本白名单即可删除（记入 `#1 Q8`）。
- **段零先于段一**：`D1`（`schema_version`）与 `D2`（必填键）必须最先跑；版本不明或版本不支持的关卡直接终止，不进入 `LVL_*`（否则会按 v1 语义解析出一堆无意义错误）。
- 段一 FAIL 时**不进入段二/段三**（回显 `E-code` 即可，避免在坏几何上跑搜索）。
- 所有 issue 统一结构 `{ code, level_id, field, message }`，`code` 就是规则 id（`D3`/`R5`/`LVL_BRANCH_Y`）。

**R4 — 数据完整性与结构规则 `D1–D12`**

| 规则 | 检查 | 违反后果 |
|---|---|---|
| D1 | `schema_version == 1`；未知版本拒绝 | 静默错读 |
| D2 | 必填键齐全：`id/act/index/title/branches/pool/moon_type/moon_pos/water_y/par/optimal/teaches`（**读原始字典**；`teaches` 可为空数组）；`tutorial` **可省略**，由 D13 校验 `null`/省略与显式 step 的区别 | 运行时空引用；缺键与“显式给 `-1`”必须可区分，所以不能用 `@export` 默认值判定 |
| D3 | `par ≥ optimal ≥ 1` 且 `optimal ≤ pool.size()` | 门槛自相矛盾（`02 §8.6 R10`） |
| D4 | `pool.size() ≤ 9` | 翻找过久（`02 §8.6 R4`） |
| D5 | `sick_count == 0` 当**全局** `n = act_offset(act) + index < D5_SICK_FREE_INDEX`（`act_offset(1)=0, (2)=24, (3)=72`，按 `02 §8.3` 三幕 1–24 / 25–72 / 73–120；`fixture: true` 豁免） | 违反教学节奏（`02 §8.6 R6`） |
| D6 | `sick_count ≤ 3` 任意关 | 玩家信任崩塌（`02 §8.6 R7`） |
| D7 | 每只猴要么出现在某条解中、要么 `decoy: true`；**`sick` 计入证据集**（病猴不入解但不算无效内容，`min_used` 仍不计它） | 无效内容（`02 §8.6 R5`） |
| D8 | `teaches` 里的机制必须已被**本关或前序**教过（`first_index ≤ index`；`first_index == index` 即“本关是首次教学关”，合法）。词表 = `design/registry/teaches.yaml`（`#6 Q8` 的落地物）；`fixture` 豁免；词表缺失时本规则降为 WARN | 教学跳跃 |
| D9 | `id` 目录/文件/字段三处一致，`act/index` 与 `02 §8.4` 一致（只对 1–16 关做表比对；17+ 只查自洽） | 加载到错关 |
| D10 | `pool[].kind` 必须存在于 `kind_db`（未知 kind） | 运行时 `null` 崩溃 |
| D11 | `sick` 只允许 `normal`（`#2` 的 AC） | 数值被病态倍率污染 |
| D12 | `moon_type ∈ {reflection, water, real}`；`water` 的判定圆必须整体在 `water_y` 之上，否则无意义 | 拼写错误、水面陷阱退化成真月亮（`#1 A8`） |
| D12b | 同一关不得同时出现 `decoy: true` 与**非诱饵** `sick: true` 的猴子（`#2` R7 划给校验器的禁令） | 两套“别用它”的暗示互相打架 |
| D13 | 前 4 关（A1-01..A1-04）的 `tutorial.step` 必须依次为 `1/2/3/4`；其余关的 `tutorial` 必须为 `null` 或省略 | 教学断档（`#17 R7/F4`） |

- `D7` 的“出现在某条解中”由 `R5` 的搜索结果提供（不增一次搜索）。
- `D3` 的 `par ≥ optimal` 是**硬约束**；`par < optimal` 在语义上不可能（标准解比理论最少还少）。

**R5 — 可达性搜索（唯一实现）**

搜索模型沿用 `03 §9.2`，状态显式化为「已用猴子集合 + 已建立的挂载边集合」：

```
State = { used: BitSet(pool), edges: Array[MountEdge] }
MountEdge = { child: "mn:"+pool_id, parent: "mn:"+pool_id | "br:"+branch_id, port: HAND|TAIL_A|TAIL_B, port_index: int }  # 枝条边 port_index=0
# HAND/TAIL_A/TAIL_B 取代 hand|tail：双尾猴有两个可挂下家的尾端口（#3 §5.1：twintail = 3 个下家）
# port_index = 同一个 port 上的第几个下家（0-based，<= max_children-1），用于去重键排序
```
- 动作：从池中取一只**可入解**的未用猴（`decoy` 与 `sick` **不入解**，`02 §8.6 R3/R3b`），挂到任一空闲挂点（`#2` 的 `hand_anchors`/`tail_anchors`，或枝条 `Anchor`）。能否接受由 `can_attach(parent, piece, port)` 决定（`#5 R3` 的端口接受表，`#6` 只调用、不复写）。
- 挂上即用 `#3.evaluate_all()` 判超载；**超载状态整枝剪掉**（沿用 `03 §9.2` 的动作与终止语义，去重键以本文为准）。
- **搜索态不建模托举**（`supporter` 不入 `State`）：托举只发生在玩家手里，因此 `optimal` **不得依赖托举**；某关若只有靠托举才成立，`R1` FAIL 并提示改几何，不得「搜不到就放宽」。
- 无解时 `min_used = -1`（哨兵，`R1` FAIL 的消息读它）。
- 终止：链尖**判定点**进入月亮圆。判定点 = `#9 F1`（末端锚点 + `REACH_HALF_BODY × 外法线`，默认 0.5 格）；圆 = `moon_pos ± moon_radius`，胜条件 `≤ r + REACH_EPS`。**`#9` 为权威**，本文只引用。`fits_moon()` 是 `#3` 待补的便捷函数，**不假设它已存在**。
- 目标：`min_used = min |used|`（用**最深搜到的**最小解，不是第一条解）。
- 去重键：`(used_bitset, edges 规范化排序串)`；`edges` 排序按 `(parent_key, port_index)` 字典序，保证确定性。
- 上界剪枝：`used_count ≥ best` 直接丢；**去重后**状态数超 `SEARCH_STATE_CAP` → 记 `V8` FAIL 并停止该关搜索（不静默截断、不降级成“无解”），先于 `VALIDATE_TIMEOUT_MS` 判定。
- `V9` 自检：`states_explored > F1 的界` → FAIL（说明去重键漏字段，是代码 bug 不是关卡问题）。

**R6 — `optimal` / `par` 的判定与回填**
- `optimal_declared` 与 `min_used` 必须**相等**；不等 → FAIL，消息写清 `declared=X found=Y`。
- `par` 不参与可达性证明（`02 §8.4` 注）：只要求 `par ≥ min_used`。WARN 两类，只提示不 FAIL：`PAR_SLACK_WARN`（`par − optimal > 1`）与 `TWO_STAR_UNREACHABLE`（判据是 `pool == optimal`，**不是** `par == optimal`；`02 §5.9.1` 的已知小关现象）。
- **回填只走显式 `--write`**（默认 `--check` 只读）：`--check` 不等 → FAIL 退出码 1、不写文件；`--write` 改 `optimal` 后**必须重跑 `--check`**，若 `par < found` 则拒绝写并 FAIL。`--write` 只改 `optimal` 字节，不改判定结论。
- 序列化必须 canonical：键序按 `03 §4.2` 声明序、浮点最短往返（`3` 不写 `3.0`）、2 空格缩进、LF、无 BOM、无注释（文件后缀统一 `.json`，弃用 `.jsonc`）；同输入两次 `--write` 字节相同（AC12）。

**R7 — CLI 与退出码**
```
node tools/validate-levels.mjs --levels data/levels --json out/report.json   # CI 只调 wrapper
# wrapper 内部：godot --headless --path . --script res://scripts/tools/validate_all.gd -- --levels data/levels --json out/report.json
```
- wrapper 职责：探测 Godot 二进制（缺失 → 退出码 `2` + stderr `godot not found`）、透传子进程退出码、透传超时。**CI 不直接调 godot**（否则缺失时是 shell 的 127，不是 2）。
- 退出码：`0` 全 PASS（可含 WARN）/ `1` 任一 FAIL / `2` 参数或 IO 错 / `3` 超预算未完成。
- 逐关一行 stdout（`[A1-05] pool=4 par=3 optimal=3 OK`），JSON 报告供工具与 CI 注释。
- 必须 `extends SceneTree`（`03 §9.4`）；`--json` 缺省时只打印 stdout。
- 参数全集：`--levels <dir>`（默认 `data/levels`）、`--check`（默认行为，不写文件）、`--write`（写回 `optimal`/`par`）、`--json <path>`、`--state-cap <n>`（覆盖 `SEARCH_STATE_CAP`，测试用）、`--timeout-ms <n>`。wrapper `node tools/validate-levels.mjs` 透传参数；Godot 进程超时 → wrapper 映射为退出码 `3`。

**R8 — 夹具**
- 夹具文件：`data/levels/fixtures/*.json`，必带 `fixture: true`，可带 `solution`（声明的最小解，校验器断言其可达且不超载）与 `assert`（期望结果：`PASS` / `FAIL(code)`）。
- 夹具**按规则白名单豁免**：`D5`、`D7`、`D8`、`D9`、`D9b`；**不豁免** `D1–D4`、`D6`、`R1–R10`、`LVL_*`。负例统一放 `data/levels/negative/`（规则全跑、只按 `assert` 吞预期 FAIL），不要靠 `fixture: true` 豁免被测规则。
- `assert` 必须是 `{ "expect": "PASS"|"FAIL", "codes": ["D5"] }` 结构；预期 FAIL = 实际 issue 的 `code` 集合**包含** `assert.codes` 里的每一个（允许顺带多出别的码；「必须完全一致」做不出来，因为 `LVL_BRANCH_UNDER_WATER` 被 `LVL_BRANCH_Y` 的下界完全包含）。`solution` 可带 `minimal: true` 断言其确为最小解。
- “正式关卡目录”指 `data/levels/<act>/` 下的文件；`fixtures/`、`negative/`、`*.sample` 三类不算正式目录，可带 `fixture: true`。正式目录里出现 `fixture: true` → `D1` FAIL。

**R9 — 与运行时的共用**
- 运行时加载走同一 `parse()` + `LevelDef`；运行时**不做**可达性校验（性能），只做 `D1–D4` 的轻量版（`#1` 的加载期契约）。`D9`（目录/文件/字段三处一致 + 与 `02` 表比对）是**离线专属**，运行时既没有全量关卡表也不需要它。
- `#6` 与 `#3` 的接口：只调 `evaluate_all(chain)`（`#3 R9`），末端判定点按 `R5` 的公式在 `#6` 内算（不依赖尚不存在的 `chain.fits_moon()`）；几何由 `#1`/`#9` 提供。

**R10 — 与 `02` 文档的表格同步**
- `02 §8.4` 的详表（`title/teaches/pool/par/optimal`）与 JSON 必须一致；不一致由 `D9` 之外的 `D9b` 检查（表驱动 CI：读 markdown 表 → 比对 JSON）。
- 本节暂只要求“JSON 为唯一数据源，02 表由生成器写出”（Q1）；生成器未落地前由 `D9b` 人工对照。

**R11 — canonical 键序（`--write` 的唯一目标）**

`--write` 是**整文件 canonical 重写**（不是“只改 optimal 那几个字节”）：读出 → 校验通过才写 → 按键序输出，去注释、去多余空白、单引号换双引号、`
` 结尾。键序固定为：

```
schema_version, id, act, index, title, teaches, branches, pool, moon_type, moon_pos,
moon_radius, water_y, par, optimal, fixture, solution, assert
```

（`03 §4.2` 的 `LevelDef` 字段声明序不完全一致，以本表为准；`#1` 若加字段，两处同步。）`--check` 不改文件。

---

## Formulas

### F1 搜索规模上界

> 状态 = `(used: BitSet(pool), edges: MountEdge[])`（R5）。去重键 `(used_bitset, edges 规范化串)` **不含挂载顺序**，所以状态数只由两件事决定：选了哪几只、谁挂在谁身上。

```
states ≤ 1 + Σ_{k=1..pool} C(pool, k) · b · (k + b)^{k−1}
```

- `k` = 本解用到的猴数（`|used|`）；`pool` = 池内猴数（`D4` ≤ 9）；`b` = 枝条数（≤ 3）。
- `C(pool, k)`：从池里选哪 k 只。`used` 是 BitSet，同一集合只有一种状态——旧式 `pool!` 丢掉的就是这一维。
- `b · (k + b)^{k−1}`：k 只猴 + b 个枝条根，每分量恰一根本、每只猴恰一父、无环的**标号森林数**（Cayley 公式的森林推广：n 个标号点、指定 r 个根时森林数 = `r · n^{n−r−1}`）。
- **没有乘进来、只会让真实状态更少的约束**：端口类型与每猴下家上限（normal/fat/baby/spring = 1、longtail = 2、twintail = 3）、`can_attach()`、超载剪枝、`used_count ≥ best` 剪枝、`decoy`/`sick` 不入解。所以上式是**安全上界**。
- 松上界（估预算用）：`states ≤ 2^pool · (pool + b)^pool`。

| `pool`（b=3） | F1 界 | 占 `SEARCH_STATE_CAP`（250 000） |
|---:|---:|---:|
| 4 | 1 564 | 0.6% |
| 5 | 18 679 | 7.5% |
| 6 | 268 714 | 107% |
| 7 | 4 538 208 | 18× |
| 8 | 88 188 280 | 353× |
| 9 | 1 940 666 634 | 7 763× |

- **F1 与 cap 的关系**：`b=3` 时 `pool ≥ 6` 的理论最坏就已越过 cap（`pool=7` 正是 `02 §8.4` 的 A1-16），而实测通常 < 1e5。所以两个数分开用：`SEARCH_STATE_CAP` 判**实测去重状态数**；F1 的界只用于估预算、报告里的 `states_explored / bound`，以及当**断言**用（实测 > 界 ⇒ 去重键漏字段，见 `V9`）。
- 超 cap：`V8` FAIL（确定性、先于超时、`--write` 拒写），不静默截断。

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
teaches_ok     = teaches ⊆ taught_by(1..index-1)
```
- 示例：`A1-12` 首次出现病猴 → `sick_count ≤ 3` 且 `index > 10` 时合法；`A1-06` 若含病猴 → `D5` FAIL（`02 §8.2` 的教学序）。

---

## Edge Cases

- **If 关卡 JSON 的 `y` 为正（水面之上）但 `water_y` 也正**：按 `#1 E8` 判 `LVL_BRANCH_UNDER_WATER`；`#6` 只转述。
- **If `pool` 空**：`D3` FAIL（`optimal ≥ 1` 不可满足），不进搜索。
- **If `branches` 空**：`D2`/`LVL_MISSING` FAIL——没有挂点的关不可通关（`#1` 的 `E10`）。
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

- `#1 场景与关卡结构`：`SL1/SL12` 的单位与字段契约、`LVL_*` 段一校验、`Anchor` 位置。没有它，`#6` 既无坐标系也无几何检查。
- `#2 猴子数据模型与图鉴`：`kind/sick/decoy` 字段、`hand_anchors/tail_anchors`、`w/C/L` 数值表。没有它，池内每只猴无法求解。
- `#3 承重求解器`：`evaluate_all()`、`band_of()`；`#6` 是它唯一的离线调用方。

**依赖本系统**（硬）：

- `#7 猴池与翻找`：读 `pool` 的配比与 `decoy` 标记。
- `#9 够月判定`：`moon_pos/moon_radius` 的来源；`R5` 的终止条件调它的几何。
- `#11 星级与结算`：`optimal` 是 3★ 的门槛值。
- `#19 每日挑战`：从合格关卡池里挑，前提是它们都过校验。

---

## Tuning Knobs

| 参数 | 默认 | 安全范围 | 影响 |
|---|---:|---|---|
| `SEARCH_STATE_CAP` | `250_000`（每关，实测去重状态数；**不判 F1 的界**，F1 界超 cap 只 WARN） | `1e4–1e6` | 超了 `V8` FAIL；GDScript 下状态必须打包成 int 去重，别用 `Array[MountEdge]` 深拷贝（会先 OOM） |
| `VALIDATE_TIMEOUT_MS` | `120_000`（整次运行） | `30e3–600e3` | 到点退出码 `3`；`V8` 先于超时判定，保证可复现 |
| `PAR_SLACK_WARN` | `1` | `0–2` | `par − optimal` 大于它时 WARN（仅提示，不 FAIL） |
| `D5_SICK_FREE_INDEX` | `12` | `8–12` | 病猴从全局第 12 关起才允许（`n = act_offset(act) + index`）；上限取 `12` 是因为 `02 §8.2` 把第 12 关定为首个病猴教学关，调大就把该关判死；下限 `8` 保证不早于晚段 |
| `D6_SICK_MAX` | `3` | `1–4` | 单关病猴上限 |

---

## Acceptance Criteria

- **GIVEN** `data/levels/**`、`data/levels/fixtures/**` 与 `data/levels/negative/**` 全部就位**且关卡已按 `#1 Q8` 重出题**（A1-05 一类几何不合格的样例不得计入），**WHEN** 运行 `node tools/validate-levels.mjs --levels data/levels --json out/report.json`，**THEN** 退出码 `0`；报告 schema 固定为每关 `{id, path, status, segments: {static, data, reach}, issues: [{code, field, message}], declared_optimal, found_min_used, states_explored, elapsed_ms}`，`status ∈ {PASS, WARN, FAIL}`；`segments.*.status ∈ {PASS, WARN, FAIL, SKIPPED}`。
- **GIVEN** 一份 `optimal` 故意改成 `+1` 的关卡拷贝，**WHEN** 跑 `--check`，**THEN** `R6` FAIL，消息为 `optimal declared=X found=Y`，退出码 `1`。
- **GIVEN** 夹具：`branch pos(0,6)/angle 0/length 2`（握点 `(2,6)`、`grip` 不限）、`water_y=-1.9`、`moon (4.6,-1.0,r=0.5)`（**避开 `pile_rect` 与 HUD 带**）、`pool` = 4×normal（`w1/C3/L2`）、`par=4`、`optimal` 声明 3，**WHEN** 校验，**THEN** `found=4`、`R6` FAIL、退出码 `1`（3 只末端 y=0，差 1 格不可达；4 只末端 y=-2 可达且各关节 ≤3）——不得被 `LVL_MOON_UI`/`LVL_MISSING` 提前拦掉。
- **GIVEN** `index=6` 且含 1 只病猴的负例（放 `data/levels/negative/`，`assert: {expect: "FAIL", code: "D5"}`），**WHEN** 校验，**THEN** issues 里出现 `code == "D5"`；另有一条第 12 关（首个病猴教学关）的完整正式关，**WHEN** 校验，**THEN** PASS（不是靠改 `index` 蒙过 D9）。
- **GIVEN** 一份 `fixture: true` 且含 2 只病猴的夹具，**WHEN** 校验，**THEN** `D5` 豁免、`R1–R10` 仍执行，且 `solution` 声明的解必须可达、不超载、`minimal: true` 时确为最小。
- **GIVEN** 一份 `branches: []` 的关卡，**WHEN** 校验，**THEN** 段一 FAIL 且**不**进入搜索；字段缺键是 `LVL_MISSING`、字段存在但为空是 `LVL_BRANCH_COUNT`（两条各留一个夹具），报告里 `segments.reach.status == "SKIPPED"`。
- **GIVEN** 一条 `branch.pos.y ≤ water_y` 的枝条，**WHEN** 校验，**THEN** 码集**包含** `LVL_BRANCH_UNDER_WATER`（允许同时出现 `LVL_BRANCH_Y` 的下界码；断言按“包含”而非“完全一致”，见 `R8`）。
- **GIVEN** 一份 `pool.size()=10` 的关卡，**WHEN** 校验，**THEN** `D4` FAIL（≤9）。
- **GIVEN** 同一份 JSON 在运行时与校验器分别加载，**WHEN** 比较 `LevelDef` 的 `branches/pool/par/optimal`，**THEN** 逐字段相等（同一 `parse()` 的唯一性证明）。
- **GIVEN** 状态数将越过 `SEARCH_STATE_CAP` 的夹具（测试用 `--state-cap=100` 覆盖默认值），**WHEN** 校验，**THEN** 规则码 `V8` FAIL（确定性，先于超时判定），不是长时间挂起；退出码 `1`。
- **GIVEN** `godot` 不在 PATH，**WHEN** 跑 `node tools/validate-levels.mjs`，**THEN** 退出码 `2`，stderr 含 `godot not found`，CI 视为失败而非跳过。
- **GIVEN** 只含 `decoy` 猴、无任何解可达的关卡，**WHEN** 校验，**THEN** `R1` FAIL（`min_used == -1`），消息含 `"no reachable solution"`。
- **GIVEN** 跑一次 `--write` 后再跑 `--check`、再跑一次 `--write`，**WHEN** 比较两次 `--write` 的产物，**THEN** 字节完全相同（canonical 序列化），且 `--check` 不改动文件。

---

## Open Questions

| ID | 问题 | 状态 | 负责人 | 目标 |
|---|---|---|---|---|
| Q1 | `02 §8.4` 的详表由 JSON 生成器写出，还是 `D9b` 人工对照 | 待定 | 主设计师 | 写 #19 前 |
| Q2 | 双尾猴三挂点在搜索里的“端口顺序”是否影响最优解（可能需对称性剪枝） | 待定 | 技术 | 写 #7 前 |
| Q3 | `fixture` 文件的 `assert: FAIL(code)` 是否允许“预期失败”参与 CI（反向用例） | **已裁**：允许，`assert` 匹配的 FAIL 不计入退出码 | — | — |
| Q4 | `optimal` 回填时是否同时更新 `02` 表格（含 Q1） | 待定 | 主设计师 | 与 Q1 合并 |
| Q5 | `pool` 内同 kind 多于 3 只时翻找成本是否另设上限（`#7` 的体验问题，非数据问题） | 转 `#7` | 主设计师 | 写 #7 时裁 |
| Q6 | 三段编号要统一：`#1:40/89` 与 `03:668` 仍写两段式 | **待改** | 技术 | 一次同步 |
| Q7 | `#1` 的 `validate_geometry(level, viewport_grid)` 与 `ValidationIssue` 需在 `#1` 落地 | **待改** | 技术 | 首次实现校验器前 |
| Q8 | `teaches` 的动作 id 无枚举，建 `design/registry/teaches.yaml` | **已落地**（2026-12-10，首版 15 个机制；`够月/拆除/双枝` 仍 NEEDS SOURCE） | 主设计师 | 已闭合 |
| Q9 | `02 §8.6 R2`（par 可证明）与本文 R6（par 只做参考值）冲突，需在 `02` 侧降级措辞 | **待改** | 主设计师 | 下一次 `02` 修订 |

---

## Gaps & Crosswalk（评审后补齐，2026-12-10）

评审两条独立结论均为 `FAIL`；上述规则已按以下口径修正，**未改的项**在此列表跟踪。

**规则码映射**（避免 `R1–R10` 与 `02 §8.6` 同名异义）：
| 本文码 | 语义 | 对应 `02 §8.6` |
|---|---|---|
| `D1–D12b` | 结构与数据完整性（`D1/D2` 为段零，其余段二） | 其中 `D3↔R10`、`D4↔R4`、`D5↔R6`、`D6↔R7`、`D7↔R5`、`D12↔#1 A8` |
| `R1–R10` | 段三可达性 + 流程条款 | `R1`（最优可达）、`R2`（par 可达，**已降级**） |
| `V1–V8` | 断言级检查（`V8` = 搜索状态超限） | 无 |
| `S1–S10` | 流程条款（解析/分工/CLI/夹具） | 无 |

**待 `#1`/`#3`/`03` 消化的接口**：
- `#1`：`validate_geometry(level, viewport_grid) -> Array[ValidationIssue]`、`ValidationIssue { code, level_id, field, message }`、`Port` 枚举、`LAYER_MONKEY`、`LVL_BRANCH_UNDER_WATER` 方向修正、`E10` 的 `par/optimal` 必填。
- `#3`：删掉 `R9` 里「第 3 段只用 optimal 声明值、不调 `evaluate_all`」那句（与本文 R5 冲突），只保留「托举不进搜索、但负载必须算」。
- `03`：`§9.2/§9.3` 标 superseded 指向本文 R5；`§9.4` 退出码补 `0/1/2/3` 并把 CLI 改成 wrapper；`§4.2` 的 `par/optimal` 去掉 0 默认；`§7.1`/`§7.2` 的鼠标+`intersect_point` 改成触控+`_pick_anchor`；`parent_anchor` 枚举去掉 `lift`；删 `§4.2` 的 `.tres` 旁路。
- `02`：`§8.6 R2` 降级、`§7.4` 的「提前 0.3–0.5s」与 `03 §6.2` 统一（以 `03` 的「窗口本身即提前量」为准）。

**已知不闭环项**：`03 §4.2` 缺 `schema_version/fixture` 字段（只由 `parse()` 层读，`LevelDef` 不声明）；`02 §8.2` 与 `§8.4` 对“双枝首次出现”关号冲突（Q 见 `teaches.yaml` 的 `双枝`）；`#9` 的判定点公式待 `#9` 复核（本文 R5 记了临时定义）。

## Review Log

| 日期 | 事件 | 结论 / 动作 |
|---|---|---|
| 2026-12-10 v1 | 独立评审（level-designer + qa-lead） | FAIL：坐标系、D2/D7、F1 上界、Port、断言一致性等 7 blocking + 多个 high |
| 2026-12-10 v2.1 | 独立复评（同角色） | FAIL：段零缺失、D7 与 sick 冲突、V8/V9、F1 森林上界、Port 枚举、断言“包含”、canonical 键序；**已按 19 条修正，未再复评** |
