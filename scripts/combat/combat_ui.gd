extends Node

const Design = preload("res://scripts/ui/modern_design.gd")
const Emerald = preload("res://scripts/ui/emerald_skin.gd")
const RoyalArt = preload("res://scripts/profile/profile_reference_art.gd")
const HeroVisuals = preload("res://scripts/heroes/hero_visuals.gd")
const EnemySpriteAnimation = preload("res://scripts/combat/enemy_sprite_animation.gd")
const EnemyCatalogVisuals = preload("res://scripts/combat/enemy_catalog.gd")
const SkillCatalogScript = preload("res://scripts/combat/skill_catalog.gd")


const COMPLETE_SEGMENT_TEXTURE: Texture2D = preload("res://ui/wave_segment_complete.svg")
const EMPTY_SEGMENT_TEXTURE: Texture2D = preload("res://ui/wave_segment_empty.svg")
const FEEDBACK_BODY_FONT: Font = preload("res://fonts/emerald/body.tres")
const FEEDBACK_TITLE_FONT: Font = preload("res://fonts/emerald/heading.tres")
const BAR_TWEEN_DURATION := 0.18
const HIT_TINT := Color(1.0, 0.62, 0.58, 1.0)
const DEFEATED_TINT := Color(0.42, 0.35, 0.48, 1.0)
const HERO_HEALTH_SCALE := 1.0
const HEALTH_GAP := 8.0
const HEALTH_TOP_LIMIT := 145.0

@onready var _root: Control = get_parent().get_parent() as Control
@onready var _reward_manager: Node = get_node("/root/RewardManager")

var _unit_views: Dictionary = {}
var _sprites: Dictionary = {}
var _base_sprite_scales: Dictionary = {}
var _bar_tweens: Dictionary = {}
var _sprite_tweens: Dictionary = {}
var _wave_segments: Array[TextureRect] = []
var _emerald_wave_bar: Control
const EmeraldWaveBar = preload("res://scripts/ui/emerald_wave_bar.gd")
const Type = preload("res://scripts/ui/emerald_typography.gd")
const Illustrated = preload("res://scripts/ui/illustrated_adventure_skin.gd")
const NativeHUD = preload("res://scenes/ui/adventure_native_hud.tscn")
var _native_hud: Control
var _native_refresh_elapsed := 0.0
var _party_slot_views: Array[Dictionary] = []
var _phase_label: Label
var _emerald_chapter_index := -1
var _chapter_label: Label
var _region_heading: Label
var _wave_number_label: Label
var _wave_total_label: Label
var _combat_status_label: Label
var _status_dot: Panel
var _battle_status: StringName = &"combat"
var _paused_visual := false
var _currency_label: Label
var _wave_summary_layer: Control
var _wave_summary_tween: Tween
var _combat_control_bar: Node
var _stage6_live_panel: PanelContainer
var _stage6_live_label: Label
var _stage6_live_timer: Timer

const AdventureVM = preload("res://scripts/combat/adventure_view_model.gd")
var _adventure_vm := AdventureVM.new()

func _ready() -> void:
	var services := get_node_or_null("/root/AppServices")
	if services != null and services.has_method("get_service"):
		_reward_manager = services.call("get_service", &"RewardManager") as Node
		_adventure_vm.configure(_reward_manager, services.call("get_service", &"GameManager"), services.call("get_service", &"BattleHistoryManager"))
	else:
		_adventure_vm.configure(_reward_manager, get_node("/root/GameManager"), get_node_or_null("/root/BattleHistoryManager"))
	_setup_unit_views()
	_setup_wave_views()
	_apply_modern_adventure_surfaces()
	_apply_emerald_adventure()
	Illustrated.apply(_root, _region_heading, _phase_label, _emerald_wave_bar)
	for view in _party_slot_views:
		Illustrated.style_health(view)
	_wave_number_label = _root.get_node("Regiao/Painel_Regiao/Onda/18") as Label
	_wave_total_label = _root.get_node("Regiao/Painel_Regiao/Onda/30") as Label
	_combat_status_label = _root.get_node("Combate/Indicadores_do_Combate/EM_COMBATE") as Label
	_currency_label = _root.get_node_or_null("Cabecalho/Recursos/Moedas/12_450") as Label
	_combat_control_bar = _root.get_node("Combate/Indicadores_do_Combate/Controles")
	_reward_manager.connect("currency_changed", Callable(self, "_refresh_currency"))
	_reward_manager.connect("chests_changed", Callable(self, "_refresh_chests"))
	_reward_manager.connect("chest_claimed", Callable(self, "_show_chest_reward"))
	_reward_manager.connect("energy_changed", Callable(self, "_on_chest_energy_changed"))
	_refresh_chests()
	_reward_manager.connect("wave_summary_ready", Callable(self, "show_wave_reward_summary"))
	_refresh_currency(int(_reward_manager.call("get_currency_balance")))
	set_global_control_state(_adventure_vm.paused(), _adventure_vm.repeating())
	_setup_stage6_combat_tools()
	_install_native_hud.call_deferred()

func _install_native_hud() -> void:
	if not is_instance_valid(_root) or not _root.is_inside_tree():
		return
	_native_hud = NativeHUD.instantiate() as Control
	_root.add_child(_native_hud)
	_native_hud.call("bind_combat", self)
	# Keep the old nodes as data/input compatibility targets for the combat runtime.
	(_root.get_node("Regiao") as Control).hide()
	(_root.get_node("Combate/Indicadores_do_Combate") as Control).hide()
	(_root.get_node("Habilidades") as Control).hide()
	for view in _party_slot_views:
		((view["name_label"] as Label).get_parent() as Control).hide()
	var shell := get_tree().current_scene
	if shell != null and shell.get("screen") == _root:
		_native_hud.call("apply_safe_insets", float(shell.get("_safe_top")), float(shell.get("_safe_bottom")))

func _setup_stage6_combat_tools() -> void:
	var battle_area := _root.get_node_or_null("Combate") as Control
	if battle_area != null:
		_stage6_live_panel = PanelContainer.new()
		_stage6_live_panel.name = "OptionalCombatLiveStats"
		_stage6_live_panel.position = Vector2(34, 116)
		_stage6_live_panel.custom_minimum_size = Vector2(300, 112)
		_stage6_live_panel.z_index = 45
		_stage6_live_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_stage6_live_panel.add_theme_stylebox_override("panel", Emerald.glass_style("panel"))
		battle_area.add_child(_stage6_live_panel)
		var stack := VBoxContainer.new()
		stack.add_theme_constant_override("separation", 2)
		_stage6_live_panel.add_child(stack)
		var title := Label.new()
		title.text = "DADOS AO VIVO"
		title.add_theme_font_override("font", Type.FONT_TITLE)
		title.add_theme_font_size_override("font_size", 20)
		title.add_theme_color_override("font_color", Type.GOLD_INK)
		stack.add_child(title)
		_stage6_live_label = Label.new()
		_stage6_live_label.add_theme_font_override("font", Type.FONT_SMALL)
		_stage6_live_label.add_theme_font_size_override("font_size", 19)
		_stage6_live_label.add_theme_color_override("font_color", Design.TEXT)
		_stage6_live_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		stack.add_child(_stage6_live_label)
	var settings := get_node_or_null("/root/SettingsManager")
	if settings != null:
		settings.settings_changed.connect(_on_combat_live_setting_changed)
		_on_combat_live_setting_changed(settings.call("get_settings"))
	_stage6_live_timer = Timer.new()
	_stage6_live_timer.name = "CombatLiveStatsRefresh"
	_stage6_live_timer.wait_time = 0.5
	_stage6_live_timer.one_shot = false
	_stage6_live_timer.timeout.connect(_refresh_stage6_live_stats)
	add_child(_stage6_live_timer)
	_stage6_live_timer.start()

func _on_combat_live_setting_changed(settings: Dictionary) -> void:
	if is_instance_valid(_stage6_live_panel):
		_stage6_live_panel.visible = bool(settings.get("combat_live_stats_enabled", false))
	_refresh_stage6_live_stats()

func _refresh_stage6_live_stats() -> void:
	if not is_instance_valid(_stage6_live_label) or not _stage6_live_panel.visible:
		return
	var text := _adventure_vm.live_stats()
	if not text.is_empty():
		_stage6_live_label.text = text


func configure_party(party: Array) -> void:
	for hero_id in [&"tigran", &"fyra", &"luma", &"brutus", &"niko"]:
		_unit_views.erase(hero_id)
		_sprites.erase(hero_id)
		_base_sprite_scales.erase(hero_id)

	for slot_index in range(_party_slot_views.size()):
		var view: Dictionary = _party_slot_views[slot_index]
		var slot_root := view["root"] as Control
		var skill_unit: CombatantData = party[slot_index] as CombatantData if slot_index < party.size() else null
		_refresh_skill_preview(slot_index, skill_unit)
		if slot_index >= party.size():
			slot_root.visible = false
			continue
		var unit := party[slot_index] as CombatantData
		if unit == null:
			slot_root.visible = false
			continue

		slot_root.visible = true
		(slot_root.get_node("Status") as Control).hide()
		var sprite := view["sprite"] as TextureRect
		_kill_tween(_sprite_tweens, sprite)
		HeroVisuals.configure(sprite, unit.id)
		var animated := HeroVisuals.animation(sprite)
		if animated != null:
			animated.call("set_alive", unit.is_alive())
			animated.call("enlarge_presentation", 1.24 if unit.id == &"tigran" else 1.18)
		sprite.scale = Vector2.ONE
		sprite.modulate = Color.WHITE
		sprite.pivot_offset = sprite.size * 0.5
		_base_sprite_scales[unit.id] = sprite.scale
		_sprites[unit.id] = sprite

		var name_label := view["name_label"] as Label
		Illustrated.health_icon(view, unit.id)
		name_label.text = unit.display_name
		Type.fit_width(name_label, name_label.size.x - 4.0, 33, 23)
		(view["level_label"] as Label).text = str(unit.level)
		var hp_font_size := 24
		(view["current_hp_label"] as Label).add_theme_font_size_override("font_size", hp_font_size)
		(view["maximum_hp_label"] as Label).add_theme_font_size_override("font_size", hp_font_size)
		view["body_rect"] = _stable_body_rect(sprite)
		_unit_views[unit.id] = view
		_set_health_bar_immediately(view, unit.current_hp, unit.max_hp)

func _set_health_bar_immediately(view: Dictionary, current_hp: int, max_hp: int) -> void:
	var fill := view.get("fill") as TextureRect
	var track := view.get("track") as TextureRect
	if fill == null or track == null:
		return
	_kill_tween(_bar_tweens, fill)
	var ratio := clampf(float(current_hp) / float(maxi(1, max_hp)), 0.0, 1.0)
	var available_width := maxf(0.0, track.size.x - 2.0 * fill.position.x)
	fill.size = Vector2(available_width * ratio, fill.size.y)

func update_unit(unit: CombatantData) -> void:
	_ensure_enemy_view(unit)
	if not _unit_views.has(unit.id):
		return
	var view: Dictionary = _unit_views[unit.id]
	var current_label := view.get("current_hp_label") as Label
	var maximum_label := view.get("maximum_hp_label") as Label
	var level_label := view.get("level_label") as Label
	if current_label != null:
		current_label.text = str(unit.current_hp)
		Type.fit_width(current_label, maxf(1.0, current_label.size.x - 2.0), 24, 17)
		var hp_ratio := float(unit.current_hp) / float(maxi(1, unit.max_hp))
		current_label.add_theme_color_override("font_color", Color("#ffb7be") if hp_ratio <= 0.25 else Type.INK)
	if maximum_label != null:
		maximum_label.text = str(unit.max_hp)
		Type.fit_width(maximum_label, maxf(1.0, maximum_label.size.x - 2.0), 24, 17)
	if level_label != null:
		level_label.text = str(unit.level)
	_animate_health_bar(view, unit.current_hp, unit.max_hp)
	_update_enemy_visibility(unit)
	var sprite := _sprites.get(unit.id) as TextureRect
	if sprite != null:
		var animated := HeroVisuals.animation(sprite)
		if animated != null:
			animated.call("set_alive", unit.is_alive())
		if not unit.is_alive():
			_kill_tween(_sprite_tweens, sprite)
			sprite.scale = _base_sprite_scales[unit.id]
			sprite.modulate = Color.WHITE if animated is EnemySpriteAnimation else DEFEATED_TINT
		elif unit.current_hp == unit.max_hp:
			_kill_tween(_sprite_tweens, sprite)
			sprite.scale = _base_sprite_scales[unit.id]
			sprite.modulate = Color.WHITE

func update_wave(wave_number: int, total_waves: int) -> void:
	_refresh_active_phase()
	if _wave_number_label != null:
		_wave_number_label.text = str(wave_number)
	if _wave_total_label != null:
		_wave_total_label.text = "/%d" % total_waves
	if is_instance_valid(_emerald_wave_bar):
		_emerald_wave_bar.call("set_wave", wave_number, total_waves)
	if is_instance_valid(_phase_label):
		_phase_label.text = "Onda %d/%d" % [wave_number, total_waves]
	_layout_chapter_text()

func set_battle_status(status: StringName) -> void:
	if _combat_status_label == null:
		return
	_battle_status = status
	var chip := _root.get_node("Combate/Indicadores_do_Combate/chip_combat") as TextureRect
	var surface := chip.get_child(0) as Panel
	var victory := status == &"victory" and not _paused_visual
	if surface != null:
		var normal_fill := Color("#073c31") if status in [&"combat", &"walking"] and not _paused_visual else Illustrated.DEEP
		var normal_edge := Color("#237d50") if status in [&"combat", &"walking"] and not _paused_visual else Illustrated.EDGE
		if _root.has_node("Fundo_Base/IllustratedAdventureBackdrop") and not victory:
			surface.add_theme_stylebox_override("panel", Illustrated.cozy("status_combat" if status in [&"combat", &"walking"] and not _paused_visual else "status_neutral"))
		else:
			surface.add_theme_stylebox_override("panel", Illustrated.surface(Color("#9c6728") if victory else normal_fill, Illustrated.GOLD if victory else normal_edge, 22))
	var ribbon := chip.get_node_or_null("VictoryRibbon") as TextureRect
	if ribbon != null:
		ribbon.visible = victory and ribbon.texture != null
		if surface != null:
			surface.visible = not ribbon.visible
	if victory and ribbon != null and ribbon.visible:
		_combat_status_label.hide()
		_status_dot.hide()
	else:
		_combat_status_label.show()
		_status_dot.visible = not _root.has_node("Fundo_Base/IllustratedAdventureBackdrop")
	if _paused_visual:
		_combat_status_label.text = "Pausado"
		_set_status_dot(Design.GOLD)
		_combat_status_label.add_theme_color_override("font_color", Design.STAT_VALUE_COLOR)
		return
	match status:
		&"walking":
			_combat_status_label.text = "Explorando"
			_set_status_dot(Color("#68d88b"))
			_combat_status_label.add_theme_color_override("font_color", Color(0.76, 0.91, 0.72, 1.0))
		&"encounter":
			_combat_status_label.text = "Encontro"
			_set_status_dot(Color("#e9b65f"))
			_combat_status_label.add_theme_color_override("font_color", Color(1.0, 0.83, 0.62, 1.0))
		&"defeat":
			_combat_status_label.text = "DERROTA"
			_set_status_dot(Color("#e47780"))
			_combat_status_label.add_theme_color_override("font_color", Color(1.0, 0.55, 0.58, 1.0))
		&"victory":
			_combat_status_label.text = "VITÓRIA"
			_set_status_dot(Color("#e9b65f"))
			_combat_status_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.58, 1.0))
		_:
			_combat_status_label.text = "Em combate"
			_set_status_dot(Color("#68d88b"))
			_combat_status_label.add_theme_color_override("font_color", Color("#83e6a3"))

func restore_unit(unit: CombatantData) -> void:
	_ensure_enemy_view(unit)
	if not _unit_views.has(unit.id):
		return
	var view: Dictionary = _unit_views[unit.id]
	var current_label := view.get("current_hp_label") as Label
	var maximum_label := view.get("maximum_hp_label") as Label
	var level_label := view.get("level_label") as Label
	if current_label != null:
		current_label.text = str(unit.current_hp)
		Type.fit_width(current_label, maxf(1.0, current_label.size.x - 2.0), 24, 17)
		var hp_ratio := float(unit.current_hp) / float(maxi(1, unit.max_hp))
		current_label.add_theme_color_override("font_color", Color("#ffb7be") if hp_ratio <= 0.25 else Type.INK)
	if maximum_label != null:
		maximum_label.text = str(unit.max_hp)
		Type.fit_width(maximum_label, maxf(1.0, maximum_label.size.x - 2.0), 24, 17)
	if level_label != null:
		level_label.text = str(unit.level)
	_set_health_bar_immediately(view, unit.current_hp, unit.max_hp)
	_update_enemy_visibility(unit)
	var sprite := _sprites.get(unit.id) as TextureRect
	if sprite != null:
		_kill_tween(_sprite_tweens, sprite)
		sprite.scale = _base_sprite_scales.get(unit.id, Vector2.ONE)
		sprite.modulate = Color.WHITE if unit.is_alive() or HeroVisuals.animation(sprite) is EnemySpriteAnimation else DEFEATED_TINT
		var animated := HeroVisuals.animation(sprite)
		if animated != null:
			animated.call("set_alive", unit.is_alive())

func set_global_control_state(is_paused: bool, repeat_enabled: bool) -> void:
	if _combat_control_bar == null:
		return
	_combat_control_bar.call("set_control_state", is_paused, repeat_enabled)
	if _paused_visual != is_paused:
		for tween_variant in _bar_tweens.values() + _sprite_tweens.values():
			var tween := tween_variant as Tween
			if tween != null and tween.is_valid():
				if is_paused:
					tween.pause()
				else:
					tween.play()
	_paused_visual = is_paused
	set_battle_status(_battle_status)
func get_actor_root(unit_id: StringName) -> Control:
	var view: Dictionary = _unit_views.get(unit_id, {})
	return view.get("root") as Control

func get_actor_sprite(unit_id: StringName) -> TextureRect:
	return _sprites.get(unit_id) as TextureRect

func get_actor_health(unit_id: StringName) -> Control:
	var actor := get_actor_root(unit_id)
	if actor == null:
		return null
	var health := actor.get_node_or_null("Status") as Control
	if health == null:
		health = actor.get_node_or_null("Barra_HP_Inimigo") as Control
	return health

func _update_enemy_visibility(unit: CombatantData) -> void:
	if not unit.is_enemy:
		return
	var actor := get_actor_root(unit.id)
	var sprite := get_actor_sprite(unit.id)
	var health := get_actor_health(unit.id)
	if actor == null or sprite == null or health == null:
		return
	# Keep the root for reward popups and wave exit; a defeated body no longer blocks the lane.
	sprite.visible = unit.is_alive() or HeroVisuals.animation(sprite) is EnemySpriteAnimation
	health.visible = unit.is_alive() and unit.enemy_rank != &"boss"
	if unit.enemy_rank == &"boss":
		_update_boss_hud(unit)
	var shadow := actor.get_node_or_null("sprite_shadow") as Control
	if shadow != null:
		shadow.visible = unit.is_alive()

func _stable_body_rect(sprite: TextureRect) -> Rect2:
	var animated := HeroVisuals.animation(sprite)
	if animated != null and animated.has_method("get_idle_body_rect"):
		var body: Rect2 = animated.call("get_idle_body_rect")
		body.position += sprite.position
		return body
	return Rect2(sprite.position, sprite.size)

func get_actor_body_rect(unit_id: StringName) -> Rect2:
	var actor := get_actor_root(unit_id)
	if actor == null:
		return Rect2()
	var view: Dictionary = _unit_views.get(unit_id, {})
	var body: Rect2 = view.get("body_rect", Rect2())
	body.position += actor.position
	return body

func _health_position(preferred: Vector2, extent: Vector2, area_width: float, obstacles: Array[Rect2]) -> Vector2:
	var best := preferred
	var best_score := INF
	# Favor a small lateral adjustment over lifting a card far from its owner.
	# Use stable idle bounds, so attack frames cannot make the card jump.
	for lift in range(13):
		for shift in [0.0, -24.0, 24.0, -48.0, 48.0, -72.0, 72.0, -96.0, 96.0, -120.0, 120.0]:
			var pos := Vector2(clampf(preferred.x + float(shift), 8.0, area_width - extent.x - 8.0), maxf(HEALTH_TOP_LIMIT, preferred.y - float(lift) * 16.0))
			var rect := Rect2(pos, extent).grow(4.0)
			var blocked := false
			for obstacle in obstacles:
				if rect.intersects(obstacle):
					blocked = true
					break
			if blocked:
				continue
			var score := absf(pos.x - preferred.x) + absf(pos.y - preferred.y) * 1.6
			if score < best_score:
				best_score = score
				best = pos
		if best_score <= float(lift + 1) * 16.0 * 1.6:
			break
	# Unusually crowded fallback: lift above the obstacles, never below the feet.
	if best_score == INF:
		for attempt in range(obstacles.size() + 1):
			var next_y := best.y
			for obstacle in obstacles:
				if Rect2(best, extent).grow(4.0).intersects(obstacle):
					next_y = minf(next_y, obstacle.position.y - extent.y - HEALTH_GAP)
			if is_equal_approx(next_y, best.y):
				break
			best.y = next_y
		best.y = maxf(HEALTH_TOP_LIMIT, best.y)
	return best

func layout_actor_overlays() -> void:
	var area := _root.get_node("Combate") as Control
	var actors: Array[Dictionary] = []
	for unit_id in _unit_views:
		var actor := get_actor_root(unit_id)
		var sprite := get_actor_sprite(unit_id)
		var health := get_actor_health(unit_id)
		if actor == null or sprite == null or health == null or not actor.visible or not sprite.visible:
			continue
		actors.append({"actor": actor, "health": health, "body": get_actor_body_rect(unit_id)})
	# Painter's order follows the ground contact, independent of attack frames.
	actors.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var pa: Vector2 = (a["actor"] as Control).position
		var pb: Vector2 = (b["actor"] as Control).position
		return pa.x < pb.x if is_equal_approx(pa.y, pb.y) else pa.y < pb.y
	)
	var placed: Array[Rect2] = []
	for index in range(actors.size()):
		var entry: Dictionary = actors[index]
		var actor := entry["actor"] as Control
		var health := entry["health"] as Control
		var body: Rect2 = entry["body"]
		actor.z_index = 10 + index
		health.z_as_relative = false
		health.z_index = 30 + index
		if not health.visible:
			continue
		var center_x := body.get_center().x
		var on_screen := center_x >= 0.0 and center_x <= area.size.x
		health.modulate.a = 1.0 if on_screen else 0.0
		if not on_screen:
			continue
		if health.name == &"Status" and _root.has_node("Fundo_Base/IllustratedAdventureBackdrop"):
			var slot := 0
			for party_index in range(_party_slot_views.size()):
				if _party_slot_views[party_index]["root"] == actor:
					slot = 1 - party_index if (_party_slot_views[1]["root"] as Control).visible else 0
					break
			health.scale = Vector2.ONE
			health.position = Vector2(40 + slot * 510, 865) - actor.position
			continue
		health.scale = Vector2.ONE * (HERO_HEALTH_SCALE if health.name == &"Status" else 1.0)
		var extent := health.size * health.scale
		var preferred := Vector2(clampf(center_x - extent.x * 0.5, 8.0, area.size.x - extent.x - 8.0), maxf(HEALTH_TOP_LIMIT, body.position.y - extent.y - HEALTH_GAP))
		var obstacles: Array[Rect2] = []
		obstacles.append_array(placed)
		for other in actors:
			if other["actor"] != actor:
				obstacles.append(other["body"])
		var pos := _health_position(preferred, extent, area.size.x, obstacles)
		health.position = pos - actor.position
		placed.append(Rect2(pos, extent))

func _refresh_currency(balance: int) -> void:
	if _currency_label != null:
		_currency_label.text = _adventure_vm.format_currency(balance)

func show_enemy_reward(enemy_id: StringName, rewards: Dictionary) -> void:
	if bool(rewards.get("duplicate", false)):
		return
	var combat_area := _root.get_node("Combate") as Control
	var enemy_view: Dictionary = _unit_views.get(enemy_id, {})
	var enemy_root := enemy_view.get("root") as Control
	if combat_area == null or enemy_root == null:
		return
	var panel := PanelContainer.new()
	panel.name = "EnemyRewardPopup"
	panel.z_index = 25
	panel.set_meta("combat_reward_popup", true)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var content := VBoxContainer.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_theme_constant_override("separation", 4)
	panel.add_child(content)
	var coin_line := Label.new()
	coin_line.text = "+%s moedas" % _adventure_vm.format_currency(int(rewards.get("coins", 0)))
	coin_line.add_theme_font_override("font", FEEDBACK_TITLE_FONT)
	coin_line.add_theme_font_size_override("font_size", 22)
	coin_line.add_theme_color_override("font_color", Color(1.0, 0.84, 0.57, 1.0))
	coin_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(coin_line)
	var item_count := 0
	var critical_count := 0
	for item_variant in rewards.get("items", []):
		var item: Dictionary = item_variant
		var item_line := Label.new()
		item_line.text = "%s ×%d" % [str(item.get("display_name", "Item")), int(item.get("quantity", 0))]
		item_line.add_theme_font_override("font", FEEDBACK_BODY_FONT)
		item_line.add_theme_font_size_override("font_size", 20)
		item_line.add_theme_color_override("font_color", Design.TEXT)
		item_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		content.add_child(item_line)
		item_count += 1
		if bool(item.get("critical", false)):
			critical_count += 1
	if critical_count > 0:
		var critical_line := Label.new()
		critical_line.text = "DROP CRÍTICO · QUANTIDADE DOBRADA"
		critical_line.add_theme_font_override("font", FEEDBACK_TITLE_FONT)
		critical_line.add_theme_font_size_override("font_size", 17)
		critical_line.add_theme_color_override("font_color", Color(1.0, 0.68, 0.38, 1.0))
		critical_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		content.add_child(critical_line)
	var style := _make_reward_panel_style()
	style.content_margin_left = 14.0
	style.content_margin_top = 10.0
	style.content_margin_right = 14.0
	style.content_margin_bottom = 10.0
	panel.add_theme_stylebox_override("panel", style)
	var popup_width := 320.0
	var popup_height := 56.0 + float(item_count + critical_count) * 27.0
	panel.custom_minimum_size = Vector2(popup_width, popup_height)
	combat_area.add_child(panel)
	panel.position = Vector2(
		clampf(enemy_root.position.x + 54.0 - popup_width * 0.5, 12.0, combat_area.size.x - popup_width - 12.0),
		maxf(118.0, enemy_root.position.y - 255.0)
	)
	panel.modulate.a = 0.0
	var tween := Design.motion(self, panel)
	tween.tween_property(panel, "modulate:a", 1.0, Design.FAST_TRANSITION)
	tween.tween_interval(0.45)
	tween.tween_property(panel, "position:y", panel.position.y - 42.0, 1.15)
	tween.parallel().tween_property(panel, "modulate:a", 0.0, 1.15)
	tween.finished.connect(panel.queue_free)

func show_wave_reward_summary(summary: Dictionary, over_end_screen: bool = false) -> void:
	_clear_wave_summary()
	var detailed := over_end_screen
	for reward in summary.get("experience_by_hero", []):
		if int(reward.get("levels_gained", 0)) > 0:
			detailed = true
	var layer := Control.new()
	layer.name = "WaveRewardSummary"
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.z_index = 150
	add_child(layer)
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_wave_summary_layer = layer
	var panel := PanelContainer.new()
	panel.name = "WaveRewardPanel"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hud_top := 0.0
	var shell := get_tree().current_scene
	if shell != null and shell.has_node("GlobalHeader"):
		hud_top = (shell.get_node("GlobalHeader") as Control).position.y
	panel.position = Vector2(28.0, 370.0 + hud_top if not detailed else 545.0 + hud_top)
	layer.add_child(panel)
	var style := _make_reward_panel_style()
	style.content_margin_left = 20.0
	style.content_margin_top = 8.0
	style.content_margin_right = 20.0
	style.content_margin_bottom = 8.0
	panel.add_theme_stylebox_override("panel", style)
	var content := VBoxContainer.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_theme_constant_override("separation", 2)
	panel.add_child(content)
	var heading := Label.new()
	heading.text = ("Recompensas · Onda %d" if detailed else "Onda %d concluída") % int(summary.get("wave", 0))
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_override("font", FEEDBACK_TITLE_FONT)
	heading.add_theme_font_size_override("font_size", 25)
	heading.add_theme_color_override("font_color", Design.GOLD)
	content.add_child(heading)
	var reward_lines: Array[String] = ["Moedas: +%s" % _adventure_vm.format_currency(int(summary.get("coins", 0)))]
	for hero_variant in summary.get("experience_by_hero", []):
		var hero_reward: Dictionary = hero_variant
		var hero_line := "%s: +%d XP" % [str(hero_reward.get("display_name", "Herói")), int(hero_reward.get("experience", 0))]
		if int(hero_reward.get("levels_gained", 0)) > 0:
			hero_line += " · NÍVEL %d" % int(hero_reward.get("level", 1))
		reward_lines.append(hero_line)
	for item_variant in summary.get("items", []):
		var item_reward: Dictionary = item_variant
		var item_line := "%s ×%d" % [str(item_reward.get("display_name", "Item")), int(item_reward.get("quantity", 0))]
		if int(item_reward.get("critical_count", 0)) > 0:
			item_line += " · CRÍTICO"
		reward_lines.append(item_line)
	if not detailed:
		var compact := PackedStringArray()
		var coins := int(summary.get("coins", 0))
		var experience := 0
		var item_count := 0
		for hero_reward in summary.get("experience_by_hero", []):
			experience += int(hero_reward.get("experience", 0))
		for item_reward in summary.get("items", []):
			item_count += int(item_reward.get("quantity", 0))
		if coins > 0:
			compact.append("+%s moedas" % _adventure_vm.format_currency(coins))
		if experience > 0:
			compact.append("+%d XP (equipe)" % experience)
		if item_count > 0:
			compact.append("+%d itens" % item_count)
		reward_lines.clear()
		if not compact.is_empty():
			reward_lines.append("  ·  ".join(compact))
	for reward_line in reward_lines:
		var line := Label.new()
		line.text = reward_line
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.add_theme_font_override("font", FEEDBACK_BODY_FONT)
		line.add_theme_font_size_override("font_size", 21)
		line.add_theme_color_override("font_color", Color(0.92, 0.86, 0.91, 1.0))
		content.add_child(line)
	panel.custom_minimum_size = Vector2(480.0 if detailed else 0.0, 36.0 + float(reward_lines.size() + 1) * 24.0)
	panel.size = panel.custom_minimum_size
	if detailed:
		panel.position.x = (get_viewport().get_visible_rect().size.x - panel.size.x) * 0.5
	panel.modulate.a = 0.0
	var lifetime := 6.0 if detailed else 2.0
	var tween := Design.motion(self, panel)
	tween.tween_property(panel, "modulate:a", 1.0, Design.FAST_TRANSITION)
	tween.tween_interval(maxf(0.5, lifetime - 0.8 - Design.FAST_TRANSITION))
	tween.tween_property(panel, "modulate:a", 0.0, 0.8)
	_wave_summary_tween = tween
	tween.finished.connect(_clear_wave_summary)

func _make_reward_panel_style() -> StyleBoxFlat:
	return Emerald.panel_style(Color(0.06, 0.19, 0.17, 0.88), Emerald.EDGE)

func _clear_wave_summary() -> void:
	if _wave_summary_tween != null and _wave_summary_tween.is_running():
		_wave_summary_tween.kill()
	_wave_summary_tween = null
	if is_instance_valid(_wave_summary_layer):
		_wave_summary_layer.hide()
		_wave_summary_layer.queue_free()
	_wave_summary_layer = null

func show_attack_feedback(attacker_id: StringName, target_id: StringName, _damage: int, target_defeated: bool) -> void:
	var attacker_sprite := _sprites.get(attacker_id) as TextureRect
	if attacker_sprite != null and HeroVisuals.animation(attacker_sprite) == null:
		_animate_sprite(attacker_sprite, false)
	if target_defeated:
		return
	var target_sprite := _sprites.get(target_id) as TextureRect
	if target_sprite != null:
		var animated := HeroVisuals.animation(target_sprite)
		if animated is EnemySpriteAnimation:
			animated.call("hit")
		else:
			_animate_sprite(target_sprite, true)

func show_battle_end(victory: bool, _wave_number: int) -> void:
	# Compatibility for terminal states (for example, an empty party).
	if victory:
		_show_combat_notice("FASE CONCLUÍDA", Design.SUCCESS_SURFACE, Design.SUCCESS_OUTLINE, Design.SUCCESS_TEXT)
	else:
		_show_combat_notice("EQUIPE DERROTADA", Design.DESTRUCTIVE_SURFACE, Design.DESTRUCTIVE_OUTLINE, Design.DESTRUCTIVE_TEXT)

func show_enemy_ability_feedback(_enemy_id: StringName, ability_id: StringName, _duration: float) -> void:
	var content := preload("res://scripts/combat/enemy_content_catalog.gd")
	var ability := content.get_ability(ability_id)
	var caption := ability.display_name if ability != null else String(ability_id).replace("_", " ").capitalize()
	_show_combat_notice("HABILIDADE INIMIGA\n%s" % caption, Color("#48351f"), Color("#d1aa66"), Color("#ffe0a2"))

func show_boss_phase_feedback(_enemy_id: StringName, phase_id: StringName, _duration: float) -> void:
	var caption := String(phase_id).replace("_", " ").capitalize()
	_show_combat_notice("NOVA FASE DO CHEFE\n%s" % caption, Color("#48351f"), Color("#d1aa66"), Color("#ffe0a2"))

func reset_for_new_battle() -> void:
	prepare_enemy_views([])
	_clear_wave_summary()
	_clear_enemy_reward_popups()
	set_battle_status(&"walking")
	update_wave(0, _adventure_vm.total_waves())
	for sprite in _sprites.values():
		var sprite_control := sprite as TextureRect
		if not is_instance_valid(sprite_control):
			continue
		_kill_tween(_sprite_tweens, sprite_control)
		sprite_control.scale = Vector2.ONE
		sprite_control.modulate = Color.WHITE

func _clear_enemy_reward_popups() -> void:
	var combat_area := _root.get_node_or_null("Combate") as Control
	if combat_area == null:
		return
	for child in combat_area.get_children():
		if child.has_meta("combat_reward_popup"):
			if child is CanvasItem:
				child.hide()
			child.queue_free()

func _setup_unit_views() -> void:
	var tigran_root := _root.get_node("Combate/tigran") as Control
	var tigran_status := tigran_root.get_node("Status") as Control
	_party_slot_views.append({
		"root": tigran_root,
		"sprite": tigran_root.get_node("placeholder_tigran"),
		"name_label": tigran_status.get_node("Tigran"),
		"level_label": tigran_status.get_node("12"),
		"current_hp_label": tigran_status.get_node("840"),
		"maximum_hp_label": tigran_status.get_node("960"),
		"track": tigran_status.get_node("Barra/bar_track"),
		"fill": tigran_status.get_node("Barra/bar_hp_fill"),
	})

	var fyra_root := _root.get_node("Combate/fyra") as Control
	var fyra_status := fyra_root.get_node("Status") as Control
	_party_slot_views.append({
		"root": fyra_root,
		"sprite": fyra_root.get_node("placeholder_fyra"),
		"name_label": fyra_status.get_node("Fyra"),
		"level_label": fyra_status.get_node("11"),
		"current_hp_label": fyra_status.get_node("615"),
		"maximum_hp_label": fyra_status.get_node("780"),
		"track": fyra_status.get_node("Barra/bar_track"),
		"fill": fyra_status.get_node("Barra/bar_hp_fill"),
	})

	_unit_views[&"slime"] = {
		"root": _root.get_node("Combate/slime"),
		"track": _root.get_node("Combate/slime/Barra_HP_Inimigo/bar_enemy_track"),
		"fill": _root.get_node("Combate/slime/Barra_HP_Inimigo/bar_enemy_fill"),
	}
	_unit_views[&"mushroom"] = {
		"root": _root.get_node("Combate/mushroom"),
		"track": _root.get_node("Combate/mushroom/Barra_HP_Inimigo/bar_enemy_track"),
		"fill": _root.get_node("Combate/mushroom/Barra_HP_Inimigo/bar_enemy_fill"),
	}
	_sprites[&"slime"] = _root.get_node("Combate/slime/placeholder_slime")
	_sprites[&"mushroom"] = _root.get_node("Combate/mushroom/placeholder_mushroom")
	for unit_id in _sprites:
		var sprite := _sprites[unit_id] as TextureRect
		sprite.pivot_offset = sprite.size * 0.5
		_base_sprite_scales[unit_id] = sprite.scale
		_unit_views[unit_id]["body_rect"] = _stable_body_rect(sprite)

func _setup_wave_views() -> void:
	var segments_root := _root.get_node("Regiao/Painel_Regiao/Progresso/Segmentos")
	_wave_segments.append(segments_root.get_node("wave_segment_complete") as TextureRect)
	for index in range(2, 7):
		_wave_segments.append(segments_root.get_node("wave_segment_complete_%d" % index) as TextureRect)
	_wave_segments.append(segments_root.get_node("wave_segment_empty") as TextureRect)
	for index in range(2, 5):
		_wave_segments.append(segments_root.get_node("wave_segment_empty_%d" % index) as TextureRect)

func _animate_health_bar(view: Dictionary, current_hp: int, max_hp: int) -> void:
	var fill := view.get("fill") as TextureRect
	var track := view.get("track") as TextureRect
	if fill == null or track == null:
		return
	var ratio := clampf(float(current_hp) / float(maxi(1, max_hp)), 0.0, 1.0)
	var available_width := maxf(0.0, track.size.x - 2.0 * fill.position.x)
	var destination := Vector2(available_width * ratio, fill.size.y)
	_kill_tween(_bar_tweens, fill)
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_QUAD)
	tween.set_ease(Tween.EASE_OUT)
	_bar_tweens[fill] = tween
	tween.tween_property(fill, "size", destination, BAR_TWEEN_DURATION)
	tween.finished.connect(_forget_tween.bind(_bar_tweens, fill, tween.get_instance_id()))
	if _paused_visual:
		tween.pause()

func _animate_sprite(sprite: TextureRect, takes_damage: bool) -> void:
	_kill_tween(_sprite_tweens, sprite)
	var base_scale: Vector2 = _base_sprite_scales.get(_unit_id_for_sprite(sprite), Vector2.ONE)
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_QUAD)
	tween.set_ease(Tween.EASE_OUT)
	_sprite_tweens[sprite] = tween
	tween.tween_property(sprite, "scale", base_scale if HeroVisuals.animation(sprite) != null else base_scale * 1.045, 0.07)
	if takes_damage:
		tween.parallel().tween_property(sprite, "modulate", HIT_TINT, 0.06)
	tween.tween_property(sprite, "scale", base_scale, 0.12)
	if takes_damage:
		tween.parallel().tween_property(sprite, "modulate", Color.WHITE, 0.12)
	tween.finished.connect(_forget_tween.bind(_sprite_tweens, sprite, tween.get_instance_id()))

func _unit_id_for_sprite(sprite: TextureRect) -> StringName:
	for unit_id in _sprites:
		if _sprites[unit_id] == sprite:
			return unit_id
	return &""

func _kill_tween(tween_map: Dictionary, target: Control) -> void:
	if not tween_map.has(target):
		return
	var tween := tween_map[target] as Tween
	tween_map.erase(target)
	if tween != null and tween.is_valid():
		tween.kill()

func _forget_tween(tween_map: Dictionary, target: Control, tween_id: int) -> void:
	if is_instance_valid(tween_map.get(target)) and (tween_map.get(target) as Tween).get_instance_id() == tween_id:
		tween_map.erase(target)

# Presentation only: preserve the original node paths and dynamic wave textures.
func _apply_modern_adventure_surfaces() -> void:
	for path in ["Regiao/strip_region", "Habilidades/strip_skills"]:
		var strip := _root.get_node_or_null(path) as TextureRect
		if strip != null:
			strip.hide()
			Design.backdrop(strip.get_parent() as Control, Design.BACKGROUND, Design.BACKGROUND)
	for path in ["Regiao/Painel_Regiao/panel_region_info", "Habilidades/Painel_Habilidades/panel_skills", "Regiao/Painel_Regiao/Onda/chip_wave"]:
		var artwork := _root.get_node_or_null(path) as TextureRect
		if artwork != null:
			artwork.hide()
			Design.backdrop(artwork.get_parent() as Control, Design.SURFACE, Design.BORDER)
	var region := _root.get_node("Regiao/Painel_Regiao") as Control
	region.position.y = 12.0
	var region_surface := region.get_child(0) as Panel
	if region_surface != null:
		var region_style := Design.surface(Color("#34263f"), Design.GOLD.darkened(0.42))
		region_style.set_border_width_all(3)
		region_surface.add_theme_stylebox_override("panel", region_style)
	var region_art := TextureRect.new()
	region_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	region_art.texture = preload("res://ui/region_forest_backdrop.svg")
	region_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	region_art.stretch_mode = TextureRect.STRETCH_SCALE
	region.add_child(region_art)
	region.move_child(region_art, 1)
	region_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	region_art.offset_left = 3.0
	region_art.offset_top = 3.0
	region_art.offset_right = -3.0
	region_art.offset_bottom = -3.0
	var chapter := region.get_node("CAPITULO_01") as Label
	_chapter_label = chapter
	Design.label_style(chapter, Design.FONT_EMPHASIS, 27, Design.MUTED)
	chapter.position.y = 20.0
	var heading := region.get_node("Floresta_Encantada") as Label
	_region_heading = heading
	heading.add_theme_color_override("font_color", Design.TEXT)
	heading.add_theme_font_size_override("font_size", 46)
	heading.position.y = 49.0
	heading.size.x = 630.0
	var wave := region.get_node("Onda/18") as Label
	wave.add_theme_color_override("font_color", Design.STAT_VALUE_COLOR)
	var skill_heading := _root.get_node("Habilidades/Painel_Habilidades/HABILIDADES_EQUIPADAS") as Label
	skill_heading.add_theme_color_override("font_color", Design.TEXT)
	var track := region.get_node("Progresso/Segmentos/wave_track") as TextureRect
	track.hide()
	Design.backdrop(track.get_parent() as Control, Design.BACKGROUND, Design.BORDER)

	# Keep original skill icons, cooldown labels and input targets intact.
	var skills := _root.get_node("Habilidades/Painel_Habilidades") as Control
	_add_adventure_tint(skills, Color("#51334e"))
	for slot in skills.find_children("Espaco_da_Habilidade", "Control", true, false):
		var slot_control := slot as Control
		for child in slot_control.get_children():
			if String(child.name).ends_with("_backing") or child.name == &"skill_slot":
				(child as CanvasItem).hide()
		Design.backdrop(slot_control, Design.ELEVATED, Design.ACTION_OUTLINE)
		var cooldown := slot_control.get_node_or_null("chip_cooldown") as TextureRect
		if cooldown != null:
			cooldown.texture = null
			Design.backdrop(cooldown, Design.BACKGROUND, Design.BORDER)
	for divider_name in ["divider_heading", "divider_heading_2"]:
		var divider := skills.get_node_or_null(divider_name) as CanvasItem
		if divider != null:
			divider.hide()

	# Shared typography and surfaces, without moving actor roots or HP fills.
	skill_heading.text = "Habilidades equipadas"
	Design.label_style(skill_heading, Design.FONT_EMPHASIS, 32, Design.TEXT)
	skill_heading.position.x = 110.0
	skill_heading.size.x = skills.size.x - 220.0
	skill_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var title_surface := Design.backdrop(skill_heading, Design.BACKGROUND, Design.ACTION_OUTLINE.darkened(0.18))
	var title_style := Design.surface(Design.BACKGROUND, Design.ACTION_OUTLINE.darkened(0.18))
	title_style.set_corner_radius_all(9)
	title_style.border_color = Design.ACTION_OUTLINE.lerp(Design.GOLD, 0.22)
	title_style.set_border_width_all(2)
	title_surface.add_theme_stylebox_override("panel", title_style)
	title_surface.show_behind_parent = true
	for slot in skills.find_children("Espaco_da_Habilidade", "Control", true, false):
		var control := slot as Control
		var holder := control.get_parent() as Control
		holder.position.x += -24.0 if holder.position.x < 160.0 else 8.0
		control.size = Vector2(159.0, 136.0)
		var hue := Design.GOLD if holder.name == &"Habilidade_Rasgar" else Color("#9b77c9")
		if holder.name == &"Habilidade_Brasa":
			hue = Color("#d47b91")
		var gradient := TextureRect.new()
		gradient.mouse_filter = Control.MOUSE_FILTER_IGNORE
		gradient.texture = Design.rarity_texture(hue)
		gradient.modulate.a = 0.85
		var slot_surface := control.get_child(0) as Panel
		if slot_surface != null:
			slot_surface.add_theme_stylebox_override("panel", Design.surface(Design.SURFACE.lerp(hue, 0.055), Design.ACTION_OUTLINE.lerp(hue, 0.48)))
		gradient.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		control.add_child(gradient)
		control.move_child(gradient, 1)
		gradient.position = Vector2(3.0, 3.0)
		gradient.size = control.size - Vector2(6.0, 6.0)
		for child in control.get_children():
			if String(child.name).begins_with("icon_skill_"):
				var artwork := child as TextureRect
				Design.center_ink(artwork, Rect2(20.0, 6.0, 119.0, 119.0))
			elif child.name == &"chip_cooldown" or child is Label:
				(child as Control).position += Vector2(24.0, 15.0)
		for child in holder.get_children():
			if child is Label:
				var caption := child as Label
				caption.position = Vector2(0.0, 142.0)
				caption.size = Vector2(159.0, 34.0)
				caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				Design.label_style(caption, Design.FONT_BODY, 28, Design.TEXT)
	for view in _party_slot_views:
		_style_party_health(view)
	for group_name in ["Habilidades_do_Heroi_Tigran", "Habilidades_do_Heroi_Fyra"]:
		var group := skills.get_node(group_name) as Control
		for child in group.get_children():
			if child is Label:
				var hero_name := child as Label
				hero_name.add_theme_font_override("font", Design.FONT_EMPHASIS)
				hero_name.add_theme_font_size_override("font_size", 30)
	var group_divider := skills.get_node("Habilidades_do_Heroi_Fyra/divider_heroes") as TextureRect
	group_divider.modulate = Color(1.0, 1.0, 1.0, 0.65)
	for artwork in _root.find_children("panel_character_status", "TextureRect", true, false):
		var status := artwork.get_parent() as Control
		(artwork as TextureRect).hide()
		var health_surface := Design.backdrop(status, Color(Design.BACKGROUND, 0.97), Design.ACTION_OUTLINE)
		var health_style := Design.surface(Color(Design.BACKGROUND, 0.97), Design.ACTION_OUTLINE.lerp(Design.GOLD, 0.15))
		health_style.set_corner_radius_all(15)
		health_surface.add_theme_stylebox_override("panel", health_style)

	# Keep the status label and icon driven by the existing combat state.
	var indicators := _root.get_node("Combate/Indicadores_do_Combate") as Control
	indicators.z_index = 50
	var status_chip := indicators.get_node("chip_combat") as TextureRect
	status_chip.texture = null
	Design.backdrop(status_chip, Color(Design.BACKGROUND, 0.94), Design.BORDER)
	var status_label := indicators.get_node("EM_COMBATE") as Label
	status_label.add_theme_font_override("font", Design.FONT_EMPHASIS)
	status_label.add_theme_font_size_override("font_size", 29)
	status_label.position.y = 13.0
	status_label.size.y = 46.0
	var old_dot := indicators.get_node("indicator_combat") as TextureRect
	old_dot.hide()
	old_dot.texture = null
	_status_dot = Panel.new()
	_status_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	indicators.add_child(_status_dot)
	_status_dot.position = Vector2(18.0, 25.0)
	_status_dot.size = Vector2(24.0, 24.0)
	_status_dot.z_index = 2
	_set_status_dot(Color("#68d88b"))
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.position.x = 46.0
	status_label.size.x = 198.0

	var map_button := region.get_node("Botao_Mapa") as TextureRect
	map_button.texture = null
	var map_surface := Design.backdrop(map_button)
	map_surface.add_theme_stylebox_override("panel", Design.fantasy_action_surface())
	var map_icon := TextureRect.new()
	map_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_icon.texture = preload("res://ui/emerald/adventure_icons/map.png")
	map_button.add_child(map_icon)
	Design.center_ink(map_icon, Rect2((map_button.size.x - 76.0) * 0.5, 8.0, 76.0, 53.0))
	var map_caption := Design.make_label("Mapa", Design.FONT_EMPHASIS, 26, Design.TEXT)
	map_button.add_child(map_caption)
	map_caption.position = Vector2(0.0, 62.0)
	map_caption.size = Vector2(map_button.size.x, 30.0)
	map_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	map_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	map_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_button.stretch_mode = TextureRect.STRETCH_SCALE
	map_caption.add_theme_color_override("font_color", Design.STAT_VALUE_COLOR)

	# The active battle phase can differ from the next unlocked phase.
	_phase_label = Design.make_label("", Design.FONT_EMPHASIS, 30, Design.STAT_VALUE_COLOR)
	region.add_child(_phase_label)
	_phase_label.position = Vector2(790.0, 18.0)
	_phase_label.size = Vector2(190.0, 38.0)
	var wave_chip := region.get_node("Onda") as Control
	wave_chip.position.y = 64.0
	wave_chip.scale = Vector2(1.0, 0.85)
	_phase_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var phase_surface := Design.backdrop(_phase_label, Color("#251a30"), Design.GOLD.darkened(0.18))
	phase_surface.show_behind_parent = true
	_refresh_active_phase()
	for segment in _wave_segments:
		var fill := Panel.new()
		fill.name = "ModernWaveFill"
		fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fill.add_theme_stylebox_override("panel", _wave_style(Design.BORDER))
		segment.texture = null
		segment.add_child(fill)
		fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _apply_emerald_adventure() -> void:
	var region := _root.get_node("Regiao") as Control
	region.position.y = 0.0
	for child in region.get_children():
		if child is Panel or child is TextureRect:
			child.hide()
	var panel := region.get_node("Painel_Regiao") as Control
	Emerald.rect(panel, Rect2(340, 12, 360, 146))
	panel.clip_contents = false
	for child in panel.get_children():
		if child is Panel or child is TextureRect:
			child.hide()
	var region_title_plate := Panel.new()
	region_title_plate.name = "CompactRegionTitlePlate"
	region_title_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	region_title_plate.add_theme_stylebox_override("panel", Emerald.panel_style(Color("#203c38"), Emerald.GOLD))
	panel.add_child(region_title_plate)
	panel.move_child(region_title_plate, 0)
	Emerald.rect(region_title_plate, Rect2(0, 6, 360, 52))
	var emblem := panel.get_node("forest_emblem") as TextureRect
	emblem.show()
	emblem.texture = Emerald.art("forest_emblem", emblem.texture)
	Emerald.fit(emblem, Rect2(8, 13, 34, 36))
	_chapter_label.hide()
	Type.label(_region_heading, Type.FONT_BODY, 35, Type.GOLD_INK, true)
	_region_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_region_heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_region_heading.clip_text = true
	Emerald.rect(_region_heading, Rect2(43, 6, 309, 52))
	_phase_label.name = "PhaseWaveText"
	Type.label(_phase_label, Type.FONT_BODY, 31, Type.INK)
	_phase_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_phase_label.clip_text = true
	Emerald.rect(_phase_label, Rect2(0, 60, 360, 38))
	for child in _phase_label.get_children():
		if child is Panel:
			child.hide()
	var wave_chip := panel.get_node("Onda") as Control
	wave_chip.hide()
	var progress := panel.get_node("Progresso") as Control
	Emerald.rect(progress, Rect2(12, 109, 345, 29))
	var segments := progress.get_node("Segmentos") as Control
	segments.hide()
	_emerald_wave_bar = preload("res://scripts/ui/illustrated_wave_bar.gd").new()
	_emerald_wave_bar.name = "EmeraldWaveBar"
	progress.add_child(_emerald_wave_bar)
	Emerald.rect(_emerald_wave_bar, Rect2(0, 0, 309, 23))
	var boss := progress.get_node("badge_boss") as TextureRect
	boss.texture = preload("res://ui/emerald/boss_diamond.svg")
	Emerald.fit(boss, Rect2(314, -4, 31, 31))
	(panel.get_node("Proximo_chefe") as Label).hide()
	(panel.get_node("Guardiao_da_Floresta") as Label).hide()
	var map_button := panel.get_node("Botao_Mapa") as TextureRect
	map_button.show()
	Emerald.rect(map_button, Rect2(570, 24, 156, 108))
	map_button.texture = null
	var action_plate := Design.backdrop(map_button)
	action_plate.name = "MapActionPlate"
	action_plate.add_theme_stylebox_override("panel", Emerald.secondary_style("button"))
	map_button.set_meta("emerald_native", true)
	map_button.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	map_button.stretch_mode = TextureRect.STRETCH_SCALE
	for child in map_button.get_children():
		if child == action_plate:
			continue
		if child is Panel or child is NinePatchRect:
			(child as CanvasItem).hide()
		elif child is TextureRect:
			child.show()
			Emerald.fit(child, Rect2(50, 8, 56, 55))
			child.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		elif child is Label:
			Emerald.rect(child, Rect2(0, 66, 156, 36))
			child.text = "Mapa"
			Type.label(child, Type.FONT_SMALL, 28, Type.INK, true)
			child.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			child.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	panel.modulate = Color.WHITE
	panel.self_modulate = Color.WHITE
	_layout_chapter_text()
	var area := _root.get_node("Combate") as Control
	var base := area.get_node("Fundo") as ColorRect
	base.color = Emerald.DARK
	Emerald.rect(base, Rect2(0, -220, area.size.x, area.size.y + 220))
	var forest := area.get_node("background_forest") as TextureRect
	forest.position.y -= 220.0
	forest.size.y += 220.0
	forest.stretch_mode = TextureRect.STRETCH_SCALE
	# Existing terrain and forest images are still selected by JourneyController.
	var overlay := area.get_node("overlay_battlefield") as TextureRect
	overlay.hide()
	var indicators := area.get_node("Indicadores_do_Combate") as Control
	Emerald.rect(indicators, Rect2(28, -200, 1024, 108))
	var chip := indicators.get_node("chip_combat") as TextureRect
	Emerald.restyle(chip, Emerald.panel_style())
	var ribbon := TextureRect.new()
	ribbon.name = "VictoryRibbon"
	ribbon.texture = preload("res://ui/emerald/victory_plate.svg")
	ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ribbon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	chip.add_child(ribbon)
	ribbon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ribbon.hide()
	var victory_label := Type.FONT_DISPLAY
	var banner_text := Label.new()
	banner_text.text = "●  VITÓRIA"
	banner_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Type.label(banner_text, victory_label, 31, Color("#fff1cb"), true)
	ribbon.add_child(banner_text)
	banner_text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var status_label := indicators.get_node("EM_COMBATE") as Label
	Type.label(status_label, Type.FONT_TITLE, 29, Type.INK, true)
	var controls := indicators.get_node("Controles") as Control
	Emerald.rect(controls, Rect2(532, 0, 324, 108))
	controls.scale = Vector2.ONE
	# Keep the three actions in one row without changing the original map node or navigation.
	map_button.position = panel.get_global_transform().affine_inverse() * (indicators.get_global_transform() * Vector2(868, 0))
	for view in _party_slot_views:
		var health := (view["name_label"] as Label).get_parent() as Control
		Emerald.restyle(health, Emerald.panel_style(Color("#12302f"), Emerald.GOLD.darkened(0.2)))
		Emerald.add_plate(health, "teal", 2)
		Type.label(view["name_label"] as Label, Type.FONT_TITLE, 29, Type.INK, true)
		Type.label(view["level_label"] as Label, Type.FONT_SMALL, 24, Type.INK)
		Type.label(view["current_hp_label"] as Label, Type.FONT_NUMERIC, 24, Type.INK)
		Type.label(view["maximum_hp_label"] as Label, Type.FONT_NUMERIC, 24, Type.INK)
		for suffix_name in ["Rotulo", "HP", "NV"]:
			var suffix := health.get_node_or_null(suffix_name) as Label
			if suffix != null:
				Type.label(suffix, Type.FONT_SMALL, 22, Type.INK)
		var fill := view["fill"] as TextureRect
		fill.texture = preload("res://ui/emerald/hp_fill.svg")
		fill.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	# The illustration remains behind the compact skill panel.
	var skill_section := _root.get_node("Habilidades") as Control
	for child in skill_section.get_children():
		if child is Panel:
			child.hide()
	var skills := skill_section.get_node("Painel_Habilidades") as Control
	Emerald.rect(skills, Rect2(150, -64, 780, 244))
	skills.scale = Vector2.ONE
	# Translucent glass layer: no screen sampling or per-frame blur on mobile.
	for child in skills.get_children():
		if child is TextureRect or child is Panel:
			child.hide()
	var glass := TextureRect.new()
	glass.name = "EmeraldSkillGlass"
	glass.texture = preload("res://ui/emerald/skills_glass.svg")
	glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glass.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glass.stretch_mode = TextureRect.STRETCH_SCALE
	glass.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	skills.add_child(glass)
	skills.move_child(glass, 0)
	glass.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var title := skills.get_node("HABILIDADES_EQUIPADAS") as Label
	title.text = "Habilidades"
	Emerald.rect(title, Rect2(259, -26, 262, 48))
	title.z_index = 3
	Emerald.restyle(title, Emerald.panel_style(Color("#193d38"), Emerald.EDGE))
	Type.label(title, Type.FONT_TITLE, 32, Type.INK, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var title_plate := TextureRect.new()
	title_plate.texture = preload("res://ui/emerald/title_plate.svg")
	title_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	title.add_child(title_plate)
	title_plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title_plate.show_behind_parent = true
	var group_index := 0
	for group_name in ["Habilidades_do_Heroi_Tigran", "Habilidades_do_Heroi_Fyra"]:
		var group := skills.get_node(group_name) as Control
		Emerald.rect(group, Rect2(10 + group_index * 380, 27, 380, 208))
		for child in group.get_children():
			if child is Label:
				Emerald.rect(child, Rect2(0, 0, 380, 34))
				child.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				Type.label(child, Type.FONT_SMALL, 28, Type.SECONDARY)
			elif child is TextureRect and String(child.name).begins_with("marker_"):
				child.hide()
			elif child.name == &"divider_heroes":
				Emerald.rect(child, Rect2(0, 4, 2, 192))
		var index := 0
		for child in group.get_children():
			if not String(child.name).begins_with("Habilidade_"):
				continue
			var holder := child as Control
			Emerald.rect(holder, Rect2(5 + index * 185, 37, 180, 166))
			var slot := holder.get_node("Espaco_da_Habilidade") as Control
			Emerald.rect(slot, Rect2(36, 0, 108, 108))
			Emerald.restyle(slot, Emerald.panel_style(Color(0.06, 0.19, 0.17, 0.78), Emerald.GOLD.darkened(0.12)))
			for sub in slot.get_children():
				if sub is TextureRect and String(sub.name).begins_with("icon_skill_"):
					Emerald.fit(sub, Rect2(5, 5, 98, 98))
				elif sub is TextureRect and sub.name != &"indicator_auto":
					sub.hide()
				elif sub.name == &"indicator_auto":
					Emerald.rect(sub, Rect2(79, 5, 24, 24))
			for sub in holder.get_children():
				if sub is Label:
					Emerald.rect(sub, Rect2(0, 112, 180, 52))
					Type.label(sub, Type.FONT_SMALL, 24, Type.INK)
					sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
					sub.max_lines_visible = 2
					sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
					sub.vertical_alignment = VERTICAL_ALIGNMENT_TOP
					sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			index += 1
		group_index += 1
	var guild := Emerald.label(skill_section, "Guilda", Rect2(12, 177, 132, 34), 28)
	guild.modulate.a = 0.55
	var forge := Button.new()
	forge.name = "EmeraldForgeShortcut"
	forge.text = "Ferreiro"
	forge.icon = Emerald.art("anvil", preload("res://ui/emerald/anvil.svg"))
	forge.add_theme_constant_override("icon_max_width", 35)
	forge.add_theme_font_override("font", Type.FONT_BODY)
	forge.add_theme_font_size_override("font_size", 26)
	forge.add_theme_stylebox_override("normal", Emerald.panel_style())
	forge.add_theme_stylebox_override("pressed", Emerald.panel_style(Emerald.SURFACE, Emerald.GOLD))
	forge.focus_mode = Control.FOCUS_NONE
	skill_section.add_child(forge)
	Emerald.rect(forge, Rect2(930, 177, 144, 34))
	forge.pressed.connect(func() -> void:
		var shell := get_tree().current_scene
		if shell != null and shell.has_method("navigate"):
			shell.call("navigate", &"equipment")
			var screen: Node = shell.get("screen")
			var feedback := screen.get_node_or_null("VisualFeedback")
			if feedback != null:
				feedback.call_deferred("_open_reforge")
	)

# Measure both text runs instead of leaving unrelated fixed-width columns.
func _layout_chapter_text() -> void:
	if not is_instance_valid(_emerald_wave_bar):
		return
	if _root.has_node("Fundo_Base/IllustratedAdventureBackdrop"):
		Type.fit_width(_region_heading, 650.0, 35, 24)
		return
	Type.fit_width(_region_heading, 305.0, 35, 21)
	_region_heading.size = Vector2(309, 52)
	Type.fit_width(_phase_label, 356.0, 31, 24)
	_phase_label.size = Vector2(360, 38)


func _wave_style(ink: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#1c3435") if ink == Design.BORDER else Color("#244742").lerp(Color("#65c99b"), clampf((ink.r - Design.BORDER.r) / maxf(0.01, Design.GOLD.r - Design.BORDER.r), 0.0, 1.0))
	if ink == Design.GOLD:
		style.bg_color = Color("#65c99b")
		style.border_color = Color("#c1edb0")
		style.set_border_width_all(2)
	style.set_corner_radius_all(7)
	style.border_color = Color("#82b3a0") if ink != Design.BORDER else Color("#4d7469")
	style.set_border_width_all(1)
	return style

func _refresh_skill_preview(index: int, unit: CombatantData) -> void:
	var skills := _root.get_node("Habilidades/Painel_Habilidades") as Control
	var group := skills.get_node("Habilidades_do_Heroi_Tigran" if index == 0 else "Habilidades_do_Heroi_Fyra") as Control
	var title := group.get_node("TIGRAN" if index == 0 else "FYRA") as Label
	group.visible = unit != null
	if unit == null:
		return
	title.text = unit.display_name.to_upper()
	var empty := group.get_node_or_null("EmptySkills") as Label
	if empty == null:
		empty = Label.new()
		empty.name = "EmptySkills"
		empty.text = "Nenhuma habilidade equipada"
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty.mouse_filter = Control.MOUSE_FILTER_IGNORE
		Type.label(empty, Type.FONT_BODY, 25, Type.SECONDARY)
		group.add_child(empty)
		Emerald.rect(empty, Rect2(15, 48, 350, 105))
	var has_visible_skill := false
	var slot_index := 0
	for child in group.get_children():
		if String(child.name).begins_with("Habilidade_"):
			var holder := child as Control
			var skill_id: StringName = unit.equipped_skills[slot_index] if slot_index < unit.equipped_skills.size() else &""
			var definition := SkillCatalogScript.get_skill(skill_id, unit.species_id, unit.talent_ranks)
			var illustrated := skills.has_node("IllustratedSkillSurface")
			holder.visible = illustrated or not definition.is_empty()
			if not definition.is_empty():
				has_visible_skill = true
				var area := holder.get_node("Espaco_da_Habilidade") as Control
				for artwork in area.get_children():
					if artwork is TextureRect and String(artwork.name).begins_with("icon_skill_"):
						var fallback := load("res://skill_tree_ui/figma/Components/beastbound/skill_atlas/icons/%s.svg" % definition["icon"]) as Texture2D
						var reference_icon := ""
						if unit.species_id == &"tigran":
							reference_icon = {"rush":"rush", "brutal":"brutal", "roots":"wild"}.get(String(skill_id), "")
						elif unit.species_id == &"luma":
							reference_icon = {"roots":"wild", "blood":"heal"}.get(String(skill_id), "")
						if unit.species_id == &"niko" and skill_id in [&"brutal", &"quake", &"rush"]:
							fallback = load("res://ui/emerald/dastan_%s.svg" % String(skill_id)) as Texture2D
						artwork.texture = Emerald.art(reference_icon, fallback)
						Emerald.fit(artwork, Rect2(Vector2(5, 5), area.size - Vector2(10, 10)))
					elif artwork.name == &"indicator_auto":
						(artwork as Control).visible = bool(unit.skill_modes.get(skill_id, true))
					elif artwork.name == &"chip_cooldown" or artwork is Label:
						(artwork as Control).hide()
				for caption in holder.get_children():
					if caption is Label:
						caption.text = str(definition["name"])
						caption.tooltip_text = str(definition["name"])
						caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
						caption.vertical_alignment = VERTICAL_ALIGNMENT_TOP
						Type.fit_width(caption, caption.size.x - 6.0, 24, 21)
						caption.custom_minimum_size = Vector2.ZERO
						caption.size = Vector2(180, 52)
				var button := holder.get_node_or_null("SkillInput") as Button
				if button != null:
					holder.remove_child(button)
					button.queue_free()
				button = Button.new()
				button.name = "SkillInput"
				button.flat = true
				button.focus_mode = Control.FOCUS_NONE
				button.size = holder.size
				button.pressed.connect(_activate_manual_skill.bind(unit.id, skill_id))
				holder.add_child(button)
			if illustrated:
				if definition.is_empty():
					var stale_input := holder.get_node_or_null("SkillInput") as Button
					if stale_input != null:
						stale_input.hide()
						stale_input.disabled = true
				Illustrated.skill_slot(holder, index * 2 + slot_index, definition)
			slot_index += 1
	empty.visible = not has_visible_skill and not skills.has_node("IllustratedSkillSurface")

func _activate_manual_skill(hero_id: StringName, skill_id: StringName) -> void:
	_adventure_vm.use_skill(hero_id, skill_id)

func _add_adventure_tint(target: Control, hue: Color) -> void:
	var tint := TextureRect.new()
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tint.texture = Design.rarity_texture(hue)
	tint.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	target.add_child(tint)
	target.move_child(tint, 1)
	tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tint.offset_left = 3.0
	tint.offset_top = 3.0
	tint.offset_right = -3.0
	tint.offset_bottom = -3.0

func _style_party_health(view: Dictionary) -> void:
	var name_label := view["name_label"] as Label
	var status := name_label.get_parent() as Control
	var level := view["level_label"] as Label
	Design.label_style(name_label, Design.FONT_EMPHASIS, 30, Design.STAT_VALUE_COLOR)
	name_label.position = Vector2(14.0, 8.0)
	name_label.size = Vector2(124.0, 40.0)
	Design.label_style(level, Design.display_heavy(), 22, Design.MUTED)
	level.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var track := view["track"] as TextureRect
	var fill := view["fill"] as TextureRect
	track.size.y = 19.0
	fill.size.y = 19.0
	for key in ["current_hp_label", "maximum_hp_label"]:
		var hp := view[key] as Label
		Design.label_style(hp, Design.FONT_EMPHASIS, 23, Design.TEXT)
		hp.position.y = 84.0
		hp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var separator := status.get_node_or_null("Rotulo") as Label
	if separator != null:
		separator.position.y = 84.0
	var suffix := status.get_node_or_null("HP") as Label
	if suffix != null:
		suffix.position.y = 84.0

func _set_status_dot(ink: Color) -> void:
	if _status_dot == null:
		return
	var style := StyleBoxFlat.new()
	style.bg_color = ink
	style.set_corner_radius_all(12)
	style.corner_detail = 12
	style.anti_aliasing = true
	_status_dot.add_theme_stylebox_override("panel", style)

func _refresh_active_phase() -> void:
	if not is_inside_tree() or _phase_label == null:
		return
	var manager := get_node_or_null("/root/GameManager")
	if manager != null:
		var phase_id := StringName(manager.call("get_active_phase_id"))
		_phase_label.text = "Fase %s" % str(phase_id)
		var progression := get_node_or_null("/root/MapProgression")
		if progression != null:
			var phase: Variant = progression.call("get_phase", phase_id)
			if phase != null:
				var chapter: Variant = progression.call("get_chapter", int(phase.chapter_id))
				if chapter != null:
					if _chapter_label != null:
						_chapter_label.text = "CAPÍTULO %02d" % int(chapter.chapter_id)
					if _region_heading != null:
						_region_heading.text = "%s · %s" % [str(chapter.display_name), str(phase_id)]
						_region_heading.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
					var region := _root.get_node("Regiao/Painel_Regiao") as Control
					var boss_names := ["Guardião Esmeralda", "Guardião de Cristal", "Fênix", "Guardião Glacial"]
					var chapter_index := clampi(int(chapter.chapter_id) - 1, 0, boss_names.size() - 1)
					(region.get_node("Guardiao_da_Floresta") as Label).text = boss_names[chapter_index]
					if chapter_index != _emerald_chapter_index:
						_emerald_chapter_index = chapter_index
						var emblem := region.get_node("forest_emblem") as TextureRect
						var emblem_path := "res://map_assets/chapters/" + String(chapter.emblem_asset)
						if ResourceLoader.exists(emblem_path, "Texture2D"):
							emblem.texture = Emerald.art("forest_emblem" if chapter_index == 0 else "", load(emblem_path) as Texture2D)

func show_defeat_notice() -> void:
	_show_combat_notice("◆ EQUIPE DERROTADA\nReiniciando a fase", Design.DESTRUCTIVE_SURFACE, Design.DESTRUCTIVE_OUTLINE, Color("#ffb7be"))

func show_phase_notice(completed_id: StringName, next_id: StringName, reason: StringName, first_clear: bool = true) -> void:
	var completion_heading := "✓ PRIMEIRA VITÓRIA" if first_clear else "✓ FASE CONCLUÍDA"
	var message := "%s\nRepetindo a fase %s" % [completion_heading, completed_id]
	var fill := Design.SUCCESS_SURFACE
	var outline := Design.SUCCESS_OUTLINE
	var ink := Design.SUCCESS_TEXT
	if reason in [&"advance", &"chapter"]:
		message = "%s\n%s → %s" % [completion_heading, completed_id, next_id]
		if reason == &"chapter":
			message = "◆ CAPÍTULO CONCLUÍDO\n%s → %s" % [completed_id, next_id]
		fill = Design.SURFACE
		outline = Design.GOLD
		ink = Design.MODAL_GOLD
	elif reason == &"difficulty_end":
		message = "◆ DIFICULDADE CONCLUÍDA\nEscolha avançar ou repetir fases"
	elif reason == &"campaign_end":
		message = "◆ CAMPANHA CONCLUÍDA\nA jornada atual foi concluída"
	_show_combat_notice(message, fill, outline, ink)

func _show_combat_notice(message: String, fill: Color, outline: Color, ink: Color) -> void:
	var area := _root.get_node_or_null("Combate") as Control
	if area == null:
		return
	var previous := area.get_node_or_null("CombatNotice") as Control
	if previous != null:
		previous.name = "ExpiredCombatNotice"
		previous.hide()
		previous.queue_free()
	var panel := PanelContainer.new()
	panel.name = "CombatNotice"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.z_index = 60
	var style := Emerald.panel_style(fill, outline)
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", style)
	var stack := VBoxContainer.new()
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_theme_constant_override("separation", 6)
	panel.add_child(stack)
	var lines := message.split("\n", false, 1)
	var heading := Design.make_label(lines[0].trim_prefix("◆ ").trim_prefix("✓ "), Type.FONT_TITLE, 32, ink)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(heading)
	if lines.size() > 1:
		var detail := Design.make_label(lines[1], Type.FONT_BODY, 24, Type.INK)
		detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stack.add_child(detail)
	area.add_child(panel)
	panel.size = Vector2(560, 100)
	panel.position = Vector2((area.size.x - panel.size.x) * 0.5, area.size.y * 0.22)
	panel.modulate.a = 0.0
	var tween := Design.motion(self, panel)
	var resting_y := panel.position.y
	panel.position.y += 18.0
	tween.tween_property(panel, "modulate:a", 1.0, Design.FAST_TRANSITION)
	tween.parallel().tween_property(panel, "position:y", resting_y, Design.STANDARD_TRANSITION)
	tween.tween_interval(1.5)
	tween.tween_property(panel, "modulate:a", 0.0, 0.3)
	tween.tween_callback(panel.queue_free)

func _configure_enemy_visual(unit: CombatantData, sprite: TextureRect) -> bool:
	if sprite == null:
		return false
	var path := unit.enemy_definition.animation_sheet_path if unit.enemy_definition != null else ""
	if unit.species_id == &"slime" and path.is_empty():
		path = "res://characters/slime/slime.png"
	elif unit.species_id == &"mushroom":
		# Legacy and restored mushrooms also use the illustrated art.
		var variant := &"mushroom_red" if unit.enemy_visual_key == &"mushroom_red" else &"mushroom_green"
		if unit.enemy_visual_key not in [&"mushroom_green", &"mushroom_red"]:
			var manager := get_node("/root/GameManager")
			var state: Dictionary = manager.call("get_battle_state")
			var phase_id := String(state.get("phase_id", "1-1"))
			if phase_id.begins_with("1-"):
				var wave := int(state.get("wave_number", 0))
				var phase := int(phase_id.get_slice("-", 1))
				var index := 0
				for enemy in state.get("enemies", []):
					if enemy.id == unit.id:
						break
					if enemy.species_id == &"mushroom":
						index += 1
				variant = EnemyCatalogVisuals.chapter_one_mushroom_variant(phase, wave, index)
		path = "res://characters/mushroom/%s.png" % String(variant)
	var previous := HeroVisuals.animation(sprite)
	if previous is EnemySpriteAnimation and String(sprite.get_meta("enemy_animation_path", "")) == path:
		return false
	if previous is EnemySpriteAnimation:
		sprite.remove_child(previous)
		previous.queue_free()
		sprite.remove_meta("enemy_animation_path")
		if not unit.enemy_visual_path.is_empty() and ResourceLoader.exists(unit.enemy_visual_path):
			sprite.texture = load(unit.enemy_visual_path) as Texture2D
	if path.is_empty():
		return previous != null
	if not ResourceLoader.exists(path, "Texture2D"):
		if not has_meta("missing_" + path.get_file().get_basename()):
			set_meta("missing_" + path.get_file().get_basename(), true)
			push_warning("Beastbound: spritesheet ausente ou não importado: " + path)
		return previous != null
	var sheet := load(path) as Texture2D
	if sheet == null or sheet.get_size() not in [Vector2(1536, 800), Vector2(2304, 960)]:
		push_warning("Beastbound: spritesheet deve medir 1536 x 800 ou 2304 x 960: " + path)
		return previous != null
	var animated := EnemySpriteAnimation.new()
	animated.name = HeroVisuals.ANIMATION_NODE
	sprite.add_child(animated)
	var hover_height := 48.0 if unit.species_id == &"forest_spirit" else 0.0
	var hover_amplitude := 9.0 if unit.species_id == &"forest_spirit" else 0.0
	var visual_scale := 1.25 if unit.species_id == &"wandering_root" else 1.0
	if unit.species_id == &"ancient_treant":
		visual_scale = 2.35
	var max_cell_width := 0.0
	if unit.species_id == &"emerald_guardian":
		visual_scale = 6.2
		max_cell_width = 690.0
	animated.setup(sheet, sprite.size, hover_height, hover_amplitude, visual_scale, max_cell_width)
	sprite.texture = null
	sprite.set_meta("enemy_animation_path", path)
	print("Beastbound: inimigo ilustrado ativo: ", unit.id, " | ", path)
	return true

func _ensure_enemy_view(unit: CombatantData) -> void:
	if not unit.is_enemy:
		return
	if _unit_views.has(unit.id):
		var existing := _sprites.get(unit.id) as TextureRect
		if _configure_enemy_visual(unit, existing):
			_unit_views[unit.id]["body_rect"] = _stable_body_rect(existing)
		return
	var template_id: StringName = &"mushroom" if unit.species_id == &"mushroom" else &"slime"
	var template: Control = _unit_views[template_id]["root"]
	var actor := template.duplicate(0) as Control
	actor.name = String(unit.id)
	template.get_parent().add_child(actor)
	actor.hide()
	var sprite := actor.get_node("placeholder_" + String(template_id)) as TextureRect
	# duplicate(0) copies child nodes but not their scripts. Never inherit
	# the template slime animation; configure a fresh instance for this unit.
	var inherited_animation := sprite.get_node_or_null(HeroVisuals.ANIMATION_NODE)
	if inherited_animation != null:
		sprite.remove_child(inherited_animation)
		inherited_animation.queue_free()
	if sprite.texture == null:
		var fallback_path := "res://characters/placeholder_%s.svg" % String(template_id)
		if ResourceLoader.exists(fallback_path):
			sprite.texture = load(fallback_path) as Texture2D
	if not unit.enemy_visual_path.is_empty() and ResourceLoader.exists(unit.enemy_visual_path):
		var custom_texture := load(unit.enemy_visual_path) as Texture2D
		if custom_texture != null:
			sprite.texture = custom_texture
	_configure_enemy_visual(unit, sprite)
	_unit_views[unit.id] = {"root": actor, "track": actor.get_node("Barra_HP_Inimigo/bar_enemy_track"), "fill": actor.get_node("Barra_HP_Inimigo/bar_enemy_fill"), "body_rect": _stable_body_rect(sprite)}
	_sprites[unit.id] = sprite
	_base_sprite_scales[unit.id] = sprite.scale
	sprite.modulate = Color.WHITE
	sprite.show()
	(actor.get_node("Barra_HP_Inimigo") as Control).show()
	# Common enemies use their silhouette, not a floating name label.
	if unit.enemy_rank == &"elite":
		var label := Label.new()
		label.text = ("◆ %s" % unit.display_name) if unit.enemy_rank == &"elite" else unit.display_name
		label.position = Vector2(0, -32)
		label.add_theme_font_size_override("font_size", 20)
		if unit.enemy_rank == &"elite":
			label.add_theme_color_override("font_color", Type.GOLD_INK)
		actor.add_child(label)

func prepare_enemy_views(enemies: Array) -> void:
	if is_instance_valid(_boss_hud):
		_boss_hud.hide()
	var active: Array[StringName] = []
	for unit in enemies:
		_ensure_enemy_view(unit)
		active.append(unit.id)
		if unit.enemy_rank == &"boss":
			_update_boss_hud(unit)
	for id in _unit_views.keys():
		if id in [&"tigran", &"fyra", &"luma", &"brutus", &"niko"] or id in active:
			continue
		var actor := get_actor_root(id)
		if actor != null:
			actor.hide()

var _boss_hud: Panel
var _boss_title: Label
var _boss_hp: ProgressBar
var _boss_value: Label

func _update_boss_hud(unit: CombatantData) -> void:
	var area := _root.get_node("Combate") as Control
	if not is_instance_valid(_boss_hud):
		_boss_hud = Panel.new()
		_boss_hud.name = "BossHealthHUD"
		_boss_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_boss_hud.z_index = 95
		_boss_hud.add_theme_stylebox_override("panel", Emerald.panel_style(Color("#193b39"), Color("#d5ad65")))
		area.add_child(_boss_hud)
		_boss_title = Label.new()
		_boss_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_boss_title.add_theme_font_size_override("font_size", 26)
		_boss_title.add_theme_color_override("font_color", Color("#f5d99b"))
		_boss_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_boss_hud.add_child(_boss_title)
		_boss_hp = ProgressBar.new()
		_boss_hp.show_percentage = false
		_boss_hp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var fill_style := StyleBoxFlat.new()
		fill_style.bg_color = Color("#bd535b")
		_boss_hp.add_theme_stylebox_override("fill", fill_style)
		var track_style := StyleBoxFlat.new()
		track_style.bg_color = Color("#302a35")
		_boss_hp.add_theme_stylebox_override("background", track_style)
		_boss_hud.add_child(_boss_hp)
		_boss_value = Label.new()
		_boss_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_boss_value.add_theme_font_size_override("font_size", 20)
		_boss_value.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_boss_hud.add_child(_boss_value)
	var width := minf(760.0, area.size.x - 48.0)
	_boss_hud.position = Vector2((area.size.x - width) * 0.5, 48.0)
	_boss_hud.size = Vector2(width, 100.0)
	_boss_title.position = Vector2(12, 4)
	_boss_title.size = Vector2(width - 24, 34)
	_boss_hp.position = Vector2(18, 40)
	_boss_hp.size = Vector2(width - 36, 24)
	_boss_value.position = Vector2(12, 66)
	_boss_value.size = Vector2(width - 24, 28)
	_boss_title.text = unit.display_name
	_boss_hp.max_value = maxi(1, unit.max_hp)
	_boss_hp.value = unit.current_hp
	_boss_value.text = "%d / %d HP" % [unit.current_hp, unit.max_hp]
	_boss_hud.visible = unit.is_alive()
	var health := get_actor_health(unit.id)
	if health != null:
		health.hide()

var _chest_panel: VBoxContainer
var _final_chest_button: Button

func _process(_delta: float) -> void:
	_native_refresh_elapsed += _delta
	if _native_refresh_elapsed >= 0.12 and is_instance_valid(_native_hud):
		_native_refresh_elapsed = 0.0
		_native_hud.call("refresh")
	if is_instance_valid(_final_chest_button):
		_final_chest_button.text = _adventure_vm.final_chest_text()

func _on_chest_energy_changed(_balance: int) -> void:
	_refresh_chests()

func _refresh_chests() -> void:
	_final_chest_button = null
	if is_instance_valid(_chest_panel):
		_chest_panel.hide()
		_chest_panel.queue_free()
	var chests := _adventure_vm.chests()
	if chests.is_empty():
		return
	var area := _root.get_node("Combate") as Control
	_chest_panel = VBoxContainer.new()
	_chest_panel.name = "ChestRewards"
	_chest_panel.position = Vector2(28, -105)
	_chest_panel.z_index = 90
	_chest_panel.add_theme_constant_override("separation", 8)
	area.add_child(_chest_panel)
	for key in chests:
		var id := str(key)
		var final := bool(chests[key]["final"])
		var button := Button.new()
		button.custom_minimum_size = Vector2(330, 68)
		button.icon = Emerald.art("chest", preload("res://ui/emerald/chest.svg"))
		button.add_theme_constant_override("icon_max_width", 40)
		Emerald.glass_button(button, final)
		button.add_theme_font_override("font", Type.FONT_TITLE)
		button.add_theme_font_size_override("font_size", 26)
		button.text = "Baú final · 10 energia" if final else "Baú encontrado · Abrir"
		button.disabled = not _adventure_vm.can_claim_chest(final)
		_chest_panel.add_child(button)
		button.pressed.connect(func():
			_adventure_vm.claim_chest(id, final)
		)
		if final:
			_final_chest_button = button
			button.text = _adventure_vm.final_chest_text()
			var skip := Button.new()
			Emerald.glass_button(skip)
			skip.add_theme_font_override("font", Type.FONT_BODY)
			skip.text = "Continuar sem resgatar"
			skip.custom_minimum_size = Vector2(300, 70)
			skip.add_theme_font_size_override("font_size", 24)
			_chest_panel.add_child(skip)
			skip.pressed.connect(_adventure_vm.skip_final_chest)

func _show_chest_reward(rewards: Dictionary) -> void:
	var panel := PanelContainer.new()
	panel.name = "ChestLootPopup"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.z_index = 110
	var style := RoyalArt.adapted_style("card")
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 16
	style.content_margin_bottom = 16
	panel.add_theme_stylebox_override("panel", style)
	var stack := VBoxContainer.new()
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(stack)
	var lines: Array[String] = ["Baú da fase · Recompensas" if bool(rewards["final"]) else "Baú encontrado · Recompensas"]
	for item in rewards["items"]:
		lines.append("%s ×%d" % [item["display_name"], item["quantity"]])
	if int(rewards["coins"]) > 0:
		lines.append("+%d moedas" % int(rewards["coins"]))
	for line in lines:
		var label := Design.make_label(line, Type.FONT_TITLE if line == lines[0] else Type.FONT_BODY, 26, Type.GOLD_INK if line == lines[0] else Type.INK)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stack.add_child(label)
	var area := _root.get_node("Combate") as Control
	area.add_child(panel)
	panel.size = Vector2(520, 0)
	panel.position = Vector2((area.size.x - 520) * 0.5, 320)
	var tween := create_tween()
	tween.tween_interval(2.5)
	tween.tween_property(panel, "modulate:a", 0.0, 0.4)
	tween.tween_callback(panel.queue_free)
