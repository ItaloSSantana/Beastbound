extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _count_nodes(node: Node, counts: Dictionary) -> void:
	if node is Timer:
		counts["timers"] += 1
	for signal_info in node.get_signal_list():
		counts["connections"] += node.get_signal_connection_list(signal_info.name).size()
	for child in node.get_children():
		_count_nodes(child, counts)

func _sample(label: String) -> void:
	var counts := {"timers": 0, "connections": 0}
	_count_nodes(root, counts)
	var saves = root.get_node_or_null("SaveManager")
	print("PROBE ", label, " timers=", counts.timers, " connections=", counts.connections,
		" tweens=", get_processed_tweens().size(), " writes=", saves.get("successful_atomic_writes") if saves != null else -1)
	print("PROBE ", label, " nodes=", Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		" resources=", Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
		" memory=", Performance.get_monitor(Performance.MEMORY_STATIC))

func _run() -> void:
	await process_frame
	var start := Time.get_ticks_usec()
	var shell = load("res://Main.tscn").instantiate()
	root.add_child(shell)
	await process_frame
	print("PROBE shell_load_ms=", (Time.get_ticks_usec() - start) / 1000.0)
	_sample("initial")
	start = Time.get_ticks_usec()
	for i in range(30):
		shell.navigate(&"heroes" if i % 3 == 0 else (&"equipment" if i % 3 == 1 else &"adventure"))
		await process_frame
	print("PROBE navigation_30_ms=", (Time.get_ticks_usec() - start) / 1000.0)
	_sample("after_navigation")
	start = Time.get_ticks_usec()
	for i in range(1800):
		await process_frame
	print("PROBE frames=1800 elapsed_ms=", (Time.get_ticks_usec() - start) / 1000.0)
	_sample("after_frames")
	shell.queue_free()
	quit()
