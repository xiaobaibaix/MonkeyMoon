# VERTICAL SLICE - NOT FOR PRODUCTION
# Validation Question: 多个猴子同时越过临界时，断链事件序列与剩余状态是否自洽（不该出现“掉下去的又回来”）。
# Date: 2026-12-11
extends SceneTree

var events: Array[String] = []


func _initialize() -> void:
	_run()


func _run() -> void:
	var st := ChainState.new()
	st.setup([250.0, 250.0, 250.0, 250.0], 4)
	st.break_happened.connect(func(i, r): events.append("break@%d n=%d" % [i, r.size()]))
	st.lost.connect(func(): events.append("lost"))
	st.won.connect(func(): events.append("won"))
	for spec in [["normal", 0], ["normal", 0], ["normal", 0], ["fat", 0]]:
		var err: String = st.try_place(spec[0], false, spec[1], 250.0)
		events.append("place %s -> %s" % [spec[0], err])
		for _k in range(4):
			st.tick(0.2)
	for _k in range(10):
		st.tick(0.2)
	for e in events:
		print("EV ", e)
	print("chain=", st.chain.size())
	print("MULTI TRACE DONE")
	quit(0)
