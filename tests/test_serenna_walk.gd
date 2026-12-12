extends SceneTree

const Visuals = preload("res://scripts/heroes/hero_visuals.gd")
const Layout = preload("res://scripts/combat/battlefield_layout.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("run_checks")

func check(ok: bool, message: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", message])
	if not ok:
		failures += 1

func run_checks() -> void:
	await process_frame
	var roster := root.get_node("HeroRoster")
	var manager := root.get_node("GameManager")
	var progression := root.get_node("MapProgression")
	progression.call("reset_session")
	for profile_variant in roster.call("get_roster"):
		var roster_profile := profile_variant as HeroProfile
		roster_profile.is_unlocked = roster_profile.id in [&"tigran", &"fyra"]
	roster.set("_team_ids", [&"tigran", &"fyra"] as Array[StringName])
	roster.set("_pending_recruits", [] as Array[StringName])
	for phase_id in [&"1-1", &"1-2", &"1-3"]:
		progression.call("complete_phase", phase_id, &"normal")
	var profile := CharacterCatalog.create_profile(&"luma")
	check(profile.display_name == "Serenna" and profile.hero_class == "Druida", "identidade da Serenna")
	check(profile.max_hp == 720 and profile.attack == 126 and profile.defense == 31 and is_equal_approx(profile.attack_speed, 1.05), "atributos preservados")
	check(not Layout.is_melee(&"luma"), "mantém combate à distância")
	roster.call("remove_from_team", &"fyra")
	check(bool(roster.call("add_to_team", &"luma")), "Serenna selecionada na equipe")
	manager.call("set_paused", false)
	var scene := (load("res://Gameplay_Mobile_1080x1920.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	var ui := scene.get_node("CombatRuntime/CombatUI")
	var sprite := ui.call("get_actor_sprite", &"luma") as TextureRect
	var animated := Visuals.animation(sprite)
	check(animated != null, "atlas de caminhada carregado na Aventura")
	check(Visuals.portrait(&"luma").resource_path.ends_with("/serenna/portrait.webp"), "retrato instalado")
	if animated == null:
		quit(1)
		return
	var frames := animated.sprite_frames
	check(frames.get_frame_count(&"walk") == 16 and frames.get_animation_loop(&"walk") and is_equal_approx(frames.get_animation_speed(&"walk"), 12.0), "16 quadros em loop a 12 FPS")
	check(not frames.has_animation(&"attack"), "ataque próprio não integrado")
	var last := frames.get_frame_texture(&"walk", 15) as AtlasTexture
	check(last != null and last.region == Rect2(942, 942, 314, 314) and last.atlas.get_size() == Vector2(1256, 1256), "atlas e última célula corretos")
	check(animated.offset == Vector2(-170, -287), "âncora fixa")
	var deadline := Time.get_ticks_msec() + 2000
	var seen := false
	while Time.get_ticks_msec() < deadline:
		if animated.animation == &"walk" and animated.frame > 0:
			seen = true
			break
		await process_frame
	check(seen, "caminhada avança na cena real")
	manager.call("set_paused", true)
	var frozen := animated.frame
	await create_timer(0.15).timeout
	check(animated.frame == frozen, "pausa congela animação")
	animated.call("reset_pose")
	animated.call("advance", 15.01 / 12.0, &"walking", Vector2.ZERO)
	check(animated.frame == 15, "último quadro válido")
	animated.call("advance", 1.0 / 12.0, &"walking", Vector2.ZERO)
	check(animated.frame == 0, "loop retorna ao início")
	print("Resumo Serenna: %d falha(s)" % failures)
	quit(1 if failures else 0)
