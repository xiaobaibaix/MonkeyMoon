# MonkeyMoon

一个 Godot 4.7 + GDScript 的小游戏，用 DSGS（DeepSeek Game Studios）工作流管理设计/制作流程。

## 两层结构

```
MonkeyMoon/
├─ godot/                 ← Godot 工程（引擎只认这个目录）
│  ├─ project.godot
│  ├─ icon.svg
│  ├─ src/game/           正式游戏代码（board.tscn 是主场景）
│  ├─ assets/            正式资产
│  ├─ prototypes/        一次性实验场景
│  ├─ tests/             引擎层测试
│  └─ addons/            Godot 插件（MCP 运行时桥）
├─ .claude/ .dsh/ dsh-src/ tools/   ← DSGS 框架
├─ design/ docs/ production/         ← DSGS 设计、文档、会话状态
├─ AGENTS.md CLAUDE.md project.yaml  ← AI 指令与工作室配置
└─ .mcp/ .verify-logs/ .tmp/ .godot  ← 本机产物，全部忽略
```

- **Godot 相关的一切都在 `godot/` 里**，根目录不再有引擎文件。
- **`design/ docs/ production/` 是工作室文档**，不是游戏运行时代码。
- `.mcp/`（MCP 服务依赖，182M）与 `.verify-logs/`（调试日志）只在本机，不进仓库。

## 运行 / 测试

```bash
# 主场景（从仓库根执行）
Godot --path godot res://src/game/board.tscn

# headless 测试
Godot --headless --path godot --script res://src/game/test_board.gd
Godot --headless --path godot --script res://src/game/test_stress.gd
```

> 用 Godot 编辑器打开时，选 `godot/` 目录，不要选仓库根。

## 当前状态

- 主场景：`godot/src/game/board.tscn`（方块物理原型，桁架 FEM 应力已接入）
- 实验：`godot/prototypes/monkey-frame/`（调参台）、`godot/prototypes/monkeymoon-vertical-slice/`（竖切关，历史）
