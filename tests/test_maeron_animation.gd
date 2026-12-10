extends SceneTree

const Visuals = preload("res://scripts/heroes/hero_visuals.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("run_checks")

func check(value: bool, message: String) -> void:
	print("%s %s" % ["PASS" if value else "FAIL", message])
	if not value:
		failures += 1

func run_checks() -> void:
	var profile := CharacterCatalog.create_profile(&"tigran")
	check(profile.display_name == "Maeron" and profile.hero_class == "Cavaleiro", "identidade atualizada")
	check(profile.max_hp == 960 and profile.attack == 130 and profile.defense == 48 and is_equal_approx(profile.attack_speed, 0.95), "balanceamento preservado")
	var sprite := TextureRect.new()
	sprite.size = Vector2(186, 186)
	sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	root.add_child(sprite)
	Visuals.configure(sprite, &"tigran")
	var animated := Visuals.animation(sprite)
	check(animated != null, "assets Maeron instalados e importados")
	if animated == null:
		quit(1)
		return
	check(animated.sprite_frames.get_frame_count(&"walk") == 16 and animated.sprite_frames.get_frame_count(&"attack") == 16, "16 quadros por sequência")
	check(animated.sprite_frames.get_animation_loop(&"walk") and not animated.sprite_frames.get_animation_loop(&"attack"), "loop apenas caminhada")
	animated.call("advance", 0.25, &"walking", Vector2.ZERO)
	check(animated.animation == &"walk" and animated.frame == 3, "caminhada a 12 FPS")
	animated.call("advance", 0.1, &"combat", Vector2(1.0, 0.2))
	check(animated.animation == &"attack" and animated.frame < 7, "antecipação antes do dano")
	animated.call("impact", 1.0)
	check(animated.frame == 7, "quadro de impacto")
	animated.call("advance", 0.7, &"victory", Vector2.ZERO)
	check(animated.animation == &"idle", "recuperação sem loop")
	animated.call("set_alive", false)
	animated.call("advance", 0.2, &"walking", Vector2.ZERO)
	check(animated.animation == &"idle", "derrotado não caminha")
	Visuals.configure(sprite, &"slime")
	check(Visuals.animation(sprite) == null and sprite.texture != null, "troca de herói remove animação")
	sprite.queue_free()
	quit(1 if failures else 0)
