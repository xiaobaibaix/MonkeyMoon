# Monkey Frame（软框架原型，throwaway）

## Hypothesis
把猴块的内部做成真正的框架：格子四角是刚体节点，边和斜撑是弹簧杆，挂点是轴承节点。
杆的“可伸缩范围”是柔软度旋钮；杆的伸缩量直接换算成受力颜色。

## Run
```sh
export HOME="$PWD/prototypes/.godot-home"
/Volumes/KingstonXS1000Media/app/Godot.app/Contents/MacOS/Godot --path . res://prototypes/monkey-frame/frame_main.tscn
```
左上角三个滑杆：刚度 / 阻尼 / 伸缩范围。

## Test
```sh
/Volumes/KingstonXS1000Media/app/Godot.app/Contents/MacOS/Godot --headless --path . --script res://prototypes/monkey-frame/test_frame.gd
```

## Status
in-progress。目标：单块 T 形挂住不下塌、可调软硬、杆色随伸缩变化。

## Findings (2026-12-15)
- LOD 式密度：挂点附近按级别细分（1/2 或 1/4 格），向外按“圈数”逐级降回 1×1；滑杆可改级别与范围，改动即重建。
- 粗细交界处仍靠共线节点自动拆杆，无 T 型节点。
- 1/2 格·1 圈：51 节点 / 114 杆；1/4 格·2 圈：111 节点 / 274 杆，两档测试均 PASS。
- 只加密挂点附近（中心格 + 承重格 2×2），外侧保持 1×1；过渡处按共线节点自动拆杆。
- 同负载下最大应力从 0.82 降到 0.45：负载被分散到更多杆上，不再全压在一根。
- 视觉上密度过渡靠“杆自动拆段”实现，不需要 T 型节点。
- 框架密度加倍（每格 2×2 半格，杆长 0.5 格）：挂点位于顶边中点，正好是格点，不再需要“吊耳+两根短杆”。
- 两块在同一格点重合（共享节点）即完成对接，是真正的框架节点连接，不是外挂绳子。
- 单块 T 与“T + L 吊耳对接”都跑通：L 的上吊耳与 T 的下吊耳用零长度杆焊住（只有平移约束，转动自由 = 轴承）。
- 两块串联时受力沿杆网传下去，`test_frame.gd` PASS：`weld_gap=0.0`、底部下垂到 629px、`max_stress≈0.60`。
- 引擎自带的 `DampedSpringJoint2D` 在这个尺度下调不稳：刚度低就拉长、刚度高一两秒内就发散，已放弃。
- 改为 PBD（位置约束）：节点自由（等价于轴承），杆是距离约束，迭代若干次；稳定、可调。
- 杆的受力直接由“当前长度与静止长度之差 / 可伸缩范围”得到，不再靠计数。
- 三个旋钮：刚度（约束修正系数）、伸缩范围（红色阈值/柔软度）、约束迭代次数。
- `test_frame.gd`：刚度 0.2/0.3/0.5/0.8 均 PASS（吊耳固定、下垂 150–420px、应力>0.02）。
(待填)
