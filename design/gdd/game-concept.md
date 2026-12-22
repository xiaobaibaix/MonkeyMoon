# Game Concept: 猴子捞月 (MonkeyMoon)

*Created: 2026-12-10*
*Status: Draft*

> 本文是 DSGS 格式的**概念摘要**，用于让框架技能直接读取项目。
> 完整设计见 `docs/game-design/`：`01-项目报告.md`（市场与立项）、`02-设计方案.md`（玩法全案）、`03-Godot技术方案.md`（工程实现）。

---

## Elevator Pitch

> 它是一款物理解谜休闲游戏：你往猴山上挂一串糖葫芦式的猴子，让它们够到水里的月亮，链子会从"细的地方"断。

---

## Core Identity

| Aspect | Detail |
| ---- | ---- |
| **Genre** | 物理解谜 / 超休闲（Hyper-casual Puzzle） |
| **Platform** | 手机（Android 优先，H5 先行验证）；竖屏 1080×1920 |
| **Target Audience** | 轻度休闲玩家，单局 30–90 秒，碎片时间 |
| **Player Count** | 单人 |
| **Session Length** | 2–5 分钟（连续几关） |
| **Monetization** | F2P：激励视频（复活/提示/加倍）+ 插屏（关卡间，有频控） |
| **Estimated Scope** | 小型（4–6 个月 / 单人 + AI 协作） |
| **Comparable Titles** | 《Bridge Constructor》《Cut the Rope》《羊了个羊》（单局强度）、《物理弹球》类 |

---

## Core Fantasy

用一句"看起来不可能"的拼装，让一只手够到够不到的地方。玩家获得的是**"我把松散的猴子拼成了一条能承重的链子"**的构造快感，以及链条断裂瞬间的**脆弱的张力**。

---

## Unique Hook

它像物理拼图，**并且**你的拼图本身是一条会断的链子——最细的关节先断，越长的伸取越弱。

（对比 Cut the Rope：绳子是给定的；本项目链条是玩家自己拼的，且有真实承重模型。）

---

## Player Experience Analysis (MDA)

| Aesthetic | Priority | How We Deliver It |
| ---- | ---- | ---- |
| **Challenge** | 1 | 完整版 v1.0 的 20 关解空间，MVP 取前 12 关（32 关为早期设想，`#18 R1` 改为 20）：定拼法 + 断链时机 |
| **Sensation** | 2 | 抓取"咔哒"、断链"啪"、入水"噗"；柔和滤镜 |
| **Submission** | 3 | 无失败惩罚、重开零成本、断链也是表现 |
| **Expression** | 4 | 玩家自定拼法（多解），MVP 后做皮肤 |
| **Fantasy** | 5 | 猴子表情随负载变化（咬牙/流泪/惊喜） |
| **Narrative** | N/A | 不做剧情 |
| **Fellowship** | N/A | 不做联机 |
| **Discovery** | N/A | 不做隐藏 |

### Key Dynamics
- 玩家会**先试最短的拼法**，失败后开始算"哪里细、哪里长"。
- 玩家会**故意拼歪**看链条怎么断（表现比胜负更有传播性）。
- 玩家会形成"重心必须在正下方"的直觉。

### Core Mechanics
1. **挂取与拼装**：从猴山拖猴子，挂到已有猴子的挂点，形成链。
2. **承重与断链**：每个关节有强度，负载 = 下方猴子重量 × 伸取衰减；超载从最弱关节断。
3. **伸取够月**：链末端需进入水面月亮的判定圆。
4. **归位动画**：过关/失败后猴子飞回猴山、猴子池回正。
5. **关卡编排**：完整版 v1.0 共 20 关（`#18 R1`；教学 1–4 / 建立 5–12 / 挑战 13–20），32 关为早期设想。**MVP 只交付前 12 关 A1-01..A1-12**（教学 4 + 建立 6 + 挑战 2），后 8 关留给完整版；两者是包含关系，不是两种首版口径。

---

## Player Motivation Profile

| Need | How This Game Satisfies It | Strength |
| ---- | ---- | ---- |
| **Autonomy** | 多解拼法，没有唯一答案 | Core |
| **Competence** | 从"够不到"到"刚好够"的可感知进步 | Core |
| **Relatedness** | 猴子表情拟人化，产生"心疼"连接 | Supporting |

**Bartle**：Achievers（通关/三星）为主，Explorers（试探断裂）为辅。

**Flow**：前 3 关 30 秒内必过；难度靠"链长 ↑ + 可用猴子 ↓"抬升；失败即重开，无惩罚。

---

## Core Loop

- **30 秒**：拖一只猴子 → 找挂点 → 松手 → 看链子沉下去。
- **5–15 分钟**：一关的试错循环（拼 → 断 → 改拼法 → 够到）。
- **30–120 分钟**：连过若干关，追三星。
- **长期**：章节解锁、皮肤、"最省猴子"挑战。
- **留存钩子**：每日挑战、三星目标、表情彩蛋。

---

## Game Pillars

### Pillar 1: 物理要真，但不折磨
链条行为必须可预测、可解释。

*Design test*：要不要加"随机断裂"？不加——玩家必须能复盘"哪一步拼错了"。

### Pillar 2: 失败也是演出
断链要有节奏、有表情、有音效，不是"游戏结束"。

*Design test*：失败弹窗？不弹，直接归位重开。

### Pillar 3: 30 秒一局的节奏
任何一关的"首次尝试 → 结果"不超过 30 秒。

*Design test*：关卡要不要放长过场？不放。

### Anti-Pillars
- **NOT 复杂经济系统**：不做出装/升级树，至少 MVP 不做。
- **NOT 剧情向**：不做对话、不做关卡叙事。
- **NOT 多人/排行**：不做联机、不做实时榜（MVP）。

---

## Inspiration and References

| Reference | What We Take | What We Do Differently |
| ---- | ---- | ---- |
| Cut the Rope | 单指拖拽、短局 | 链条是玩家拼的，不是给定的 |
| Bridge Constructor | 结构承重 | 用"猴子链"代替桁架，更可爱 |
| 羊了个羊 | 短局 + 强传播 | 不做三消，做物理解谜 |

**非游戏灵感**：糖葫芦（串）、猴子捞月（寓言）、提线木偶（链感）。

---

## Target Player Profile

| Attribute | Detail |
| ---- | ---- |
| **Age** | 16–40 |
| **Gaming experience** | Casual |
| **Time** | 通勤/排队 2–5 分钟 |
| **Platform** | Android 手机；H5 链接 |
| **Current games** | 消灭星星、羊了个羊、Cut the Rope 类 |
| **Looking for** | 不用学、看就懂、有"啊哈"瞬间的小游戏 |
| **Turned away by** | 强制教程、复杂 UI、长加载 |

---

## Technical Considerations

| Consideration | Assessment |
| ---- | ---- |
| **Engine** | Godot 4.7 / GDScript |
| **渲染器** | **GL Compatibility**（浏览器唯一可用；移动端也更稳） |
| **Key Challenges** | 链条承重求解的稳定性；断链表现的节奏；H5 包体与首屏 |
| **Art Style** | 2D 手绘/简笔，柔和（参考《风之旅人》配色） |
| **Art Pipeline** | 低（自绘 + AI 辅助） |
| **Audio** | 轻量（抓/断/水/猴叫） |
| **Networking** | 无 |
| **Content Volume** | 完整版 v1.0 共 20 关（`#18 R1`；MVP = 前 12 关 A1-01..A1-12），后续每幕 +8 |
| **Procedural** | 无（关卡全手工编排） |

---

## Risks and Open Questions

### Design
- "定拼法"关可能变成背答案，而不是解谜 → 用多解不出星缓解。
- 断链判定若显得随机 → 必须可视化"哪一节在受力"。

### Technical
- 高链长（>9 只）时求解性能与手感 → 单测 + 性能预算 2ms。
- H5 首包体积与 iOS 内存 → 贴图预算 8MB。

### Market
- 超休闲 CPI 竞争激烈，需靠"断链名场面"做买量素材。
- 版号/备案：国内正式发行需要，H5 验证阶段可先不涉。

### Open Questions
- 三星标准用"猴子数"还是"时间"？→ 原型期用猴子数（更符合"最省"）。
- 归位动画时长 0.6s 还是 0.4s？→ 先用 0.6s 可跳过，看体感。

---

## MVP Definition

**核心假设**：玩家在 30 秒内理解"拼链子够月亮"，并愿意为"更省的拼法"重玩。

**MVP 必须有**：
1. 6 种头型 + 承重/伸取数值（见 `docs/game-design/02` §5.2）。
2. 挂点与拖拽拼装。
3. 承重求解 + 最弱关节断裂 + 坠落表现。
4. 12 个手工关卡 A1-01..A1-12（教学 4 + 建立 6 + 挑战 2）——这是完整版 v1.0 20 关中的前 12 关。
5. 过关/失败/归位三套流程。
6. 存档（进度 + 三星）。

**MVP 明确不做**：广告 SDK、皮肤、每日挑战、微信小游戏适配。

### Scope Tiers
| Tier | 内容 | 功能 | 周期 |
| ---- | ---- | ---- | ---- |
| MVP | A1-01..A1-12，共 12 关（教学 1–4 / 建立 5–10 / 挑战 11–12） | 核心循环 | 4–6 周 |
| 垂直切片 | 上述 12 关中的可玩打磨样本，不新增关卡编号 | + 表现打磨 + 广告占位 | 3 个月 |
| 完整版 v1.0 | A1-01..A1-20，共 20 关（MVP 12 + 后续 8） | + 变现阶段 | 4–6 个月 |

> 关卡数口径（2026-12-21 冻结）：MVP = v1.0 的前 12 关；v1.0 = 20 关；32–48 关是更早期愿景，已由 `#18 R1` 的 20 关取代。任何文档不得再用“首版 20 关”来指 MVP。

---

## Next Steps

- [ ] `/setup-engine godot` — 写入 engine 配置（工程已是 4.7 + Compatibility）
- [ ] `/create-architecture` — 把 `03-Godot技术方案.md` 转成 ADR 与架构文档
- [ ] `/create-epics` → `/create-stories` — 把 M0–M4 里程碑拆成可执行 story
- [ ] `/dev-story` — 第一段真实代码：`chain_model.gd` + 单测
