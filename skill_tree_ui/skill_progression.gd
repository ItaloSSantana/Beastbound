extends Control

const Talents = preload("res://scripts/heroes/talent_catalog.gd")
const Skills = preload("res://scripts/combat/skill_catalog.gd")
const Emerald = preload("res://scripts/ui/emerald_skin.gd")
const Design = preload("res://scripts/ui/modern_design.gd")
var preview_hero_id: StringName = &""
var read_only_preview := false
var _roster: Node
var _profile: HeroProfile
var _scroll: ScrollContainer
var _rows: VBoxContainer
var _summary: Label
var _detail: Label
var _actions: HBoxContainer
var _selected := ""
var _reset: ConfirmationDialog

func _ready() -> void:
	_roster = get_node("/root/HeroRoster")
	_profile = _roster.call("get_profile", preview_hero_id) as HeroProfile
	var bg := Panel.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.add_theme_stylebox_override("panel", Emerald.panel_style(Color("#101f1a"), Color("#36594a")))
	add_child(bg)
	var page := VBoxContainer.new()
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.offset_left = 32
	page.offset_right = -32
	page.offset_top = 54
	page.offset_bottom = -48
	page.add_theme_constant_override("separation", 16)
	add_child(page)
	var top := HBoxContainer.new()
	page.add_child(top)
	_button(top, "‹ Voltar", queue_free)
	_summary = _label(top, "", 30)
	_summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_button(top, "Redefinir", _ask_reset)
	_label(page, "HABILIDADES  ·  PROGRESSÃO", 36)
	_label(page, "Invista livremente nos talentos liberados pelo nível.", 24)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(_scroll)
	_rows = VBoxContainer.new()
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_theme_constant_override("separation", 14)
	_scroll.add_child(_rows)
	_detail = _label(page, "Selecione um talento para ver seus efeitos.", 26)
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.custom_minimum_size.y = 96
	_actions = HBoxContainer.new()
	page.add_child(_actions)
	_reset = ConfirmationDialog.new()
	_reset.title = "Redefinir talentos"
	_reset.dialog_text = "Devolver todos os pontos e limpar os slots por 500 moedas?"
	_reset.confirmed.connect(_do_reset)
	add_child(_reset)
	_refresh()

func _label(parent: Control, value: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_override("font", Design.FONT_EMPHASIS)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color("#e4e8d9"))
	parent.add_child(label)
	return label

func _button(parent: Control, value: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = value
	button.custom_minimum_size = Vector2(120, 64)
	button.add_theme_font_override("font", Design.FONT_EMPHASIS)
	button.add_theme_font_size_override("font_size", 25)
	button.add_theme_stylebox_override("normal", Emerald.panel_style(Color("#214638"), Color("#59816a")))
	button.add_theme_stylebox_override("hover", Emerald.panel_style(Color("#325b46"), Color("#d4ad67")))
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func _clear(parent: Node) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()

func _name_for(id: String) -> String:
	if id in Talents.STARTER_ACTIVES or id in Talents.ADVANCED_ACTIVES:
		return str(Skills.get_skill(StringName(id), preview_hero_id, _profile.talent_ranks).get("name", id))
	var names := {"force":"Força","vigor":"Vitalidade","step":"Velocidade","armor":"Defesa","edge":"Crítico","balance":"Equilíbrio","breath":"Fôlego","energy":"Energia","steel":"Proteção conjunta","skin":"Resistência","focus":"Precisão","guard":"Guarda","trail":"Marcha","rhythm":"Ritmo conjunto","wild":"Poder ancestral","wall":"Muralha","duelist":"Maestria","king":"Soberania"}
	return str(Talents.get_definition(preview_hero_id, id).get("name", names.get(id, id.capitalize())))

func _refresh() -> void:
	if _profile == null:
		return
	var old_scroll := _scroll.scroll_vertical
	_summary.text = "Nv. %d  •  %d pontos" % [_profile.level, _profile.talent_points()]
	_clear(_rows)
	for tier in Talents.TIERS:
		var level := int(tier[0])
		var panel := PanelContainer.new()
		panel.add_theme_stylebox_override("panel", Emerald.panel_style(Color("#182f26"), Color("#997744") if _profile.level >= level else Color("#3e5048")))
		_rows.add_child(panel)
		var margin := MarginContainer.new()
		for side in ["left", "right", "top", "bottom"]:
			margin.add_theme_constant_override("margin_" + side, 14)
		panel.add_child(margin)
		var group := VBoxContainer.new()
		group.add_theme_constant_override("separation", 10)
		margin.add_child(group)
		_label(group, "NÍVEL %d%s" % [level, "" if _profile.level >= level else "  ·  Bloqueado"], 28)
		var columns := HBoxContainer.new()
		columns.add_theme_constant_override("separation", 12)
		group.add_child(columns)
		var passives := GridContainer.new()
		passives.columns = 2
		passives.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		passives.add_theme_constant_override("h_separation", 10)
		passives.add_theme_constant_override("v_separation", 10)
		columns.add_child(passives)
		for id in tier[1]:
			_talent_button(passives, str(id), false)
		var actives := VBoxContainer.new()
		actives.custom_minimum_size.x = 290
		actives.add_theme_constant_override("separation", 10)
		columns.add_child(actives)
		for id in tier[2]:
			_talent_button(actives, str(id), true)
	_scroll.set_deferred("scroll_vertical", old_scroll)
	_refresh_detail()

func _talent_button(parent: Control, id: String, active: bool) -> void:
	var rank := Talents.display_rank(_profile.talent_ranks, id)
	var talent_name := _name_for(id)
	var state := "%d/%d" % [rank, Talents.display_max(id)]
	if _profile.level < Talents.required_level(id) and rank == 0:
		state = "Bloqueado"
	elif StringName(id) in _profile.equipped_skills:
		state += " · Equipado"
	var button := _button(parent, talent_name + "\n" + state, _select.bind(id))
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size.y = 98
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.add_theme_stylebox_override("normal", Emerald.panel_style(Color("#403824") if active else Color("#214638"), Color("#e5c078") if id == _selected else Color("#8d7748") if active else Color("#507361")))
	if _profile.level < Talents.required_level(id) and rank == 0:
		button.modulate = Color(0.65, 0.72, 0.68)

func _select(id: String) -> void:
	_selected = id
	_refresh_detail()

func _refresh_detail() -> void:
	_clear(_actions)
	if _selected.is_empty():
		return
	var id := _selected
	_detail.text = "%s  ·  Nv. %d  ·  %d/%d\n%s" % [_name_for(id), Talents.required_level(id), Talents.display_rank(_profile.talent_ranks, id), Talents.display_max(id), Talents.get_effect(preview_hero_id, id)]
	var invest := _button(_actions, "+ Investir", _invest)
	invest.disabled = read_only_preview or not Talents.can_invest(_profile.talent_ranks, id, _profile.talent_budget_level())
	var active := id in Talents.STARTER_ACTIVES or id in Talents.ADVANCED_ACTIVES
	if active and Talents.active_unlocked(_profile.talent_ranks, StringName(id)):
		if StringName(id) in _profile.equipped_skills:
			_button(_actions, "Remover", _equip.bind(-1)).disabled = read_only_preview
			var automatic := bool(_profile.skill_modes.get(StringName(id), true))
			_button(_actions, "Auto" if automatic else "Manual", _mode.bind(not automatic)).disabled = read_only_preview
		else:
			for slot in range(2):
				_button(_actions, "Equipar %d" % (slot + 1), _equip.bind(slot)).disabled = read_only_preview

func _invest() -> void:
	if not read_only_preview and _roster.call("invest_talent", preview_hero_id, _selected):
		_refresh()

func _equip(slot: int) -> void:
	var slots: Array = _profile.equipped_skills.duplicate()
	var id := StringName(_selected)
	if slot < 0:
		slots.erase(id)
	elif slot < slots.size():
		slots[slot] = id
	else:
		slots.append(id)
	if not read_only_preview and _roster.call("set_equipped_skills", preview_hero_id, slots):
		_refresh()

func _mode(automatic: bool) -> void:
	if not read_only_preview and _roster.call("set_skill_mode", preview_hero_id, StringName(_selected), automatic):
		_refresh_detail()

func _ask_reset() -> void:
	if not read_only_preview and _profile != null:
		_reset.popup_centered(Vector2i(680, 260))

func _do_reset() -> void:
	if not read_only_preview and _roster.call("reset_talents", preview_hero_id):
		_refresh()
