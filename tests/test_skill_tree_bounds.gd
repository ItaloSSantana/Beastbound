extends SceneTree

var failures := 0
func _initialize() -> void:
	call_deferred("run_test")

func check(ok: bool, message: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", message])
	if not ok:
		failures += 1

func run_test() -> void:
	var preview := (load("res://skill_tree_ui/skill_tree_preview.tscn") as PackedScene).instantiate()
	root.add_child(preview)
	current_scene = preview
	await process_frame
	await process_frame
	var actions := preview.get_node("Interactions")
	for state in [0, 3, 11]:
		preview.set("estado", state)
		await process_frame
		await process_frame
		var bounds: Rect2 = actions.get("content_bounds")
		var window: Control = actions.get("map_window")
		var base: Vector2 = actions.get("chart_base_position")
		check(bounds.size.x > 0 and bounds.size.y > 0, "área útil calculada — estado %d" % state)
		for level in [1.0, 2.2]:
			var lo: Vector2 = actions.call("_bounded_position", Vector2(-100000, -100000), level)
			var hi: Vector2 = actions.call("_bounded_position", Vector2(100000, 100000), level)
			for axis in 2:
				var margin: float = window.size[axis] * 0.04
				var start: float = bounds.position[axis] * level
				var end: float = bounds.end[axis] * level
				var fits := end - start <= window.size[axis]
				if fits:
					check(is_equal_approx(lo[axis], hi[axis]) and absf((start + end) * 0.5 + base[axis] + lo[axis] - window.size[axis] * 0.5) < 0.1, "eixo %d centralizado — zoom %.1f estado %d" % [axis, level, state])
				else:
					check(absf(start + base[axis] + hi[axis] - margin) < 0.1 and absf(end + base[axis] + lo[axis] - (window.size[axis] - margin)) < 0.1, "extremos acessíveis no eixo %d — zoom %.1f estado %d" % [axis, level, state])
			var all_nodes_accessible := true
			for node: Control in actions.get("interactive_nodes").values():
				var center := node.position + node.size * 0.5
				for axis in 2:
					var min_view: float = center[axis] * level + base[axis] + lo[axis]
					var max_view: float = center[axis] * level + base[axis] + hi[axis]
					all_nodes_accessible = all_nodes_accessible and min_view <= window.size[axis] and max_view >= 0.0
			check(all_nodes_accessible, "todos os nós alcançáveis — zoom %.1f estado %d" % [level, state])
		actions.call("change_zoom", 2.2, actions.call("_map_center"))
		actions.set("chart_position", Vector2(-100000, 100000))
		actions.call("_apply_transform")
		actions.call("change_zoom", 1.0, actions.call("_map_center"))
		var now: Vector2 = actions.get("chart_position")
		var valid: Vector2 = actions.call("_bounded_position", now, 1.0)
		check(now.is_equal_approx(valid), "reduzir zoom reajusta limites — estado %d" % state)
		actions.call("center_map")
		await create_timer(0.25).timeout
		var expected: Vector2 = actions.call("_bounded_position", Vector2.ZERO, 1.0)
		check((actions.get("chart_position") as Vector2).is_equal_approx(expected) and is_equal_approx(actions.get("zoom"), 1.0), "centralização retorna ao enquadramento — estado %d" % state)
	quit(1 if failures else 0)
