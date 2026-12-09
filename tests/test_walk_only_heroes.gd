extends SceneTree

const Visuals = preload("res://scripts/heroes/hero_visuals.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("run_checks")

func check(ok: bool, message: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", message])
	if not ok:
		failures += 1

func run_checks() -> void:
	var sprite := TextureRect.new()
	sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sprite.size = Vector2(186, 186)
	root.add_child(sprite)
	for config in [
		{"id": &"fyra", "name": "Nyrelle", "count": 16, "hp": 780, "attack": 142, "defense": 34, "speed": 1.15},
		{"id": &"brutus", "name": "Bramor", "count": 10, "hp": 1200, "attack": 96, "defense": 64, "speed": 0.72},
	]:
		var hero_id := StringName(config["id"])
		var count := int(config["count"])
		var profile := CharacterCatalog.create_profile(hero_id)
		check(profile.display_name == config["name"], "nome atualizado: %s" % hero_id)
		check(profile.max_hp == config["hp"] and profile.attack == config["attack"] and profile.defense == config["defense"] and is_equal_approx(profile.attack_speed, float(config["speed"])), "atributos preservados")
		check(Visuals.portrait(hero_id).resource_path.ends_with("/portrait.webp"), "retrato instalado")
		Visuals.configure(sprite, hero_id)
		var animated := Visuals.animation(sprite)
		check(animated != null, "atlas importado: %s" % hero_id)
		if animated == null:
			continue
		check(sprite.texture == null and animated.sprite_frames.get_frame_count(&"walk") == count, "quadros corretos, sem células vazias")
		check(animated.sprite_frames.get_animation_loop(&"walk") and is_equal_approx(animated.sprite_frames.get_animation_speed(&"walk"), 12.0), "loop a 12 FPS")
		check(not animated.sprite_frames.has_animation(&"attack"), "sem atlas de ataque fictício")
		animated.call("advance", 0.25, &"walking", Vector2.ZERO)
		check(animated.animation == &"walk" and animated.frame == 3, "avanço de três quadros")
		animated.call("advance", float(count - 3) / 12.0 + 0.001, &"walking", Vector2.ZERO)
		check(animated.frame == 0, "retorno ao primeiro quadro")
		animated.call("advance", 0.1, &"combat", Vector2(1.0, 0.2))
		animated.call("impact", 1.0)
		check(animated.animation == &"idle", "ataque sem sprites mantém pose")
		animated.call("set_alive", false)
		animated.call("advance", 0.25, &"walking", Vector2.ZERO)
		check(animated.animation == &"idle", "derrotado não caminha")
	Visuals.configure(sprite, &"luma")
	check(Visuals.animation(sprite) == null and sprite.texture != null, "troca remove animação anterior")
	sprite.queue_free()
	quit(1 if failures else 0)
