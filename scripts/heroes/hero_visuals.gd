extends RefCounted
## The legacy roster key is kept during the visual migration to preserve XP,
## team slots, loadouts and existing references. New artwork has its own path.
const HeroSpriteAnimationScript = preload("res://scripts/heroes/hero_sprite_animation.gd")
const MAERON_ID := &"tigran"
const ASSET_DIR := "res://characters/maeron/"
const ANIMATION_NODE := "HeroSpriteAnimation"

static func portrait(hero_id: StringName) -> Texture2D:
	if hero_id == MAERON_ID and ResourceLoader.exists(ASSET_DIR + "portrait.webp", "Texture2D"):
		return load(ASSET_DIR + "portrait.webp") as Texture2D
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
	if hero_id != MAERON_ID:
		return
	if not ResourceLoader.exists(ASSET_DIR + "walk.webp", "Texture2D") or not ResourceLoader.exists(ASSET_DIR + "attack.webp", "Texture2D"):
		return
	var walk := load(ASSET_DIR + "walk.webp") as Texture2D
	var attack := load(ASSET_DIR + "attack.webp") as Texture2D
	if walk == null or attack == null or walk.get_size() != Vector2(1408, 640) or attack.get_size() != Vector2(1408, 640):
		return
	var animated := HeroSpriteAnimationScript.new()
	animated.name = ANIMATION_NODE
	sprite.add_child(animated)
	animated.setup(walk, attack, sprite.size)
	sprite.texture = null
