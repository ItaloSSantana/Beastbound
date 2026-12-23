extends Node

const CombatScenery = preload("res://scripts/exploration/combat_scenery.gd")
const HeroVisuals = preload("res://scripts/heroes/hero_visuals.gd")
const Battlefield = preload("res://scripts/combat/battlefield_layout.gd")

signal encounter_ready
signal victory_exit_finished
signal state_changed(state: StringName)

const WALKING: StringName = &"walking"
const ENCOUNTER: StringName = &"encounter"
const COMBAT: StringName = &"combat"
const VICTORY: StringName = &"victory"
const DEFEAT: StringName = &"defeat"

const FOREST_SPEED := 24.0
const DECORATION_SPEED := 39.0
const ILLUSTRATED_FOREST_SPEED := 36.0
const ILLUSTRATED_TERRAIN_SPEED := 64.0
const FOREST_ART := "res://scenario/emerald_forest/forest.webp"
const TERRAIN_ART := "res://scenario/emerald_forest/terrain.webp"
const PARALLAX_FOREST_ART := "res://scenario/emerald_forest/forest_parallax.webp"
const PARALLAX_GROUND_ART := "res://scenario/emerald_forest/ground_parallax.webp"
# Normalized contact line of the painted dirt track, measured from the top.
const PARALLAX_GROUND_CONTACT := 0.48
const PARALLAX_SUBSOIL_EXTENSION := 80.0
const LEAF_LITTER_SPEED := 36.0
const LEAF_LITTER_START := 0.62
const FOREST_CAMERA_FACTOR := 0.32
const HERO_BOB_HEIGHT := 2.0
const HERO_BOB_SPEED := 5.0
const ENEMY_ENTRY_DISTANCE := 560.0
const ENCOUNTER_DURATION := 1.45
const VICTORY_EXIT_DURATION := 0.72

@onready var _combat_area: Control = get_parent().get_parent().get_node("Combate") as Control
@onready var _combat_ui: Node = get_parent().get_node("CombatUI")

var current_state: StringName = WALKING
var _background_layers: Array[Dictionary] = []
var _actor_anchors: Dictionary = {}
var _sprite_anchors: Dictionary = {}
var _camera_offset := 0.0
var _original_sprite_positions: Dictionary = {}
var _hero_ids: Array[StringName] = []
var _enemy_ids: Array[StringName] = []
var _walk_progress := 0.0
var _walk_mix := 1.0
var _motion_tween: Tween
var _motion_serial := 0
var _attack_tweens: Dictionary = {}
var _is_paused := false
var _presentation_ground_offset := 0.0
var _combat_scenery: Control

func _ready() -> void:
	# Presentation offset only: battle positions, range and attack timing stay logical.
	_presentation_ground_offset = maxf(0.0, _combat_area.size.y - 950.0) * 0.60
	var illustrated := _prepare_illustrated_background()
	if get_parent().get_parent().has_node("Fundo_Base/IllustratedAdventureBackdrop"):
		_install_combat_scenery()
	_setup_background_layer("background_forest", "background_forest_repeat", ILLUSTRATED_FOREST_SPEED if illustrated else FOREST_SPEED, illustrated)
	_setup_background_layer("background_decorations", "background_decorations_repeat", ILLUSTRATED_TERRAIN_SPEED if illustrated else DECORATION_SPEED, illustrated)
	_setup_background_layer("background_leaf_litter", "background_leaf_litter_repeat", LEAF_LITTER_SPEED, true)
	_cache_actor_anchors()
	set_process(true)

func _install_combat_scenery() -> void:
	# Existing layers remain available for the non-illustrated presentation.
	for layer_name in ["Fundo", "background_forest", "background_decorations", "background_leaf_litter", "overlay_battlefield"]:
		var layer := _combat_area.get_node_or_null(layer_name) as CanvasItem
		if layer != null:
			layer.visible = false
	_combat_scenery = CombatScenery.new()
	_combat_scenery.name = "CombatScenery"
	_combat_area.add_child(_combat_scenery)
	_combat_area.move_child(_combat_scenery, 1)
	apply_combat_safe_insets(0.0, 0.0)

func apply_combat_safe_insets(top: float, bottom: float) -> void:
	if not is_instance_valid(_combat_scenery):
		return
	var root := _combat_area.get_parent() as Control
	var contact := float(_combat_scenery.call("layout", root.size, _combat_area.position.y, top, bottom))
	if contact < 0:
		return
	_presentation_ground_offset = contact - _combat_area.position.y - Battlefield.enemy_feet(&"slime").y
	_cache_actor_anchors()
	_combat_scenery.call("set_motion", _walk_progress, 0.0, _camera_offset)

func _process(delta: float) -> void:
	if _is_paused:
		return
	_sync_global_motion()
	if current_state == WALKING or (current_state == ENCOUNTER and _walk_mix > 0.001):
		_update_hero_walk_pose()
	_update_animated_heroes(delta)
	_update_animated_enemies(delta)
	_combat_ui.call("layout_actor_overlays")

func _update_animated_enemies(delta: float) -> void:
	for enemy_id in _enemy_ids:
		var actor := _actor_root(enemy_id)
		if actor == null or not actor.visible:
			continue
		var animated := HeroVisuals.animation(_actor_sprite(enemy_id))
		if animated != null:
			animated.call("advance", delta, current_state, Vector2.ZERO)

func _update_animated_heroes(delta: float) -> void:
	var manager := get_node("/root/GameManager")
	for hero_id in _hero_ids:
		var animated := HeroVisuals.animation(_actor_sprite(hero_id))
		if animated == null:
			continue
		var timing: Vector2 = manager.call("get_attack_visual_timing", hero_id)
		# Use the same movement blend for the walk frames and the scrolling world.
		if (current_state == WALKING or current_state == ENCOUNTER) and _walk_mix > 0.001:
			animated.call("advance", delta * _walk_mix, WALKING, timing)
		elif current_state == ENCOUNTER or current_state == WALKING:
			# Stop on idle without resetting the accumulated walk cycle.
			animated.call("advance", delta, &"victory", Vector2.ZERO)
		elif current_state == COMBAT and bool(manager.call("is_hero_approaching", hero_id)):
			animated.call("advance", delta, WALKING, Vector2.ZERO)
		else:
			animated.call("advance", delta, current_state, timing)

func set_paused(paused: bool) -> void:
	if _is_paused == paused:
		return
	_is_paused = paused
	for tween_variant in [_motion_tween] + _attack_tweens.values():
		var tween := tween_variant as Tween
		if tween == null or not tween.is_valid():
			continue
		if paused:
			if tween.is_running():
				tween.pause()
		else:
			tween.play()

func start_journey(party_ids: Array) -> void:
	_cancel_motion()
	_stop_attack_animations()
	_cache_actor_anchors()
	_hero_ids.clear()
	for hero_id in party_ids:
		_hero_ids.append(StringName(hero_id))
	_enemy_ids = [&"slime", &"mushroom"]
	_walk_progress = 0.0
	_camera_offset = 0.0
	_walk_mix = 1.0
	_set_state(WALKING)
	_reset_actor_positions()
	for hero_id in _hero_ids:
		var hero_root := _actor_root(hero_id)
		if hero_root != null:
			hero_root.visible = true
	for enemy_id in _enemy_ids:
		_reset_enemy(enemy_id, true)
	_apply_background_offsets(0.0, 0.0)
	_combat_ui.call("layout_actor_overlays")

func begin_encounter(enemy_ids: Array) -> void:
	_cancel_motion()
	_enemy_ids.clear()
	for enemy_id in enemy_ids:
		_enemy_ids.append(StringName(enemy_id))
	_cache_actor_anchors()
	_set_state(ENCOUNTER)
	_sync_global_motion()

func enter_combat() -> void:
	var was_encounter := current_state == ENCOUNTER
	_cancel_motion()
	_walk_mix = 0.0
	_settle_heroes()
	_set_state(COMBAT)
	_sync_global_motion()
	_combat_ui.call("layout_actor_overlays")
	if was_encounter:
		encounter_ready.emit()

func resume_walking() -> void:
	_cancel_motion()
	_set_state(WALKING)
	# The manager has already rebased the camera. Keep the exact last combat pose.
	_sync_global_motion()
	_combat_ui.call("layout_actor_overlays")

func play_victory_exit() -> void:
	_cancel_motion()
	_walk_mix = 0.0
	_set_state(VICTORY)
	# Defeated enemies stay at their last combat position. Keep the original
	# transition interval for death animations and reward feedback.
	var token := _motion_serial
	var tween := create_tween()
	_motion_tween = tween
	tween.tween_interval(VICTORY_EXIT_DURATION)
	tween.finished.connect(_on_victory_exit_finished.bind(token))
	if _is_paused:
		tween.pause()

func set_defeat() -> void:
	_cancel_motion()
	_stop_attack_animations()
	_walk_mix = 0.0
	_set_state(DEFEAT)

func get_snapshot() -> Dictionary:
	var background_offsets: Dictionary = {}
	for layer in _background_layers:
		background_offsets[layer["key"]] = float(layer["offset"])
	return {
		"journey_state": current_state,
		"walk_progress": _walk_progress,
		"background_offsets": background_offsets,
		"camera_offset": _camera_offset,
	}

func restore_state(snapshot: Dictionary, party_ids: Array, enemy_ids: Array) -> void:
	_cancel_motion()
	_cache_actor_anchors()
	_hero_ids.clear()
	for hero_id in party_ids:
		_hero_ids.append(StringName(hero_id))
	_enemy_ids.clear()
	for enemy_id in enemy_ids:
		_enemy_ids.append(StringName(enemy_id))
	_cache_actor_anchors()
	_walk_progress = maxf(0.0, float(snapshot.get("walk_progress", 0.0)))
	_walk_mix = 0.0
	_camera_offset = float(snapshot.get("camera_offset", 0.0))
	_reset_actor_positions()
	for hero_id in _hero_ids:
		var hero_root := _actor_root(hero_id)
		if hero_root != null:
			hero_root.visible = true
	for enemy_id in [&"slime", &"mushroom"] + _enemy_ids:
		var enemy_root := _actor_root(enemy_id)
		if enemy_root == null:
			continue
		enemy_root.position = _actor_anchors.get(enemy_id, enemy_root.position)
		enemy_root.visible = _enemy_ids.has(enemy_id) and StringName(snapshot.get("journey_state", COMBAT)) != WALKING
	var background_offsets: Dictionary = snapshot.get("background_offsets", {})
	for layer in _background_layers:
		var key: StringName = layer["key"]
		var offset := float(background_offsets.get(key, _walk_progress * float(layer["speed"])))
		_set_layer_offset(layer, offset)
	var restored_state := StringName(snapshot.get("journey_state", COMBAT))
	_set_state(restored_state)
	match restored_state:
		WALKING:
			_walk_mix = 1.0
		ENCOUNTER:
			_walk_mix = 0.0
		COMBAT, VICTORY, DEFEAT:
			_walk_mix = 0.0
		_:
			_walk_mix = 0.0
			_set_state(COMBAT)
	if bool(snapshot.get("global_motion", false)):
		_sync_global_motion()
		if current_state == VICTORY:
			_apply_enemy_positions()
	elif current_state == COMBAT or current_state == VICTORY:
		_apply_combat_positions()
	_combat_ui.call("layout_actor_overlays")

func play_attack(attacker_id: StringName, target_id: StringName) -> void:
	var attacker_sprite := _actor_sprite(attacker_id)
	var target_sprite := _actor_sprite(target_id)
	if attacker_sprite == null:
		return
	var attacker_base: Vector2 = _sprite_anchors.get(attacker_id, attacker_sprite.position)
	var direction := -1.0 if attacker_id in _enemy_ids else 1.0
	var animated := HeroVisuals.animation(attacker_sprite)
	if animated != null and animated.sprite_frames.has_animation(&"attack"):
		var timing: Vector2 = get_node("/root/GameManager").call("get_attack_visual_timing", attacker_id)
		animated.call("impact", timing.x)
	else:
		_animate_lunge(attacker_sprite, attacker_base, direction * 10.0)
	if target_sprite != null and HeroVisuals.animation(target_sprite) == null:
		var target_base: Vector2 = _sprite_anchors.get(target_id, target_sprite.position)
		_animate_lunge(target_sprite, target_base, -direction * 4.0)

func reset_enemy(enemy_id: StringName) -> void:
	_reset_enemy(enemy_id, true)

func _prepare_illustrated_background() -> bool:
	# Prefer the independent painted layers. Never mix one new layer with
	# the old scenery; the original illustrated pair remains a fallback.
	var independent := ResourceLoader.exists(PARALLAX_FOREST_ART, "Texture2D") and ResourceLoader.exists(PARALLAX_GROUND_ART, "Texture2D")
	var forest_path := PARALLAX_FOREST_ART if independent else FOREST_ART
	var terrain_path := PARALLAX_GROUND_ART if independent else TERRAIN_ART
	if not ResourceLoader.exists(forest_path, "Texture2D") or not ResourceLoader.exists(terrain_path, "Texture2D"):
		return false
	var forest := load(forest_path) as Texture2D
	var terrain := load(terrain_path) as Texture2D
	var forest_rect := _combat_area.get_node_or_null("background_forest") as TextureRect
	var terrain_rect := _combat_area.get_node_or_null("background_decorations") as TextureRect
	if forest == null or terrain == null or forest_rect == null or terrain_rect == null:
		return false
	if forest.get_height() <= 0 or terrain.get_height() <= 0:
		return false
	if not independent and (forest.get_width() != terrain.get_width() or terrain.get_height() >= forest.get_height()):
		return false
	var area_size := _combat_area.size
	if area_size.x <= 0.0 or area_size.y <= 0.0:
		return false
	var region := _combat_area.get_parent().get_node("Regiao") as Control
	var canopy_height := maxf(0.0, _combat_area.position.y - region.position.y)
	var forest_height := area_size.y + canopy_height
	var tile_width := area_size.y * float(forest.get_width()) / float(forest.get_height())
	var terrain_height := area_size.y * float(terrain.get_height()) / float(forest.get_height())
	var terrain_width := tile_width
	var terrain_bottom := area_size.y
	if independent:
		# The layers have different aspect ratios. Keep the trees undistorted
		# and align the dirt track to the original logical feet plus the
		# existing presentation offset, not to the asset's rocky underside.
		tile_width = forest_height * float(forest.get_width()) / float(forest.get_height())
		var feet_y := Battlefield.enemy_feet(&"slime").y + _presentation_ground_offset
		# Extend the painted foreground below the viewport while keeping the feet anchor.
		terrain_bottom += PARALLAX_SUBSOIL_EXTENSION
		terrain_height = (terrain_bottom - feet_y) / (1.0 - PARALLAX_GROUND_CONTACT)
		if terrain_height <= 0.0:
			return false
		terrain_width = terrain_height * float(terrain.get_width()) / float(terrain.get_height())
	if tile_width < area_size.x or terrain_width < area_size.x:
		return false
	forest_rect.texture = forest
	forest_rect.flip_h = not independent
	forest_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	forest_rect.stretch_mode = TextureRect.STRETCH_SCALE
	forest_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	forest_rect.position = Vector2(0.0, -canopy_height)
	forest_rect.size = Vector2(tile_width, forest_height)
	terrain_rect.texture = terrain
	terrain_rect.flip_h = not independent
	terrain_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	terrain_rect.stretch_mode = TextureRect.STRETCH_SCALE
	terrain_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	terrain_rect.position = Vector2(0.0, terrain_bottom - terrain_height)
	terrain_rect.size = Vector2(terrain_width, terrain_height)
	if independent:
		_create_leaf_litter(terrain, terrain_rect, area_size)
	if independent and OS.is_debug_build():
		print("Beastbound: parallax independente da Floresta Esmeralda ativo.")
	return true

func _create_leaf_litter(terrain: Texture2D, ground: TextureRect, area_size: Vector2) -> void:
	# Reuse the painted foliage above the path, rather than the rocky underside.
	var crop := AtlasTexture.new()
	crop.atlas = terrain
	crop.region = Rect2(0.0, terrain.get_height() * 0.08, float(terrain.get_width()), terrain.get_height() * 0.22)
	crop.filter_clip = true
	var layer := TextureRect.new()
	layer.name = "background_leaf_litter"
	layer.texture = crop
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	layer.stretch_mode = TextureRect.STRETCH_SCALE
	layer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var top := minf(ground.position.y + ground.size.y * LEAF_LITTER_START, area_size.y - 48.0)
	var height := area_size.y - top
	var width := maxf(area_size.x, height * crop.get_width() / float(crop.get_height()))
	var shader := Shader.new()
	shader.code = """shader_type canvas_item;
void fragment() {
	vec4 foliage = texture(TEXTURE, UV);
	foliage.a *= smoothstep(0.0, 0.16, UV.y);
	COLOR = foliage;
}
"""
	# Atlas UVs are atlas-relative in CanvasItem shaders; use a baked crop
	# so the fade is measured within this strip rather than the full texture.
	var source := terrain.get_image()
	if source != null and not source.is_empty():
		var strip := source.get_region(Rect2i(crop.region))
		layer.texture = ImageTexture.create_from_image(strip)
		var material := ShaderMaterial.new()
		material.shader = shader
		layer.material = material
	_combat_area.add_child(layer)
	_combat_area.move_child(layer, ground.get_index() + 1)
	layer.position = Vector2(0.0, top)
	layer.size = Vector2(width, height)

func _layer_uses_forest_motion(key: StringName) -> bool:
	return key == &"background_forest" or key == &"background_leaf_litter"

func _setup_background_layer(node_name: String, repeat_name: String, speed: float, mirrored: bool = false) -> void:
	var original := _combat_area.get_node_or_null(node_name) as TextureRect
	if original == null or original.size.x <= 0.0:
		return
	var repeated := original.duplicate() as TextureRect
	repeated.name = repeat_name
	repeated.flip_h = not original.flip_h if mirrored else original.flip_h
	_combat_area.add_child(repeated)
	_combat_area.move_child(repeated, original.get_index() + 1)
	var layer := {
		"key": StringName(node_name),
		"first": original,
		"second": repeated,
		"start_x": original.position.x,
		"phase": maxf(0.0, (original.size.x - _combat_area.size.x) * 0.5) if mirrored else 0.0,
		"speed": speed,
		"offset": 0.0,
	}
	_background_layers.append(layer)
	_set_layer_offset(layer, 0.0)

func _apply_background_offsets(forest_offset: float, decoration_offset: float) -> void:
	if is_instance_valid(_combat_scenery):
		_combat_scenery.call("set_motion", 0.0, 0.0, 0.0)
	for layer in _background_layers:
		var offset := forest_offset if _layer_uses_forest_motion(layer["key"]) else decoration_offset
		_set_layer_offset(layer, offset)

func _set_layer_offset(layer: Dictionary, offset: float) -> void:
	var first := layer["first"] as TextureRect
	var second := layer["second"] as TextureRect
	var width := first.size.x
	if width <= 0.0:
		return
	layer["offset"] = offset
	# Alternate the two tiles over a full two-width period. For the new art the
	# second tile is mirrored, so adjacent edges share the exact same pixels.
	var camera_factor := FOREST_CAMERA_FACTOR if _layer_uses_forest_motion(layer["key"]) else 1.0
	var wrapped := fposmod(offset + float(layer["phase"]) + _camera_offset * camera_factor, width * 2.0)
	var start_x := float(layer["start_x"])
	if wrapped < width:
		first.position.x = start_x - wrapped
		second.position.x = first.position.x + width
	else:
		second.position.x = start_x - (wrapped - width)
		first.position.x = second.position.x + width

func _set_camera_offset(value: float) -> void:
	if is_equal_approx(_camera_offset, value):
		return
	_camera_offset = value
	for layer in _background_layers:
		_set_layer_offset(layer, float(layer["offset"]))

func _sync_global_motion() -> void:
	var manager := get_node("/root/GameManager")
	var motion: Dictionary = manager.call("get_journey_motion")
	_walk_progress = float(motion["walk_progress"])
	_walk_mix = float(motion["walk_mix"])
	_camera_offset = float(motion["camera_offset"])
	var travel := float(motion["camera_travel"])
	if is_instance_valid(_combat_scenery):
		_combat_scenery.call("set_motion", _walk_progress, travel, _camera_offset)
	for layer in _background_layers:
		var factor := FOREST_CAMERA_FACTOR if _layer_uses_forest_motion(layer["key"]) else 1.0
		_set_layer_offset(layer, _walk_progress * float(layer["speed"]) + travel * factor)
	_apply_hero_positions()
	if current_state == ENCOUNTER:
		_apply_encounter_positions(float(motion.get("encounter_remaining", ENCOUNTER_DURATION)))
	elif current_state == COMBAT:
		_apply_enemy_positions()

func _apply_encounter_positions(remaining: float) -> void:
	# One authoritative clock for fresh and restored encounters.
	var fraction := clampf(remaining / ENCOUNTER_DURATION, 0.0, 1.0)
	for enemy_id in _enemy_ids:
		var actor := _actor_root(enemy_id)
		if actor == null:
			continue
		var anchor: Vector2 = _actor_anchors.get(enemy_id, actor.position)
		anchor.x -= _camera_offset
		var distance := maxf(ENEMY_ENTRY_DISTANCE, _combat_area.size.x - anchor.x + 24.0)
		actor.position = anchor + Vector2(distance * fraction, 0.0)
		actor.visible = true

func _apply_combat_positions() -> void:
	var manager := get_node("/root/GameManager")
	_set_camera_offset(float(manager.call("get_battle_camera_offset")))
	_apply_hero_positions()
	_apply_enemy_positions()

func _apply_hero_positions() -> void:
	var manager := get_node("/root/GameManager")
	for hero_id in _hero_ids:
		var actor := _actor_root(hero_id)
		if actor == null:
			continue
		var feet: Vector2 = manager.call("get_hero_battle_position", hero_id)
		actor.position = feet - Vector2(actor.size.x * 0.5 + _camera_offset, 0.0) + Vector2(0.0, _presentation_ground_offset)

func _apply_enemy_positions() -> void:
	for enemy_id in _enemy_ids:
		var actor := _actor_root(enemy_id)
		if actor != null:
			var anchor: Vector2 = _actor_anchors.get(enemy_id, actor.position)
			actor.position = anchor - Vector2(_camera_offset, 0.0)

func _cache_actor_anchors() -> void:
	for actor_id in [&"tigran", &"fyra", &"luma", &"brutus", &"niko", &"slime", &"mushroom"] + _enemy_ids:
		var actor_root := _actor_root(actor_id)
		if actor_root != null:
			var feet := Battlefield.enemy_feet(actor_id) if actor_id in [&"slime", &"mushroom"] or actor_id in _enemy_ids else Battlefield.formation(0 if actor_root.name == &"tigran" else 1)
			_actor_anchors[actor_id] = feet - Vector2(actor_root.size.x * 0.5, 0.0) + Vector2(0.0, _presentation_ground_offset)
		var sprite := _actor_sprite(actor_id)
		if sprite != null:
			if not _original_sprite_positions.has(sprite):
				_original_sprite_positions[sprite] = sprite.position
			_sprite_anchors[actor_id] = _original_sprite_positions[sprite]

func _reset_actor_positions() -> void:
	for actor_id in _actor_anchors:
		var actor_root := _actor_root(actor_id)
		if actor_root != null:
			actor_root.position = _actor_anchors[actor_id]
	for actor_id in _sprite_anchors:
		var sprite := _actor_sprite(actor_id)
		if sprite != null:
			sprite.position = _sprite_anchors[actor_id]
			sprite.rotation = 0.0
			var animated := HeroVisuals.animation(sprite)
			if animated != null:
				animated.call("reset_pose")

func _settle_heroes() -> void:
	for hero_id in _hero_ids:
		var hero_sprite := _actor_sprite(hero_id)
		if hero_sprite == null:
			continue
		var sprite_anchor: Vector2 = _sprite_anchors.get(hero_id, hero_sprite.position)
		hero_sprite.position = sprite_anchor
		hero_sprite.rotation = 0.0

func _update_hero_walk_pose() -> void:
	for index in range(_hero_ids.size()):
		var hero_id := _hero_ids[index]
		var hero_root := _actor_root(hero_id)
		var hero_sprite := _actor_sprite(hero_id)
		if hero_root == null or hero_sprite == null:
			continue
		var bob := sin(_walk_progress * HERO_BOB_SPEED + float(index) * 1.7) * HERO_BOB_HEIGHT * _walk_mix
		var sprite_anchor: Vector2 = _sprite_anchors.get(hero_id, hero_sprite.position)
		if HeroVisuals.animation(hero_sprite) != null:
			# The supplied frames already contain weight transfer and body motion.
			hero_sprite.position = sprite_anchor
			hero_sprite.rotation = 0.0
		else:
			hero_sprite.position.y = sprite_anchor.y + bob
			hero_sprite.rotation = sin(_walk_progress * 2.4 + float(index)) * 0.018 * _walk_mix

func _animate_lunge(sprite: TextureRect, base_position: Vector2, distance: float) -> void:
	_kill_attack_tween(sprite)
	var tween := create_tween()
	_attack_tweens[sprite] = tween
	tween.set_trans(Tween.TRANS_QUAD)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(sprite, "position:x", base_position.x + distance, 0.07)
	tween.tween_property(sprite, "position:x", base_position.x, 0.1)
	tween.finished.connect(_forget_attack_tween.bind(sprite, tween.get_instance_id()))

func _kill_attack_tween(sprite: TextureRect) -> void:
	var tween := _attack_tweens.get(sprite) as Tween
	_attack_tweens.erase(sprite)
	if tween != null and tween.is_valid():
		tween.kill()
	var base_position: Vector2 = _sprite_anchors.get(_sprite_id(sprite), sprite.position)
	sprite.position.x = base_position.x

func _stop_attack_animations() -> void:
	for sprite_variant in _attack_tweens.keys():
		var sprite := sprite_variant as TextureRect
		if sprite != null:
			_kill_attack_tween(sprite)

func _forget_attack_tween(sprite: TextureRect, tween_id: int) -> void:
	if is_instance_valid(_attack_tweens.get(sprite)) and (_attack_tweens.get(sprite) as Tween).get_instance_id() == tween_id:
		_attack_tweens.erase(sprite)

func _sprite_id(sprite: TextureRect) -> StringName:
	for actor_id in _sprite_anchors:
		if _actor_sprite(actor_id) == sprite:
			return actor_id
	return &""

func _reset_enemy(enemy_id: StringName, hide_enemy: bool) -> void:
	var enemy_root := _actor_root(enemy_id)
	if enemy_root == null:
		return
	enemy_root.position = _actor_anchors.get(enemy_id, enemy_root.position)
	enemy_root.visible = not hide_enemy

func _actor_root(actor_id: StringName) -> Control:
	return _combat_ui.call("get_actor_root", actor_id) as Control

func _actor_sprite(actor_id: StringName) -> TextureRect:
	return _combat_ui.call("get_actor_sprite", actor_id) as TextureRect

func _cancel_motion() -> void:
	_motion_serial += 1
	if _motion_tween != null and _motion_tween.is_valid():
		_motion_tween.kill()
	_motion_tween = null

func _on_encounter_finished(token: int) -> void:
	if token != _motion_serial or current_state != ENCOUNTER:
		return
	_motion_tween = null
	for enemy_id in _enemy_ids:
		var enemy_root := _actor_root(enemy_id)
		if enemy_root != null:
			enemy_root.position = _actor_anchors.get(enemy_id, enemy_root.position)
	encounter_ready.emit()

func _on_victory_exit_finished(token: int) -> void:
	if token != _motion_serial or current_state != VICTORY:
		return
	_motion_tween = null
	for enemy_id in _enemy_ids:
		_reset_enemy(enemy_id, true)
	victory_exit_finished.emit()

func _set_state(state: StringName) -> void:
	current_state = state
	state_changed.emit(state)

func _clear_motion_tween(tween: Tween) -> void:
	if _motion_tween == tween:
		_motion_tween = null
