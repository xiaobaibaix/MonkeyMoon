# src/game — Monkey Moon 方块原型（正式工程位置）

## 场景
`board.tscn` 是当前默认启动场景（`project.godot: run/main_scene`）。
根节点 `ShapesBoard`（`board.gd`）运行时创建：Ground、7 个枝上挂点、5 个猴块、以及挂接时的 PinJoint2D。
绘制全部在脚本里：树枝/月亮/托盘/文字在 `board.gd::_draw()`，方块与桁架杆网在 `piece.gd::_draw()`。

## 文件
| 文件 | 作用 |
|---|---|
| `board.tscn` / `board.gd` | 主场景：吸附、连接、承重、胜负 |
| `piece.gd` | 猴块：格子、锚点、受力着色、桁架杆网绘制 |
| `lattice.gd` | 桁架网格生成 + 线弹性静力解（2 三角形/格，2:1 细分） |
| `test_board.gd` / `test_stress.gd` | headless 断言 |

> 从仓库根运行时，Godot 的 `--path` 要指向 `godot/`；用编辑器打开也选 `godot/` 目录。

## 运行
```bash
Godot --path . res://src/game/board.tscn
```

## 测试
```bash
Godot --headless --path . --script res://src/game/test_board.gd
Godot --headless --path . --script res://src/game/test_stress.gd
```

## 可调参数（Inspector，根节点）
`lod_max`、`lod_falloff`、`coarse_at_anchor`；单块材料参数在 `lattice.gd` 的 `E_A`、`LIMIT`。
