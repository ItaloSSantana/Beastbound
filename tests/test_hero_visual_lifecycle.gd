extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("run_test")

func run_test() -> void:
	var shell := (load("res://Main.tscn") as PackedScene).instantiate()
	root.add_child(shell)
	current_scene = shell
	await process_frame
	var manager := root.get_node("GameManager")
	manager.call("set_paused", true)
	var adventure: Node = shell.get("screen")
	var journey := adventure.get_node("CombatRuntime/JourneyController")
	var ui := adventure.get_node("CombatRuntime/CombatUI")
	var ids: Array = manager.call("get_active_team_ids")
	var first := ui.call("get_actor_root", ids[0]) as Control
	var initial := first.position
	for cycle in range(35):
		journey.call("set_paused", false)
		journey.call("_process", 5.0)
		journey.call("begin_encounter", [&"slime", &"mushroom"])
		journey.call("enter_combat")
		journey.call("play_victory_exit")
		journey.call("resume_walking")
		journey.call("start_journey", ids)
	var area := adventure.get_node("Combate") as Control
	for hero_id in ids:
		var actor := ui.call("get_actor_root", hero_id) as Control
		var sprite := ui.call("get_actor_sprite", hero_id) as Control
		var status := actor.get_node("Status") as Control
		var ok := actor.is_visible_in_tree() and sprite.is_visible_in_tree() and status.is_visible_in_tree()
		ok = ok and actor.position.x < area.size.x and actor.position.x >= 0.0
		ok = ok and actor.modulate.a > 0.9 and sprite.modulate.a > 0.9 and status.modulate.a > 0.9
		ok = ok and actor.self_modulate.a > 0.9 and sprite.self_modulate.a > 0.9 and status.self_modulate.a > 0.9
		ok = ok and actor.position.y >= 0.0 and actor.position.y < area.size.y
		ok = ok and actor.scale.length() > 1.0 and sprite.scale.length() > 1.0
		print("%s hero=%s initial=%s current=%s" % ["PASS" if ok else "FAIL", hero_id, initial, actor.position])
		if not ok:
			failures += 1
	quit(1 if failures else 0)
