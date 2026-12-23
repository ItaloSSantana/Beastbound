extends Control

const Design = preload("res://scripts/ui/modern_design.gd")
const Emerald = preload("res://scripts/ui/emerald_skin.gd")
const Type = preload("res://scripts/ui/emerald_typography.gd")
const Illustrated = preload("res://scripts/ui/illustrated_adventure_skin.gd")
# Shell overlays sit above the complete screen subtree, including its local z-indices.
const UILayers = preload("res://scripts/ui/ui_layers.gd")
const OVERLAY_Z_BASE := UILayers.OVERLAY_BASE
const NAV_HEIGHT := 155.0
const NAV_TOP := Emerald.NAV_TOP - 24.0
const HEADER_BOTTOM := 390.0
const RESOURCE_LEFT := 30.0
const RESOURCE_TOP := 174.0
const RESOURCE_WIDTH := 180.0
const RESOURCE_HEIGHT := 51.0
const RESOURCE_PITCH := 62.0
const RESOURCE_TEXT_WIDTH := 126.0

const ROUTES := {
	&"adventure": "res://Gameplay_Mobile_1080x1920.tscn",
	&"heroes": "res://Heroes.tscn",
	&"equipment": "res://Equipment.tscn",
	&"missions": "res://scenes/missions/Missions.tscn",
	&"map": "res://scenes/map/Map.tscn",
}
var active_tab: StringName = &""
var screen: Node
var tab_bar: Control
var marker: TextureRect
var global_header: Control
var modern_indicator: Panel
var indicator_tween: Tween
var _original_header: Dictionary = {}
var _original_tab: Dictionary = {}
var _emerald_header_extras: Array[Control] = []
var _emerald_nav_surface: Panel
var _emerald_nav_line: Panel
var _emerald_selected: Panel
var _emerald_mode := false
var _compact_adventure := false
var _compact_header: Panel
var _compact_resources: Panel
var _compact_avatar_trim: TextureRect
var _illustrated_shell_nodes: Array[Control] = []
var _illustrated_nav_styles: Array[StyleBox] = []
var _illustrated_nav_children: Array[bool] = []
var _illustrated_compact_styles: Array[StyleBox] = []
var _illustrated_textures: Dictionary = {}
var _shared_stage: Control
var _shared_stage_title: Label
var _shared_wave_label: Label
var _shared_wave_bar: Control
var _shared_stage_emblem: TextureRect
var _mission_badge: Label
var _mission_badge_pending := false
var _safe_bottom := 0.0
var _safe_top := 0.0
var _avatar_button: Button
var _profile_overlay: Control
var _bestiary_overlay: Control
var _settings_overlay: Control
var _help_overlay: Control
var _help_from_profile := false
var _tutorial_overlay: Control
var _stage6_overlay: Control
var _goal_toast: Control
var _help_index_requested := false
var _services: Node

const FigmaUI = preload("res://scripts/ui/figma_adventure_ui.gd")
const FigmaPage = preload("res://scripts/ui/figma_game_page.gd")
var _figma_header: Control
var _figma_nav: Control
var _figma_nav_art: TextureRect
var _figma_labels: Dictionary = {}
var _figma_sync_elapsed := 0.0
var _chrome_input_filters: Dictionary = {}
var _chrome_input_blocked := false

const HudVM = preload("res://scripts/ui/hud_view_model.gd")
var _hud_vm := HudVM.new()

func _ready() -> void:
	_services = get_node_or_null("/root/AppServices")
	_hud_vm.configure(_service(&"RewardManager"), _service(&"GameManager"), _service(&"MapProgression"))
	var source := (load(ROUTES[&"equipment"]) as PackedScene).instantiate()
	global_header = source.get_node("Cabecalho").duplicate() as Control
	global_header.name = "GlobalHeader"
	add_child(global_header)
	global_header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	global_header.clip_contents = false
	var rewards := _service(&"RewardManager")
	rewards.currency_changed.connect(_refresh_currency)
	_refresh_currency(rewards.get_currency_balance())
	_setup_energy_header()
	rewards.energy_changed.connect(_refresh_energy)
	_refresh_energy(rewards.get_energy())
	tab_bar = source.get_node("Navegacao").duplicate() as Control
	tab_bar.name = "GlobalTabBar"
	add_child(tab_bar)
	marker = tab_bar.get_node("NavTab3/Selected") as TextureRect
	source.free()
	_apply_modern_shell()
	_capture_emerald_shell()
	_setup_global_emerald_navigation()
	_setup_mission_badge()
	rewards.missions_changed.connect(_queue_mission_badge)
	_queue_mission_badge()
	_apply_emerald_shell(true)
	_setup_player_experience()
	var manager := _service(&"GameManager")
	manager.connect("wave_changed", _refresh_shared_stage)
	var navigation := preload("res://scripts/ui/scene_navigation.gd").new()
	navigation.name = "GlobalNavigation"
	var feedback := preload("res://scripts/ui/press_feedback.gd").new()
	feedback.name = "PressFeedback"
	add_child(feedback)
	add_child(navigation)
	navigate(&"adventure")
	_setup_tutorial()
	var offline := _service(&"OfflineProgression")
	if offline != null and offline.has_signal("pending_report_changed"):
		var report_callback := Callable(self, "_on_offline_report_changed")
		if not offline.is_connected("pending_report_changed", report_callback):
			offline.connect("pending_report_changed", report_callback)
	call_deferred("_open_pending_offline_report")
	var history := _service(&"BattleHistoryManager")
	if history != null and history.has_signal("history_requested"):
		history.connect("history_requested", Callable(self, "_open_battle_history"))
	var goals := _service(&"PermanentProgressManager")
	if goals != null and goals.has_signal("goal_milestone_completed"):
		goals.connect("goal_milestone_completed", Callable(self, "_on_goal_milestone_completed"))
	_install_figma_shell()

func _service(service_name: StringName) -> Node:
	if _services != null and _services.has_method("get_service"):
		var composed := _services.call("get_service", service_name) as Node
		if composed != null:
			return composed
	return get_node_or_null(NodePath("/root/" + String(service_name)))

func navigate(route: StringName) -> void:
	if navigation_blocked():
		return
	if not ROUTES.has(route):
		return
	if route == active_tab:
		if route == &"heroes" and is_instance_valid(screen):
			var controller := screen.get_node_or_null("HeroSelectionController")
			if controller != null and controller.has_method("close_bonds"):
				controller.call("close_bonds")
		return
	var packed := load(ROUTES[route]) as PackedScene
	if packed == null:
		push_error("Falha ao carregar tela: %s" % ROUTES[route])
		return
	var next := packed.instantiate()
	if screen != null:
		$ScreenContainer.remove_child(screen)
		screen.queue_free()
	screen = next
	var local_header := screen.get_node_or_null("Cabecalho") as Control
	if local_header != null:
		screen.remove_child(local_header)
		local_header.free()
	global_header.show()
	if route != &"adventure":
		screen.set_meta("emerald_shared_header", true)
	var local_nav := screen.get_node_or_null("Navegacao") as Control
	if local_nav != null:
		screen.remove_child(local_nav)
		local_nav.free()
	var local_controller := screen.get_node_or_null("Navegacao_Telas")
	if local_controller != null:
		screen.remove_child(local_controller)
		local_controller.free()
	active_tab = route
	# The header and navigation are persistent and use the same geometry on
	# every route. Apply their presentation once, keeping their controls alive.
	if not _compact_adventure:
		_compact_adventure = true
		_apply_emerald_shell(true)
		_apply_compact_adventure_header()
	if _illustrated_compact_styles.is_empty():
		_apply_illustrated_shell()
	_update_shared_stage_visibility()
	$ScreenContainer.add_child(screen)
	if route in [&"equipment", &"heroes", &"missions", &"map"]:
		var page := FigmaPage.new()
		screen.add_child(page)
		page.setup(route, screen, self)
		page.layout(size, _safe_top, _safe_bottom)
	_sync_adventure_header_inset()
	_update_embedded_missions_layout()
	_update_selected()
	call_deferred("_notify_tutorial_screen_ready")

func _update_selected() -> void:
	var selected := {&"adventure": 1, &"heroes": 2, &"equipment": 3, &"missions": 4, &"map": 1}.get(active_tab, 1) as int
	if is_instance_valid(modern_indicator):
		var target_tab := tab_bar.get_node("NavTab%d" % selected) as Control
		var target_x := target_tab.position.x + (target_tab.size.x - modern_indicator.size.x) * 0.5
		if indicator_tween != null and indicator_tween.is_valid():
			indicator_tween.kill()
		indicator_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		indicator_tween.tween_property(modern_indicator, "position:x", target_x, Design.STANDARD_TRANSITION)
	if is_instance_valid(_emerald_selected):
		_emerald_selected.visible = true
		var current := tab_bar.get_node("NavTab%d" % selected) as Control
		_emerald_selected.position = current.position
		_emerald_selected.size = current.size
		if not _illustrated_compact_styles.is_empty():
			_emerald_selected.position += Vector2(9, 12)
			_emerald_selected.size -= Vector2(18, 24)
	if marker != null:
		var target := tab_bar.get_node("NavTab%d" % selected)
		if marker.get_parent() != target:
			marker.reparent(target, false)
		target.move_child(marker, 0)
	for i in range(1, 6):
		var caption := tab_bar.get_node("NavTab%d/Caption" % i) as Label
		var icon := tab_bar.get_node("NavTab%d/Icon" % i) as TextureRect
		if not _illustrated_compact_styles.is_empty():
			icon.modulate = Illustrated.INK if i == selected else Illustrated.GOLD
		else:
			icon.modulate = Color.WHITE if i == selected else Color(0.91, 0.94, 0.91)
		if not _illustrated_compact_styles.is_empty():
			Type.label(caption, Illustrated.HEADLINE if i == selected else Illustrated.FONT, 25, Color.WHITE if i == selected else Illustrated.INK)
		else:
			caption.add_theme_color_override("font_color", Color(1.0, 0.886275, 0.682353) if i == selected else Emerald.PALE)

	_refresh_figma_shell()

func navigation_blocked() -> bool:
	if is_instance_valid(_profile_overlay) or is_instance_valid(_stage6_overlay) or is_instance_valid(_settings_overlay) or is_instance_valid(_bestiary_overlay) or (is_instance_valid(_tutorial_overlay) and _tutorial_overlay.is_visible_in_tree()) or (is_instance_valid(_help_overlay) and _help_overlay.visible):
		return true
	if is_instance_valid(get_node_or_null("OfflineReturnModal")):
		return true
	var progression_overlay := get_node_or_null("ProgressionEventOverlay")
	if progression_overlay != null and progression_overlay.has_method("is_modal_open") and progression_overlay.call("is_modal_open"):
		return true
	if get_node_or_null("HeroDetailsModal") != null or get_node_or_null("HeroEquipmentDetails") != null or get_node_or_null("HeroEquipmentDetailsPreview") != null:
		return true
	if get_node_or_null("SkillTreePreview") != null:
		return true
	if screen == null:
		return false
	var feedback := screen.get_node_or_null("VisualFeedback")
	return feedback != null and feedback.has_method("has_confirmation_modal") and feedback.call("has_confirmation_modal")

func _open_pending_offline_report() -> void:
	var offline := get_node_or_null("/root/OfflineProgression")
	if offline == null or not bool(offline.call("has_pending_report")) or is_instance_valid(get_node_or_null("OfflineReturnModal")):
		return
	_on_offline_report_changed(offline.call("get_pending_report"))

func _on_offline_report_changed(report: Dictionary) -> void:
	if report.is_empty() or is_instance_valid(get_node_or_null("OfflineReturnModal")):
		return
	var offline := get_node_or_null("/root/OfflineProgression")
	if offline == null:
		return
	if is_instance_valid(_game_manager()):
		_game_manager().call("set_paused", true)
	var modal := Control.new()
	modal.name = "OfflineReturnModal"
	modal.z_index = OVERLAY_Z_BASE + 85
	modal.set_script(preload("res://scripts/ui/offline_return_modal.gd"))
	modal.call("setup", offline, report)
	add_child(modal)

func _game_manager() -> Node:
	return get_node_or_null("/root/GameManager")

func _setup_player_experience() -> void:
	var profile := get_node_or_null("/root/PlayerProfile")
	if profile == null:
		return
	_avatar_button = Button.new()
	_avatar_button.name = "OpenPlayerProfile"
	_avatar_button.flat = true
	_avatar_button.focus_mode = Control.FOCUS_NONE
	_avatar_button.mouse_filter = Control.MOUSE_FILTER_STOP
	_avatar_button.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	_avatar_button.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	_avatar_button.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	_avatar_button.pressed.connect(_open_player_profile)
	global_header.add_child(_avatar_button)
	_position_avatar_button()
	var changed := Callable(self, "_refresh_profile_header")
	if profile.has_signal("profile_changed") and not profile.is_connected("profile_changed", changed):
		profile.connect("profile_changed", changed)
	_refresh_profile_header(profile.call("get_overview"))

func _position_avatar_button() -> void:
	if not is_instance_valid(_avatar_button):
		return
	var avatar := global_header.get_node_or_null("Avatar") as Control
	if avatar != null:
		_avatar_button.position = avatar.position
		_avatar_button.size = avatar.size
		global_header.move_child(_avatar_button, global_header.get_child_count() - 1)

func _refresh_profile_header(data: Dictionary) -> void:
	if not is_instance_valid(global_header):
		return
	var name_label := global_header.get_node_or_null("PlayerName") as Label
	var level_label := global_header.get_node_or_null("Level") as Label
	if name_label != null:
		name_label.text = str(data.get("display_name", "Aventureiro"))
		if _emerald_mode:
			Type.fit_width(name_label, 460.0 if active_tab == &"adventure" else (228.0 if not _compact_adventure else 188.0), 36 if active_tab == &"adventure" else (43 if not _compact_adventure else 39), 26)
	if level_label != null:
		level_label.text = "NV. %d" % int(data.get("level", 1))
		var badge := global_header.find_child("IllustratedLevelBadge", true, false) as Label
		if badge != null:
			badge.text = str(int(data.get("level", 1)))
		if not _illustrated_compact_styles.is_empty() and name_label != null:
			level_label.position.x = 252.0 + minf(390.0, Type.measured_width(name_label))
	var track := global_header.get_node_or_null("ExperienceTrack") as Control
	var fill := global_header.get_node_or_null("ExperienceFill") as Control
	if track != null and fill != null:
		var ratio := HudVM.experience_ratio(data)
		var pad := 8.0 if not _compact_adventure else 10.0
		fill.size.x = maxf(0.0, (track.size.x - pad) * ratio)
	var avatar := global_header.get_node_or_null("Avatar") as TextureRect
	if avatar != null:
		var visuals := preload("res://scripts/heroes/hero_visuals.gd")
		var portrait: Texture2D = visuals.portrait(StringName(data.get("avatar_id", "tigran")))
		if portrait != null:
			if _illustrated_textures.has(avatar):
				_illustrated_textures[avatar][0] = portrait
			else:
				avatar.texture = portrait

func _open_player_profile() -> void:
	if navigation_blocked():
		return
	var packed := load("res://scenes/profile/PlayerProfile.tscn") as PackedScene
	if packed == null:
		push_error("Não foi possível abrir o perfil do jogador.")
		return
	_profile_overlay = packed.instantiate() as Control
	_profile_overlay.name = "PlayerProfileOverlay"
	_profile_overlay.z_index = OVERLAY_Z_BASE + 80
	_profile_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_profile_overlay)
	_profile_overlay.close_requested.connect(_close_profile)
	_profile_overlay.settings_requested.connect(_open_settings)
	_profile_overlay.help_requested.connect(_open_help_index)
	_profile_overlay.bestiary_requested.connect(_open_bestiary)
	_profile_overlay.achievements_requested.connect(func() -> void: _open_stage6_view(&"achievements"))
	_profile_overlay.objectives_requested.connect(func() -> void: _open_stage6_view(&"objectives"))
	_profile_overlay.collections_requested.connect(func() -> void: _open_stage6_view(&"collections"))
	_profile_overlay.battle_history_requested.connect(_open_battle_history)
	_profile_overlay.game_info_requested.connect(_show_game_info)

func _open_battle_history() -> void:
	_open_stage6_view(&"history")

func _open_stage6_view(view_mode: StringName) -> void:
	if is_instance_valid(_stage6_overlay):
		return
	var packed := load("res://scenes/profile/Stage6Records.tscn") as PackedScene
	if packed == null:
		push_error("Não foi possível abrir a interface da Etapa 6.")
		return
	_stage6_overlay = packed.instantiate() as Control
	_stage6_overlay.name = "Stage6RecordsOverlay"
	_stage6_overlay.z_index = OVERLAY_Z_BASE + 84
	_stage6_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage6_overlay.call("setup", view_mode)
	add_child(_stage6_overlay)
	_stage6_overlay.close_requested.connect(_close_stage6_view)
	if is_instance_valid(_profile_overlay):
		_profile_overlay.hide()

func _close_stage6_view() -> void:
	if is_instance_valid(_stage6_overlay):
		_stage6_overlay.hide()
		_stage6_overlay.queue_free()
		_stage6_overlay = null
		if is_instance_valid(_profile_overlay):
			_profile_overlay.show()

func _on_goal_milestone_completed(goal_id: StringName, milestone_index: int, _completed_at: int) -> void:
	if is_instance_valid(_goal_toast):
		_goal_toast.queue_free()
	var catalog := preload("res://scripts/progression/permanent_goal_catalog.gd")
	var definition = catalog.get_definition(goal_id)
	var title := str(definition.title) if definition != null else String(goal_id)
	var toast := PanelContainer.new()
	toast.name = "GoalMilestoneToast"
	toast.position = Vector2(125, 395)
	toast.size = Vector2(830, 96)
	toast.z_index = OVERLAY_Z_BASE + 120
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast.add_theme_stylebox_override("panel", Emerald.glass_style("panel"))
	var label := Label.new()
	label.text = "MARCO CONCLUÍDO  ·  %s  ·  %d" % [title, milestone_index + 1]
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", Type.FONT_TITLE)
	label.add_theme_font_size_override("font_size", 27)
	label.add_theme_color_override("font_color", Type.GOLD_INK)
	toast.add_child(label)
	add_child(toast)
	_goal_toast = toast
	var timer := get_tree().create_timer(3.0)
	timer.timeout.connect(func() -> void:
		if is_instance_valid(toast):
			toast.queue_free()
		if _goal_toast == toast:
			_goal_toast = null
	)

func _open_bestiary() -> void:
	if is_instance_valid(_bestiary_overlay):
		return
	var packed := load("res://scenes/bestiary/Bestiary.tscn") as PackedScene
	if packed == null:
		push_error("Não foi possível abrir o Bestiário.")
		return
	_bestiary_overlay = packed.instantiate() as Control
	_bestiary_overlay.name = "BestiaryOverlay"
	_bestiary_overlay.z_index = OVERLAY_Z_BASE + 82
	_bestiary_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_bestiary_overlay)
	_bestiary_overlay.close_requested.connect(_close_bestiary)
	if is_instance_valid(_profile_overlay):
		_profile_overlay.hide()

func _close_bestiary() -> void:
	if is_instance_valid(_bestiary_overlay):
		_bestiary_overlay.hide()
		_bestiary_overlay.queue_free()
		_bestiary_overlay = null
		if is_instance_valid(_profile_overlay):
			_profile_overlay.show()

func _close_profile() -> void:
	_close_stage6_view()
	_close_bestiary()
	if is_instance_valid(_settings_overlay):
		_settings_overlay.queue_free()
		_settings_overlay = null
	_help_from_profile = false
	if is_instance_valid(_help_overlay):
		_help_overlay.hide()
	if is_instance_valid(_profile_overlay):
		_profile_overlay.queue_free()
		_profile_overlay = null

func _open_settings() -> void:
	if is_instance_valid(_settings_overlay):
		return
	var packed := load("res://scenes/settings/player_settings_screen.tscn") as PackedScene
	if packed == null:
		return
	_settings_overlay = packed.instantiate() as Control
	_settings_overlay.name = "PlayerSettingsOverlay"
	_settings_overlay.z_index = OVERLAY_Z_BASE + 81
	add_child(_settings_overlay)
	_settings_overlay.back_requested.connect(_close_settings)
	if is_instance_valid(_profile_overlay):
		_profile_overlay.hide()

func _close_settings() -> void:
	if is_instance_valid(_settings_overlay):
		_settings_overlay.hide()
		_settings_overlay.queue_free()
		_settings_overlay = null
		if is_instance_valid(_profile_overlay):
			_profile_overlay.show()

func _open_help_index() -> void:
	var panel := _ensure_help_panel()
	if panel != null:
		_help_from_profile = is_instance_valid(_profile_overlay) and _profile_overlay.visible
		panel.call("open_index")
		if _help_from_profile:
			_profile_overlay.hide()

func _on_help_visibility_changed() -> void:
	if is_instance_valid(_help_overlay) and not _help_overlay.visible and _help_from_profile:
		_help_from_profile = false
		if is_instance_valid(_profile_overlay):
			_profile_overlay.show()

func _ensure_help_panel() -> Control:
	if is_instance_valid(_help_overlay):
		return _help_overlay
	_help_overlay = Control.new()
	_help_overlay.name = "ContextHelpOverlay"
	_help_overlay.set_script(preload("res://scripts/tutorial/context_help_panel.gd"))
	_help_overlay.z_index = OVERLAY_Z_BASE + 90
	add_child(_help_overlay)
	_help_overlay.visibility_changed.connect(_on_help_visibility_changed)
	return _help_overlay

func _show_game_info() -> void:
	var panel := _ensure_help_panel()
	if panel != null:
		_help_from_profile = is_instance_valid(_profile_overlay) and _profile_overlay.visible
		panel.call("open_about")
		if _help_from_profile:
			_profile_overlay.hide()

func _setup_tutorial() -> void:
	var tutorial := get_node_or_null("/root/TutorialManager")
	if tutorial == null:
		return
	var step_callback := Callable(self, "_show_tutorial_step")
	var state_callback := Callable(self, "_on_tutorial_state_changed")
	var help_callback := Callable(self, "_on_context_help_requested")
	if not tutorial.is_connected("step_presented", step_callback):
		tutorial.connect("step_presented", step_callback)
	if not tutorial.is_connected("tutorial_state_changed", state_callback):
		tutorial.connect("tutorial_state_changed", state_callback)
	if not tutorial.is_connected("help_requested", help_callback):
		tutorial.connect("help_requested", help_callback)
	var offline := get_node_or_null("/root/OfflineProgression")
	if offline != null and offline.has_signal("report_claimed"):
		offline.report_claimed.connect(_on_offline_report_claimed)
	if offline != null and bool(offline.call("has_pending_report")):
		return
	_begin_tutorial_after_loading()

func _on_offline_report_claimed(_report: Dictionary) -> void:
	_begin_tutorial_after_loading()

func _begin_tutorial_after_loading() -> void:
	var tutorial := get_node_or_null("/root/TutorialManager")
	if tutorial == null:
		return
	if tutorial.has_active_tutorial():
		var step := _current_tutorial_step()
		var resume_route := _route_for_tutorial_screen(StringName(step.get("screen", &"")))
		if not resume_route.is_empty() and resume_route != active_tab:
			navigate(resume_route)
		call_deferred("_resume_tutorial")
	elif profile_is_new_for_launch():
		tutorial.call("start_onboarding", true)

func _resume_tutorial() -> void:
	var tutorial := get_node_or_null("/root/TutorialManager")
	if tutorial != null:
		tutorial.call("resume_interrupted")
		_notify_tutorial_screen_ready()

func profile_is_new_for_launch() -> bool:
	var profile := get_node_or_null("/root/PlayerProfile")
	return profile != null and bool(profile.call("is_new_profile_this_launch"))

func _on_tutorial_state_changed(_state: Dictionary) -> void:
	if is_instance_valid(_tutorial_overlay):
		_tutorial_overlay.hide()
		_tutorial_overlay.queue_free()
		_tutorial_overlay = null
	var tutorial := get_node_or_null("/root/TutorialManager")
	if tutorial == null or not bool(tutorial.call("has_active_tutorial")):
		if is_instance_valid(_tutorial_overlay):
			_tutorial_overlay.queue_free()
			_tutorial_overlay = null
		return
	var step := _current_tutorial_step()
	var target_route := _route_for_tutorial_screen(StringName(step.get("screen", &"")))
	if not target_route.is_empty() and target_route != active_tab and not navigation_blocked():
		navigate(target_route)

func _current_tutorial_step() -> Dictionary:
	var catalog := preload("res://scripts/tutorial/tutorial_catalog.gd")
	var definition: Dictionary = catalog.onboarding()
	var tutorial := get_node_or_null("/root/TutorialManager")
	if tutorial == null:
		return {}
	var index := int(tutorial.call("current_step_index"))
	var steps: Array = definition.get("steps", [])
	return (steps[index] as Dictionary).duplicate(true) if index >= 0 and index < steps.size() else {}

func _route_for_tutorial_screen(screen_id: StringName) -> StringName:
	return {&"adventure": &"adventure", &"heroes": &"heroes", &"inventory": &"equipment"}.get(screen_id, &"")

func _notify_tutorial_screen_ready() -> void:
	var tutorial := get_node_or_null("/root/TutorialManager")
	if tutorial == null or not is_instance_valid(screen):
		return
	var anchors := {}
	match active_tab:
		&"adventure":
			anchors[&"screen_title"] = screen.get_node_or_null("Regiao")
			anchors[&"combat_status"] = screen.get_node_or_null("Combate/Indicadores_do_Combate")
			anchors[&"combat_controls"] = screen.get_node_or_null("Combate/Indicadores_do_Combate/Controles")
		&"heroes":
			anchors[&"team_panel"] = screen.get_node_or_null("EmeraldTeamSummary")
		&"equipment":
			anchors[&"inventory_list"] = screen.get_node_or_null("Conteudo/ItemViewport")
	for key in anchors.keys():
		if anchors[key] == null:
			anchors.erase(key)
	tutorial.call("notify_screen_ready", active_tab if active_tab != &"equipment" else &"inventory", anchors)

func _show_tutorial_step(tutorial_id: StringName, _index: int, step: Dictionary, target: Control) -> void:
	if navigation_blocked():
		return
	if is_instance_valid(_tutorial_overlay):
		_tutorial_overlay.hide()
		_tutorial_overlay.queue_free()
	_tutorial_overlay = Control.new()
	_tutorial_overlay.name = "TutorialGuideOverlay"
	_tutorial_overlay.set_script(preload("res://scripts/tutorial/tutorial_guide_overlay.gd"))
	_tutorial_overlay.z_index = OVERLAY_Z_BASE + 100
	add_child(_tutorial_overlay)
	_tutorial_overlay.call("setup", get_node("/root/TutorialManager"), tutorial_id, step, target)
	_tutorial_overlay.mouse_filter = Control.MOUSE_FILTER_STOP

func _on_context_help_requested(topic_id: StringName, _topic: Dictionary) -> void:
	var panel := _ensure_help_panel()
	if panel != null:
		panel.call("open_topic", topic_id)

func apply_navigation_safe_inset(bottom_inset: float) -> void:
	_safe_bottom = maxf(0.0, bottom_inset)
	if is_instance_valid(tab_bar):
		tab_bar.position.y = NAV_TOP - _safe_bottom
	_layout_figma_shell()
	_update_embedded_missions_layout()

func _refresh_currency(balance: int) -> void:
	var amount := global_header.get_node("GoldAmount") as Label
	amount.text = get_node("/root/RewardManager").format_currency(balance)
	if _emerald_mode:
		_fit_resource_amount(amount)

func apply_header_safe_inset(top_inset: float) -> void:
	_safe_top = maxf(0.0, top_inset)
	if is_instance_valid(global_header):
		global_header.position.y = _safe_top
	_sync_adventure_header_inset()
	_update_embedded_missions_layout()
	_layout_figma_shell()

func _sync_adventure_header_inset() -> void:
	if _compact_adventure and is_instance_valid(screen):
		var region := screen.get_node_or_null("Regiao") as Control
		if region != null:
			region.position.y = 275.0 + _safe_top if active_tab == &"adventure" else _safe_top
		if active_tab == &"adventure":
			var indicators := screen.get_node_or_null("Combate/Indicadores_do_Combate") as Control
			if indicators != null:
				indicators.position.y = -115.0 + _safe_top

func _update_embedded_missions_layout() -> void:
	if is_instance_valid(screen):
		var native_hud := screen.get_node_or_null("AdventureNativeHUD")
		if native_hud != null:
			native_hud.call("apply_safe_insets", _safe_top, _safe_bottom)
	if is_instance_valid(screen) and screen.is_node_ready() and screen.has_method("apply_shared_header_layout"):
		screen.call("apply_shared_header_layout", _safe_top, _safe_bottom)


func _shell_surface(parent: Control, rect: Rect2, color: Color, radius: int = 0) -> Panel:
	var panel := Panel.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	panel.add_theme_stylebox_override("panel", style)
	parent.add_child(panel)
	panel.position = rect.position
	panel.size = rect.size
	return panel


func _apply_modern_shell() -> void:
	var header_bg := global_header.get_node("PlayerInfoPanel") as TextureRect
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	gradient.colors = PackedColorArray([Design.SHELL_HEADER, Design.SHELL_NAVIGATION, Design.BACKGROUND])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 8
	texture.height = 256
	texture.fill_from = Vector2(0.5, 0.0)
	texture.fill_to = Vector2(0.5, 1.0)
	header_bg.texture = texture
	(tab_bar.get_node("NavigationPanel") as Control).hide()
	var nav_surface := _shell_surface(tab_bar, Rect2(Vector2.ZERO, tab_bar.size), Design.SURFACE)
	nav_surface.name = "ModernNavigationSurface"
	tab_bar.move_child(nav_surface, 0)
	var nav_edge := _shell_surface(tab_bar, Rect2(0, 0, tab_bar.size.x, 2), Design.BORDER)
	nav_edge.name = "ModernNavigationEdge"
	marker.hide()
	for i in range(1, 6):
		var tab := tab_bar.get_node("NavTab%d" % i) as Control
		var icon := tab.get_node("Icon") as TextureRect
		icon.size = Vector2(82, 82)
		icon.position = Vector2((tab.size.x - 82) * 0.5, 17)
		var caption := tab.get_node("Caption") as Label
		caption.position.y = 105
	modern_indicator = _shell_surface(tab_bar, Rect2(80, 8, 94, 7), Design.GOLD, 4)

func _capture_emerald_shell() -> void:
	for child in global_header.get_children():
		if child is Control:
			var control := child as Control
			var entry := {"position": control.position, "size": control.size, "visible": control.visible, "modulate": control.modulate}
			if control is TextureRect:
				entry["texture"] = control.texture
				entry["stretch_mode"] = control.stretch_mode
				entry["expand_mode"] = control.expand_mode
				entry["texture_filter"] = control.texture_filter
			elif control is Label:
				entry["size_font"] = control.get_theme_font_size("font_size")
				entry["font_color"] = control.get_theme_color("font_color")
			_original_header[control.name] = entry
	for i in range(1, 6):
		var tab := tab_bar.get_node("NavTab%d" % i) as Control
		var icon := tab.get_node("Icon") as TextureRect
		var caption := tab.get_node("Caption") as Label
		_original_tab[i] = {"texture": icon.texture, "position": tab.position, "size": tab.size, "icon_position": icon.position, "icon_size": icon.size, "caption_position": caption.position, "caption_size": caption.size, "caption_font": caption.get_theme_font_size("font_size")}
	# One transparent L-shaped silhouette instead of two unrelated rectangles.
	var header_frame := TextureRect.new()
	header_frame.name = "EmeraldLHeader"
	header_frame.texture = preload("res://ui/emerald/header_l.svg")
	header_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header_frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	header_frame.stretch_mode = TextureRect.STRETCH_SCALE
	header_frame.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	global_header.add_child(header_frame)
	global_header.move_child(header_frame, 0)
	Emerald.rect(header_frame, Rect2(0, 0, 1080, 390))
	_emerald_header_extras.append(header_frame)
	for i in range(3):
		var chip := Panel.new()
		chip.name = "EmeraldResource%d" % i
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		global_header.add_child(chip)
		global_header.move_child(chip, 1)
		Emerald.rect(chip, Rect2(RESOURCE_LEFT, RESOURCE_TOP + i * RESOURCE_PITCH, RESOURCE_WIDTH, RESOURCE_HEIGHT))
		var style := Emerald.panel_style(Color("#10292e"), Color("#45635f"))
		style.set_border_width_all(2)
		style.set_corner_radius_all(10)
		style.shadow_size = 0
		chip.add_theme_stylebox_override("panel", style)
		_emerald_header_extras.append(chip)
	for i in range(4):
		var captions := ["Eventos", "Opções", "Ranking", "Correio"]
		var shortcuts := ["res://ui/emerald/adventure_icons/quests.png", "res://ui/emerald/adventure_icons/settings.png", "res://ui/emerald/adventure_icons/trophy.png", "res://ui/emerald/adventure_icons/mail.png"]
		var holder := Control.new()
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		global_header.add_child(holder)
		Emerald.rect(holder, Rect2(660 + i * 100, 22, 96, 106))
		var icon := TextureRect.new()
		icon.texture = load(shortcuts[i]) as Texture2D
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(icon)
		Emerald.fit(icon, Rect2(16, 0, 64, 64))
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var caption := Emerald.label(holder, captions[i], Rect2(0, 63, 96, 39), 25, Type.SECONDARY)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		holder.modulate.a = 1.0
		_emerald_header_extras.append(holder)
	_emerald_nav_surface = _shell_surface(tab_bar, Rect2(Vector2.ZERO, tab_bar.size), Emerald.DARK)
	_emerald_nav_surface.add_theme_stylebox_override("panel", preload("res://scripts/ui/emerald_heroes_skin.gd").textured_plate(preload("res://ui/emerald/hero_panel.svg"), 26))
	tab_bar.move_child(_emerald_nav_surface, 0)
	# Existing background is above index zero; move the emerald layer above it, below tabs.
	tab_bar.move_child(_emerald_nav_surface, 2)
	_emerald_nav_line = _shell_surface(tab_bar, Rect2(0, 0, tab_bar.size.x, 5), Emerald.GOLD)
	_emerald_selected = _shell_surface(tab_bar, Rect2(0, 0, 216, tab_bar.size.y), Color("#594c32"), 12)
	_emerald_selected.add_theme_stylebox_override("panel", preload("res://scripts/ui/emerald_heroes_skin.gd").textured_plate(preload("res://ui/emerald/hero_button_gold.svg"), 22))
	preload("res://scripts/ui/emerald_heroes_skin.gd").effects(_emerald_selected, "selection")
	var diamond := TextureRect.new()
	diamond.texture = preload("res://ui/emerald/selection_diamond.svg")
	diamond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_emerald_selected.add_child(diamond)
	Emerald.fit(diamond, Rect2(93, -13, 30, 30))
	diamond.z_index = 4
	tab_bar.move_child(_emerald_selected, 3)
	for child in _emerald_header_extras:
		child.hide()
	_emerald_nav_surface.show()
	_emerald_nav_line.show()
	_emerald_selected.show()
	modern_indicator.hide()

# The same persistent bar is configured once, regardless of the active screen.
func _setup_global_emerald_navigation() -> void:
	tab_bar.size.y = NAV_HEIGHT
	_emerald_nav_surface.size.y = NAV_HEIGHT
	apply_navigation_safe_inset(_safe_bottom)
	for i in range(1, 6):
		var tab := tab_bar.get_node("NavTab%d" % i) as Control
		var icon := tab.get_node("Icon") as TextureRect
		var caption := tab.get_node("Caption") as Label
		var saved: Dictionary = _original_tab[i]
		var name_key: String = ["nav_adventure", "nav_heroes", "nav_equipment", "nav_missions", "chest"][i - 1]
		icon.texture = Emerald.art(name_key, saved["texture"])
		tab.position = Vector2(float(i - 1) * 216.0, 4.0)
		tab.size = Vector2(216, 147)
		Emerald.fit(icon, Rect2(62, 8, 92, 88))
		caption.position = Vector2(0, 98)
		caption.size = Vector2(216, 42)
		Type.label(caption, Type.FONT_BODY, 27, Type.SECONDARY)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _setup_mission_badge() -> void:
	var tab := tab_bar.get_node("NavTab4") as Control
	_mission_badge = Emerald.label(tab, "", Rect2(145, 5, 49, 38), 23, Type.GOLD_INK)
	_mission_badge.name = "MissionRewardBadge"
	_mission_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mission_badge.z_index = 2
	var plate := Design.backdrop(_mission_badge)
	plate.add_theme_stylebox_override("panel", Emerald.panel_style(Color("#345d48"), Emerald.GOLD))
	plate.show_behind_parent = true
	_mission_badge.hide()

func _queue_mission_badge() -> void:
	if _mission_badge_pending:
		return
	_mission_badge_pending = true
	call_deferred("_refresh_mission_badge")

func _refresh_mission_badge() -> void:
	_mission_badge_pending = false
	if not is_instance_valid(_mission_badge):
		return
	var ready := _hud_vm.pending_missions()
	_mission_badge.text = "9+" if ready > 9 else str(ready)
	_mission_badge.visible = ready > 0

func _apply_emerald_shell(enabled: bool) -> void:
	_emerald_mode = enabled
	if is_instance_valid(_compact_header):
		_compact_header.hide()
		_compact_resources.hide()
		_compact_avatar_trim.hide()
	for child in _emerald_header_extras:
		child.visible = enabled
		if child.name.begins_with("EmeraldResource"):
			var i := int(String(child.name).trim_prefix("EmeraldResource"))
			Emerald.rect(child, Rect2(RESOURCE_LEFT, RESOURCE_TOP + i * RESOURCE_PITCH, RESOURCE_WIDTH, RESOURCE_HEIGHT))
	for key in _original_header:
		var node := global_header.get_node(String(key)) as Control
		var entry: Dictionary = _original_header[key]
		node.position = entry["position"]
		node.size = entry["size"]
		node.visible = bool(entry["visible"])
		node.modulate = entry["modulate"]
		if node is TextureRect:
			node.texture = entry["texture"]
			node.stretch_mode = int(entry["stretch_mode"])
			node.expand_mode = int(entry["expand_mode"])
			node.texture_filter = int(entry["texture_filter"])
		elif node is Label:
			node.add_theme_font_size_override("font_size", int(entry["size_font"]))
			node.add_theme_color_override("font_color", entry["font_color"])
	if not enabled:
		_position_avatar_button()
		return
	for i in range(4):
		var holder := _emerald_header_extras[i + 4]
		Emerald.rect(holder, Rect2(660 + i * 100, 22, 96, 106))
		Emerald.fit(holder.get_child(0) as TextureRect, Rect2(16, 0, 64, 64))
		(holder.get_child(1) as Label).show()
	for key in ["PlayerInfoPanel", "GoldChip", "CrystalChip", "EnergyChip"]:
		(global_header.get_node(key) as Control).hide()
	var avatar := global_header.get_node("Avatar") as TextureRect
	avatar.texture = Emerald.art("avatar", preload("res://ui/emerald/avatar_fallback.svg"))
	Emerald.fit(avatar, Rect2(24, 12, 132, 132))
	var xp_fill_size: Vector2 = _original_header[&"ExperienceFill"]["size"]
	var xp_track_size: Vector2 = _original_header[&"ExperienceTrack"]["size"]
	var xp_ratio := clampf(xp_fill_size.x / maxf(1.0, xp_track_size.x), 0.0, 1.0)
	var xp_width := 298.0 * xp_ratio
	for entry in [["PlayerName",162,17,280,61],["LevelChip",400,29,89,37],["Level",400,29,89,37],["ExperienceIcon",162,83,34,34],["ExperienceTrack",180,88,314,26],["ExperienceFill",188,93,xp_width,16]]:
		var node := global_header.get_node(entry[0]) as Control
		Emerald.rect(node, Rect2(float(entry[1]), float(entry[2]), float(entry[3]), float(entry[4])))
		if node is Label:
			node.add_theme_font_size_override("font_size", 44 if entry[0] == "PlayerName" else 28)
	var level_chip := global_header.get_node("LevelChip") as TextureRect
	level_chip.show()
	level_chip.texture = preload("res://ui/emerald/level_chip.svg")
	var player_name := global_header.get_node("PlayerName") as Label
	Type.label(player_name, Type.FONT_DISPLAY, 43, Type.INK, true)
	player_name.clip_text = true
	player_name.size.x = 232
	Type.fit_width(player_name, 228, 43, 30)
	var level := global_header.get_node("Level") as Label
	Type.label(level, Type.FONT_NUMERIC, 26, Type.SECONDARY)
	level.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var track := global_header.get_node("ExperienceTrack") as TextureRect
	track.texture = preload("res://ui/emerald/xp_track.svg")
	track.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	track.stretch_mode = TextureRect.STRETCH_SCALE
	var fill := global_header.get_node("ExperienceFill") as TextureRect
	fill.texture = preload("res://ui/emerald/xp_fill.svg")
	fill.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fill.stretch_mode = TextureRect.STRETCH_SCALE
	var jewel := global_header.get_node("ExperienceIcon") as TextureRect
	jewel.texture = preload("res://ui/emerald/xp_diamond.svg")
	jewel.z_index = 1
	jewel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	jewel.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	for i in range(3):
		var icon_names := ["GoldIcon", "CrystalIcon", "EnergyIcon"]
		var amount_names := ["GoldAmount", "CrystalAmount", "EnergyAmount"]
		var asset_names := ["gold", "crystal", "energy"]
		var icon := global_header.get_node(icon_names[i]) as TextureRect
		icon.texture = Emerald.art(asset_names[i], icon.texture)
		Emerald.fit(icon, Rect2(RESOURCE_LEFT + 9, RESOURCE_TOP + i * RESOURCE_PITCH + 7, 37, 37))
		var amount := global_header.get_node(amount_names[i]) as Label
		amount.clip_text = true
		amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		amount.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		Type.label(amount, Type.FONT_NUMERIC, 30)
		amount.add_theme_color_override("font_color", [Color("#f0d18a"), Color("#c5a0ed"), Color("#9ce6b4")][i])
		Emerald.rect(amount, Rect2(RESOURCE_LEFT + 48, RESOURCE_TOP + i * RESOURCE_PITCH + 1, RESOURCE_TEXT_WIDTH, RESOURCE_HEIGHT - 2))
		_fit_resource_amount(amount)
	Emerald.rect(global_header.get_node("EnergyButton") as Control, Rect2(RESOURCE_LEFT, RESOURCE_TOP + 2 * RESOURCE_PITCH, RESOURCE_WIDTH, RESOURCE_HEIGHT))

func _apply_compact_adventure_header() -> void:
	if not is_instance_valid(_compact_header):
		_compact_header = _shell_surface(global_header, Rect2(0, 0, 1080, Emerald.COMPACT_HEADER_HEIGHT), Color("#102e30"), 0)
		var style := Emerald.panel_style(Color("#102e30"), Color("#88764c"))
		style.set_corner_radius_all(0)
		style.set_border_width_all(0)
		style.border_width_bottom = 3
		style.shadow_size = 0
		_compact_header.add_theme_stylebox_override("panel", style)
		global_header.move_child(_compact_header, 0)
		_compact_resources = _shell_surface(global_header, Rect2(704, 92, 364, 53), Color("#143b39"), 22)
		var resource_style := Emerald.panel_style(Color("#143b39"), Color("#486c60"))
		resource_style.set_corner_radius_all(22)
		resource_style.set_border_width_all(2)
		resource_style.shadow_size = 0
		_compact_resources.add_theme_stylebox_override("panel", resource_style)
		global_header.move_child(_compact_resources, 1)
		_compact_avatar_trim = TextureRect.new()
		_compact_avatar_trim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_compact_avatar_trim.texture = preload("res://ui/emerald/compact_avatar_trim.svg")
		global_header.add_child(_compact_avatar_trim)
		Emerald.fit(_compact_avatar_trim, Rect2(12, 12, 128, 136))
	_compact_header.show()
	_compact_resources.show()
	_compact_avatar_trim.show()
	for child in _emerald_header_extras:
		if child.name == &"EmeraldLHeader" or child.name.begins_with("EmeraldResource"):
			child.hide()
		elif not child is TextureRect and not child is Panel:
			var index := _emerald_header_extras.find(child) - 4
			Emerald.rect(child, Rect2(755 + index * 77, 13, 68, 68))
			var icon := child.get_child(0) as TextureRect
			Emerald.fit(icon, Rect2(2, 0, 64, 64))
			icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			(child.get_child(1) as Label).hide()
	var avatar := global_header.get_node("Avatar") as TextureRect
	Emerald.fit(avatar, Rect2(22, 21, 108, 108))
	var player := global_header.get_node("PlayerName") as Label
	Emerald.rect(player, Rect2(145, 24, 190, 48))
	Type.label(player, Type.FONT_BODY, 39, Type.INK, true)
	Type.fit_width(player, 188, 39, 27)
	var level := global_header.get_node("Level") as Label
	(global_header.get_node("LevelChip") as Control).hide()
	Emerald.rect(level, Rect2(145, 72, 172, 34))
	level.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	Type.label(level, Type.FONT_BODY, 28, Type.SECONDARY)
	var track := global_header.get_node("ExperienceTrack") as TextureRect
	var fill := global_header.get_node("ExperienceFill") as TextureRect
	var ratio := clampf(fill.size.x / maxf(1.0, track.size.x - 16.0), 0.0, 1.0)
	Emerald.rect(track, Rect2(145, 118, 186, 20))
	Emerald.rect(fill, Rect2(150, 122, 176 * ratio, 12))
	Emerald.rect(global_header.get_node("ExperienceIcon") as Control, Rect2(139, 114, 25, 25))
	for i in range(3):
		var icon := global_header.get_node(["GoldIcon", "CrystalIcon", "EnergyIcon"][i]) as TextureRect
		var amount := global_header.get_node(["GoldAmount", "CrystalAmount", "EnergyAmount"][i]) as Label
		var x: float = [712.0, 839.0, 944.0][i]
		Emerald.fit(icon, Rect2(x, 101, 35, 35))
		Emerald.rect(amount, Rect2(x + 36, 97, 90 if i == 0 else 69 if i == 1 else 85, 43))
		amount.add_theme_color_override("font_color", Type.INK)
		_fit_resource_amount(amount)
	_position_avatar_button()
	Emerald.rect(global_header.get_node("EnergyButton") as Control, Rect2(944, 94, 134, 46))
	_position_avatar_button()

# Shared presentation for the persistent header and navigation.
func _illustrated_texture(node: TextureRect, glyph_name: String, tint: Color) -> void:
	if not _illustrated_textures.has(node):
		_illustrated_textures[node] = [node.texture, node.modulate]
	node.texture = Illustrated.glyph(glyph_name)
	node.modulate = tint
	node.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR

func _apply_illustrated_shell() -> void:
	if not is_instance_valid(_compact_header):
		return
	_illustrated_compact_styles = [_compact_header.get_theme_stylebox("panel"), _compact_resources.get_theme_stylebox("panel")]
	_illustrated_nav_styles = [
		_emerald_nav_surface.get_theme_stylebox("panel"),
		_emerald_selected.get_theme_stylebox("panel")
	]
	for child in _emerald_selected.get_children():
		_illustrated_nav_children.append((child as CanvasItem).visible if child is CanvasItem else false)
		if child is CanvasItem:
			(child as CanvasItem).hide()
	Emerald.rect(_compact_header, Rect2(40, 30, 1000, 200))
	_compact_header.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_illustrated_shell_nodes.append(Illustrated.header_frame(_compact_header))
	Emerald.rect(_compact_resources, Rect2(65, 172, 965, 55))
	_compact_resources.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	# Dividers follow the original header-currencies border and divide-x rules.
	var divider_color := Color(0.353, 0.710, 0.682, 0.20)
	for bounds in [Rect2(80, 166, 920, 2), Rect2(366, 180, 2, 36), Rect2(676, 180, 2, 36)]:
		var divider := ColorRect.new()
		divider.color = divider_color
		divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
		global_header.add_child(divider)
		Emerald.rect(divider, bounds)
		_illustrated_shell_nodes.append(divider)
	_compact_avatar_trim.hide()
	var avatar := global_header.get_node("Avatar") as TextureRect
	_illustrated_texture(avatar, "shield", Illustrated.GOLD)
	Emerald.fit(avatar, Rect2(123, 73, 54, 54))
	var avatar_ring := _shell_surface(global_header, Rect2(99, 51, 102, 102), Illustrated.DEEP, 39)
	avatar_ring.add_theme_stylebox_override("panel", Illustrated.surface(Illustrated.DEEP, Illustrated.EDGE, 51))
	global_header.move_child(avatar_ring, avatar.get_index())
	var badge := _shell_surface(global_header, Rect2(133, 132, 34, 30), Illustrated.DEEP, 14)
	badge.add_theme_stylebox_override("panel", Illustrated.surface(Illustrated.DEEP, Illustrated.GOLD, 14))
	var badge_text := Label.new()
	badge_text.name = "IllustratedLevelBadge"
	badge_text.text = String((global_header.get_node("Level") as Label).text).trim_prefix("NV. ")
	badge_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.add_child(badge_text)
	Emerald.rect(badge_text, Rect2(0, 0, 34, 30))
	Illustrated.label(badge_text, 18, Illustrated.GOLD)
	_illustrated_shell_nodes.append(badge)
	_illustrated_shell_nodes.append(avatar_ring)
	var player := global_header.get_node("PlayerName") as Label
	Emerald.rect(player, Rect2(240, 64, 410, 49))
	Illustrated.headline(player, 32)
	player.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	Type.fit_width(player, 400, 32, 24)
	var level := global_header.get_node("Level") as Label
	var name_width := minf(390.0, Type.measured_width(player))
	Emerald.rect(level, Rect2(252 + name_width, 69, 110, 36))
	Illustrated.mono(level, 24, Illustrated.GOLD)
	var track := global_header.get_node("ExperienceTrack") as TextureRect
	var fill := global_header.get_node("ExperienceFill") as TextureRect
	var ratio := clampf(fill.size.x / maxf(1.0, track.size.x - 16.0), 0.0, 1.0)
	if not _illustrated_textures.has(track):
		_illustrated_textures[track] = [track.texture, track.modulate]
		_illustrated_textures[fill] = [fill.texture, fill.modulate]
	track.texture = preload("res://ui/adventure/stitch/well.png")
	fill.texture = preload("res://ui/adventure/stitch/amber_fill.png")
	Emerald.rect(track, Rect2(240, 122, 265, 20))
	Emerald.rect(fill, Rect2(244, 126, 257 * ratio, 12))
	(global_header.get_node("ExperienceIcon") as Control).hide()
	for i in range(4):
		var holder := _emerald_header_extras[i + 4]
		# Quests, settings and mail, matching the reference order.
		if i == 2:
			holder.hide()
			continue
		var slot := 0 if i == 0 else 1 if i == 3 else 2
		var x := 704.0 + slot * 106.0
		holder.show()
		Emerald.rect(holder, Rect2(x - 4, 50, 88, 88))
		var icon := holder.get_child(0) as TextureRect
		_illustrated_texture(icon, ["book", "mail", "settings"][slot], Illustrated.GOLD)
		Emerald.fit(icon, Rect2(24, 24, 40, 40))
		(holder.get_child(1) as Label).hide()
		var ring := _shell_surface(global_header, Rect2(x - 4, 50, 88, 88), Illustrated.DEEP, 44)
		var ring_style := Illustrated.surface(Illustrated.DEEP, Color("#397b7c"), 44)
		ring_style.shadow_color = Color("#061820")
		ring_style.shadow_size = 2
		ring_style.shadow_offset = Vector2(0, 2)
		ring.add_theme_stylebox_override("panel", ring_style)
		global_header.move_child(ring, holder.get_index())
		_illustrated_shell_nodes.append(ring)
		var shortcut := Button.new()
		shortcut.flat = true
		shortcut.focus_mode = Control.FOCUS_NONE
		shortcut.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		shortcut.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
		shortcut.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
		shortcut.tooltip_text = ["Objetivos", "Histórico de batalhas", "Configurações"][slot]
		global_header.add_child(shortcut)
		Emerald.rect(shortcut, Rect2(x - 4, 50, 88, 88))
		match slot:
			0:
				shortcut.pressed.connect(func() -> void: _open_stage6_view(&"objectives"))
			1:
				shortcut.pressed.connect(_open_battle_history)
			2:
				shortcut.pressed.connect(_open_settings)
		_illustrated_shell_nodes.append(shortcut)
	for i in range(3):
		var icon := global_header.get_node(["GoldIcon", "CrystalIcon", "EnergyIcon"][i]) as TextureRect
		var amount := global_header.get_node(["GoldAmount", "CrystalAmount", "EnergyAmount"][i]) as Label
		var x := 170.0 + i * 300.0
		_illustrated_texture(icon, ["coin", "gem", "bolt"][i], [Illustrated.GOLD, Color("#7dd3fc"), Color("#4ade80")][i])
		Emerald.fit(icon, Rect2(x, 182, 32, 32))
		Emerald.rect(amount, Rect2(x + 40, 176, 210, 45))
		Illustrated.mono(amount, 30)
		amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_fit_resource_amount(amount)
	Emerald.rect(global_header.get_node("EnergyButton") as Control, Rect2(750, 172, 260, 55))
	_position_avatar_button()
	(tab_bar.get_node("ModernNavigationSurface") as Control).hide()
	(tab_bar.get_node("ModernNavigationEdge") as Control).hide()
	_emerald_nav_surface.add_theme_stylebox_override("panel", Illustrated.native_panel_style(&"AdventureNav"))
	Emerald.rect(_emerald_nav_surface, Rect2(40, 0, 1000, 147))
	for i in range(1, 6):
		var tab := tab_bar.get_node("NavTab%d" % i) as Control
		Emerald.rect(tab, Rect2(40 + (i - 1) * 200, 4, 200, 139))
		var nav_icon := tab.get_node("Icon") as TextureRect
		_illustrated_texture(nav_icon, ["compass", "swords", "bag", "quest", "shop"][i - 1], Illustrated.GOLD)
		Emerald.fit(nav_icon, Rect2(77, 15, 46, 46))
		Illustrated.headline(tab.get_node("Caption") as Label, 25)
		Emerald.rect(tab.get_node("Caption") as Label, Rect2(0, 66, 200, 43))
	_emerald_nav_line.hide()
	_emerald_selected.add_theme_stylebox_override("panel", Illustrated.native_panel_style(&"AdventureTab"))

func _clear_illustrated_shell() -> void:
	for node in _illustrated_textures:
		if is_instance_valid(node):
			node.texture = _illustrated_textures[node][0]
			node.modulate = _illustrated_textures[node][1]
	_illustrated_textures.clear()
	for node in _illustrated_shell_nodes:
		if is_instance_valid(node):
			node.queue_free()
	_illustrated_shell_nodes.clear()
	Emerald.rect(_emerald_nav_surface, Rect2(0, 0, 1080, NAV_HEIGHT))
	for i in range(1, 6):
		var tab := tab_bar.get_node("NavTab%d" % i) as Control
		Emerald.rect(tab, Rect2((i - 1) * 216, 4, 216, 147))
		Emerald.fit(tab.get_node("Icon") as TextureRect, Rect2(62, 8, 92, 88))
		var caption := tab.get_node("Caption") as Label
		Emerald.rect(caption, Rect2(0, 98, 216, 42))
		Type.label(caption, Type.FONT_BODY, 27, Type.SECONDARY)
	if _illustrated_compact_styles.size() == 2:
		Emerald.rect(_compact_header, Rect2(0, 0, 1080, Emerald.COMPACT_HEADER_HEIGHT))
		Emerald.rect(_compact_resources, Rect2(704, 92, 364, 53))
		_compact_header.add_theme_stylebox_override("panel", _illustrated_compact_styles[0])
		_compact_resources.add_theme_stylebox_override("panel", _illustrated_compact_styles[1])
	_illustrated_compact_styles.clear()
	if _illustrated_nav_styles.size() == 2:
		_emerald_nav_surface.add_theme_stylebox_override("panel", _illustrated_nav_styles[0])
		_emerald_selected.add_theme_stylebox_override("panel", _illustrated_nav_styles[1])
		for i in range(mini(_illustrated_nav_children.size(), _emerald_selected.get_child_count())):
			var child := _emerald_selected.get_child(i) as CanvasItem
			if child != null:
				child.visible = _illustrated_nav_children[i]
	_illustrated_nav_styles.clear()
	_illustrated_nav_children.clear()

# Adventure retains its original stage nodes; secondary tabs mirror the live
# stage in the same coordinates without starting or owning a combat scene.
func _update_shared_stage_visibility() -> void:
	var visible_on_route := active_tab in [&"heroes", &"equipment", &"missions", &"map"]
	if not is_instance_valid(_shared_stage) and visible_on_route:
		_build_shared_stage()
	if not is_instance_valid(_shared_stage):
		return
	_shared_stage.visible = visible_on_route and _illustrated_compact_styles.is_empty()
	if visible_on_route:
		var manager := get_node("/root/GameManager")
		_refresh_shared_stage(int(manager.call("get_current_wave")), int(manager.call("get_total_waves")))

func _build_shared_stage() -> void:
	_shared_stage = Control.new()
	_shared_stage.name = "SharedStageHUD"
	_shared_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	global_header.add_child(_shared_stage)
	Emerald.rect(_shared_stage, Rect2(340, 12, 360, 146))
	var plate := _shell_surface(_shared_stage, Rect2(0, 6, 360, 52), Emerald.SURFACE, 14)
	plate.add_theme_stylebox_override("panel", Emerald.panel_style(Color("#203c38"), Emerald.GOLD))
	_shared_stage_emblem = TextureRect.new()
	_shared_stage_emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shared_stage.add_child(_shared_stage_emblem)
	Emerald.fit(_shared_stage_emblem, Rect2(8, 13, 34, 36))
	_shared_stage_title = Emerald.label(_shared_stage, "", Rect2(43, 6, 309, 52), 32)
	Type.label(_shared_stage_title, Type.FONT_BODY, 35, Type.GOLD_INK, true)
	_shared_stage_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_shared_stage_title.clip_text = true
	_shared_wave_label = Emerald.label(_shared_stage, "", Rect2(0, 60, 360, 38), 31, Type.INK)
	_shared_wave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_shared_wave_bar = preload("res://scripts/ui/emerald_wave_bar.gd").new()
	_shared_stage.add_child(_shared_wave_bar)
	Emerald.rect(_shared_wave_bar, Rect2(12, 109, 309, 23))
	var boss := TextureRect.new()
	boss.texture = preload("res://ui/emerald/boss_diamond.svg")
	boss.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shared_stage.add_child(boss)
	Emerald.fit(boss, Rect2(326, 105, 31, 31))

func _refresh_shared_stage(current: int, total: int) -> void:
	if not is_instance_valid(_shared_stage) or not _shared_stage.visible:
		return
	var stage := _hud_vm.stage()
	var phase_id := StringName(stage["phase_id"])
	var chapter: Variant = stage["chapter"]
	var region_name := "Aventura"
	if chapter != null:
		region_name = str(chapter.display_name)
		var emblem_path := "res://map_assets/chapters/" + String(chapter.emblem_asset)
		if ResourceLoader.exists(emblem_path, "Texture2D"):
			_shared_stage_emblem.texture = Emerald.art("forest_emblem" if int(chapter.chapter_id) == 1 else "", load(emblem_path) as Texture2D)
	_shared_stage_title.text = "%s · %s" % [region_name, str(phase_id)]
	Type.fit_width(_shared_stage_title, 305.0, 35, 21)
	_shared_wave_label.text = "Onda %d/%d" % [current, total]
	_shared_wave_bar.call("set_wave", current, total)

func _fit_resource_amount(amount: Label) -> void:
	var width := RESOURCE_TEXT_WIDTH
	if active_tab == &"adventure":
		amount.size.x = 210
		Type.fit_width(amount, 206, 28, 17)
		return
	if _compact_adventure:
		width = 69.0 if amount.name == &"CrystalAmount" else (85.0 if amount.name == &"EnergyAmount" else 90.0)
	Type.fit_width(amount, width - 4, 29 if _compact_adventure else 30, 12)
	amount.size.x = width

func _setup_energy_header() -> void:
	for entry in [["GoldChip", 510, 188], ["GoldIcon", 518, 42], ["GoldAmount", 562, 128], ["CrystalChip", 708, 145], ["CrystalIcon", 715, 42], ["CrystalAmount", 760, 85]]:
		var node := global_header.get_node(entry[0]) as Control
		node.position.x = float(entry[1])
		node.size.x = float(entry[2])
		if node is Label:
			node.add_theme_font_size_override("font_size", 30)
	var chip := global_header.get_node("CrystalChip").duplicate() as Control
	chip.name = "EnergyChip"
	global_header.add_child(chip)
	chip.position.x = 863
	chip.size.x = 179
	var icon := TextureRect.new()
	icon.name = "EnergyIcon"
	icon.texture = preload("res://ui/energy_bolt.svg")
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.position = Vector2(875, 69)
	icon.size = Vector2(34, 40)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	global_header.add_child(icon)
	var amount := global_header.get_node("CrystalAmount").duplicate() as Label
	amount.name = "EnergyAmount"
	global_header.add_child(amount)
	amount.position.x = 910
	amount.size.x = 125
	amount.add_theme_font_size_override("font_size", 28)
	amount.add_theme_color_override("font_color", Color("#79dca0"))
	amount.position.y = 72.3
	var hit := Button.new()
	hit.name = "EnergyButton"
	hit.flat = true
	hit.focus_mode = Control.FOCUS_NONE
	hit.position = Vector2(863, 50.8)
	hit.size = Vector2(179, 77.8)
	global_header.add_child(hit)
	hit.pressed.connect(_toggle_energy_popup)

var _energy_popup: PopupPanel
var _energy_details: Label

func _refresh_energy(balance: int) -> void:
	var amount := global_header.get_node("EnergyAmount") as Label
	amount.text = "%d/100" % balance
	if _emerald_mode:
		_fit_resource_amount(amount)
	_update_energy_countdown()

func _process(_delta: float) -> void:
	_sync_chrome_visibility()
	_figma_sync_elapsed += _delta
	if _figma_sync_elapsed >= 0.12:
		_figma_sync_elapsed = 0.0
		_refresh_figma_shell()
	if is_instance_valid(_energy_popup) and _energy_popup.visible:
		_update_energy_countdown()

# Full-screen pages replace the shell chrome until they are closed.
# Sheets draw their scrim above the chrome.
func _sync_chrome_visibility() -> void:
	var full_page := false
	for page_name in ["SkillTreePreview", "HeroDetailsModal", "HeroEquipmentDetailsPreview"]:
		if has_node(page_name):
			full_page = true
	if is_instance_valid(screen):
		for page_name in ["ReforgeView", "InventoryItemDetailsPreview"]:
			if screen.has_node(page_name):
				full_page = true
	if not is_instance_valid(_figma_header) or not is_instance_valid(_figma_nav):
		return
	_figma_header.visible = not full_page
	_figma_nav.visible = not full_page
	global_header.visible = not full_page
	tab_bar.visible = not full_page
	var blocked := navigation_blocked()
	if blocked != _chrome_input_blocked:
		_chrome_input_blocked = blocked
		for control in _chrome_input_filters:
			if is_instance_valid(control):
				(control as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE if blocked else int(_chrome_input_filters[control])

func _toggle_energy_popup() -> void:
	if is_instance_valid(_energy_popup) and _energy_popup.visible:
		_energy_popup.hide()
		return
	if not is_instance_valid(_energy_popup):
		_energy_popup = PopupPanel.new()
		_energy_popup.name = "EnergyDetails"
		add_child(_energy_popup)
		var style := StyleBoxFlat.new()
		style.bg_color = Design.SURFACE
		style.border_color = Design.BORDER
		style.set_border_width_all(2)
		style.set_corner_radius_all(16)
		style.content_margin_left = 24
		style.content_margin_right = 24
		style.content_margin_top = 20
		style.content_margin_bottom = 20
		_energy_popup.add_theme_stylebox_override("panel", style)
		_energy_details = Label.new()
		_energy_details.add_theme_font_override("font", Design.FONT_BODY)
		_energy_details.add_theme_font_size_override("font_size", 26)
		_energy_details.add_theme_color_override("font_color", Design.TEXT)
		_energy_popup.add_child(_energy_details)
	_update_energy_countdown()
	var anchor := global_header.get_node("EnergyButton") as Control
	var rect := anchor.get_screen_transform() * Rect2(Vector2.ZERO, anchor.size)
	_energy_popup.popup(Rect2i(Vector2i(maxf(0, rect.end.x - 340), rect.end.y + 8), Vector2i(340, 160)))

func _update_energy_countdown() -> void:
	if is_instance_valid(_energy_details):
		_energy_details.text = _hud_vm.energy_text()

# Shared Figma presentation. Legacy nodes remain available to the existing
# navigation and profile bindings, with their drawing and pointer input muted.
func _install_figma_shell() -> void:
	global_header.modulate.a = 0.0
	tab_bar.modulate.a = 0.0
	_ignore_shell_pointer(global_header)
	_figma_header = FigmaUI.group(self, "FigmaGlobalHeader")
	_figma_header.z_index = UILayers.CHROME
	FigmaUI.art(_figma_header, "header", Rect2(14, 14, 362, 97))
	_figma_labels["badge"] = FigmaUI.label(_figma_header, "LevelBadge", "", Rect2(48, 56, 20, 15), 10, FigmaUI.GOLD, FigmaUI.MONO, HORIZONTAL_ALIGNMENT_CENTER)
	_figma_labels["name"] = FigmaUI.label(_figma_header, "PlayerName", "", Rect2(88, 33.2, 145, 17), 17)
	_figma_labels["level"] = FigmaUI.label(_figma_header, "Level", "", Rect2(185.2, 34, 52, 17), 11, FigmaUI.GOLD, FigmaUI.MONO)
	_figma_labels["xp"] = FigmaUI.art(_figma_header, "xp", Rect2(89, 55.8, 62.7, 6))
	for entry in [["gold", 85.2, 77.5], ["crystal", 195.7, 65.0], ["energy", 291.3, 68.7]]:
		_figma_labels[entry[0]] = FigmaUI.label(_figma_header, entry[0], "", Rect2(entry[1], 83, entry[2], 16), 12, FigmaUI.INK, FigmaUI.MONO)
	FigmaUI.hit(_figma_header, "Profile", Rect2(38, 28, 40, 43), _open_player_profile, "Perfil")
	FigmaUI.hit(_figma_header, "Objectives", Rect2(252, 32, 32, 32), func(): _open_stage6_view(&"objectives"), "Objetivos")
	FigmaUI.hit(_figma_header, "History", Rect2(290, 32, 32, 32), _open_battle_history, "Histórico")
	FigmaUI.hit(_figma_header, "Settings", Rect2(328, 32, 32, 32), _open_settings, "Configurações")
	FigmaUI.hit(_figma_header, "Energy", Rect2(262, 78, 98, 23), _toggle_energy_popup, "Energia")
	_figma_nav = FigmaUI.group(self, "FigmaGlobalNavigation")
	_figma_nav.z_index = UILayers.CHROME
	_figma_nav_art = FigmaUI.art(_figma_nav, "nav0", Rect2(14, 0, 362, 65))
	# The shell is above ScreenContainer in GUI input order. Release its hit
	# targets while a sheet is open so the sheet receives touch events.
	for chrome in [_figma_header, tab_bar]:
		for child in chrome.find_children("*", "Control", true, false):
			var control := child as Control
			if control.mouse_filter != Control.MOUSE_FILTER_IGNORE:
				_chrome_input_filters[control] = control.mouse_filter
	resized.connect(_layout_figma_shell)
	_layout_figma_shell()
	_refresh_figma_shell()

func _ignore_shell_pointer(node: Node) -> void:
	if node is Control:
		(node as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children():
		_ignore_shell_pointer(child)

func _layout_figma_shell() -> void:
	if not is_instance_valid(_figma_header) or size.x <= 0 or size.y <= 0:
		return
	var m := FigmaUI.metrics(size, _safe_top, _safe_bottom)
	if is_instance_valid(screen):
		var page := screen.get_node_or_null("FigmaPage")
		if page != null:
			page.call("layout", size, _safe_top, _safe_bottom)
	_figma_header.position = Vector2(m.x, _safe_top)
	_figma_header.scale = Vector2(m.y, m.y * FigmaUI.VERTICAL_RATIO)
	var nav_y := size.y - _safe_bottom - 79.0 * m.y * FigmaUI.VERTICAL_RATIO
	_figma_nav.position = Vector2(m.x, nav_y)
	_figma_nav.scale = Vector2(m.y, m.y * FigmaUI.VERTICAL_RATIO)
	# Navigation input uses these persistent tab rectangles.
	tab_bar.position = Vector2(m.x, nav_y)
	tab_bar.size = Vector2(390 * m.y, 65 * m.y * FigmaUI.VERTICAL_RATIO)
	for i in range(5):
		var tab := tab_bar.get_node("NavTab%d" % (i + 1)) as Control
		tab.position = Vector2((21 + 70.4 * i) * m.y, 7 * m.y * FigmaUI.VERTICAL_RATIO)
		tab.size = Vector2(66.4 * m.y, 51 * m.y * FigmaUI.VERTICAL_RATIO)

func _refresh_figma_shell() -> void:
	if not is_instance_valid(_figma_header):
		return
	var selected: int = {&"adventure": 0, &"heroes": 1, &"equipment": 2, &"missions": 3, &"map": 0}.get(active_tab, 0)
	if _figma_nav_art.get_meta("selected", -1) != selected:
		_figma_nav_art.texture = load(FigmaUI.ROOT + "nav%d.png" % selected)
		_figma_nav_art.set_meta("selected", selected)
	for entry in [["name", "PlayerName"], ["level", "Level"], ["gold", "GoldAmount"], ["crystal", "CrystalAmount"], ["energy", "EnergyAmount"]]:
		var source := global_header.get_node_or_null(entry[1]) as Label
		if source != null:
			(_figma_labels[entry[0]] as Label).text = source.text
	var level := (_figma_labels["level"] as Label).text.trim_prefix("NV. ")
	(_figma_labels["badge"] as Label).text = level
	var player := _figma_labels["name"] as Label
	var width := player.get_theme_font("font").get_string_size(player.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 68).x / 4.0
	(_figma_labels["level"] as Label).position.x = minf(217.0, 92.0 + minf(width, 125.0))
	player.size.x = maxf(1.0, minf(125.0, width + 1.0)) * 4.0 / FigmaUI.VERTICAL_RATIO
	var profile := get_node_or_null("/root/PlayerProfile")
	if profile != null:
		var ratio := HudVM.experience_ratio(profile.call("get_overview"))
		(_figma_labels["xp"] as TextureRect).size.x = 94.0 * ratio
