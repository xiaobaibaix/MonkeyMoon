# MonkeyMoon 垂直切片（v0.1）

<!-- VERTICAL SLICE - NOT FOR PRODUCTION -->
<!-- Validation Question: 一次“拖拽→吸附→承重→0.4s 窗口→断链归位→判胜”闭环能否在 3 分钟内跑通？ -->
<!-- Date: 2026-12-11 -->

## 验证假设

在 1 关（A1-05）内跑通完整循环：拖猴 → 挂肩线/链尖 → 承重结算 → 0.4s 窗口
→ 断链下坠并归位 → 提交满槽判胜。检验“猴梯搭建”手感是否成立，以及公式
（`L_eff = 下方自重 + 0.25×水平偏移`、比值 1.0/1.2/1.5 三档）在引擎里是否可玩。

## 怎么跑

```bash
# 逻辑自测（无头）
/Volumes/KingstonXS1000Media/app/Godot.app/Contents/MacOS/Godot --headless --path . \
  --script res://prototypes/monkeymoon-vertical-slice/tests/test_solver.gd

# 可玩切片
/Volumes/KingstonXS1000Media/app/Godot.app/Contents/MacOS/Godot --path . \
  res://prototypes/monkeymoon-vertical-slice/main/main.tscn
```

操作：鼠标按住下方托盘里的猴拖到肩线槽/链尖松手；`R` 重开；窗口条走完前可继续下一只。

## 状态

in-progress（2026-12-11 开始，目标 3–5 天内闭环）

## 当前实现

场景节点全部摆好，逻辑只做状态联动，可在 Godot 编辑器里直接改位置：

- `main/main.tscn`：`Background`/`Water`/`Branch`（ColorRect）、`Moon`（Sprite2D）、
  `Slots/Slot1..6`（槽位实例，可直接拖动摆位）、`Tray/Monkey1..4`（猴子实例，`kind_id` 导出）、
  `HUD`（窗口条、提示、结算覆盖层）
- `scenes/monkey.tscn`：可复用猴子（Sprite2D 圆占位 + 名称/比值 Label）
- `scenes/slot.tscn`：可复用槽位
- `core/monkey_kind.gd`：6 类猴 w/C/L 数据（来源 02 §2.1）
- `core/load_solver.gd`：`L_eff`、`ratio`、三档 `band`、提交预检、断链定位
- `core/chain_state.gd`：单链状态机、0.4s 窗口、断链回退、判胜
- `main/main.gd`：拖拽、吸附判定、数字与窗口条刷新、胜负层
- `tests/test_solver.gd`：headless 逻辑断言（PASS）
- `tests/test_flow.gd`：headless 自动走完“挂 4 只 → 判胜 → 重开”（PASS）
- `tests/test_input.gd`：真实输入事件验证拾取/落位（PASS）
- `tests/test_break.gd`：构造超载链 → 下坠打散 → 回托盘 → 延迟结算层（PASS）
- `tests/test_tree.gd`：双尾分叉的两个尾巴槽、子树负载、断链裁剪（PASS）
- `tests/test_fork_flow.gd`：场景层验证双尾落位后长出左右尾巴（PASS）

## 已知简化（相对于 GDD）

- 只支持单链，分叉/多链按 #6 边界留给 v2；
- 猴按圆形色块占位，无动画；
- 超重不再在提交时被拒绝：挂上后整链立刻显示负载，超重节点在 0.4s 窗口内加速下移，窗口结束“手滑”断链；
- 断链动画是简化版：下坠 + 旋转 + 漂移 + 落水淡出，没有水花粒子与音效；
- 判胜 = 提交满槽，暂未接 `#11` 的星数（切片不验星）。

## Findings

（跑过之后再填；结论写 REPORT.md）
