extends Control

signal resolved

const Design = preload("res://scripts/ui/modern_design.gd")
const Emerald = preload("res://scripts/ui/emerald_skin.gd")
const RoyalArt = preload("res://scripts/profile/profile_reference_art.gd")
const Type = preload("res://scripts/ui/emerald_typography.gd")
const COIN_ICON = preload("res://ui/emerald/premium/coin.svg")
const ENERGY_ICON = preload("res://ui/emerald/premium/energy.svg")
const XP_ICON = preload("res://ui/emerald/xp_diamond.svg")
const MAP_ICON = preload("res://ui/emerald/map_button.svg")

var report: Dictionary = {}
var _manager: Node
var _button: Button
var _message: Label
var _press_feedback: Node
var _claiming := false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.color = Color(0.025, 0.045, 0.045, 0.82)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(minf(880.0, get_viewport_rect().size.x - 48.0), minf(1400.0, get_viewport_rect().size.y - 120.0))
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	panel.add_theme_stylebox_override("panel", RoyalArt.adapted_style("frame"))
	center.add_child(panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 36)
	margin.add_theme_constant_override("margin_right", 36)
	margin.add_theme_constant_override("margin_top", 34)
	margin.add_theme_constant_override("margin_bottom", 30)
	panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	margin.add_child(column)
	var kicker := _label("RETORNO À AVENTURA", 21, Design.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	column.add_child(kicker)
	column.add_child(_label("Sua equipe continuou progredindo", 38, Design.TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	column.add_child(_label("Resumo estimado com base nas últimas tentativas reais da equipe.", 23, Design.MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	var scroll := ScrollContainer.new()
	scroll.name = "OfflineSummaryScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	preload("res://scripts/ui/emerald_royal_secondary.gd").scroll_skin(scroll)
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 16)
	scroll.add_child(content)
	_add_summary_row(content, XP_ICON, "Ausência total", _duration(int(report.get("total_elapsed_seconds", report.get("elapsed_seconds", 0)))))
	_add_summary_row(content, ENERGY_ICON, "Tempo contabilizado", _duration(int(report.get("credited_seconds", 0))))
	_add_summary_row(content, MAP_ICON, "Fase e dificuldade", "%s · %s" % [str(report.get("phase_id", "—")), str(report.get("difficulty_name", "—"))])
	_add_summary_row(content, ENERGY_ICON, "Vitórias estimadas", "%d de %d tentativas · confiança conservadora %.0f%%" % [int(report.get("estimated_wins", 0)), int(report.get("estimated_attempts", 0)), float(report.get("win_rate_lower_bound", 0.0)) * 100.0])
	var roster_label := _label("EQUIPE UTILIZADA", 20, Design.GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	content.add_child(roster_label)
	var team: Variant = report.get("team", [])
	var names := PackedStringArray()
	for hero_variant in team:
		if hero_variant is Dictionary:
			names.append(str(hero_variant.get("id", "Herói")).capitalize())
	content.add_child(_label(" · ".join(names), 25, Design.TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	var rewards_title := _label("RECOMPENSAS", 20, Design.GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	content.add_child(rewards_title)
	var rewards_text := PackedStringArray()
	for award_variant in report.get("experience_by_hero", []):
		var award: Dictionary = award_variant
		rewards_text.append("%s  +%s XP" % [str(award.get("display_name", "Herói")), _format_number(int(award.get("experience", 0)))])
	if int(report.get("coins", 0)) > 0:
		rewards_text.append("Moedas  +%s" % _format_number(int(report["coins"])))
	for material_variant in report.get("materials", {}):
		var quantity := int(report["materials"][material_variant])
		if quantity > 0:
			rewards_text.append("%s  ×%d" % [str(material_variant), quantity])
	for gear_variant in report.get("equipment", []):
		var gear: Dictionary = gear_variant
		rewards_text.append("%s  [%s]" % [str(gear.get("name", "Equipamento")), str(gear.get("rarity", "comum"))])
	if int(report.get("energy_recovered", 0)) > 0:
		rewards_text.append("Energia  +%d" % int(report["energy_recovered"]))
	if int(report.get("affinity_experience", 0)) > 0:
		rewards_text.append("Afinidade  +%d XP" % int(report["affinity_experience"]))
	if not (report.get("reserve_items", []) as Array).is_empty():
		rewards_text.append("Itens encaminhados à reserva  %d" % (report["reserve_items"] as Array).size())
	if int(report.get("pending_storage_count", 0)) > 0:
		rewards_text.append("Recompensas pendentes  %d" % int(report["pending_storage_count"]))
	content.add_child(_label("\n".join(rewards_text) if not rewards_text.is_empty() else "Nenhuma recompensa de combate elegível.", 25, Design.TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	content.add_child(_label("A estimativa usa o limite inferior de Wilson (95%) e só contabiliza fases já concluídas. O relógio local pode ser alterado; o teto inicial é de 8 horas.", 19, Design.MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	_message = _label("", 21, Design.OFFENSE, HORIZONTAL_ALIGNMENT_CENTER)
	column.add_child(_message)
	_button = Button.new()
	_button.text = "RESGATAR E CONTINUAR"
	_button.custom_minimum_size = Vector2(0, 78)
	_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	RoyalArt.adapted_button(_button, true)
	_button.pressed.connect(_claim)
	column.add_child(_button)
	_press_feedback = preload("res://scripts/ui/press_feedback.gd").new()
	_press_feedback.name = "PressFeedback"
	add_child(_press_feedback)
	_button.button_down.connect(func() -> void: _press_feedback.call("press", _button, "offline-modal"))
	_button.button_up.connect(func() -> void: _press_feedback.call("release", _button, "offline-modal"))
	var tween := Design.motion(self, panel)
	panel.scale = Design.MODAL_START_SCALE
	panel.modulate.a = 0.0
	tween.set_parallel(true)
	tween.tween_property(panel, "scale", Vector2.ONE, Design.MODAL_TRANSITION)
	tween.tween_property(panel, "modulate:a", 1.0, Design.MODAL_TRANSITION)

func _label(value: String, font_size: int, color: Color, align: HorizontalAlignment) -> Label:
	var label := Label.new()
	label.text = value
	label.horizontal_alignment = align
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_override("font", Type.FONT_BODY)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func _add_summary_row(parent: VBoxContainer, icon: Texture2D, heading: String, value: String) -> void:
	var row := PanelContainer.new()
	row.add_theme_stylebox_override("panel", RoyalArt.adapted_style("tile"))
	parent.add_child(row)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 18)
	row.add_child(line)
	var art := TextureRect.new()
	art.texture = icon
	art.custom_minimum_size = Vector2(40, 40)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	line.add_child(art)
	var labels := VBoxContainer.new()
	labels.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(labels)
	labels.add_child(_label(heading, 19, Design.MUTED, HORIZONTAL_ALIGNMENT_LEFT))
	labels.add_child(_label(value, 24, Design.TEXT, HORIZONTAL_ALIGNMENT_LEFT))

func _duration(seconds: int) -> String:
	return "%dh %02dmin" % [floori(float(seconds) / 3600.0), floori(float(seconds % 3600) / 60.0)]

func _format_number(value: int) -> String:
	return String.num_int64(value)

func _claim() -> void:
	if _claiming:
		return
	_claiming = true
	_button.disabled = true
	var result: Dictionary = _manager.call("claim_pending_report") if _manager != null else {"ok": false}
	if bool(result.get("ok", false)):
		resolved.emit()
		queue_free()
		return
	_claiming = false
	_button.disabled = false
	_message.text = "Não foi possível salvar o resgate. Tente novamente."

func setup(progress_manager: Node, offline_report: Dictionary) -> void:
	_manager = progress_manager
	report = offline_report.duplicate(true)
