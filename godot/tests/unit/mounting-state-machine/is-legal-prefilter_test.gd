extends GdUnitTestSuite
## Story 002 — is_legal 纯结构预筛（TR-mounting-fsm-008 / ADR-0003）。
## GDD: design/gdd/mounting-state-machine.md R2/R3 拒绝原因表 / R11a 与 §Formulas 的
## `is_legal(port, kind) = port.accepts(kind)`；`PortType.LIFT` 只接 `LIFT_REQUEST` 且不进链。
## 纯 RefCounted/Dictionary 夹具：无 Node、无时钟、无场景、无外部 IO。

const CHAIN_PORT_TYPES := ["HAND", "TAIL_A", "TAIL_B"]
const LIFT_PORT_TYPE := "LIFT"
const KINDS := ["normal", "longtail", "fat", "baby", "twintail", "spring"]
const LIFT_REQUEST := LevelGeometry.LIFT_REQUEST


## 离线 PortSpec 形状：只有 accepts(kind) 方法，没有字典字段。
class StubPortSpec:
	var port_type := "HAND"
	var calls: Array = []

	func _init(type_name: String) -> void:
		port_type = type_name

	func accepts(kind: Variant) -> bool:
		calls.append(kind)
		return LevelGeometry.port_accepts(port_type, kind)


class StubPoolState:
	var blocked: Dictionary = {}

	func blocked_by(node_id: String) -> Array:
		return blocked.get(node_id, [])


func _controller() -> MountingController:
	return MountingController.new()


## 运行时 Port 形状（同 LevelGeometry.ports_at 的记录）：type + accepts Callable。
## with_accepts=false 时省掉 Callable，验证按 type 的回退路径。
func _port(port_type: String, with_accepts: bool = true) -> Dictionary:
	var port := {
		"id": "mn:p1:%s" % port_type,
		"type": port_type,
		"owner_id": "mn:p1",
	}
	if with_accepts:
		port["accepts"] = LevelGeometry.accepts_for(port_type)
	return port


## 期望值：HAND/TAIL_A/TAIL_B 接任意 kind；LIFT 只接 LIFT_REQUEST；未知类型不接。
func _expected(port_type: String, kind: Variant) -> bool:
	if port_type in CHAIN_PORT_TYPES:
		return true
	if port_type == LIFT_PORT_TYPE:
		return String(kind) == LIFT_REQUEST
	return false


# ---------------------------------------------------------------------------
# AC 2: 六 kind × 端口类型 accepts 真值表；运行时 Port / 离线 PortSpec / Callable 同义
# ---------------------------------------------------------------------------

func test_kind_list_covers_the_six_catalog_kinds() -> void:
	var ids: Array = []
	for id in MonkeyCatalog.KIND_IDS:
		ids.append(String(id))
	assert_array(KINDS).is_equal(ids)
	assert_int(KINDS.size()).is_equal(6)


func test_truth_table_six_kinds_by_four_port_types_for_runtime_ports() -> void:
	var c := _controller()
	for port_type in CHAIN_PORT_TYPES + [LIFT_PORT_TYPE]:
		var port := _port(port_type)
		for kind in KINDS:
			assert_bool(c.is_legal(port, kind)).override_failure_message(
				"is_legal(%s, %s) 应为 %s" % [port_type, kind, str(_expected(port_type, kind))]
			).is_equal(_expected(port_type, kind))
		# LIFT_REQUEST 是 LIFT 端口接受的托举请求；链端口按 accepts 的「任意 kind」也接受它。
		assert_bool(c.is_legal(port, LIFT_REQUEST)).is_equal(_expected(port_type, LIFT_REQUEST))


func test_truth_table_holds_for_portspec_object_callable_and_type_fallback_shapes() -> void:
	var c := _controller()
	var all_kinds: Array = KINDS.duplicate()
	all_kinds.append(LIFT_REQUEST)
	for port_type in CHAIN_PORT_TYPES + [LIFT_PORT_TYPE]:
		var spec := StubPortSpec.new(port_type)
		var predicate := LevelGeometry.accepts_for(port_type)
		var type_only_port := _port(port_type, false)
		for kind in all_kinds:
			var expected := _expected(port_type, kind)
			assert_bool(c.is_legal(spec, kind)).is_equal(expected)
			assert_bool(c.is_legal(predicate, kind)).is_equal(expected)
			assert_bool(c.is_legal(type_only_port, kind)).is_equal(expected)
		# 离线 PortSpec 对象的 accepts(kind) 确实被逐次调用（没有走别的旁路）。
		assert_int(spec.calls.size()).is_equal(all_kinds.size())
		assert_array(spec.calls).is_equal(all_kinds)


func test_lift_port_accepts_only_lift_request_and_never_a_chain_kind() -> void:
	var c := _controller()
	var lift_port := _port(LIFT_PORT_TYPE)
	for kind in KINDS:
		assert_bool(c.is_legal(lift_port, kind)).is_false()
	assert_bool(c.is_legal(lift_port, LIFT_REQUEST)).is_true()

	# 守卫：LevelGeometry.is_legal 是「链合法」预筛，把 LIFT 一律拒掉；
	# 本 story 的 is_legal 必须保持托举请求语义，不能委托给它。
	assert_bool(LevelGeometry.is_legal(lift_port, LIFT_REQUEST)).is_false()
	assert_bool(LevelGeometry.is_legal(lift_port, "normal")).is_false()
	assert_bool(c.is_legal(_port("HAND"), LIFT_REQUEST)).is_true()


func test_unknown_port_type_and_malformed_ports_accept_nothing() -> void:
	var c := _controller()
	# 未知端口类型：任何 kind 都不接（含 LIFT_REQUEST）。
	for port in [
		_port("UNKNOWN"),
		_port("UNKNOWN", false),
		StubPortSpec.new("UNKNOWN"),
		LevelGeometry.accepts_for("UNKNOWN"),
	]:
		for kind in KINDS + [LIFT_REQUEST]:
			assert_bool(c.is_legal(port, kind)).is_false()

	# 空 / null / 无 accepts 的对象 / 无效 Callable / 非端口值：一律 false。
	assert_bool(c.is_legal({}, "normal")).is_false()
	assert_bool(c.is_legal(null, "normal")).is_false()
	assert_bool(c.is_legal(RefCounted.new(), "normal")).is_false()
	assert_bool(c.is_legal(Callable(), "normal")).is_false()
	assert_bool(c.is_legal(123, "normal")).is_false()
	assert_bool(c.is_legal("HAND", "normal")).is_false()

	# Dictionary 的 accepts 不是有效 Callable 时，按 type 回退（与 LevelGeometry.accepts 一致）。
	var broken_accepts := _port("HAND", false)
	broken_accepts["accepts"] = Callable()
	assert_bool(c.is_legal(broken_accepts, "normal")).is_true()


# ---------------------------------------------------------------------------
# AC 3: 占用 / 父已满 / 父未挂载 / 会成环 / 冻结 都不影响 is_legal
# ---------------------------------------------------------------------------

func test_is_legal_ignores_occupancy_capacity_parent_state_cycle_and_frozen() -> void:
	var c := _controller()
	var max_children := MonkeyCatalog.max_children("normal")
	assert_int(max_children).is_greater(0)

	# 父已满 + 端口已被占用：P 的 HAND 端口上挂满 max_children 个下家，第一个关节占用该端口。
	var parent_port := _port("HAND")
	parent_port["id"] = "mn:P:HAND"
	parent_port["owner_id"] = "mn:P"
	c.add_node("P", "normal", false, false, "MOUNTED")
	var first_joint: Dictionary = {}
	for i in range(max_children):
		var child_id := "C%d" % i
		c.add_node(child_id, "normal", false, false, "PRE_PLACED")
		var joint := c.add_joint("j%d" % i, "P", child_id, "", "STABLE")
		if i == 0:
			first_joint = joint
	first_joint["parent_port_id"] = "mn:P:HAND"
	assert_int(c.child_count("P")).is_equal(max_children)
	assert_bool(c.locked("P")).is_true()
	assert_str(first_joint["parent_port_id"]).is_equal("mn:P:HAND")

	# 父未挂载（UNPLACED）。
	c.add_node("U", "normal", false, false, "UNPLACED")
	var unmounted_port := _port("TAIL_A")
	unmounted_port["owner_id"] = "mn:U"

	# 会成环：C0 已挂在 P 下，把 C0 的端口给 P 的 kind 用会成环（is_legal 只拿到 port/kind）。
	var cycle_port := _port("HAND")
	cycle_port["owner_id"] = "mn:C0"
	c.add_node("X", "baby", false, false, "PRE_PLACED")

	# 冻结（四 flag 全开）+ 风关/版本变化。
	c.terminal_won = true
	c.break_pending = true
	c.timeout_closed = true
	c.set_input_locked(true)
	c.wind_active = true
	c.chain_version = 7
	assert_bool(c.frozen).is_true()

	# 尽管父满、端口占用、父未挂载、会成环、已冻结：is_legal 仍只按 accepts 返回。
	for port in [parent_port, unmounted_port, cycle_port]:
		for kind in KINDS:
			assert_bool(c.is_legal(port, kind)).is_true()
		assert_bool(c.is_legal(port, LIFT_REQUEST)).is_true()

	# 同一状态下 LIFT 端口仍然只接托举请求。
	var lift_port := _port(LIFT_PORT_TYPE)
	for kind in KINDS:
		assert_bool(c.is_legal(lift_port, kind)).is_false()
	assert_bool(c.is_legal(lift_port, LIFT_REQUEST)).is_true()

	# 与 can_pick 的职责分工：is_legal 不因这些状态变化，can_pick 才会（只读对照）。
	assert_bool(c.can_pick("X")).is_false()  # frozen


func test_is_legal_ignores_blocked_by_from_pool_state() -> void:
	var c := _controller()
	c.add_node("A", "normal")
	c.add_node("B", "normal")
	var pool := StubPoolState.new()
	pool.blocked = {"A": ["B"]}
	c.pool_state = pool
	assert_array(c.blocked_by("A")).is_equal(["B"])
	assert_bool(c.can_pick("A")).is_false()
	# 被压住只影响 can_pick，不影响端口结构预筛。
	for port_type in CHAIN_PORT_TYPES:
		for kind in KINDS:
			assert_bool(c.is_legal(_port(port_type), kind)).is_true()
	assert_bool(c.is_legal(_port(LIFT_PORT_TYPE), "normal")).is_false()
	assert_bool(c.is_legal(_port(LIFT_PORT_TYPE), LIFT_REQUEST)).is_true()


# ---------------------------------------------------------------------------
# AC 3: 调用前后状态快照相同（无写入）
# ---------------------------------------------------------------------------

func _snapshot(c: MountingController) -> Dictionary:
	return {
		"nodes": c.chain.nodes.duplicate(true),
		"joints": c.chain.joints.duplicate(true),
		"chain_version": c.chain_version,
		"wind_active": c.wind_active,
		"terminal_won": c.terminal_won,
		"break_pending": c.break_pending,
		"timeout_closed": c.timeout_closed,
		"input_locked": c.input_locked,
		"last_win": c.last_win,
		"used": c.used,
		"decoy_used": c.decoy_used,
		"pool_state": c.pool_state,
	}


func test_is_legal_writes_nothing_to_the_chain_or_controller() -> void:
	var c := _controller()
	c.add_node("P", "normal", false, false, "MOUNTED")
	c.add_node("C", "baby", false, false, "PRE_PLACED")
	c.add_node("U", "longtail")
	c.add_joint("j", "P", "C", "S", "STABLE")
	var pool := StubPoolState.new()
	pool.blocked = {"U": ["C"]}
	c.pool_state = pool
	var before := _snapshot(c)

	# 把每种 port 形状 × 每种 kind 都调一遍（含拒绝与接受两类结果）。
	var ports: Array = []
	for port_type in CHAIN_PORT_TYPES + [LIFT_PORT_TYPE, "UNKNOWN"]:
		ports.append(_port(port_type))
		ports.append(_port(port_type, false))
		ports.append(StubPortSpec.new(port_type))
		ports.append(LevelGeometry.accepts_for(port_type))
	ports.append({})
	ports.append(null)
	for port in ports:
		for kind in KINDS + [LIFT_REQUEST, ""]:
			c.is_legal(port, kind)

	var after := _snapshot(c)
	assert_dict(after).is_equal(before)
	# 冗余但直白的断言：没有新建/删除任何记录，四 flag 与计数原样。
	assert_int(c.chain.nodes.size()).is_equal(3)
	assert_int(c.chain.joints.size()).is_equal(1)
	assert_int(c.child_count("P")).is_equal(1)
	assert_bool(c.frozen).is_false()
	assert_int(c.used).is_equal(0)
	assert_int(c.decoy_used).is_equal(0)
	assert_int(c.chain_version).is_equal(0)
