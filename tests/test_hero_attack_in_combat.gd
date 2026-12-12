extends SceneTree

const Visuals = preload("res://scripts/heroes/hero_visuals.gd")
var hero_ids: Array[StringName] = []
var impact_frames: Dictionary = {}

func secondary_hero_id() -> StringName:
	return &"niko"

func secondary_impact_frame() -> int:
	return 5
var failures := 0
var sprites: Dictionary = {}
var windup_seen: Dictionary = {}
var impact_seen: Dictionary = {}
var recovery_seen: Dictionary = {}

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
	manager.call("set_paused", false)
	manager.call("set_repeat_enabled", false)
	progression.call("reset_session")
	for profile in roster.call("get_roster"):
		profile.is_unlocked = StringName(profile.id) in [&"tigran", &"fyra"]
	roster.set("_team_ids", [&"tigran", &"fyra"] as Array[StringName])
	roster.set("_pending_recruits", [] as Array[StringName])
	# Combat regression fixtures must satisfy the same recruitment catalog as
	# player accounts instead of relying on the removed temporary unlock-all.
	var requirement: Dictionary = roster.call("get_recruitment_requirement", secondary_hero_id())
	var required_phase := StringName(requirement.get("phase_id", &""))
	if not required_phase.is_empty():
		var parts := String(required_phase).split("-")
		var last_phase := int(parts[1]) if parts.size() == 2 else 1
		for phase_number in range(1, last_phase + 1):
			var phase_id := StringName("%s-%d" % [parts[0], phase_number])
			if not progression.call("is_phase_completed", &"normal", phase_id):
				progression.call("complete_phase", phase_id, &"normal")
	roster.call("remove_from_team", &"fyra")
	var secondary := secondary_hero_id()
	hero_ids = [&"tigran", secondary]
	impact_frames = {&"tigran": 7}
	impact_frames[secondary] = secondary_impact_frame()
	check(bool(roster.call("add_to_team", secondary)), "%s na equipe com Maeron" % secondary)
	var scene := (load("res://Gameplay_Mobile_1080x1920.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	var ui := scene.get_node("CombatRuntime/CombatUI")
	for hero_id in hero_ids:
		var sprite := ui.call("get_actor_sprite", hero_id) as TextureRect
		var animated := Visuals.animation(sprite)
		var installed := animated != null and animated.sprite_frames.has_animation(&"attack")
		check(installed, "%s: atlas de ataque carregado na Aventura" % hero_id)
		if installed:
			sprites[hero_id] = animated
			check(animated.sprite_frames.get_frame_count(&"attack") == 16, "%s: 16 quadros" % hero_id)
	if sprites.size() != hero_ids.size():
		quit(1)
		return
	# The presenter connected first, so this observer sees the actual impact pose.
	manager.connect("attack_resolved", Callable(self, "_on_attack_resolved"))
	var deadline := Time.get_ticks_msec() + 10000
	while Time.get_ticks_msec() < deadline:
		for hero_id in hero_ids:
			var animated := sprites[hero_id] as AnimatedSprite2D
			if animated.animation != &"attack":
				continue
			var impact_index := int(impact_frames[hero_id])
			if animated.frame < impact_index and StringName(manager.call("get_battle_status")) == &"combat":
				windup_seen[hero_id] = true
			if impact_seen.has(hero_id) and animated.frame > impact_index:
				recovery_seen[hero_id] = true
		if windup_seen.size() == 2 and impact_seen.size() == 2 and recovery_seen.size() == 2:
			break
		await process_frame
	for hero_id in hero_ids:
		check(windup_seen.has(hero_id), "%s: preparação visível antes do dano" % hero_id)
		check(impact_seen.has(hero_id), "%s: quadro de impacto no evento real de dano" % hero_id)
		check(recovery_seen.has(hero_id), "%s: recuperação avança após impacto" % hero_id)
	manager.call("set_paused", true)
	print("Resumo ataques em combate: %d falha(s)" % failures)
	quit(1 if failures else 0)

func _on_attack_resolved(attacker_id: StringName, _target_id: StringName, damage: int, _defeated: bool) -> void:
	if not sprites.has(attacker_id):
		return
	var animated := sprites[attacker_id] as AnimatedSprite2D
	if damage > 0 and animated.animation == &"attack" and animated.frame == int(impact_frames[attacker_id]):
		impact_seen[attacker_id] = true
