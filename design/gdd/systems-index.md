# Systems Index: 猴子捞月 (MonkeyMoon)

> **Status**: Draft
> **Created**: 2026-12-10
> **Last Updated**: 2026-12-10
> **Source Concept**: design/gdd/game-concept.md

---

## Overview

《猴子捞月》是一个单局 30 秒的物理解谜游戏：玩家把猴子串成链、让末端够到水里的月亮，
链子会从最细的关节先断。它的机械范围窄但不浅——核心是一个**承重求解器**加一个**拼装交互**，
其余系统都在服务这两件事的可读性（Pillar 1：物理要真，但不折磨）与失败的表现力（Pillar 2：
失败也是演出）。因此本项目的系统清单里没有经济、没有叙事、没有联机（概念稿 Anti-Pillars），
20 个系统中 13 个是 MVP：把这 13 个做对，就足以回答"这个游戏好不好玩"。

逐系统概览（`balanced` 密度）：

1. **场景与关卡结构** — 猴山、栖架、水面、月亮的空间与相机基准，所有坐标的参照系。
2. **猴子数据模型与图鉴** — 6 头型 × 重量/容量/伸取、病态修饰、诱饵件、第二接口，全项目数值的唯一来源。
3. **承重求解器** — `L_eff = Σ(下方重量) + 0.25×|Δx|`，遍历链、判最弱关节，2ms 预算。
4. **拖拽与吸附** — 单指拖拽、挂点高亮、吸附容差、第二接口补挂。
5. **挂载状态机** — 待机/拖拽/吸附/已挂/锁定/断开六态的合法迁移。
6. **关卡数据与校验** — 关卡 JSON schema + 自动化校验（可解、星级可达、教学节奏）。
7. **猴池与翻找** — 猴池库存、猴山翻找层、栖架暂存，玩家的"手里有什么"。
8. **断链与坠落** — 超载判定、断裂点选择、坠落表现，把"断"演成信息而不是失败。
9. **够月判定** — 链末端是否进入月亮判定圆，唯一胜利条件。
10. **失败与归位** — 失败判定、归位动画、猴子飞回猴山、池子回正，重试零成本。
11. **星级与结算** — 星级口径（猴子数）、结算面板、重试入口。
12. **存档** — 进度、三星、设置；单向写入，不反向读结算。
13. **HUD 与结算界面** — 剩余猴子、重试、星级展示与转场。
14. **表情与体态** — 6 态表情 + 呼吸体态，随实时负载变化（Pillar 2 的载体）。
15. **预挂预告与时序契约** — 松手前 0.3–0.5s 的预告表现；表现层与逻辑层的时序分工。
16. **音频系统** — 抓取"咔哒"、断链"啪"、入水"噗"、猴叫；轻量总线。
17. **新手引导** — 前 4 关无 UI 教学，用关卡语法代替文字。
18. **章节解锁与进度** — 章节门槛、解锁条件、长期目标。
19. **每日挑战** — 每日固定种子关卡 + 独立记录。
20. **商业化与广告** — v1 零商业化；v2 皮肤 + 可选提示广告（激励视频，无插屏/复活/加倍）。

---

## Systems Enumeration

| # | System Name | Category | Priority | Status | Design Doc | Depends On |
|---|-------------|----------|----------|--------|------------|------------|
| 1 | 场景与关卡结构 | Core | MVP | Designed | design/gdd/scene-and-level-structure.md | — |
| 2 | 猴子数据模型与图鉴 | Core | MVP | In Review | design/gdd/monkey-data-model.md | — |
| 3 | 承重求解器 | Core | MVP | In Review | design/gdd/load-solver.md | 猴子数据模型与图鉴, 场景与关卡结构 |
| 4 | 拖拽与吸附 | Core | MVP | In Review | design/gdd/drag-and-snap.md | 场景与关卡结构, 猴子数据模型与图鉴, 挂载状态机 |
| 5 | 挂载状态机 | Core | MVP | In Review | design/gdd/mounting-state-machine.md | 场景与关卡结构, 猴子数据模型与图鉴 |
| 6 | 关卡数据与校验 | Core | MVP | In Review | design/gdd/level-data-and-validation.md | 场景与关卡结构, 猴子数据模型与图鉴, 承重求解器 |
| 7 | 猴池与翻找 | Gameplay | MVP | In Review | design/gdd/monkey-pool.md | 猴子数据模型与图鉴, 场景与关卡结构 |
| 8 | 断链与坠落 | Gameplay | MVP | In Review | design/gdd/chain-break-and-fall.md | 承重求解器, 挂载状态机 |
| 9 | 够月判定 | Gameplay | MVP | In Review | design/gdd/moon-reach.md | 承重求解器 |
| 10 | 失败与归位 | Gameplay | MVP | In Review | design/gdd/fail-and-restore.md | 挂载状态机, 猴池与翻找, 断链与坠落, 关卡数据与校验, HUD 与结算界面 |
| 11 | 星级与结算 | Gameplay | MVP | In Review | design/gdd/stars-and-results.md | 够月判定, 关卡数据与校验, 存档, 音频系统 |
| 12 | 存档 | Persistence | MVP | In Review | design/gdd/save-and-data-safety.md | 关卡数据与校验（schema） |
| 13 | HUD 与结算界面 | UI | MVP | In Review | design/gdd/hud-and-results.md | 猴池与翻找, 星级与结算, 存档, 失败与归位, 够月判定, 场景与关卡结构 |
| 14 | 表情与体态 | UI | Vertical Slice | In Review | design/gdd/expression-and-posture.md | 承重求解器, 断链与坠落, 失败与归位, 挂载状态机 |
| 15 | 预挂预告与时序契约 | UI | Vertical Slice | In Review | design/gdd/pre-snap-preview.md | 拖拽与吸附, 承重求解器, 挂载状态机, 场景与关卡结构 |
| 16 | 音频系统 | Audio | Vertical Slice | In Review | design/gdd/audio-system.md | 挂载状态机, 断链与坠落, 够月判定, 失败与归位, 星级与结算, 存档, HUD 与结算界面 |
| 17 | 新手引导 | Meta | Vertical Slice | In Review | design/gdd/onboarding.md | 拖拽与吸附, 挂载状态机, 够月判定, HUD 与结算界面, 存档, 关卡数据与校验 |
| 18 | 章节解锁与进度 | Progression | Alpha | In Review | design/gdd/acts-and-progress.md | 星级与结算, 存档, 够月判定 |
| 19 | 每日挑战 | Meta | Full Vision | In Review | design/gdd/daily-challenge.md | 存档, 星级与结算, 够月判定, 章节解锁与进度, 关卡数据与校验, 挂载状态机, 猴池与翻找 |
| 20 | 商业化与广告 | Economy | Full Vision | In Review | design/gdd/monetization-and-ads.md | 存档, HUD 与结算界面, 每日挑战, 场景与关卡结构 |

> 用户决策（2026-12-10）：设计范围先锁定 MVP 13 个系统；14–20 保留在清单里作为已识别范围。
> 2026-12-10 更新：#1–#20 全部 20 篇 GDD 已写出并完成一次独立代理评审（见 `design/gdd/reviews/`），
> 状态统一为 `In Review`，等待人工定稿。

---

## Categories

| Category | Description | Typical Systems |
|----------|-------------|-----------------|
| **Core** | Foundation systems everything depends on | 场景结构、数据模型、求解器、输入、状态机、关卡数据 |
| **Gameplay** | The systems that make the game fun | 猴池、断链、够月、失败归位、星级 |
| **Progression** | How the player grows over time | 章节解锁 |
| **Economy** | Resource creation and consumption | 广告与 IAP（Full Vision） |
| **Persistence** | Save state and continuity | 存档 |
| **UI** | Player-facing information displays | HUD、表情与体态、预挂预告 |
| **Audio** | Sound and music systems | 抓/断/水/猴叫总线 |
| **Meta** | Systems outside the core game loop | 新手引导、每日挑战 |

> 本项目**没有 Narrative 类**：概念稿的 Anti-Pillar 明确"不做剧情"。
> **UI** 在本项目包含"表现反馈"（表情、预告），不只是菜单。

---

## Priority Tiers

| Tier | Definition | Target Milestone | Design Urgency |
|------|------------|------------------|----------------|
| **MVP** | Required for the core loop to function. Without these, you can't test "is this fun?" | First playable prototype | Design FIRST |
| **Vertical Slice** | Required for one complete, polished area. Demonstrates the full experience. | Vertical slice / demo | Design SECOND |
| **Alpha** | All features present in rough form. Complete mechanical scope, placeholder content OK. | Alpha milestone | Design THIRD |
| **Full Vision** | Polish, edge cases, nice-to-haves, and content-complete features. | Beta / Release | Design as needed |

MVP 13 个的依据：概念稿"MVP 必须有"六条（6 头型数值、挂点与拖拽、承重断链、12 关、
三套流程、存档）覆盖了 #2 #4 #3 #8 #10 #11 #12；其余 6 个（#1 #5 #6 #7 #9 #13）是这六条
无法单独成立所隐含的基建。Pillar 1（物理要真）决定了 #3 #8 必须先于任何内容量产。

---

## Dependency Map

### Foundation Layer (no dependencies)

1. **场景与关卡结构** — 其他一切坐标与相机基准；没有它连猴子挂在哪都无从定义。
2. **猴子数据模型与图鉴** — 重量/容量/伸取/病态/诱饵的数值唯一来源，所有系统只读它。

### Core Layer (depends on foundation)

1. **承重求解器** — depends on: 猴子数据模型与图鉴
2. **挂载状态机** — depends on: 场景与关卡结构, 猴子数据模型与图鉴
3. **拖拽与吸附** — depends on: 场景与关卡结构, 猴子数据模型与图鉴, 挂载状态机

### Feature Layer (depends on core)

1. **关卡数据与校验** — depends on: 场景与关卡结构, 猴子数据模型与图鉴, 承重求解器
2. **猴池与翻找** — depends on: 猴子数据模型与图鉴, 场景与关卡结构
3. **断链与坠落** — depends on: 承重求解器, 挂载状态机
4. **够月判定** — depends on: 承重求解器
5. **失败与归位** — depends on: 挂载状态机, 猴池与翻找, 断链与坠落
6. **星级与结算** — depends on: 够月判定, 失败与归位, 存档
7. **存档** — depends on: 星级与结算（仅接口，见 Circular Dependencies）

### Presentation Layer (depends on features)

1. **HUD 与结算界面** — depends on: 猴池与翻找, 星级与结算, 存档
2. **表情与体态** — depends on: 承重求解器, 断链与坠落
3. **预挂预告与时序契约** — depends on: 拖拽与吸附, 承重求解器
4. **音频系统** — depends on: 挂载状态机, 断链与坠落, 够月判定, 失败与归位

### Polish Layer (depends on everything)

1. **新手引导** — depends on: 拖拽与吸附, 挂载状态机, 够月判定, HUD 与结算界面
2. **章节解锁与进度** — depends on: 星级与结算, 存档
3. **每日挑战** — depends on: 关卡数据与校验, 星级与结算, 存档, 章节解锁与进度
4. **商业化与广告** — depends on: 星级与结算, 存档, HUD 与结算界面

**瓶颈系统**：#2 猴子数据模型（6 个系统直接依赖，数值错则全盘错）、#3 承重求解器
（MVP 手感命脉，也是唯一需要算法取舍的系统）。

---

## Recommended Design Order

只排 MVP 13 个（用户 2026-12-10 决策）。未列入的 14–20 待 MVP 设计完成后再排。

| Order | System | Priority | Layer | Agent(s) | Est. Effort |
|-------|--------|----------|-------|----------|-------------|
| 1 | 猴子数据模型与图鉴 | MVP | Foundation | game-designer + systems-designer | M |
| 2 | 场景与关卡结构 | MVP | Foundation | level-designer + game-designer | S |
| 3 | 挂载状态机 | MVP | Core | game-designer | S |
| 4 | 拖拽与吸附 | MVP | Core | game-designer + ux-designer | M |
| 5 | 承重求解器 | MVP | Core | systems-designer + godot-gdscript-specialist | L |
| 6 | 关卡数据与校验 | MVP | Feature | level-designer + systems-designer | M |
| 7 | 猴池与翻找 | MVP | Feature | game-designer | S |
| 8 | 断链与坠落 | MVP | Feature | systems-designer + technical-artist | M |
| 9 | 够月判定 | MVP | Feature | game-designer | S |
| 10 | 失败与归位 | MVP | Feature | game-designer + technical-artist | S |
| 11 | 星级与结算 | MVP | Feature | game-designer | S |
| 12 | 存档 | MVP | Feature | godot-gdscript-specialist | S |
| 13 | HUD 与结算界面 | MVP | Presentation | ux-designer + ui-programmer | S |

排序理由：#2 先行是因为它的数值表是全项目的单一真相；#1/#2 无依赖可并行；
#5 放第 5 位是因为它依赖 #2 的字段定稿，但它风险最高，设计完应立刻原型验证
（`chain_model.gd` + 单测），不要等到设计完 13 个再动。#12 与 #11 同时设计以解环。

---

## Circular Dependencies

- **星级与结算（#11）↔ 存档（#12）**
  结算需要把星级写入存档，存档需要向结算提供已有星级。
  **破解**：存档只暴露 `save_progress()` / `load_progress()` / `save_stars()` 单向接口，
  由结算调用；存档不读结算状态，结算的"历史星级"来自关卡加载时由存档注入的只读快照。
  两者同时设计（顺序表第 11、12 位相邻）。

其余依赖无环。

---

## High-Risk Systems

| System | Risk Type | Risk Description | Mitigation |
|--------|-----------|-----------------|------------|
| 承重求解器 | Technical | 高链长（>9 只）时求解稳定性与手感；2ms 预算；"看起来随机"会毁掉 Pillar 1 | 先写 `chain_model.gd` 纯逻辑 + 单测，再进表现层；用样例关卡做回归 |
| 断链与坠落 | Design | 断裂点选择若显得随机，玩家无法复盘 | 可视化受力（哪一节在受力），断裂前给可读的预兆 |
| 关卡数据与校验 | Design | 现有 schema（`docs/game-design/02` §8.5）与 `03` 的 `LevelDef` 字段不一致；`grip` 字段全项目未使用；单 `parent_joint` 无法表达双尾分叉 | 设计 GDD 时先裁决 schema（含分叉表达），再写校验器 |
| 星级与结算 | Design | 文档里"公式口径"与"图中剩余数口径"矛盾，且 `par == optimal` 使 2★ 不可达 | GDD 内二选一并给出样例关卡的星级可达性校验 |
| 关卡数据与校验 | Scope | H5 首包 8MB 贴图预算 + 32 关手工内容量 | 关卡数据与贴图分离加载；校验器强制内容预算 |

---

## Progress Tracker

| Metric | Count |
|--------|-------|
| Total systems identified | 20 |
| Design docs started | 20 |
| Design docs reviewed | 20 |
| Design docs approved | 0 |
| MVP systems designed | 13/13 |
| Vertical Slice systems designed | 7/7 |

---

## Next Steps

- [ ] Review and approve this systems enumeration
- [ ] Design MVP-tier systems first (use `/design-system [system-name]`)
- [ ] Run `/design-review` on each completed GDD
- [ ] Run `/gate-check technical-setup` when MVP systems are designed
- [ ] Validate the highest-risk systems with `/vertical-slice` before committing to Production

> **Director gates**: TD-SYSTEM-BOUNDARY / PR-SCOPE / CD-SYSTEMS skipped — Lean mode
> （`review_mode: lean`，非 PHASE-GATE，规则要求跳过）。
