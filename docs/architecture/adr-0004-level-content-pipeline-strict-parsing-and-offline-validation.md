# ADR-0004: Level Content Pipeline, Strict Parsing and Offline Validation

## Status

Accepted

> **ADR-0015 已接受（2026-12-22）的局部修订：** JSON 入口先剥除至多一个 UTF-8 前导 BOM（EF BB BF），再严格扫描余下字节；第二个或中途 BOM 仍为 D1 FAIL，错误偏移相对原始输入（BOM 后首个内容字节偏移 3）。canonical writer 始终输出无 BOM。下文“BOM 不允许”的旧句与 AC 只在该入口 BOM 细则上由 ADR-0015 取代；其余 D1/R11、管线与预算不变。接口以 ADR-0015 的对象/DTO 与整数 tick 口径为准。

## Date

2026-12-21

## Last Verified

2026-12-21 — lean 自查，未经专家代理复核；未运行 `/architecture-review`。已核对 `docs/architecture/architecture.md`（§Module Ownership、§API Boundaries、§Required ADRs 行 4、§Open Questions Q3）、已批准 GDD #1/#2/#3/#4/#5/#6/#9/#10，以及 `docs/engine-reference/godot/VERSION.md` 与 `docs/engine-reference/godot/probes/4.7.1/RESULTS.md` 的 JSON 探针结果。用户明确接受本 ADR 为 Accepted（ask_user_question `accept-adr-0004-0007-2026-12-21`，选择“接受 ADR-0004–0007 为 Accepted，并继续 /architecture-review”）。

## Decision Makers

- 主代理（lean 起草；未经专家签核）
- TD-ADR — skipped — lean mode
- Engine specialist validation — skipped — lean mode

## Summary

关卡内容只有一条读取与判定链：`ContentGateway` 只读字节 → `level_json.parse(bytes, kind_db)` 按 D1→D2→#1→D3–D4 一次产出只读 `LevelDef`/`ParseResult`；离线 `LevelValidator` 在同一个 `parse()` 之后再按 D5–D14→R1–R11 顺序、用自有的隔离 `ChainModel` 搜索最小用猴数。D1 独自校 `schema_version` 且必须是自写的严格 RFC 8259 门（Godot `JSON` 实测会接受尾逗号、重复键和非正规数字）；`--check` 只读比较，`--write` 只在其余检查全部通过时只改 `optimal`，物理 Godot 根固定为 `godot/`。

## Engine Compatibility

| 字段 | 内容 |
|---|---|
| Engine | Godot 4.7.1（`4.7.1.stable.official.a13da4feb`，macOS headless 探针）；GDScript 4 |
| Layer | Foundation / Core（纯解析与校验；CLI 入口在 tool 进程） |
| Domain | 文件字节读取、严格 JSON 语法与规范化、关卡数据契约、headless CLI |
| Knowledge Risk | **HIGH** — 4.7 在模型知识截止（2025-05）之后；4.7.1 的 `JSON` 行为已有探针且**不满足** D1/R11（`docs/engine-reference/godot/probes/4.7.1/RESULTS.md` §6）。 |
| References Consulted | `docs/engine-reference/godot/VERSION.md`；`docs/engine-reference/godot/probes/4.7.1/RESULTS.md`（JSON 语法/重复键/数值/stringify 实测）；#6 R1–R11、#1 E10/SL12、#4 R16/F7、#5 R12、#9 F4；architecture.md §Module Ownership、§API Boundaries、§Required ADRs 行 4、Open Question Q3。 |
| Post-Cutoff APIs Used | 无新增引擎 API 依赖。4.7.1 实测行为：`JSON.new().parse(String)`（探针推荐：`parse_string` 无法区分合法 null 与解析失败；只作严格门通过后的取值读取）、`JSON.stringify`（探针已测，**不能**满足 R11，仅作反例）；`FileAccess`/`PackedByteArray` 读字节；`SceneTree` 入口与 `OS.get_cmdline_user_args()` 待 4.7.1 验证。 |
| Verification Required | 自写 RFC 8259 gate 的负例与正例（尾逗号、重复键、raw newline/tab/CR、leading zero、`1.`、raw U+0001、注释、单引号、第二个/中途 BOM，以及单前导 BOM 正例；探针已证明 Godot 会接受前几类）；canonical writer 的逐字节 golden（R11）；`--check` 不改字节；`--write` 只语义改 `optimal` 且可重复；`--state-cap`/`--timeout-ms` 的退出码；`extends SceneTree` 参数解析、`OS.get_cmdline_user_args()`、`Time`/墙钟超时测量；wrapper 的 `--path godot` 调用。**未验证前不得写“已测”**。 |

## ADR Dependencies

| 类型 | 值 |
|---|---|
| **Depends On** | **ADR-0003**（Accepted：data grid、`Port.id`、`ports_at`、`anchor_grid`/`snap_pose` 的坐标与几何权威；本 ADR 不重算几何）。**ADR-0008**（Accepted：4.7.1 JSON 探针证据；D1/R11 的判定据此采用自写 gate/writer）。 |
| **Enables** | **ADR-0009**（Headless Regression, Golden Numerics and Engine-free Test Boundaries，Should；依赖 0004）；#6 关卡内容管线的实现故事；正式关卡数据入库与 CI；后续多幕内容仍复用同一验证入口。 |
| **Blocks** | 任何引用 #6 的 Story；`godot/scripts/core/level_json.gd`、`level_validator.gd`、`application/content_gateway.gd`、`godot/scripts/tools/validate_all.gd` 与 `tools/validate-levels.mjs` 的正式实现；关卡数据的合并门禁。 |
| **Ordering Note** | 0003 先于本 ADR（已 Accepted）；0008 供 JSON 证据。0004 可在 0005–0007 之前独立决定；0009 依赖 0004。GDD #1/#4/#5/#9 的接口（`validate_geometry`、`layout_chain`、`offline_structural_check`、`can_reach_any`）是已批准的上游契约，不是 ADR 依赖。本文件已由用户明确接受为 Accepted（ask_user_question `accept-adr-0004-0007-2026-12-21`）；入口 BOM 细则按 ADR-0015 修订。 |

## Context

### Problem Statement

关卡 JSON 是 13 份已批准 GDD 的公共数据入口：几何、数据完整性、可达性、`optimal` 承诺都在这里定生死。若没有唯一的解析/校验边界，运行时会接受畸形数据，或 D1/D2 重复判定 `schema_version`，或离线校验器借用运行时 #5 的 `commit_check`/`used`/`window` 而把“在线记忆”当成验证结果。4.7.1 的 Godot `JSON` 还被探针证明会接受尾逗号、重复键、前导零与 raw 控制字符，其 stringify 也不满足 R11 canonical——所以“调引擎 JSON 就行”是错误前提。

### Current State

- 无 ADR-0004。architecture.md §Required ADRs 把本项列为 **Must**，依赖 0003；`/architecture-review` 尚未运行，`docs/architecture/tr-registry.yaml` 仍为空。
- 首切片（`godot/scenes/first_playable.tscn`，3 关）已有 `LevelJson` 子集实现；**它只是运行时加载 D1–D4 的薄子集，不是 #6 的完整校验器**（无 D5–D14/R1–R11、无严格 RFC 门、无 canonical writer、无 fixtures/negative）。不得据此宣称 #6 完成。
- GDD #6 R7 的示例把仓库根当 Godot 根（`--path .`）；**实际 `project.godot` 在 `godot/`**（architecture.md 顶部与 Open Question Q3）。`res://` = 仓库 `godot/`，GDD 逻辑路径 `data/levels` = `godot/data/levels/`。
- 4.7.1 JSON 探针结果（2026-12-21，11/11 exit 0）见 `docs/engine-reference/godot/probes/4.7.1/RESULTS.md` §6：`JSON.parse_string` 接受违反 RFC 8259 的输入、重复键 last-wins、数字皆为 double（`9007199254740993` 丢精度）等。

### Constraints

- **GDD 是规则与公式的唯一权威**：#6 R1–R11、D1–D14、V8–V10 与 `UNKNOWN_PORT`；#1 的 `validate_geometry`/`LVL_*`/E10；#4 R16/F7 `layout_chain`；#5 R12 `offline_structural_check`；#9 F4 `can_reach_any`。不复制、不重写它们的阈值；不新造与 GDD 冲突的 API 名。
- architecture.md：`LevelDef` 是只读内容；`ContentGateway → level_json` 仅 D1→D2→#1→D3–D4；D1 独占 `schema_version`；运行时不做可达性搜索；`level_validator.gd` 与 `validate_all.gd` 属独立离线层，不得调用运行时 `commit_check`、全局状态或缓存。
- 运行时单主线程；离线校验器是**独立 headless 进程**（`SceneTree`），只读关卡与静态契约。
- 物理 Godot 根 = `godot/`；`res://` 映射到它；`data/levels` 的 GDD 语义目录名不改；GDD 的 `--path .` 示例按 architecture Q3 在实现文档纠正。旧原型 `godot/src/game/` 不是基线。
- D1 必须是严格 RFC 8259；不信任 Godot 内建 JSON 的宽松行为；`--check` 永远不写；`--write` 仅当“其他检查全过（WARN 允许）”且唯一失败是 R6 mismatch 时才可写，且**只语义改 `optimal`**。
- review_mode lean，无专家签核；本轮不运行 `/architecture-review`，不改 GDD、accepted ADR、architecture.md、registry。

### Requirements

- **REQ-4.1** 运行时与离线校验器调用**同一个** `parse(bytes, kind_db) -> ParseResult`；解析失败返回完整 `issues`、无半成品可玩 `LevelDef`，不抛异常；`ParseResult { level: LevelDef, issues: Array[Issue] }`、`Issue { code, level_id, field, message }`（#6 R2）。
- **REQ-4.2** 固定顺序 D1→D2→#1→D3–D14→R1–R11；**D1 独自**拥有 `schema_version` 的存在且 `==1`；D2 不重复检查它；#1 几何 FAIL 后不进后段（#6 R3）。
- **REQ-4.3** `LevelDef` 为只读内容，下游只读；`ContentGateway.load_level(ref) -> ParseResult` 是唯一读入口；`current_level()` 只返回成功关卡。
- **REQ-4.4** R5 的搜索状态是 `State { used, edges }`，`MountEdge` 仅 `{child, parent, port}` ID；`layout_chain` 是派生量，不进 State 或去重键。
- **REQ-4.5** 离线 `offline_structural_check` 与运行时 `commit_check` 分离：只调 #5 R12 的纯函数签名，不读运行时状态，不产生 `PROTECTED/TERMINAL/OVERLOAD_WARN`；不调用 #5 R13。
- **REQ-4.6** 求解器自建隔离 `ChainModel` / 本地 `chain_version` / 本地 wind / 空缓存；只调 #3 `evaluate_all(chain)`；终态复用 #9 F4 `can_reach_any`；不碰运行时 `used`、窗口、`terminal_won`。
- **REQ-4.7** 预算与结果：`SEARCH_STATE_CAP`（默认 250000）、`VALIDATE_TIMEOUT_MS`（默认 120000，整次运行）；超 cap → `V8` FAIL（验收 FAIL→退出 1）且**先于**超时；到点超时→退出 3；`states_explored` 与 F1 界自检 `V9`；退出码 0/1/2/3；report schema 固定（#6 R7/R8）。
- **REQ-4.8** `--check` 只读比较 `optimal` 与 `min_used`；`--write` 仅修 R6 mismatch 且仅改 `optimal`（整文件 canonical 重写），其余任一 FAIL 或负例 `assert.expect=="FAIL"` 时拒写/跳过写，字节不变，退出码 1；写后重跑 `--check`。
- **REQ-4.9** R11 canonical（固定顶层键序、2 空格、LF、无 BOM、单尾换行、最短往返数字、嵌套键按 UTF-8 码点排序、数组保序、未知顶层键后置）；重复 `--write` 逐字节相同。
- **REQ-4.10** 物理根 `godot/` 与 `data/levels` 逻辑路径的映射明确；GDD `--path .` 示例纠正；wrapper 从仓库根调用 Godot 时传 `--path godot` 并透传退出码/超时，缺失 Godot → 退出 2 + `godot not found`。

## Decision

### Architecture Diagram

```text
repo root (MonkeyMoon/)
├── tools/validate-levels.mjs          ← CI 唯一入口（node）
│     探测 godot → 传 --path godot → 透传退出码 / 超时
│
└── godot/  (project.godot; res:// == 此目录)
    ├── data/levels/<act>/<id>.json     (逻辑 data/levels)
    │   ├── fixtures/*.json, negative/  (GDD 语义路径不变)
    ├── scripts/tools/validate_all.gd   extends SceneTree; --levels --check|--write
    │       --json --state-cap --timeout-ms; 退出 0/1/2/3
    ├── scripts/core/level_json.gd      ★ 唯一 parse() + D1/D2 + D3–D4 + canonical writer
    ├── scripts/core/level_validator.gd ★ 离线 D5–D14 → R1–R11；隔离 ChainModel 搜索
    └── scripts/application/content_gateway.gd
           load_level(ref) → 读字节 → level_json.parse()      ← 运行时唯一读入口

数据流（顺序不可交换）
bytes
  → D1 严格 RFC 8259 + schema_version 存在且 ==1          [level_json]
  → D2 原始必填字段、缺省值                                [level_json]
  → #1 validate_geometry(level, VIEWPORT_GRID) → LVL_*     [geometry owner]
  → D3–D4                                                [level_json]
  → ParseResult { level: 只读 LevelDef, issues }

  ── 运行时到此为止（ContentGateway）─────────────────────────────
  ── 离线（level_validator.gd，独立进程）──
  → D5–D14 → R1–R11（State{used,edges} 的确定性 BFS）
      候选：layout_chain → ports_at → #5.is_legal 预筛
            → offline_structural_check → 本地 ChainModel
            → #3.evaluate_all → 任一 overloaded 剪枝
      终态：#9 F4 can_reach_any；D7 evidence_used 取所有 best 层解
  → Report + stdout 逐关一行 + --json 报告 + 退出码 0/1/2/3
```

### Key Interfaces

**既有名称（不得改名/加冲突别名）；签名以 GDD 为准。**

```gdscript
# core/level_json.gd — #6 R2（GDD 签名）；architecture 的 parse_level/catalog 只是同义称呼
func parse(bytes: PackedByteArray, kind_db: Dictionary[StringName, MonkeyKind]) -> ParseResult
#   ParseResult { level: LevelDef, issues: Array[Issue] }；失败时 level 不可玩
#   Issue { code: StringName, level_id: String, field: String, message: String }
#   D1 唯一拥有 schema_version；D2 的必填缺失用 LVL_MISSING（field = branches[i].<key>）
#   内部：严格 RFC 8259 gate → 取值；D3–D4；canonical writer（内部 helper，非常量 GDD 接口）

# #1（签名已入 #1 契约，实现待落地）
func validate_geometry(level: LevelDef, viewport_grid: Vector2) -> Array[ValidationIssue]
const VIEWPORT_GRID := Vector2(10.8, 19.2)

# #4 R16/F7
func layout_chain(level: LevelDef, edges: Array[MountEdge]) -> ChainLayout
#   ChainLayout { ok, error, nodes, joints }; error ∈ {BAD_EDGE, UNKNOWN_PARENT, UNKNOWN_PORT, CYCLE}
# #5 R12（GDD 参数命名与顺序；architecture 行 221 的 placements/catalog 简写不采用）
func offline_structural_check(level, edges, parent_key, piece_key, piece_kind, port_spec) -> OfflineCheck
#   OfflineCheck { ok: bool, reason: RejectReason }; reason ∈ {NONE, NO_PORT, PORT_TAKEN, CYCLE, NOT_MOUNTED}
func is_legal(port_spec, kind) -> bool            # 只作候选预筛，不能替代离线结构检查

# #6 R1/R5（搜索；不出现在运行时模块）
class State:
    var used: int   # 按 pool 顺序的位集；实现用 packed int 位掩码
    var edges: Array[MountEdge]
class MountEdge:
    var child: String
    var parent: String
    var port: StringName
#   child = "mn:"+pool_id; parent = "mn:"+pool_id | "br:"+branch_id; 仅 ID，无 port_index

# application/content_gateway.gd（architecture 行 116 命名）
func load_level(ref: StringName) -> ParseResult    # FileAccess READ → parse()，一次
func current_level() -> LevelDef                  # 只读；仅成功关卡

# 离线入口（architecture 命名）
func validate_level(level: LevelDef, catalog, options) -> Report
# Report 每关: {id, path, status, segments:{static,data,reach}, issues:[{code,field,message}],
#              declared_optimal, found_min_used, states_explored, elapsed_ms}
#   status ∈ {PASS,WARN,FAIL}; segments.*.status ∈ {PASS,WARN,FAIL,SKIPPED}
# CLI（#6 R7）: validate_all.gd --levels <dir> [--check|--write] [--json <path>]
#               [--state-cap <n>] [--timeout-ms <n>]
# tools/validate-levels.mjs 透传这些参数，并加 --path godot 调 Godot。
```

- `parse(bytes, kind_db)` 的对外名以 #6 R2 为准，落在 `core/level_json.gd`；architecture 的 `parse(bytes, catalog)` 与 `parse_level` 视为同一函数，不另建第二个 parser。
- #5 R12 的 `offline_structural_check` 参数以 GDD 列出的 `(level, edges, parent_key, piece_key, piece_kind, port_spec)` 为准；architecture 行 221 的 `(placements, level, catalog) -> StructuralCheck` 是速记，**不**新增该形状。
- `State` 只放 `used`（按 pool 序的位集；实现用 int 位掩码）与 `edges`；`layout` 每次由 `layout_chain(level, edges)` 派生，不进 State、不去重键。#6 R5 的 `port_rank`（HAND 0 / TAIL_A 1 / TAIL_B 2）只用于 edges 规范排序，不出现在 `MountEdge`。

### Implementation Guidelines

1. **唯一入口、字节所有权与只读 `LevelDef`。** `ContentGateway.load_level(ref)` 以只读方式读取 `res://data/levels/<act>/<id>.json` 字节（物理 `godot/data/levels/<act>/<id>.json`），**只**调一次 `level_json.parse(bytes, kind_db)`。成功才给出 `LevelDef`；失败返回带完整 `issues` 的 `ParseResult`（没有可玩的半成品，不抛异常）。`LevelDef` 及嵌套值对外不可变（不暴露可变写口；派生值返回副本/纯函数结果）。所有消费者读同一只读对象；不得再补 `@export` 默认值、再转 y、再乘 100 或做 round。`current_level()` 只在成功关卡后有值。运行时不调 `level_validator`，不跑 D5–D14/R1–R11 搜索。
2. **固定顺序与门控。** 一次 `parse` 内严格按 D1→D2→#1→D3–D4；失败立刻记录并停在该段。D1 失败不进入 D2/#1；D2 失败不进入 #1；#1 任一 FAIL 不进入 D3–D14/R1–R11（#6 R3）。离线在 D1–D4 通过后，按 D5–D14 → R1–R11 顺序。`#1` 的 `LVL_CHAIN_BAND` 按 WARN，其余 `LVL_*` 为 FAIL（#6 的 `LVL_*` 白名单；#1 未来加 severity 后可删）。Issue `code` 只能是 #6 的规则编号（`D1–D14`、`R1–R11`、`V8/V9/V10`、`UNKNOWN_PORT`，及 `LVL_*` / 夹具协议码 `BAD_ASSERT`/`BAD_SOLUTION`/`SOLUTION_NOT_MINIMAL`/`D2_UNKNOWN_KEY`/`PAR_SLACK_WARN`/`TWO_STAR_UNREACHABLE`）。
3. **D1 是自写的严格 RFC 8259 gate（唯一 `schema_version` owner）。** 不调用 Godot `JSON.parse_string` 作准入门；探针已见其接受尾逗号、raw newline/tab/CR、前导零、`1.`、raw U+0001，重复键 last-wins，且数值全变 double。做法：在同一 `PackedByteArray` 上先做**严格语法扫描**（UTF-8 合法、对象/数组语法、字符串转义、禁未转义 control、number 文法恰好是 RFC 8259、拒绝尾随数据、重复键检测；入口先按 ADR-0015 剥除至多一个前导 UTF-8 BOM，第二个或中途 BOM 仍拒绝；注释/单引号/未引号键拒绝）；通过后才用 `JSON.new().parse(text)`（检查 error，`err != OK` 即 D1 FAIL）取值；整数域（index、par、optimal、pool 计数等）以严格门保留的 **number token 原文**解析并检查范围/整性，不以 Godot 的 float 为准。`schema_version` 的“存在且 ==1”只在这里判定：缺失/非 1/未知版本一律 D1 拒绝，不报 `LVL_MISSING`；D2 不重复判它。正式目录出现 `fixture:true` 也归 D1 FAIL。
4. **D2 读取原始字典，先必填后缺省。** 必填：顶层 `id/act/index/title/branches/pool/moon_type/moon_pos/moon_radius/water_y/par/optimal`，以及每个 branch 的 `id/pos/angle/length/grip/anchor` 六个键（**逐键**报 `LVL_MISSING`，field 如 `branches[1].grip`，绝不默认）；D2 读原始字典，早于几何与默认对象。缺省只按 #1 E10：#6 R2 的 `teaches=[]`、`wind=0.0`、`env={}`、`tutorial=null`；`pool[].id` 省略时按 `kind + 序号` 生成稳定 id，`pool[]` 数组序不重排。未知顶层键 → `D2_UNKNOWN_KEY` WARN，保留给 R11 尾部。D2 之后才构造 #1 的 `LevelDef` 并调 `validate_geometry(level, VIEWPORT_GRID)`（#6 固定传 `VIEWPORT_GRID`，不读 #1 的 `LVL_*` 判定）。
5. **D3–D14 与离线搜索（同一 parse 的续段）。** D3–D4 在加载期；**D5–D14 与 R1–R11 只在离线**（#6 R9：`#6` 是唯一 owner，运行时不做可达性搜索）。D5–D14 逐条照 #6：病猴节奏/上限、D7 证据只取**所有** `|used| == min_used` 合法终态解的 `used` 并集、D8/D9/D9b 路径与表同步为离线专属、D10/D11 的 kind 解析、D12/D12b/D13/D14（`pool[].id` 唯一）。离线校验必须用**独立进程**：不实例化运行时场景，不订阅 `BreakEvent/WinEvent`，不调 `#5 R13 check`，不读写 `terminal_won`、`window_left`、运行时 `used`、缓存或窗口（#6 R9）。
6. **隔离搜索与结构检查的边界。** 候选枚举：`State{used, edges}`；对每个状态只以 `#4.layout_chain(level, edges)` 得 `nodes/joints`，以 `nodes` 调 `#1.ports_at(level, nodes)` 得候选 `PortSpec`（不读运行时 `all_ports`，不另算 `snap_pose`，不调 `ghost_pos`）。每步先 `#5.is_legal(port_spec, kind)` 预筛，再调 `#5 R12 offline_structural_check(level, edges, parent_key, piece_key, piece_kind, port_spec)` → 只有 `ok==true` 才接受；其 `PORT_TAKEN/CYCLE/NOT_MOUNTED/NO_PORT` 语义原样保留；**绝不调用 `commit_check`**，不使用 `PROTECTED/TERMINAL/OVERLOAD_WARN`，不把 `offline_structural_check.ok` 当超载判断。接受且 `layout_chain.ok` 后，以该候选布局构造**独有** `ChainModel`：`wind_active = (level.wind > 0.0)`，本地 `chain_version` 从 0 起每加一边 +1，空求值缓存；只调 `#3.evaluate_all(chain)`，任一 `overloaded` 即剪枝（无 `OVERLOAD_WARN`）。不读/写运行时 `#5.chain_version`、`evaluate_all` 缓存、`used`、窗口。终态直接复用 `#9 F4 can_reach_any`（`REACH_HALF_BODY=0.5`、`REACH_EPS=0.02`），不重写 `p_reach`、不设 `fits_moon()`、**不产生 `WinEvent`**、不碰 `terminal_won`。布局不应失败：`BAD_EDGE/UNKNOWN_PARENT/CYCLE` → `V10`，`UNKNOWN_PORT` → 原名报告，不得静默降级为 R1/no solution。
7. **确定性、搜索量与预算。** 按 `|used|` 分层 BFS；去重键 = `(used_bitset, edges canonical 排序串)`，edges 按 `(parent_key, port_rank, port.id, child_key)` 全序，同层按 canonical key 排序，无 RNG/seed；`states_explored` = 去重后入队状态数（含初态）。首次发现合法终态记 `best=L` 后**只剪 `|used| > best`，不剪 `==best`**，继续收齐第 L 层解用于 D7。无解 → `min_used=-1`，R1 FAIL（message 含 `no reachable solution`）。`SEARCH_STATE_CAP` 默认 250000、`VALIDATE_TIMEOUT_MS` 默认 120000（整次运行）；实测去重状态数 > cap → `V8` FAIL（验收 FAIL、退出 1，先于超时、确定性、`--write` 拒写）；到点超时 → 退出 3；`states_explored > F1 界` → `V9` FAIL；F1 界超 cap 本身不 FAIL、不产生规则码。`--state-cap`/`--timeout-ms` 可覆盖（测试用）。GDScript 下去重状态必须打包成 int，别用 `Array[MountEdge]` 深拷贝。
8. **CLI、退出码与报告。** `validate_all.gd` 必须 `extends SceneTree`；参数全集 `--levels <dir>`（默认 `data/levels`）、`--check`（默认）、`--write`、`--json <path>`、`--state-cap <n>`、`--timeout-ms <n>`。`--json` 报告每关 `{id, path, status, segments:{static,data,reach}, issues:[{code,field,message}], declared_optimal, found_min_used, states_explored, elapsed_ms}`；每关一行 stdout `[<id>] pool=<N> par=<N> optimal=<N> OK|FAIL(...)`（预期 FAIL 已满足也 OK，可附 `(expected FAIL)`）。退出码：`0` 验收全 PASS/WARN（含满足的预期 FAIL）、`1` 验收 FAIL/断言不符/夹具协议无效（含 V8/V9/V10 与拒写）、`2` 参数或 IO 失败、`3` 超时等超预算未完成。`tools/validate-levels.mjs` 是 CI 唯一入口：探测不到 Godot → 退出 `2` + stderr `godot not found`；透传子进程退出码；Godot 进程超时映射 `3`；**CI 不直接调 Godot**。
9. **`--check` / `--write` / canonical（R11）。** 默认 `--check` 只读：`optimal_declared != min_used` → `R6` FAIL（message `optimal declared=X found=Y`），退出 1，不写文件。`--write` 是唯一允许的回填报：**只有**这一项 R6 mismatch 失败可修，且必须同时满足——文件是 RFC 8259 语法正确的 JSON 对象（不要求输入已 canonical；**不得**先清洗注释/尾逗号：那是 D1 失败）、除 R6 外所有规则性检查 PASS（WARN 可）、`par ≥ min_used`、`min_used > 0`、`D3` 的 `optimal_declared ≤ par`。除负例以外任一项不满足 → 拒写、退出 1、**字节不变**。`assert.expect=="FAIL"` 的负例直接跳过写入（不是错误，断言仍按 R8 判）。写回只把 `optimal` 写成 `min_used`，**不改 `par` 与其他语义字段**；但整文件按 R11 canonical 重写（不是“只改几个字节”）。写后重跑 `--check` 必须 PASS；重复 `--write` 逐字节相同。canonical writer 不依赖 `JSON.stringify`（探针：sort_keys、`3.0`、精度损失）：固定顶层键序 `schema_version,id,act,index,title,teaches,branches,pool,moon_type,moon_pos,moon_radius,water_y,wind,env,tutorial,par,optimal,fixture,solution,assert`；缺省可选键不补；未知顶层键依序附在已知键后；2 空格缩进、LF、无 BOM、单尾换行、最短往返数字（`3` 不是 `3.0`）、嵌套对象键按 UTF-8 码点排序、数组保序。
10. **路径与物理项目根。** `godot/` 是 project root（`godot/project.godot`），`res://` 映射仓库 `godot/`；GDD 语义目录 `data/levels` → 物理 `godot/data/levels/<act>/<id>.json`，夹具 `godot/data/levels/fixtures/*.json`、`godot/data/levels/negative/*.json`。`tools/validate-levels.mjs` 以**仓库根**为调用目录：把 GDD 的相对 `--levels data/levels`、`--json out/report.json` 转成绝对路径后，调 `godot --headless --path godot --script res://scripts/tools/validate_all.gd -- ...`。GDD R7 示例里的 `--path .` 按 architecture Q3 视为路径示例错误，在实现文档改正，**不改 GDD 里 `data/levels` 语义目录名**。`validate_all.gd` 只以 `res://` 或传入绝对路径解析；任何文档示例都必须带 `--path godot`（或由 wrapper 提供）。旧原型 `godot/src/game/` 不是基线。
11. **术语对齐（必须显式记录）。** architecture 行 144/217 的运行时管线速记写作 D1→D2→#1→D3–D4；#6 R2 还要求 `parse()` 将 `kind` 经 `kind_db` 解析成 `MonkeyKind`（未知 → D10；sick 只在 normal → D11）。本 ADR 的处理：D10/D11 是构造类型化 `LevelDef` 时的**解析错误**，随加载期 `parse()` 返回，**不是**可达性搜索或 D5–D14 全量扫描；除该两码外，运行时只跑 D1–D4 的轻量检查，绝不跑其余 D5–D14/R1–R11。此点列入 Risks 与 Validation Criteria。

## Alternatives Considered

### Alternative 1: 用 Godot `JSON.parse_string()`/`JSON.parse()` 直接作为 D1 准入

**Description**: D1 仅判断解析是否返回非空/`err==OK`，再做普通字段检查；值直接取 Godot `Variant`；canonical 输出用 `JSON.stringify(v, "  ", true)`。

**Pros**: 零自写解析代码；引擎 API 简单；JSON 是内置能力。

**Cons**: 4.7.1 探针实证：接受尾逗号、raw newline/tab/CR、leading zero、`1.`、raw U+0001，重复键 last-wins，数值全 double；`parse_string` 返回 null 歧义；`stringify` 排序不符 R11、输出 `3.0`、丢精度。按它做 D1 直接违反 #6 D1 与 R11。

**Estimated Effort**: 低（但结果错误）。

**Rejection Reason**: **Rejected** —— 满足不了 #6 D1 / R11，已由 4.7.1 探针证据否决。故自写 strict gate + canonical writer；Godot JSON 只在严格门通过后取值。

### Alternative 2: 把 D5–D14 与 R1–R11 搜索放进运行时 `ContentGateway.load_level`

**Description**: 加载时跑完整验证与搜索，失败才拒绝关卡；离线只是同一函数的批处理外壳。

**Pros**: “一处验证”；不依赖离线脚本；单进程。

**Cons**: 60 Hz 主线程被最坏 250k 状态搜索拖住；#6 R9 明确禁止每次游玩重算 `optimal`；会把 `#3.evaluate_all` 缓存 / `#5` 窗口等运行时状态带入校验。

**Estimated Effort**: 高（额外性能/状态耦合风险）。

**Rejection Reason**: **Rejected** —— 违反 #6 R9 与 architecture 的运行时/离线边界（运行时不做可达性搜索）。离线是独立 headless 进程，运行时只走轻量加载期契约。

### Alternative 3: 离线校验器复用 `#5.commit_check` / 运行时 `MountingController` 与 ChainModel

**Description**: 用运行时同一份 `commit_check`、同一 `chain_version`/`evaluate_all` 缓存和 `used` 状态做可达性证明。

**Pros**: 复用一份实现；最贴近真实游玩；避免另写结构检查。

**Cons**: `commit_check` 依赖运行时状态（窗口、`terminal_won`、`PROTECTED` 等），离线没有；#5 R12 已要求纯函数，结果不能受运行时 `used` 影响；可能把一局的缓存成功当关卡证据。

**Estimated Effort**: 中（但语义错误）。

**Rejection Reason**: **Rejected** —— 违反 #5 R12 与 #6 R5/R9：静态结构检查是 `NONE/NO_PORT/PORT_TAKEN/CYCLE/NOT_MOUNTED` 的交集子集；求解器自建隔离 `ChainModel`，不得读写运行时状态。

### Alternative 4: `--write` 自动修复更多问题（同时修 `par`/`optimal`，或先清洗非法 JSON）

**Description**: 对缺失字段、尾逗号、`par<found` 等一并自动修；或在未跑完其他检查时先写 `optimal`。

**Pros**: 设计师改文件更快；CI 更容易“自动绿”。

**Cons**: 越过 #6 R6 的唯一允许自动修复范围；在坏几何/无解/负例上写会制造假绿与污染；`--check` 应是可信只读比较；误改 `par` 改变设计数值承诺。

**Estimated Effort**: 低（但破坏安全网）。

**Rejection Reason**: **Rejected** —— #6 R6 明确只允许“其他检查全过（WARN 可）”的单个 R6 mismatch，语义只改 `optimal`；负例直接跳过；整文件重写只是 R11 canonical 重排。其余违例必须人改输入。

### Alternative 5: 把仓库根当 Godot 根（沿用 GDD `--path .` 示例，或迁走 `project.godot`）

**Description**: 让 `godot --headless --path .` 在仓库根工作：把 `project.godot` 挪到仓库根，或 wrapper 以仓库根为 project root。

**Pros**: GDD R7 示例不需改。

**Cons**: 现有 `project.godot`、`res://scripts/...` 全在 `godot/`；移动会打断 architecture 中的 `res://` 路径与既有场景；不是 #6 语义问题。

**Estimated Effort**: 低（但会破坏既有路径）。

**Rejection Reason**: **Rejected** —— architecture Q3 规定物理根 = `godot/`、`res://` 映射到 `godot/`；不改目录，只在实现文档纠正示例为 `--path godot`，由 wrapper 传入。

## Consequences

### Positive

- 一份 `parse()`、一份数据/几何权威：运行时与离线不可能“验 A 跑 B”；`LevelDef` 只读避免加载后被偷偷改默认/翻符号。
- D1 的自写 strict gate 补上引擎 JSON 的坑；R11 canonical 让 diff 可读、`--write` 可重复、CI 可审计。
- 可达性搜索与预算/超时全部离开运行时；`--check` 只读、`--write` 只在其他检查全过时改 `optimal`，把设计承诺（3★）变成机器可证。
- 清晰物理根/路径映射消除 GDD `--path .` 与 `godot/` 的歧义；薄切片 `LevelJson` 的“已验证”误读被明确阻断。

### Negative

- 自写 RFC 8259 gate 与 canonical writer 是额外代码与维护面，需边界 fixture 与字节级 golden。
- 严格 D1 会拒绝过去被 Godot 宽松 JSON 接受的文件——数据需要一次规范化；属于有意收紧。
- 离线搜索有 CI 级成本；状态数可达 cap，12 关全量验证的时间需要实测与 CI 预算。
- 多一条 headless wrapper → Godot 二进制的依赖（缺失要 exit 2）；增加一条本地/CI 命令面。

### Neutral

- 不新增玩法规则、阈值或数值；`optimal` 的定义仍归 #11 F1 与 #6 F2。
- `tr-registry.yaml` 仍为空，TR 回填留给 `/architecture-review`；本 ADR 不改 registry、GDD 与他人文件。
- `D2_UNKNOWN_KEY`/`LVL_CHAIN_BAND` 等已定义 WARN 的可见性沿用 #6；无新语义。

## Risks

| 风险 | 等级 | 缓解 / 验证 |
|---|---|---|
| 自写 strict RFC 8259 gate 漏掉边界（escape、代理对、极大数、深层嵌套、嵌套对象重复键） | **HIGH** | 按探针反例建 negative fixtures；number token 原文→int；对照 RFC 8259 文法；正反例均测；不用 Godot JSON 当准入。 |
| Godot JSON 数值全是 float（`9007199254740993` 丢精度、`1e400`→inf）被当准值 | **HIGH** | 严格门保留 number 字面量；整数字段由原文解析并查范围；不用 float 做 par/optimal/pool 判定；测试超 2^53 数字。 |
| `--write` 在失败/负例上误写，或 canonical writer 破坏字段 | **HIGH** | 逐条实现 R6 前提并写“字节不变”测试；写后重跑 `--check`；全字段 golden+幂等；只语义改 `optimal`；`--write` 不入 CI。 |
| architecture 行 144/217「D1–D4」与 #6 R2 的 D10/D11 类型解析的字面张力 | **MEDIUM** | 本 ADR“术语对齐”已说明：D10/D11 作为 `parse()` 的 kind 解析错误随加载返回，其余 D5–D14/R 不跑；`/architecture-review` 时复核该措辞。不得构造未知 MonkeyKind。 |
| 离线搜索状态膨胀（F1 界 pool≥5 已超 cap）、超时判定实现未验证 | **MEDIUM** | 实测 `states_explored` 与 `elapsed_ms` 写 report；`V8` 先于超时；`--state-cap`/`--timeout-ms` 可覆盖；`Time`/墙钟与 `SceneTree` 入口 API 待 4.7.1 最小探针；默认 250000/120000 per #6。 |
| `godot/` 根与 GDD `--path .` 混淆导致 CI 跑错目录/找不到 levels 或 json | **MEDIUM** | wrapper 从仓库根转绝对路径并传 `--path godot`；文档示例统一改；在仓库根与 `godot/` 分别跑失败测试；`res://data/levels` 解析断言。 |
| 运行时意外依赖离线 validator 状态/缓存（或相反） | **MEDIUM** | 只让 `ContentGateway` 调 `parse`；validator 只从 CLI/测试进入；调用桩断言 `commit_check`/`check`/全局 used 未被调；独立进程。 |
| 薄切片 `LevelJson` 被误当完整校验器放行合并 | **MEDIUM** | 文档/代码注释明确“子集”；AC/CI 要求 #6 全 fixture 未过不算完成；迁移时薄实现改调共享 `parse()`。 |
| `SceneTree`/`OS.get_cmdline_user_args()`/`FileAccess` 等 4.7.1 API 未验证 | **MEDIUM** | 记入 Engine Compatibility 的 Verification Required；先做最小 4.7.1 headless 探针确认参数/读取/退出码；未测不得声称已测。 |
| 现有数据并非完整 R11 canonical 或含旧宽松格式；全量收紧制造一次性红灯 | **LOW** | 迁移用 `--check` 列清单；只在“其他全过”时人工 `--write`；其余手改；不放松 D1。 |

## GDD Requirements Addressed

| GDD 系统 | 本 ADR 覆盖的条款 | 覆盖方式 |
|---|---|---|
| **#6** `level-data-and-validation` | D1–D14、R1–R11、V8–V10、`UNKNOWN_PORT`；R5 State/MountEdge；R6 `--check`/`--write`；R7 CLI/退出码/报告；R8 夹具；R9 独立离线；R11 canonical | 全文；D1 strict gate；`--write` 前提；预算与退出码；canonical 键序 |
| **#1** `scene-and-level-structure` | SL7/SL12、E10 缺省、`LVL_*`、`validate_geometry(...)->Array[ValidationIssue]`、`VIEWPORT_GRID`、`ports_at` | D2 raw required→#1 调用、`VIEWPORT_GRID` 固定传参、`LVL_CHAIN_BAND` WARN 白名单、`LVL_MISSING` 由 D2 发射；不自造 `LVL_*` |
| **#2** `monkey-data-model` | `MonkeyKind` 数据与 `kind` 映射 | `kind_db` 解析 kind；不硬编码 weight/capacity/length/anchors；未知/非法 kind → D10/D11 |
| **#3** `load-solver` | `evaluate_all(chain) -> Array[JointEval]` | 每个候选自建 `ChainModel`（`wind_active=(level.wind>0.0)`、本地版本、空缓存）后只调它；overloaded 剪枝 |
| **#4** `drag-and-snap` | R16/F7 `layout_chain(level, edges) -> ChainLayout`；MountEdge | 每状态/候选只经 `layout_chain` 取 `nodes/joints`；用 `nodes` 调 `ports_at`；error 映射 `V10`/`UNKNOWN_PORT`；不自算 `snap_pose` |
| **#5** `mounting-state-machine` | R12 `offline_structural_check`；`is_legal` 预筛；与 `commit_check` 分离 | 使用 GDD 的六参签名；`NONE/NO_PORT/PORT_TAKEN/CYCLE/NOT_MOUNTED` 直接消费；不调 `commit_check`、不建模托举；不调用 #5 R13 |
| **#9** `moon-reach` | F4 `can_reach_any` / F1–F2 常量 | 终态直接复用 `can_reach_any`（`REACH_HALF_BODY=0.5`、`REACH_EPS=0.02`）；不重写 `p_reach`；不产生 `WinEvent` |
| **#10** `fail-and-restore` | 引用 #6 管线/只读 `LevelDef` 的数据契约 | 只读消费解析结果；本 ADR 不改归位/失败语义 |
| 其余已批准 GDD（#7/#8/#11/#12/#13） | 无新增 #6 接口条款 | 不改变既有语义；`LevelDef` 只读；`#11 F1` 仍是星级唯一实现，本器只验 `min_used == optimal` |

> **GDD sync check（2026-12-21，lean 自查）**：对 **13 份 Approved 系统 GDD**（#1–#13，另查 `design/gdd/systems-index.md`）做 #6 管线相关关键词检索与接口对照。直接引用 #6 管线/约束的是 **#1/#2/#4/#5/#6/#10 共 6 份**，与已读契约一致；其余 7 份未发现与 #6 的冲突接口（#3/#9 为被调用依赖，见上表）。结果：**13/13 已查，0 个需要修改 GDD 的 API 冲突**；1 处措辞需在 `/architecture-review` 对齐（architecture 的 D1–D4 速记 vs #6 R2 的 D10/D11 解析，见 Implementation #11 与 Risks），另有 GDD 示例 `--path .` 的**路径写法**在实现文档纠正（不改 GDD 语义）。GDD 文件本轮未改。`tr-registry.yaml` 仍空，本 ADR 不写。

## Performance Implications

| 维度 | 影响 | 约束 / 验证 |
|---|---|---|
| CPU | 运行时加载：每关一次字节扫描 + parse + #1 几何，线性于文件大小，**无搜索**；离线：搜索主导，每状态一次 `layout_chain`/`ports_at`/`evaluate_all` | 运行时 60 Hz tick 不承担加载（只在关卡加载时）；离线 `SEARCH_STATE_CAP=250000`、`VALIDATE_TIMEOUT_MS=120000` 覆盖；`states_explored`/`elapsed_ms` 入 report；F1 界 95,860(pool4)/3,433,285(pool5) 只作参考，不因界>cap 拒合法关卡。 |
| Memory | State = Bitset + edges；去重集合最多 cap 个状态；边数组小。LevelDef 小（pool≤9、branches≤3） | 去重键用 packed int；不保留运行时缓存；cap 超限即 V8 FAIL 不静默截断；峰值内存待 ADR-0009/golden 测量。 |
| Load Time | 关卡加载/场景切换时一次 parse，无搜索；离线全量 12 关是 CI 批处理 | 目标未测量：不得声称具体毫秒；ADR-0009 首批 golden 在目标硬件/headless 测 `elapsed_ms` 与 cap 关系。 |
| Network | 无 | 全部本地字节读取；`FileAccess` 只读；无网络依赖。 |

## Migration Plan

1. **文档纠偏（不改 GDD 语义）**：把实现文档/README 的 GDD 示例路径改为 `godot --headless --path godot --script res://scripts/tools/validate_all.gd -- ...`，并说明 wrapper 以仓库根调用、相对路径转绝对；记录 architecture Q3 已解决。旧 `godot/src/game/` 不进基线。
2. **`level_json.gd`：D1→D2→D3–D4 + canonical writer**：先做严格 RFC 8259 gate（negative fixtures：探针反例 + escapes/重复键/尾随数据/UTF-8/BOM）、D1 独占 `schema_version` 测试、D2 raw 必填/缺省测试、D3–D4 范围；再做 canonical writer 的 R11 字节 golden 与幂等测试。**不要先接 UI**。
3. **替换薄切片的解析路径**：把 `ContentGateway.load_level` 接到共享 `parse()`；薄切片 `LevelJson` 改为薄适配（如仍留）或删除；确认不存在第二个 JSON parser；成功后才设置 `current_level()`；失败返回规范 `ParseResult`，不建半成品关卡。
4. **`level_validator.gd`：D5–D14 → R1–R11**：按 #6 的 State/去重/排序构造 BFS；接 `layout_chain`/`ports_at`/`is_legal`/`offline_structural_check`/`evaluate_all`/`can_reach_any`；不得 import/调用运行时 `commit_check`；用 `ChainModel` 隔离测试确认不触碰 `chain_version`/缓存/used/window。
5. **`validate_all.gd` + `validate-levels.mjs`**：SceneTree 参数、stdout 一行、report JSON、退出码 0/1/2/3、`--state-cap`/`--timeout-ms`、缺失 Godot 的 exit 2、超时映射 3；wrapper 传 `--path godot`。建立 `godot/data/levels/{fixtures,negative}/` 并按 #6 R8 建 `assert`/`solution` 夹具。
6. **CI 接入**：CI 跑 `node tools/validate-levels.mjs --levels data/levels --json out/report.json --check`（默认 read-only），非 0 阻断；**CI 永不 `--write`**。先只对 3 关薄切片跑（明确其覆盖子集），逐项补到 #6 全量后，再扩大到 12 关与正式目录。
7. **数据规范化 / 回填**：先在本地 `--check` 列出所有 `optimal_declared != min_used`；仅在其余全过时人工 `--write` 并审查 diff（语义只变 `optimal`，整文件 canonical）；写后重跑 `--check` PASS 再提交。任何 `par<found`、无解、D3 FAIL、负例都不写，人工改数据。
8. **回滚计划**：本次无回滚兼容层——不回退到宽松 Godot JSON，也不在运行时保留“宽松 fallback parser”。若实现回归：`--write` 前文件入 git/留原字节；`git restore` 恢复数据；实现层 revert 该提交后用原 fixture 重跑。accepted 后若需变更语义，走 ADR 修订并先回 GDD 流程，不在本 ADR 内部改规则。

## Validation Criteria

1. **AC-4.1（唯一 parse）** 仓库中只有一个关卡 JSON 语法准入实现 `level_json.parse()`；运行时 `ContentGateway` 与离线 `level_validator` 都经它；源码检索/测试证明不存在第二个 JSON.parse 旁路。失败 `ParseResult` 不带可玩 `LevelDef`，不抛异常；`LevelDef` 无可变写口。
2. **AC-4.2（D1）** 严格 RFC 8259 负例（尾逗号、raw newline/tab/CR、`01`/`00`、`1.`、raw U+0001、注释、单引号、未引号键、第二个/中途 BOM、NaN/Infinity、尾随数据、任一层重复键）全部 D1 FAIL；无 BOM 与单前导 BOM 的同一 JSON 均被接受并得同一 LevelDef，错误字节偏移相对原输入；missing / `schema_version != 1` / 未知版本只由 D1 报（**不是** `LVL_MISSING`），D2 不重复；合法数字/字符串/嵌套的正例不误拒。`--write` 不清洗这些非法输入。
3. **AC-4.3（D2）** 缺任一顶层必填或 branch 六键之一 → `LVL_MISSING`，field 定位 `branches[i].<key>`，无默认补值；缺省 `teaches=[]`/`wind=0.0`/`env={}`/`tutorial=null` 仅按 E10 生效；`D2_UNKNOWN_KEY` WARN 且 R11 保留未知键。D2 读原始 dict 早于几何。
4. **AC-4.4（顺序）** 用例证明 D1→D2→#1→D3–D4 顺序；D1/D2 FAIL 不进 #1；#1 任一 FAIL 后不跑 D3–D14/R；离线顺序是 D5–D14 → R1–R11；运行时不产生搜索/不调用 validator 入口/不读 `commit_check`（调用桩计数 0）。
5. **AC-4.5（只读内容）** `LevelDef` 不可变；下游读同一对象，无第二份默认值/无 y 翻转/无 ×100；`current_level()` 仅成功关卡返回；`ParseResult.issues` 为统一 `{code,level_id,field,message}`。
6. **AC-4.6（离线结构检查）** `offline_structural_check` 用 #5 R12 签名，返回 `NONE/NO_PORT/PORT_TAKEN/CYCLE/NOT_MOUNTED`（`ok/reason`）且与 `commit_check` 无调用关系（spy）；不读 runtime state，不产生 `PROTECTED/TERMINAL/OVERLOAD_WARN`，不调 `#5 R13 check`；空运行状态可调用并复现。
7. **AC-4.7（State/MountEdge）** `State` 只有 `used`、`edges`；`MountEdge` 仅 `{child,parent,port}` ID，无 layout/port_index；相同 used+edges 的去重键相同；edge 输入顺序不同得到同一 canonical 排序与同一确定输出（无 RNG）。
8. **AC-4.8（隔离搜索）** 候选 `ChainModel` 的 `chain_version` 本地从 0、`wind_active=(level.wind>0.0)`、空缓存；`evaluate_all` 中任一 overloaded 剪枝；不读/写运行时 `chain_version`/缓存/`used`/window；终态经 `#9 F4 can_reach_any`（`REACH_HALF_BODY=0.5`、`REACH_EPS=0.02`），不产生 `WinEvent`；D7 取**所有** best 层的 `used` 并集；`states_explored` 含初态。
9. **AC-4.9（预算/退出码/报告）** cap 超 → V8 FAIL、先于超时、`--write` 拒写、退出 1；到点超时退出 3；V9 自检；F1 界 > cap 而实测不超不 FAIL；退出码 0/1/2/3 各有测试；report 字段与 `segments` 状态符合 #6 R8 的 schema；stdout 逐关一行；`--json` 缺省只 stdout；`--state-cap`/`--timeout-ms` 可覆写。
10. **AC-4.10（check/write/R11）** `--check` 预置 wrong-optimal → R6 FAIL、退出 1、**文件字节未变**；`--write` 仅在其余全过时改（语义只 `optimal`，`par` 不变），整文件 canonical；负例/`par<found`/无解/其他 FAIL 均拒写且字节不变退 1；写后重跑 `--check` PASS；重复 `--write` 逐字节相同；canonical 顶层键序、`3` 非 `3.0`、嵌套键排序、数组保序、单 LF、2 空格、无 BOM、未知键尾置、缺省可选键不补均有 golden。
11. **AC-4.11（路径）** 从仓库根运行 `node tools/validate-levels.mjs --levels data/levels ...` 正确传 `--path godot`，`res://data/levels` 解析到 `godot/data/levels`；wrapper 相对路径基准为仓库根；Godot 缺失 → 退出 2 且 stderr `godot not found`；超时 → 3；文档中不再有错误的 `--path .` 示例；fixtures/negative 路径断言成立。
12. **AC-4.12（薄切片/覆盖声明）** 薄切片 `LevelJson` 文档与代码明确标为 D1–D4 子集，非 #6 完整校验器；其测试不能充当 D5–D14/R1–R11 通过证据；#6 的负例/夹具/金值（ADR-0009 范围）纳入后再宣称完成。
13. **AC-4.13（GDD sync）** 本 ADR 的 GDD Requirements Addressed 表覆盖 13 份 Approved 系统 GDD 的检索结果；6 份直接引用 #6；0 个需改 GDD 的接口冲突；D1–D4 vs D10/D11 的措辞已登记；本 ADR 在 2026-12-21 已由用户明确接受为 Accepted，随后仅按 ADR-0015 做入口 BOM 细则与过时状态勘误；已批准 GDD 未改。

## Related

- ADRs：`docs/architecture/adr-0003-coordinate-port-and-geometry-authority.md`（依赖）、`docs/architecture/adr-0008-godot-4-7-1-physics-canvas-capability-verification.md`（JSON 探针）、`docs/architecture/adr-0001-fixed-tick-attempt-runtime-and-ordered-dispatch.md`、`docs/architecture/adr-0002-authoritative-state-ownership-and-immutable-snapshots.md`；后续 `ADR-0009`（测试/golden）。
- 架构：`docs/architecture/architecture.md` §Module Ownership、§Data Flow 1、§API Boundaries（`LevelParser`、`LevelValidator`）、§Required ADRs 行 4、§Open Questions Q3、§Engine Knowledge Gap（JSON strict）。
- GDD：`design/gdd/level-data-and-validation.md`（#6 主依据）、`design/gdd/scene-and-level-structure.md`（#1）、`design/gdd/monkey-data-model.md`（#2）、`design/gdd/load-solver.md`（#3）、`design/gdd/drag-and-snap.md`（#4 R16）、`design/gdd/mounting-state-machine.md`（#5 R12）、`design/gdd/moon-reach.md`（#9 F4）、`design/gdd/fail-and-restore.md`（#10）。
- 引擎证据：`docs/engine-reference/godot/VERSION.md`；`docs/engine-reference/godot/probes/4.7.1/RESULTS.md` §6。
- 运行入口：`godot/scripts/core/level_json.gd`、`godot/scripts/core/level_validator.gd`、`godot/scripts/application/content_gateway.gd`、`godot/scripts/tools/validate_all.gd`、`tools/validate-levels.mjs`；薄切片 `godot/scenes/first_playable.tscn` 的 `LevelJson` 仅为子集。
