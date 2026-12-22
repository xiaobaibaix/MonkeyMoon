# First-Playable Slice Report — 2026-12-21

**VERTICAL SLICE - NOT FOR PRODUCTION**
**Status:** BUILT · HEADLESS VERIFIED · **HUMAN PLAYTEST NOT ASSESSED**

**Validation question.** 玩家只靠拖拽意图，能否在三小关里学会 拖拽 → 吸附 → 承重窗口 → 断链坠落 →
归位 → 够月 → 星级？

## 本轮交付

用户 `ok，开始` 后先完成并验收 ADR-0001 / 0002 / 0003 / 0008（均 Accepted；Godot 4.7.1
探针 11/11 exit 0），随后实现这条薄闭环：

- 入口 `godot/scenes/first_playable.tscn`，`godot/project.godot` 的 `run/main_scene` 已指向它；
  旧 `godot/src/game/board.tscn` 仍在，未删除，旧测试回归 exit 0。
- 三关数据：`godot/data/levels/slice/01-first-grip.json`、`02-whole-team.json`、`03-featherweight.json`。
- 新代码在 `godot/scripts/{foundation,core,application,persistence,presentation,ui}/`，新测试在
  `godot/tests/slice/`。没有修改任何 Approved GDD，没有提交 git。
- 可玩的流程：拿猴堆**最上面**的猴子（点中拖动、松手且落在吸附圈内才提交）→ 吸附到已挂猴的 HAND
  或树枝端口 → 承重（十分位整数）→ 首次超载给窗口 → 窗口归零断链 → 0.45 秒下落后四阶段归位 1.8 秒
  → 猴池快照恢复并按 id 排序补回 → 轻路径够月 → 1–3 星、用了几只、省了几只 → 结果面板/下一关/重试
  → 本关最佳记录写入并可由新建 SaveStore 读回。
- 第三关确实走一遍负路径：胖猴 + 三只普通猴总重 5.0 对容量 4.0，根关节 3.0 秒 STRAINING 后断链，
  归位猴池成为 `fat,n1,n2,n3`（顶为 n3）；三只普通猴的轻路径 used=3 / optimal=3 得三星、省 1 只。
- HUD 在超载时显示“咬牙坚持”，归位后显示“猴子们回到窝里了”；断链/归位期间重开本关按钮禁用。
  观感只在 headless 逻辑层验证，没有做人工试玩。

## 可重复验证（已实际运行）

| 命令 / 证据 | 结果 |
|---|---|
| `bash godot/tests/slice/run_all.sh`（隔离 HOME/XDG，先 headless import） | **PASS**：import exit 0；core 70/70、scene UI 130/130、touch routing 15/15；主场景 headless boot exit 0 |
| `godot/tests/slice/run_all.sh` 内主场景 | `--headless --path godot --quit-after 5` exit 0，无 SCRIPT ERROR/ERROR |
| `godot --headless --path godot --script res://tests/slice/test_first_playable.gd` | `RESULT passed=70 failed=0` exit 0 |
| `… --script res://tests/slice/test_slice_ui.gd` | `RESULT passed=130 failed=0` exit 0 |
| `… --script res://tests/slice/test_input_events.gd` | `RESULT passed=15 failed=0` exit 0（真实 Viewport → Control._gui_input 的 ScreenTouch/ScreenDrag 路径） |
| `… --script res://src/game/test_board.gd` | 旧 `SHAPES TEST: PASS`，exit 0（切换主场景后的回归） |
| `git diff --check`（设计/架构/切片文件） | exit 0 |

可复现说明与未做范围：`godot/tests/slice/README.md`。`project.yaml` 的 `commands.test` 已改为
`bash godot/tests/slice/run_all.sh`；`commands.run` 会启动新的 `first_playable.tscn`。

## 本轮不声称通过

- **人工试玩 NOT ASSESSED**：没有实际玩家在三关内完成无引导流程的知会、时间、手感或原话。
  按 vertical-slice 的判据不能判 PROCEED/PIVOT；这份结果只是“可运行、可重复的切片已具备”。
- 没有触摸设备、浏览器/Android 导出、帧时间/内存 profile、窗口渲染画面或音频验证。
  输入测试用 Viewport 推 ScreenTouch/ScreenDrag；项目保留 `emulate_touch_from_mouse=true`，
  但未用真实鼠标窗口端到端实测。
- 这是薄编排器 `AttemptRuntime` + 六种猴的中央字典，不是完整架构控制器/资源化实现；未做货架、
  重挂/替换、LIFT/支持者、完整 #6 离线搜索/写 optimal、PBD、每日超时、完整 #12 存档、
  全 12 关的正式数据或难度曲线。`optimal` 是人工设定。
- 之前已接受的门禁 concerns 仍然成立，不能把本报告当作完整 MVP / 性能 / 生产就绪验收。

## 下一步

1. 用 `commands.run` 做第一次人工试玩：记录是否无引导完成三关、在哪一步停、是否看懂超载/归位，
   再决定是否维持这组教学关。
2. 继续 Technical Setup 的余项（`/architecture-review`、其余 ADR、`/test-setup`、`/ux-design`），
   以及把三个切片关卡扩成可玩的 12 关内容；不要先把薄切片整体当生产架构重构。
