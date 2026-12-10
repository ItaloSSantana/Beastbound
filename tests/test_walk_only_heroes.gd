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
		{"id": &"niko", "name": "Dastan", "count": 13, "hp": 840, "attack": 116, "defense": 39, "speed": 0.9},
		{"id": &"luma", "name": "Serenna", "count": 16, "hp": 720, "attack": 126, "defense": 31, "speed": 1.05},
	]:
		var hero_id := StringName(config["id"])
		var count := int(config["count"])
		var profile := CharacterCatalog.create_profile(hero_id)
		check(profile.display_name == config["name"], "nome atualizado: %s" % hero_id)
		if hero_id == &"niko":
			check(profile.hero_class == "Assassino", "classe Dastan")
		check(profile.max_hp == config["hp"] and profile.attack == config["attack"] and profile.defense == config["defense"] and is_equal_approx(profile.attack_speed, float(config["speed"])), "atributos preservados")
		check(Visuals.portrait(hero_id).resource_path.ends_with("/portrait.webp"), "retrato instalado")
		Visuals.configure(sprite, hero_id)
		var animated := Visuals.animation(sprite)
		check(animated != null, "atlas importado: %s" % hero_id)
		if animated == null:
			continue
		check(sprite.texture == null and animated.sprite_frames.get_frame_count(&"walk") == count, "quadros corretos, sem células vazias")
		check(animated.sprite_frames.get_animation_loop(&"walk") and is_equal_approx(animated.sprite_frames.get_animation_speed(&"walk"), 12.0), "loop a 12 FPS")
		if hero_id == &"fyra":
			check(animated.sprite_frames.has_animation(&"attack"), "Nyrelle: atlas de ataque instalado")
			check(animated.sprite_frames.get_frame_count(&"attack") == 16, "Nyrelle: 16 quadros de ataque")
		if hero_id == &"luma":
			check(not animated.sprite_frames.has_animation(&"attack"), "sem atlas de ataque fictício")
		if hero_id == &"luma":
			check(profile.hero_class == "Druida", "classe Serenna")
			var last := animated.sprite_frames.get_frame_texture(&"walk", 15) as AtlasTexture
			check(last != null and last.region == Rect2(942, 942, 314, 314), "Serenna: última célula da caminhada")
			check(animated.offset == Vector2(-170, -287), "Serenna: âncora fixa dos pés")
		if hero_id == &"brutus":
			check(animated.sprite_frames.has_animation(&"attack"), "Bramor: atlas de ataque instalado")
			if animated.sprite_frames.has_animation(&"attack"):
				check(animated.sprite_frames.get_frame_count(&"attack") == 16, "Bramor: 16 quadros de ataque")
				check(not animated.sprite_frames.get_animation_loop(&"attack") and is_equal_approx(animated.sprite_frames.get_animation_speed(&"attack"), 12.0), "Bramor: ataque sem loop a 12 FPS nominal")
				var shield_last := animated.sprite_frames.get_frame_texture(&"attack", 15) as AtlasTexture
				check(shield_last != null and shield_last.region == Rect2(768, 768, 256, 256), "Bramor: última célula do ataque")
			check(animated.offset == Vector2(-128, -194), "Bramor: âncora fixa dos pés")
		if hero_id == &"niko":
			check(animated.sprite_frames.has_animation(&"attack"), "Dastan: atlas de ataque instalado")
			if animated.sprite_frames.has_animation(&"attack"):
				check(animated.sprite_frames.get_frame_count(&"attack") == 16, "Dastan: 16 quadros de ataque")
				check(not animated.sprite_frames.get_animation_loop(&"attack") and is_equal_approx(animated.sprite_frames.get_animation_speed(&"attack"), 12.0), "Dastan: ataque sem loop a 12 FPS nominal")
				var attack_last := animated.sprite_frames.get_frame_texture(&"attack", 15) as AtlasTexture
				check(attack_last != null and attack_last.region == Rect2(942, 942, 314, 314), "Dastan: última célula do ataque")
			var last := animated.sprite_frames.get_frame_texture(&"walk", count - 1) as AtlasTexture
			check(last != null and last.region == Rect2(0, 942, 314, 314), "Dastan: última célula válida na quarta linha")
			check(animated.offset == Vector2(-157, -262), "Dastan: âncora fixa dos pés")
		animated.call("advance", 0.25, &"walking", Vector2.ZERO)
		check(animated.animation == &"walk" and animated.frame == 3, "avanço de três quadros")
		animated.call("advance", float(count - 4) / 12.0 + 0.001, &"walking", Vector2.ZERO)
		check(animated.frame == count - 1, "último quadro válido")
		animated.call("advance", 1.0 / 12.0, &"walking", Vector2.ZERO)
		check(animated.frame == 0, "retorno ao primeiro quadro")
		animated.call("advance", 0.1, &"combat", Vector2(1.0, 0.2))
		if hero_id == &"niko":
			check(animated.animation == &"attack" and animated.frame < 5, "Dastan: preparação antes do dano")
		if hero_id == &"brutus":
			check(animated.animation == &"attack" and animated.frame < 7, "Bramor: preparação antes do dano")
		animated.call("impact", 1.0)
		if hero_id == &"brutus":
			check(animated.animation == &"attack" and animated.frame == 7, "Bramor: impacto do escudo no oitavo quadro")
			animated.call("advance", 0.2501, &"combat", Vector2(1.0, 0.7499))
			check(animated.animation == &"attack" and animated.frame == 11, "Bramor: recuperação após impacto")
			animated.call("advance", 0.4, &"victory", Vector2.ZERO)
			check(animated.animation == &"idle", "Bramor: retorno ao idle sem loop")
		elif hero_id == &"niko":
			check(animated.animation == &"attack" and animated.frame == 5, "Dastan: impacto no sexto quadro")
			animated.call("advance", 0.3126, &"combat", Vector2(1.0, 0.6874))
			check(animated.animation == &"attack" and animated.frame == 10, "Dastan: segundo corte visual na recuperação")
			animated.call("advance", 0.4, &"victory", Vector2.ZERO)
			check(animated.animation == &"idle", "Dastan: retorno ao idle sem loop")
		elif hero_id == &"fyra":
			check(animated.animation == &"attack", "Nyrelle: ataque animado")
		else:
			check(animated.animation == &"idle", "ataque sem sprites mantém pose")
		animated.call("set_alive", false)
		animated.call("advance", 0.25, &"walking", Vector2.ZERO)
		check(animated.animation == &"idle", "derrotado não caminha")
	Visuals.configure(sprite, &"slime")
	check(Visuals.animation(sprite) == null and sprite.texture != null, "troca para placeholder remove animação anterior")
	sprite.queue_free()
	quit(1 if failures else 0)
