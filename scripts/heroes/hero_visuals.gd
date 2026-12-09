extends RefCounted
## Legacy roster keys preserve XP, team slots, loadouts and existing references.
const HeroSpriteAnimationScript = preload("res://scripts/heroes/hero_sprite_animation.gd")
const MAERON_ID := &"tigran"
const NYRELLE_ID := &"fyra"
const BRAMOR_ID := &"brutus"
const DASTAN_ID := &"niko"
const ASSET_DIR := "res://characters/maeron/"
const ANIMATION_NODE := "HeroSpriteAnimation"
const ART_DIRS := {
	MAERON_ID: ASSET_DIR,
	NYRELLE_ID: "res://characters/nyrelle/",
	BRAMOR_ID: "res://characters/bramor/",
	DASTAN_ID: "res://characters/dastan/",
}
# Native atlas cell sizes; keep a fixed foot anchor across all frames.
const HERO_ATLASES := {
	NYRELLE_ID: {"count": 16, "size": Vector2(1024, 1024), "anchor": Vector2(128, 191), "height": 123.0, "relative_height": 0.85},
	BRAMOR_ID: {"count": 10, "size": Vector2(1024, 768), "anchor": Vector2(128, 194), "height": 104.0, "relative_height": 0.76},
	DASTAN_ID: {"count": 13, "size": Vector2(1256, 1256), "cell": Vector2i(314, 314), "anchor": Vector2(157, 262), "height": 214.0, "relative_height": 0.88, "attack_count": 16, "attack_impact": 5},
}

static func portrait(hero_id: StringName) -> Texture2D:
	var directory: String = ART_DIRS.get(hero_id, "")
	if not directory.is_empty() and ResourceLoader.exists(directory + "portrait.webp", "Texture2D"):
		return load(directory + "portrait.webp") as Texture2D
	return load("res://characters/placeholder_%s.svg" % String(hero_id)) as Texture2D

static func animation(sprite: TextureRect) -> AnimatedSprite2D:
	if sprite == null:
		return null
	return sprite.get_node_or_null(ANIMATION_NODE) as AnimatedSprite2D

static func configure(sprite: TextureRect, hero_id: StringName) -> void:
	var previous := animation(sprite)
	if previous != null:
		sprite.remove_child(previous)
		previous.queue_free()
	sprite.texture = portrait(hero_id)
	var directory: String = ART_DIRS.get(hero_id, "")
	if directory.is_empty() or not ResourceLoader.exists(directory + "walk.webp", "Texture2D"):
		return
	var walk := load(directory + "walk.webp") as Texture2D
	if walk == null:
		return
	if hero_id == MAERON_ID:
		if not ResourceLoader.exists(directory + "attack.webp", "Texture2D"):
			return
		var attack := load(directory + "attack.webp") as Texture2D
		if attack == null or walk.get_size() != Vector2(1408, 640) or attack.get_size() != Vector2(1408, 640):
			return
		var animated := HeroSpriteAnimationScript.new()
		animated.name = ANIMATION_NODE
		sprite.add_child(animated)
		animated.setup(walk, attack, sprite.size)
		sprite.texture = null
	elif HERO_ATLASES.has(hero_id):
		var config: Dictionary = HERO_ATLASES[hero_id]
		if walk.get_size() != config["size"]:
			return
		var animated := HeroSpriteAnimationScript.new()
		animated.name = ANIMATION_NODE
		sprite.add_child(animated)
		var cell: Vector2i = config.get("cell", Vector2i(256, 256))
		animated.setup_walk_only(walk, sprite.size, int(config["count"]), config["anchor"], float(config["height"]), float(config["relative_height"]), cell)
		if config.has("attack_count") and ResourceLoader.exists(directory + "attack.webp", "Texture2D"):
			var attack := load(directory + "attack.webp") as Texture2D
			var attack_count := int(config["attack_count"])
			var attack_size := Vector2(cell.x * 4, cell.y * ceili(float(attack_count) / 4.0))
			if attack != null and attack.get_size() == attack_size:
				animated.add_attack_atlas(attack, cell, attack_count, int(config["attack_impact"]))
		sprite.texture = null
