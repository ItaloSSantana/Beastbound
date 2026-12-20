extends SceneTree
## Graphical, real-time combat probe. Pass -- --seconds=300.
var _frame_times: PackedFloat64Array = []
var _last_usec := 0
var _started := 0
var _sample_at := 0
var _writes_start := 0
var _duration := 300
var _running := false
var _shell: Node

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--seconds="):
			_duration = clampi(int(arg.trim_prefix("--seconds=")), 5, 3600)
	call_deferred("_start")

func _start() -> void:
	await process_frame
	_shell = load("res://Main.tscn").instantiate()
	root.add_child(_shell)
	await process_frame
	var game = root.get_node("GameManager")
	game.call("set_repeat_enabled", true)
	var ok: bool = game.call("start_phase", &"1-1", &"normal", true)
	print("COMBAT_PROBE started=", ok, " duration_s=", _duration, " renderer=", RenderingServer.get_current_rendering_method())
	if not ok:
		quit(1)
		return
	_writes_start = int(root.get_node("SaveManager").get("successful_atomic_writes"))
	_started = Time.get_ticks_usec()
	_last_usec = _started
	_sample_at = _started + 30000000
	_running = true
	process_frame.connect(_on_frame)

func _counts(node: Node, counts: Dictionary) -> void:
	if node is Timer:
		counts["timers"] += 1
	for info in node.get_signal_list():
		counts["connections"] += node.get_signal_connection_list(info.name).size()
	for child in node.get_children():
		_counts(child, counts)

func _report(label: String, now: int) -> void:
	var sorted := _frame_times.duplicate()
	sorted.sort()
	var n := sorted.size()
	var elapsed := float(now - _started) / 1000000.0
	var p50 := sorted[int((n - 1) * 0.50)] if n > 0 else 0.0
	var p95 := sorted[int((n - 1) * 0.95)] if n > 0 else 0.0
	var p99 := sorted[int((n - 1) * 0.99)] if n > 0 else 0.0
	var counts := {"timers": 0, "connections": 0}
	_counts(root, counts)
	print("COMBAT_PROBE ", JSON.stringify({
		"label": label, "elapsed_s": elapsed, "frames": n,
		"fps_wall": float(n) / elapsed if elapsed > 0 else 0,
		"frame_ms_p50": p50, "frame_ms_p95": p95, "frame_ms_p99": p99,
		"process_ms": Performance.get_monitor(Performance.TIME_PROCESS) * 1000,
		"physics_ms": Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000,
		"memory_static": Performance.get_monitor(Performance.MEMORY_STATIC),
		"nodes": Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		"resources": Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
		"objects": Performance.get_monitor(Performance.OBJECT_COUNT),
		"timers": counts.timers, "connections": counts.connections,
		"tweens": get_processed_tweens().size(),
		"atomic_writes": int(root.get_node("SaveManager").get("successful_atomic_writes")) - _writes_start,
		"battle": str(root.get_node("GameManager").call("get_battle_status")),
		"wave": root.get_node("GameManager").call("get_current_wave")
	}))

func _on_frame() -> void:
	if not _running:
		return
	var now := Time.get_ticks_usec()
	_frame_times.append(float(now - _last_usec) / 1000.0)
	_last_usec = now
	if now >= _sample_at:
		_report("interval", now)
		_sample_at = now + 30000000
	if now - _started >= _duration * 1000000:
		_report("final", now)
		_running = false
		quit()
