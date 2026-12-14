extends CanvasLayer
## Persistent, queued presentation for one-time progression milestones.

const Emerald = preload("res://scripts/ui/emerald_skin.gd")
const RoyalArt = preload("res://scripts/profile/profile_reference_art.gd")
const Type = preload("res://scripts/ui/emerald_typography.gd")
const HeroVisuals = preload("res://scripts/heroes/hero_visuals.gd")

var _queue: Array[Dictionary] = []
var _current: Dictionary = {}
var _overlay: Control
var _shade: ColorRect
var _panel: PanelContainer
var _title: Label
var _eyebrow: Label
var _body: Label
var _portrait: TextureRect
var _primary: Button
var _secondary: Button
var _busy := false

func _ready() -> void:
	layer = 40
	_build_modal()
	var progression := get_node("/root/MapProgression")
	var roster := get_node("/root/HeroRoster")
	if not progression.difficulty_unlocked.is_connected(_on_difficulty_unlocked):
		progression.difficulty_unlocked.connect(_on_difficulty_unlocked)
	if not progression.campaign_completed.is_connected(_on_campaign_completed):
		progression.campaign_completed.connect(_on_campaign_completed)
	if roster.has_signal("recruitment_unlocked") and not roster.recruitment_unlocked.is_connected(_on_recruitment_unlocked):
		roster.recruitment_unlocked.connect(_on_recruitment_unlocked)
	if roster.has_signal("pending_recruits_changed"):
		roster.pending_recruits_changed.connect(_queue_pending_recruits)
	call_deferred("_queue_pending_recruits")
	call_deferred("_queue_pending_milestones")

func is_modal_open() -> bool:
	return is_instance_valid(_overlay) and _overlay.is_visible_in_tree()

func _build_modal() -> void:
	_overlay = Control.new()
	_overlay.name = "ProgressionMilestoneModal"
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay.hide()
	add_child(_overlay)
	_shade = ColorRect.new()
	_shade.color = Color(0.02, 0.055, 0.05, 0.82)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay.add_child(_shade)
	_panel = PanelContainer.new()
	_panel.name = "MilestonePanel"
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.add_theme_stylebox_override("panel", RoyalArt.adapted_style("frame"))
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.position = Vector2(-430, -270)
	_panel.size = Vector2(860, 540)
	_panel.custom_minimum_size = Vector2(860, 540)
	_overlay.add_child(_panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 34)
	margin.add_theme_constant_override("margin_right", 34)
	margin.add_theme_constant_override("margin_top", 30)
	margin.add_theme_constant_override("margin_bottom", 30)
	_panel.add_child(margin)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 18)
	margin.add_child(stack)
	_eyebrow = _label("", 25, Type.GOLD_INK)
	stack.add_child(_eyebrow)
	_title = _label("", 44, Type.INK)
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(_title)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	stack.add_child(row)
	_portrait = TextureRect.new()
	_portrait.custom_minimum_size = Vector2(190, 190)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait.hide()
	row.add_child(_portrait)
	_body = _label("", 29, Type.SECONDARY)
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_body)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 18)
	stack.add_child(actions)
	_secondary = _button("CONTINUAR A AVENTURA")
	_secondary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_secondary.pressed.connect(_on_secondary_pressed)
	actions.add_child(_secondary)
	_primary = _button("CONTINUAR")
	_primary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_primary.pressed.connect(_on_primary_pressed)
	actions.add_child(_primary)

func _label(value: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_override("font", Type.FONT_DISPLAY)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label

func _button(value: String) -> Button:
	var button := Button.new()
	button.text = value
	button.custom_minimum_size = Vector2(0, 72)
	button.add_theme_font_override("font", Type.FONT_BODY)
	button.add_theme_font_size_override("font_size", 25)
	RoyalArt.adapted_button(button, true)
	return button

func _on_recruitment_unlocked(hero_id: StringName) -> void:
	_queue.append({"kind": &"recruitment", "id": hero_id})
	_show_next.call_deferred()

func _queue_pending_recruits() -> void:
	var roster := get_node("/root/HeroRoster")
	if not roster.has_method("get_pending_recruits"):
		return
	for id_variant in roster.call("get_pending_recruits"):
		var hero_id := StringName(id_variant)
		var queued := false
		for event in _queue:
			if event.get("kind") == &"recruitment" and event.get("id") == hero_id:
				queued = true
		if not queued and not (_current.get("kind") == &"recruitment" and _current.get("id") == hero_id):
			_queue.append({"kind": &"recruitment", "id": hero_id})
	_show_next.call_deferred()

func _on_difficulty_unlocked(difficulty_id: StringName) -> void:
	_queue_milestone(&"difficulty", difficulty_id)

func _on_campaign_completed(difficulty_id: StringName) -> void:
	_queue_milestone(&"campaign", difficulty_id)

func _queue_pending_milestones() -> void:
	var progression := get_node("/root/MapProgression")
	if not progression.has_method("get_pending_milestones"):
		return
	for event in progression.call("get_pending_milestones"):
		_queue_milestone(StringName(event.get("kind", &"")), StringName(event.get("difficulty_id", &"")))

func _queue_milestone(kind: StringName, difficulty_id: StringName) -> void:
	if kind not in [&"difficulty", &"campaign"] or difficulty_id.is_empty():
		return
	if _current.get("kind") == kind and _current.get("id") == difficulty_id:
		return
	for event in _queue:
		if event.get("kind") == kind and event.get("id") == difficulty_id:
			return
	_queue.append({"kind": kind, "id": difficulty_id})
	_show_next.call_deferred()

func _show_next() -> void:
	if _busy or _queue.is_empty():
		return
	_busy = true
	_current = _queue.pop_front()
	var kind := StringName(_current.get("kind", &""))
	_portrait.hide()
	_primary.show()
	_secondary.show()
	match kind:
		&"recruitment":
			_show_recruitment(StringName(_current.get("id", &"")))
		&"difficulty":
			_show_difficulty(StringName(_current.get("id", &"")))
		&"campaign":
			_show_campaign(StringName(_current.get("id", &"extreme")))
	_overlay.show()
	if kind in [&"difficulty", &"campaign"]:
		call_deferred("_consume_current_milestone", kind, StringName(_current.get("id", &"")))
	elif kind == &"recruitment":
		call_deferred("_consume_current_recruit", StringName(_current.get("id", &"")))

func _consume_current_milestone(kind: StringName, difficulty_id: StringName) -> void:
	if not is_modal_open() or _current.get("kind") != kind or _current.get("id") != difficulty_id:
		return
	get_node("/root/MapProgression").call("consume_pending_milestone", kind, difficulty_id)

func _consume_current_recruit(hero_id: StringName) -> void:
	if not is_modal_open() or _current.get("kind") != &"recruitment" or _current.get("id") != hero_id:
		return
	get_node("/root/HeroRoster").call("consume_pending_recruit", hero_id)

func _show_recruitment(hero_id: StringName) -> void:
	var roster := get_node("/root/HeroRoster")
	var profile := roster.call("get_profile", hero_id) as HeroProfile
	if profile == null:
		_close_current()
		return
	var details: Dictionary = roster.call("get_recruitment_details", hero_id) if roster.has_method("get_recruitment_details") else {}
	_eyebrow.text = "NOVO HERÓI RECRUTADO"
	_title.text = profile.display_name
	_body.text = "%s\n%s\n\n%s" % [profile.hero_class, str(details.get("specialization", "Herói Beastbound")), str(details.get("description", details.get("requirement_text", "")))]
	_portrait.texture = HeroVisuals.portrait(hero_id)
	_portrait.show()
	_primary.text = "VER HERÓI"
	_secondary.text = "CONTINUAR A AVENTURA"

func _show_difficulty(difficulty_id: StringName) -> void:
	var display := "DIFÍCIL" if difficulty_id == &"hard" else "EXTREMO"
	_eyebrow.text = "NOVA DIFICULDADE DISPONÍVEL"
	_title.text = "%s DESBLOQUEADO" % display
	_body.text = "A campanha pode ser iniciada novamente nesta dificuldade. Seu elenco, níveis, experiência, equipamentos, talentos, habilidades e recursos foram preservados. Você também pode permanecer na dificuldade atual e repetir fases."
	_primary.text = "INICIAR %s" % display
	_secondary.text = "CONTINUAR NA ATUAL"

func _show_campaign(difficulty_id: StringName) -> void:
	_eyebrow.text = "CAMPANHA CONCLUÍDA"
	_title.text = "FIM DA JORNADA"
	_body.text = "Você concluiu a campanha atualmente disponível em %s. Os sistemas de endgame não fazem parte desta etapa." % ("EXTREMO" if difficulty_id == &"extreme" else String(difficulty_id).to_upper())
	_primary.text = "VER MAPA"
	_secondary.text = "CONTINUAR A AVENTURA"

func _on_primary_pressed() -> void:
	var shell := get_tree().current_scene
	var kind := StringName(_current.get("kind", &""))
	var id := StringName(_current.get("id", &""))
	if kind == &"recruitment":
		get_node("/root/HeroRoster").call("select_hero", id)
		_close_current()
		if shell != null and shell.has_method("navigate"):
			shell.call("navigate", &"heroes")
		return
	if kind == &"difficulty":
		var progression := get_node("/root/MapProgression")
		var phase_id := StringName(progression.call("get_current_phase_id_for", id))
		if phase_id.is_empty():
			phase_id = &"1-1"
		var manager := get_node("/root/GameManager")
		if manager.call("start_phase", phase_id, id, true):
			_close_current()
			if shell != null and shell.has_method("navigate"):
				shell.call("navigate", &"adventure")
		return
	if kind == &"campaign":
		_close_current()
		if shell != null and shell.has_method("navigate"):
			shell.call("navigate", &"map")
		return
	_close_current()

func _on_secondary_pressed() -> void:
	if StringName(_current.get("kind", &"")) == &"difficulty":
		var shell := get_tree().current_scene
		var progression := get_node("/root/MapProgression")
		var manager := get_node("/root/GameManager")
		var difficulty_id := StringName(progression.call("get_active_difficulty"))
		var phase_id := StringName(progression.call("get_current_phase_id_for", difficulty_id))
		if phase_id.is_empty():
			phase_id = StringName(progression.call("get_last_completed_phase_id", difficulty_id))
		if not phase_id.is_empty() and manager.call("start_phase", phase_id, difficulty_id, true):
			_close_current()
			if shell != null and shell.has_method("navigate"):
				shell.call("navigate", &"adventure")
			return
	_close_current()

func _close_current() -> void:
	_overlay.hide()
	_current.clear()
	_busy = false
	_show_next.call_deferred()
