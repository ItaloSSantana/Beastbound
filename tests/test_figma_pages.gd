extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _run() -> void:
	preload("res://tests/navigation_fixture.gd").prepare(self)
	var shell := (load("res://Main.tscn") as PackedScene).instantiate()
	root.add_child(shell)
	current_scene = shell
	await process_frame
	for route in [&"equipment", &"missions", &"heroes", &"map"]:
		shell.call("navigate", route)
		await process_frame
		var screen: Control = shell.get("screen")
		var page := screen.get_node_or_null("FigmaPage")
		check(page != null, "Missing Figma page: %s" % route)
		if page == null:
			continue
		check(page.get("controller") != null, "Missing controller: %s" % route)
		match route:
			&"equipment":
				page.call("_filter_inventory", "materials")
				check(page.get("controller").call("get_active_filter") == "materials", "Inventory filter")
			&"missions":
				page.call("_mission_category", "weekly")
				check(screen.get("category") == "weekly", "Mission category")
			&"heroes":
				page.call("_choose_hero", 1)
				check(page.get("_hero_index") == 1, "Hero selection")
			&"map":
				page.call("_map_chapter", 2)
				check(page.get("controller").get("_selected_chapter_id") == 2, "Chapter selection")
	await process_frame
	print("Figma page failures: ", failures)
	quit(1 if failures else 0)
