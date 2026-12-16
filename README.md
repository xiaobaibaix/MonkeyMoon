# MonkeyMoon

一个 Godot 4.7 + GDScript 的小游戏，用 DSGS（DeepSeek Game Studios）工作流管理设计/制作流程。

## 目录速览：哪边是 Godot，哪边是工作室流程

| 属于 | 路径 | 说明 |
|---|---|---|
| **Godot 工程** | `project.godot`、`icon.svg` | 引擎入口，**只在根目录** |
| | `src/` | **正式游戏代码**（场景/脚本/测试） |
| | `assets/` | 游戏资产（正式） |
| | `prototypes/` | 一次性实验场景，可随时丢弃 |
| | `tests/` | 引擎层测试（预留） |
| | `addons/` | Godot 插件（目前只有 MCP 桥） |
| | `.godot/` | 引擎缓存，**已忽略**，不提交 |
| **DSGS 工作流** | `.claude/` | 技能/代理/规则源文件 |
| | `.dsh/` | 由 `.claude/` 生成的运行时（不手改） |
| | `dsh-src/` | DSH 专有叠加层 |
| | `tools/` | 生成器/校验脚本（Node） |
| | `design/` `docs/` `production/` | 设计文档、参考文档、制作/会话状态 |
| | `AGENTS.md` `CLAUDE.md` | AI 指令文件 |
| | `project.yaml` | 工作室配置（引擎、模式、命名） |
| **本机/临时** | `.mcp/` `.verify-logs/` `.tmp/` `.godot/` | 一律忽略，不进仓库 |

## 规则

1. **根目录只放引擎入口**：`project.godot`、`icon.svg`、`README.md`、`LICENSE`。
2. Godot 的新场景/脚本进 `src/`，实验进 `prototypes/`，不要混。
3. 工作室产物（设计文档、制作计划、会话日志）只进 `design/` `docs/` `production/`。
4. 截图、日志、MCP 依赖等本机产物不进仓库（`.gitignore` 已覆盖）。

## 运行 / 测试

```bash
# 主场景
Godot --path . res://src/game/board.tscn

# headless 测试
Godot --headless --path . --script res://src/game/test_board.gd
Godot --headless --path . --script res://src/game/test_stress.gd
```

## 当前状态

- 主场景：`src/game/board.tscn`（方块物理原型，桁架 FEM 应力已接入）
- 实验：`prototypes/monkey-frame/`（参数调参台）、`prototypes/monkeymoon-vertical-slice/`（竖切关，历史）
