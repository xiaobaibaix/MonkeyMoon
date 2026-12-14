# Monkey Shapes prototype（一次性原型）

## 验证假设
把猴子做成“有形状 + 多锚点”的拼块（手 / 脚 / 尾巴），靠锚点咬合挂树，
比现在“每只猴一个挂点、串成珠子”更有拼图感和形状感。

## 运行
- 编辑器打开项目后直接运行 `prototypes/monkey-shapes/shapes_board.tscn`；
- 或命令行：
  `/Volumes/KingstonXS1000Media/app/Godot.app/Contents/MacOS/Godot --path . res://prototypes/monkey-shapes/shapes_board.tscn`

操作：拖动下方猴块，把手/脚/尾对准树枝锚点（金色）或其他猴的手（金色）/尾（粉色）；
脚与尾可以勾树枝，手只能抓手或尾；碰到月亮即胜；`R` 重开。

## 状态
in-progress（2026-12-14 起）

## 已知边界
- 不做承重/断链（这一版只验证“咬合”手感），不做旋转；
- 锚点视为单点吸附，未做骨骼软体动画；
- 连接规则是粗粒度白名单（手-手 / 手-尾 / 脚-枝 / 尾-枝）。

## Findings
（待玩测后补）
