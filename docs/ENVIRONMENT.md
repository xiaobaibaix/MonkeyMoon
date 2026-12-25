# 开发环境说明书

这份文档给"另一台机器上的另一个 AI"看：照着做就能把项目跑起来、接着干。
项目本身的设计/制作文档见 `design/`、`production/`，框架用法见 `AGENTS.md`。

## 1. 版本与工具链

| 项 | 当前值 | 备注 |
|---|---|---|
| 引擎 | Godot 4.7.1 stable | macOS 路径 `/Volumes/KingstonXS1000Media/app/Godot.app/Contents/MacOS/Godot`；Windows 装 4.7.1 即可 |
| 语言 | GDScript | 无 C#/C++ |
| 渲染 | Compatibility (GL) | `project.godot` 里 `gl_compatibility`，目标是低端安卓 |
| Node | DSH 自带运行时 | MCP 用 `node` 启动；仓库脚本用 `node tools/...` |
| pnpm | 12.x | 装 MCP 依赖用 |
| Python 3 | 系统自带 | 只用来临时改文件/算图，不是运行时依赖 |

## 2. 目录职责

| 路径 | 说明 |
|---|---|
| `docs/` | 项目自己的文档：GDD、引擎参考、本文件 |
| `design/`、`production/` | 设计稿与制作计划、会话状态 |
| `src/`、`assets/`、`tests/` | 正式工程（还没开始，目前只有原型） |
| `prototypes/monkeymoon-vertical-slice/` | 竖切片原型：核心规则、2D 可玩版、3D 尝试、美术测试图 |
| `.dsh/`、`.claude/` | DSGS 工作室框架（生成物 + 源），不要手改 `.dsh/` |
| `tools/` | 脚本：DSGS 构建/校验、MCP 安装 |

## 3. DSGS 工作室插件

- 项目级框架已随仓库提交（`.claude/` 源、`.dsh/` 生成物、`tools/build-dsh.mjs`）。
- 机器级载荷在 `~/.dsh/dsgs`（当前 0.3.8），**不进仓库**；新机器用：
  `pwsh -NoProfile -File "$env:USERPROFILE\.dsh\dsgs\tools\dsgs-init.ps1" -Target . -Confirm`
  或按 `AGENTS.md` §14 从机器级载荷重新初始化（幂等）。
- 改完 `.claude/` 或 `dsh-src/` 后固定执行：
  `node tools/build-dsh.mjs && node tools/check-dsh.mjs`（0 error 才算健康）。

## 4. Godot MCP（让 AI 直接跑游戏、截图、模拟输入）

当前用的是 `@nghialxx/godot-mcp@0.2.0`（Node，跨平台）。仓库里提交的是**安装脚本和文档**，
`node_modules`（182MB）不进仓库。

新机器步骤：

```pwsh
node tools/mcp/godot-mcp/setup.mjs            # 自动找 Godot，装依赖，写 .mcp/bundle-godot
```

然后在 DSH 里：

```
plugin_manager install_bundle target="<仓库绝对路径>/.mcp/bundle-godot"
```

重启 DSH 后应有 `mcp__godot__*` 工具（`run_project` / `get_game_screenshot` /
`get_debug_output` / `simulate_*` / `get_game_scene_tree` 等），但**运行时桥**要先装：

```
mcp__godot__install_runtime_bridge projectPath="<仓库绝对路径>"
mcp__godot__run_project projectPath="<仓库绝对路径>" scene="res://prototypes/.../main/main3d.tscn"
```

桥监听 `127.0.0.1:7777`；截图/输入/场景树都走它。项目里已带
`addons/godot_mcp/runtime_bridge.gd` 与 autoload 配置。

### 4.1 静默测试（别抢焦点、别动真实鼠标）

- `run_project` 就是直接 spawn 一个普通 Godot 窗口：macOS 会激活应用、窗口到最前。
- **别用 `mcp__godot__simulate_mouse_click` / `simulate_mouse_move`**：它们走 `Input.warp_mouse`
  （`runtime_bridge.gd:379/391`），会真的移动系统鼠标指针。改用 `execute_game_script` 里
  `Input.parse_input_event(InputEventMouseButton / InputEventMouseMotion)`（引擎内合成事件），
  或直接调游戏函数。`simulate_key` 是引擎内的，不影响系统键盘。
- **别用 `DisplayServer.window_move_to_foreground()` 拉窗口**：窗口被其他窗口遮挡时 Godot 会暂停渲染
  （`Engine.get_frames_drawn()` 不动、截图是旧帧）——拉前台会打断用户。被遮挡时先告诉用户。
- 静默启动（窗口不拿键盘焦点）：`MONKEY_SILENT=1 <Godot> --path godot res://src/game3d/monkey_gallery.tscn --log-file /tmp/xxx.log &`
  → `monkey_gallery.gd` 里设 `WINDOW_FLAG_NO_FOCUS`。实测 `window_is_focused()` 为 false；但 macOS 仍会激活
  Godot 应用（菜单栏切换），窗口被遮挡时仍不渲染。
- 只验逻辑 → `--headless --script`：无窗口、完全静默（大部分测试都该这么跑）。
- 要新截图 → 用下面的静默截图 harness。

### 4.2 静默截图 harness（`godot/tools/silent_shot.tscn`）

Godot 只在进程里「有窗口可见」时才绘制（`main/main.cpp`：`wants_present = can_any_window_draw() || has_additional_outputs()`；
macOS 的 `window_can_draw()` 就是窗口 `is_visible`）。实测：窗口最小化或被别的窗口完全盖住 → `_process` 还在跑，
但 `Engine.get_frames_drawn()` 冻结、SubViewport 图像字节不变；**失焦不影响渲染**。`--headless` 只有 dummy
渲染器，出不了 3D 图（`--write-movie` 也会崩）。

harness 的做法：主窗口缩成 **1×1 置顶**（屏幕右下角一个像素点，`WINDOW_FLAG_NO_FOCUS` + `WINDOW_FLAG_ALWAYS_ON_TOP`）
保证它一直可见；整个场景挂在 **540×960 的 `SubViewport`**（`UPDATE_ALWAYS`）里离屏渲染，
从 `SubViewport.get_texture().get_image()` 取图。

```pwsh
# 仓库根目录；参数写在 `--` 之后
$env:MONKEY_SILENT = "1"
& "<Godot>" --path godot res://tools/silent_shot.tscn --log-file /tmp/shot.log -- `
    --frames 120,240 --out /tmp/shot.png     # 多帧 → shot_120.png / shot_240.png
# 可选：--scene res://…（默认 monkey_gallery.tscn）、--size 540x960、
#       --eval "scene.xxx()"（场景 ready 后执行）、--eval-frame 30（改到第 N 帧执行）
```

实测：窗口被另一个 2560×1440 的窗口盖住、focused=false 时照常渲染（`frames_drawn=399`），出图正常。
窗口仍不拿键盘焦点、收不到键鼠输入 → 交互用 `--eval` 或 `Input.parse_input_event` 合成事件。

## 5. 跑测试与看画面

```pwsh
# 核心规则测试（headless）
$env:HOME = "$PWD/prototypes/.godot-home"   # 沙箱里 HOME 不可写时必须
& "<Godot 可执行>" --headless --path . --script res://prototypes/monkeymoon-vertical-slice/tests/test_flow.gd
```

测试清单：`test_flow`、`test_break`、`test_cascade`、`test_fall`、`test_sag`、`test_input`、`test_solver`。
`project.godot` 故意没有设 `run/main_scene`，跑场景时用 `--path . <场景>` 指定。

可玩场景：

- `main/main2.tscn`：2D 版（双尾、断链、窗口、归位都跑通）
- `main/main3d.tscn`：3D 骨架（树枝/绳环/水面/沙滩，代码搭的占位，正在等美术框架替换）
- `main/main_art.tscn` / `main_world.tscn`：AI 图当底图的 2D 预览（验证过挂点标定）

## 6. 美术生成（可选）

- 用的是火山方舟 **Seedream**（`doubao-seedream-5-0-pro-260628`），接口
  `https://ark.cn-beijing.volces.com/api/v3/images/generations`，`size` 面积 ≥ 921600。
- **密钥不在仓库里**：本机存在 `~/.cc-switch/cc-switch.db`（provider 名含 `Seedream`）。
  新机器要么装 cc-switch，要么自己配 `ARK_API_KEY` 环境变量给脚本用。
- 已生成的参考图在 `prototypes/monkeymoon-vertical-slice/preview/gen/`（13 张，含 3 套构图迭代）。

## 7. 已知限制（接手先看）

1. **没有 `subagent` 工具**：DSH 本会话不挂载，`workflow` 也不能用；技能里要求"派专家评审"时，
   只能主代理自查并在产出上标 `未经专家代理复核`（见 `AGENTS.md` §0）。
2. `.mcp/` 被 gitignore：MCP 依赖需要按第 4 节重装，别指望 `git clone` 后直接有。
3. 3D 场景是占位：`main3d.gd` 里水面/沙滩还是平面片，等用户提供的美术框架接入。
4. 美术生成需要外部 API Key，属于"缺了要补"的第一项。
5. 钩子告警是"动作之后"送达（DSH 限制），看到 `Push to protected branch` 提醒属正常。

## 8. 缺什么，怎么快速补

| 缺的东西 | 症状 | 补法 |
|---|---|---|
| Godot 4.7.1 | `mcp__godot__run_project` 报找不到引擎 | 装 Godot 4.7.1，跑 `node tools/mcp/godot-mcp/setup.mjs --godot <路径>` |
| MCP bundle 未注册 | 工具列表里没有 `mcp__godot__*` | `plugin_manager install_bundle` 指向 `.mcp/bundle-godot`，重启 DSH |
| 运行时桥没装 | 截图/输入报 `Bridge unreachable` | `install_runtime_bridge` 后 `run_project` |
| Seedream Key | 生图 401 | 配 `ARK_API_KEY` 或装 cc-switch |
| DSGS 机器级载荷 | 技能缺失/`/start` 不工作 | 跑 `dsgs-init.ps1 -Target .`（幂等） |
| 引擎版本参考 | `docs/engine-reference/godot/` 为空 | 按 `docs/engine-reference/godot/VERSION.md` 里的链接补 |

## 9. 接手检查清单

- [ ] `node tools/check-dsh.mjs` 输出 0 error
- [ ] `test_flow` / `test_break` / `test_cascade` 全 PASS
- [ ] `mcp__godot__run_project` 能启动 `main/main2.tscn` 并截图成功
- [ ] `python3 -c "print('py ok')"`、`node -v` 正常
- [ ] 读完 `production/session-state/active.md` 了解当前进度

## 目录重构：Godot 工程在 `godot/`（2026-12-16）

- Godot 工程（`project.godot`、`src/`、`assets/`、`prototypes/`、`addons/`）全部在 **`godot/`** 下；仓库根只放 DSGS 文档与配置。
- 运行/测试必须带 `--path godot`：
  - `Godot --path godot res://src/game/board.tscn`
  - `Godot --headless --path godot --script res://src/game/test_board.gd`
- `project.yaml` 新增 `engine.project_dir: "godot"`；`commands.*` 已带 `--path godot`。
- 框架脚本已适配：`godot-parse-check.mjs` 与 `project-coherence.mjs` 会按 `engine.project_dir`（或唯一含 `project.godot` 的子目录）定位工程，无需手动 `--root`。
- **MCP 工具**：显式传 `projectPath` 时填仓库下的 `godot`。截图默认写 `res://.verify-logs/`（已忽略）。
- 用 Godot 编辑器打开项目时选 `godot/`，不要选仓库根。
