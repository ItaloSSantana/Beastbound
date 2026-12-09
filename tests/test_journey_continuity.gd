extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("run_checks")

func check(ok: bool, label: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", label])
	if not ok:
		failures += 1

func run_checks() -> void:
	await process_frame
	var manager := root.get_node("GameManager")
	manager.call("set_paused", true)
	var scene := (load("res://Gameplay_Mobile_1080x1920.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	var ui := scene.get_node("CombatRuntime/CombatUI")
	var journey := scene.get_node("CombatRuntime/JourneyController")
	var hero := ui.call("get_actor_root", &"tigran") as Control
	var terrain := scene.get_node("Combate/background_decorations") as Control
	var forest := scene.get_node("Combate/background_forest") as Control
	# Deterministic setup of the last combat pose, without changing damage/rewards.
	manager.set("_hero_positions", {&"tigran": Vector2(750, 744), &"fyra": Vector2(181, 696)})
	manager.set("_combat_camera_offset", 54.0)
	manager.set("_journey_walk_progress", 2.0)
	manager.set("_journey_camera_travel", 0.0)
	manager.set("_journey_walk_mix", 0.0)
	manager.set("_battle_status", &"victory")
	journey.set("current_state", &"victory")
	journey.call("_sync_global_motion")
	var last_position := hero.position
	var sprite := ui.call("get_actor_sprite", &"tigran") as TextureRect
	var animated := sprite.get_node_or_null("HeroSpriteAnimation") as AnimatedSprite2D
	if animated != null:
		animated.call("advance", 0.25, &"walking", Vector2.ZERO)
		animated.call("advance", 0.0, &"victory", Vector2.ZERO)
	var last_terrain := terrain.position
	var last_forest := forest.position
	manager.call("_resume_journey_motion")
	manager.set("_battle_status", &"walking")
	journey.call("resume_walking")
	check(hero.position.is_equal_approx(last_position), "caminhada inicia exatamente no fim do ataque")
	check(terrain.position.is_equal_approx(last_terrain) and forest.position.is_equal_approx(last_forest), "sem salto no parallax ao retomar")
	manager.call("set_paused", false)
	manager.set_process(false)
	journey.set_process(false)
	var previous_feet: Vector2 = manager.call("get_hero_battle_position", &"tigran")
	var previous: Dictionary = manager.call("get_journey_motion")
	manager.call("_process", 0.1)
	journey.call("_process", 0.1)
	var feet: Vector2 = manager.call("get_hero_battle_position", &"tigran")
	var motion: Dictionary = manager.call("get_journey_motion")
	var world_delta := feet.x - previous_feet.x + float(motion["camera_travel"]) - float(previous["camera_travel"])
	check(world_delta >= -0.01 and float(motion["walk_progress"]) > float(previous["walk_progress"]), "herói avança no mundo mesmo com câmera reenquadrando")
	check(hero.position.distance_to(last_position) < 50.0, "sem teletransporte no primeiro passo")
	if animated != null:
		check(animated.animation == &"walk" and float(animated.get("_walk_time")) > 0.25, "ciclo de caminhada continua sem reiniciar")
	manager.call("set_paused", true)
	manager.call("_process", 0.2)
	journey.call("_process", 0.2)
	check(manager.call("get_journey_motion") == motion, "pausa congela caminhada global")
	manager.call("set_paused", false)
	manager.set("_battle_status", &"encounter")
	journey.call("begin_encounter", [])
	manager.call("_process", 0.52)
	journey.call("_process", 0.52)
	var before_combat := hero.position
	manager.call("_initialize_battlefield")
	manager.set("_battle_status", &"combat")
	journey.call("enter_combat")
	check(hero.position.is_equal_approx(before_combat), "próximo combate começa sem reset de posição")
	if animated != null:
		check(float(animated.get("_walk_time")) >= 0.25, "parada no encontro preserva ciclo de caminhada")
	manager.call("set_paused", true)
	print("Resumo continuidade: %d falha(s)" % failures)
	quit(1 if failures else 0)
