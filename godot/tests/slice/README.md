# 首个可玩薄切片 — 运行与验证

**VERTICAL SLICE - NOT FOR PRODUCTION** · 2026-12-21

**验证问题：** 玩家只靠拖拽意图，能否在三小关里学会
拖拽 → 吸附 → 承重窗口 → 断链坠落 → 归位 → 够月 → 星级？

这是可运行的薄切片，不是 12 关正式关卡数据、不是完整 GDD 实现、也不是人工试玩结论。

## 运行

从仓库根目录：

```bash
# 正式入口已切到 res://scenes/first_playable.tscn
"/Volumes/KingstonXS1000Media/app/Godot.app/Contents/MacOS/Godot" --path godot --windowed
```

也可以直接用 `project.yaml` 的 `commands.run`。鼠标左键按下最上面一只猴子，
拖到圆环上松手；只拿猴堆最上面那只。三关依次是 第一握 / 一起承重 / 别贪重。
结算面板提供下一关、重试；左上按钮可重开本关（结算、断链、归位期间禁用）。

- `01-first-grip.json` — 一只普通猴挂上树枝即可够月。
- `02-whole-team.json` — 先胖猴后普通猴；两只一起承重。
- `03-featherweight.json` — 胖猴带三只普通猴会超载、断链并归位；轻路径三只普通猴获胜。

## 范围

已实现：严格 JSON 读取的子集（D1/D2 + 切片几何检查）、六种猴数据表、纯数据端口与吸附中心、
承重评估（整数十分位、窗口、STABLE/STRAINING/BROKEN）、拖拽/松手吸附、猴池顶部限制、
单断链/坠落延迟/1.8 秒四阶段归位/猴池快照恢复、够月判定、1–3 星与省几只、最佳记录落盘、
场景内 HUD/结果面板/触控按钮和归位后的提示。

明确未做：道具与货架、重挂/替换、LIFT/支撑者、完整 #6 离线校验器与写 optimal、
全 24 关与真正难度曲线、PBD 软体、每日挑战/超时、广告、音频、完整 #12 存档（校验和、pending
日志、备份、迁移、设置）、#14/#15 等非 MVP 系统。`AttemptRuntime` 是本切片的薄编排器，
不是架构里最终的控制器集合。数据由场景和 `.tscn` 拥有；只有动态绘制与运行时状态由脚本生成。

## 可重复验证

```bash
bash godot/tests/slice/run_all.sh
```

脚本使用临时 `HOME`/`XDG_*`，不会读或改用户存档；`GODOT_BIN` 可覆盖默认的 macOS 4.7.1 路径。
从仓库根也可运行 `project.yaml` 的 `commands.test`。脚本会先 headless import，然后依次运行：

| 测试脚本 | 断言 | 覆盖 |
|---|---:|---|
| `test_first_playable.gd` | 70 | 纯规则：严格 JSON、几何/端口、整数载荷、三关胜利、星级、持久化重载、重开本关 |
| `test_slice_ui.gd` | 130 | 场景与 UI：真实控件引用、指针意图助手、逐关拖放、断链归位、弹窗延迟、下一关/重试/持久化 |
| `test_input_events.gd` | 15 | `Viewport.push_input` 的 ScreenTouch/ScreenDrag 走 `_gui_input`，含第二指被忽略、结果弹窗挡住画面拖拽 |

当前结果：**70 + 130 + 15 = 215 / 215 PASS**，导入 exit 0，项目主场景 boot 5 个 headless 帧 exit 0。
旧 `godot/src/game/test_board.gd` 另行回归 exit 0（切换主场景未破坏旧物理试验）。

## 未验证 / 后续

- **人工试玩：NOT ASSESSED。** 尚无玩家无引导完成三关的计时、原话或手感结论；不要把它说成
  vertical-slice 已 PROCEED。可用 `commands.run` 做第一次人工试玩并记录卡点。
- 没有真实触摸设备、Android/Web 导出、帧率/内存 profile 或窗口渲染截图；这些测试是 macOS 4.7.1
  headless + 场景树与 DTO 断言。`emulate_touch_from_mouse=true` 保留在项目设置里；输入测试直接
  向 viewport 发的是 ScreenTouch/ScreenDrag，不是 OS 层鼠标模拟。
- 三关的 optimal 是人工设定，未跑完整离线求解器与全量难度检查；已接受的门禁风险仍在，不因这轮切片消失。
