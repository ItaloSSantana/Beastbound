extends SceneTree

var _unit_ids: Dictionary = {}
var _status_ids: Dictionary = {}
var _shell: Node
var _seen_nodes: Dictionary = {}
var _start_usec := 0
var _next_usec := 0

func _initialize() -> void:
	call_deferred("_start")

func _start() -> void:
	await process_frame
	_shell = load("res://Main.tscn").instantiate()
	root.add_child(_shell)
	var game = root.get_node("GameManager")
	game.unit_updated.connect(_on_unit)
	game.call("set_repeat_enabled", true)
	if not bool(game.call("start_phase", &"1-1", &"normal", true)):
		quit(1)
		return
	_start_usec = Time.get_ticks_usec()
	_next_usec = _start_usec + 30000000
	process_frame.connect(_sample)

func _on_unit(unit: CombatantData) -> void:
	if unit == null:
		return
	_unit_ids[unit.get_instance_id()] = true
	_status_ids[unit.status_effects.get_instance_id()] = true

func _alive(ids: Dictionary) -> int:
	var count := 0
	for id in ids:
		if is_instance_id_valid(int(id)):
			count += 1
	return count

func _scan(node: Node, counts: Dictionary) -> void:
	var category := "other"
	var name_lower := String(node.name).to_lower()
	if node is Timer:
		category = "timers"
	elif "projectile" in name_lower or "arrow" in name_lower:
		category = "projectiles"
	elif "damage" in name_lower or "floating" in name_lower:
		category = "damage_indicators"
	elif "effect" in name_lower or "vfx" in name_lower:
		category = "effects"
	elif "enemy" in name_lower:
		category = "enemy_nodes"
	counts[category] = int(counts.get(category, 0)) + 1
	_seen_nodes[node.get_instance_id()] = true
	for child in node.get_children():
		_scan(child, counts)

func _sample() -> void:
	var now := Time.get_ticks_usec()
	if now < _next_usec:
		return
	var counts := {}
	_scan(root, counts)
	print("OBJECT_PROBE ", JSON.stringify({
		"node_categories": counts,
		"seen_nodes": _seen_nodes.size(),
		"alive_seen_nodes": _alive(_seen_nodes),
		"orphan_nodes": Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),
		"tweens": get_processed_tweens().size(),
		"seconds": (now - _start_usec) / 1000000.0,
		"units_seen": _unit_ids.size(), "units_alive": _alive(_unit_ids),
		"statuses_seen": _status_ids.size(), "statuses_alive": _alive(_status_ids),
		"objects": Performance.get_monitor(Performance.OBJECT_COUNT),
		"nodes": Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		"resources": Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)
	}))
	if _shell != null and now - _start_usec < 90000000:
		_shell.call("navigate", &"heroes" if int((now - _start_usec) / 30000000) % 2 == 1 else &"adventure")
	_next_usec += 30000000
	if now - _start_usec >= 90000000:
		_finish.call_deferred()

func _finish() -> void:
	root.get_node("GameManager").call("set_paused", true)
	_shell.queue_free()
	await create_timer(2.0).timeout
	var counts := {}
	_scan(root, counts)
	print("OBJECT_PROBE_UNLOADED ", JSON.stringify({
		"nodes": Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		"orphan_nodes": Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),
		"objects": Performance.get_monitor(Performance.OBJECT_COUNT),
		"resources": Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
		"units_alive": _alive(_unit_ids), "statuses_alive": _alive(_status_ids),
		"seen_nodes_alive": _alive(_seen_nodes),
		"tweens": get_processed_tweens().size(), "categories": counts
	}))
	quit()