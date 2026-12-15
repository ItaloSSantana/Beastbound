extends Control

const Talents = preload("res://scripts/heroes/talent_catalog.gd")
const Skills = preload("res://scripts/combat/skill_catalog.gd")
const Emerald = preload("res://scripts/ui/emerald_skin.gd")
const Design = preload("res://scripts/ui/modern_design.gd")
const HeroVisuals = preload("res://scripts/heroes/hero_visuals.gd")
const Royal = preload("res://scripts/ui/emerald_royal_secondary.gd")
const Type = preload("res://scripts/ui/emerald_typography.gd")
const PASSIVE_FRAME = preload("res://ui/emerald/premium/talent_royal_passive.svg")
const ACTIVE_FRAME = preload("res://ui/emerald/premium/talent_royal_active.svg")
const LEVEL_FRAME = preload("res://ui/emerald/premium/talent_royal_marker.svg")
const REFERENCE_DIR := "res://ui/emerald/talent_reference/"
var _reference_cache: Dictionary = {}
var _detail_icon: TextureRect

func _reference(key: String, fallback: Texture2D) -> Texture2D:
	if _reference_cache.has(key):
		return _reference_cache[key] as Texture2D
	var path := REFERENCE_DIR + key + ".png"
	var texture: Texture2D
	if ResourceLoader.exists(path, "Texture2D"):
		texture = load(path) as Texture2D
	if texture == null:
		texture = fallback
	_reference_cache[key] = texture
	return texture

const Backdrop = preload("res://scripts/ui/emerald_screen_backdrop.gd")
var _loadout: HBoxContainer
var _detail_heading: Label
var preview_hero_id: StringName = &""
var read_only_preview := false
const ICONS := {"force":"Components/beastbound/skill_atlas/icons/fist.svg","edge":"Components/beastbound/skill_atlas/icons/blade.svg","brutal":"Components/beastbound/skill_atlas/icons/brutal.svg","focus":"Components/beastbound/skill_atlas/icons/target.svg","frenzy":"Components/beastbound/skill_atlas/icons/flare.svg","blood":"Components/beastbound/skill_atlas/icons/blood.svg","duelist":"Components/beastbound/skill_atlas/icons/blade.svg","king":"Components/beastbound/skill_atlas/icons/crown.svg","vigor":"Components/beastbound/skill_atlas/icons/heart.svg","armor":"Components/beastbound/skill_atlas/icons/shield.svg","balance":"Components/beastbound/skill_atlas/icons/rock.svg","skin":"Components/beastbound/skill_atlas/icons/rock.svg","quake":"Components/beastbound/skill_atlas/icons/quake.svg","guard":"Components/beastbound/skill_atlas/icons/shield.svg","last":"Components/beastbound/skill_atlas/icons/fort.svg","bastion":"Components/beastbound/skill_atlas/icons/shield.svg","wall":"Components/beastbound/skill_atlas/icons/fort.svg","step":"Components/beastbound/skill_atlas/icons/wind.svg","energy":"Components/beastbound/skill_atlas/icons/spark.svg","rush":"Components/beastbound/skill_atlas/icons/rush.svg","breath":"Components/beastbound/skill_atlas/icons/leaf.svg","trail":"Components/beastbound/skill_atlas/icons/wind.svg","hunt":"Components/beastbound/skill_atlas/icons/eye.svg","roots":"Components/beastbound/skill_atlas/icons/wild.svg","wild":"Components/beastbound/skill_atlas/icons/wild.svg","steel":"Components/beastbound/skill_atlas/icons/link.svg","rhythm":"Components/beastbound/skill_atlas/icons/link.svg","accord":"Components/beastbound/skill_atlas/icons/link.svg"}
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
	bg.add_theme_stylebox_override("panel", Emerald.panel_style(Color("#051c17"), Color("#36594a")))
	add_child(bg)
	Backdrop.mount(self, _reference("background", Backdrop.RUNIC), 0.25, 1)
	var frame := Panel.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_theme_stylebox_override("panel", Royal.surface(Royal.FRAME, 0.0))
	add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var page := VBoxContainer.new()
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.offset_left = 32
	page.offset_right = -32
	page.offset_top = 54
	page.offset_bottom = -48
	page.add_theme_constant_override("separation", 10)
	add_child(page)
	var top := HBoxContainer.new()
	page.add_child(top)
	_button(top, "‹ Voltar", queue_free)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(gap)
	_button(top, "↻ Redefinir", _ask_reset)
	var identity := HBoxContainer.new()
	identity.custom_minimum_size.y = 260
	identity.add_theme_constant_override("separation", 16)
	page.add_child(identity)
	var portrait := TextureRect.new()
	portrait.custom_minimum_size = Vector2(270, 260)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.texture = HeroVisuals.portrait(preview_hero_id)
	identity.add_child(portrait)
	var identity_text := VBoxContainer.new()
	identity_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	identity_text.alignment = BoxContainer.ALIGNMENT_CENTER
	identity.add_child(identity_text)
	var hero_heading := _label(identity_text, _profile.display_name if _profile != null else "Herói", 70)
	hero_heading.add_theme_font_override("font", Type.FONT_TITLE)
	hero_heading.add_theme_color_override("font_color", Color("#f0d69d"))
	_label(identity_text, _profile.hero_class if _profile != null else "", 30)
	var points := PanelContainer.new()
	points.add_theme_stylebox_override("panel", Royal.surface(Royal.STATUS, 16.0))
	identity_text.add_child(points)
	_summary = _label(points, "", 25)
	_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_summary.custom_minimum_size.y = 56
	var loadout_panel := PanelContainer.new()
	loadout_panel.custom_minimum_size.x = 302
	loadout_panel.add_theme_stylebox_override("panel", Royal.surface(_reference("loadout", Royal.CARD), 25.0))
	identity.add_child(loadout_panel)
	var loadout_body := VBoxContainer.new()
	loadout_body.alignment = BoxContainer.ALIGNMENT_CENTER
	loadout_panel.add_child(loadout_body)
	var loadout_title := _label(loadout_body, "EQUIPADAS", 26)
	loadout_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loadout_title.add_theme_color_override("font_color", Color("#f0d69d"))
	_loadout = HBoxContainer.new()
	_loadout.alignment = BoxContainer.ALIGNMENT_CENTER
	_loadout.add_theme_constant_override("separation", 12)
	loadout_body.add_child(_loadout)
	var title_panel := PanelContainer.new()
	title_panel.custom_minimum_size.y = 86
	title_panel.add_theme_stylebox_override("panel", Royal.surface(_reference("title", Royal.TITLE), 0.0))
	page.add_child(title_panel)
	var title_label := _label(title_panel, "PROGRESSÃO ANCESTRAL", 36)
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.add_theme_font_override("font", Type.FONT_TITLE)
	title_label.add_theme_color_override("font_color", Color("#f4d28b"))
	title_label.add_theme_constant_override("outline_size", 4)
	title_label.add_theme_color_override("font_outline_color", Color("#10231a"))
	var headings := HBoxContainer.new()
	page.add_child(headings)
	_column_heading(headings, "NV.", 110)
	_column_heading(headings, "PASSIVAS", 0, 1)
	_column_heading(headings, "PASSIVAS", 0, 1)
	_column_heading(headings, "ATIVA", 0, 1)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(_scroll)
	Royal.scroll_skin(_scroll)
	_rows = VBoxContainer.new()
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_theme_constant_override("separation", 5)
	_scroll.add_child(_rows)
	var detail_panel := PanelContainer.new()
	detail_panel.add_theme_stylebox_override("panel", Royal.surface(_reference("detail", Royal.CARD), 38.0))
	page.add_child(detail_panel)
	var detail_margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		detail_margin.add_theme_constant_override("margin_" + side, 14)
	detail_panel.add_child(detail_margin)
	var detail_row := HBoxContainer.new()
	detail_row.custom_minimum_size.y = 190
	detail_row.add_theme_constant_override("separation", 24)
	detail_margin.add_child(detail_row)
	var detail_socket := PanelContainer.new()
	detail_socket.custom_minimum_size = Vector2(152, 152)
	detail_socket.add_theme_stylebox_override("panel", Royal.surface(_reference("passive", PASSIVE_FRAME), 24.0))
	detail_row.add_child(detail_socket)
	_detail_icon = TextureRect.new()
	_detail_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_detail_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_detail_icon.texture = Royal.GEM
	detail_socket.add_child(_detail_icon)
	var detail_content := VBoxContainer.new()
	detail_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_row.add_child(detail_content)
	_detail_heading = _label(detail_content, "DETALHES DO TALENTO", 28)
	_detail_heading.add_theme_font_override("font", Type.FONT_TITLE)
	_detail_heading.add_theme_color_override("font_color", Color("#ebce94"))
	_detail = _label(detail_content, "Selecione um talento para ver seus efeitos.", 26)
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.custom_minimum_size.y = 88
	_actions = HBoxContainer.new()
	detail_content.add_child(_actions)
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
	button.custom_minimum_size = Vector2(160, 72)
	button.add_theme_font_override("font", Design.FONT_EMPHASIS)
	button.add_theme_font_size_override("font_size", 25)
	button.add_theme_stylebox_override("normal", Emerald.panel_style(Color("#214638"), Color("#59816a")))
	button.add_theme_stylebox_override("hover", Emerald.panel_style(Color("#325b46"), Color("#d4ad67")))
	Royal.button(button)
	Royal.shortcut(button)
	button.add_theme_stylebox_override("normal", Royal.surface(_reference("button", Royal.SHORTCUT), 24.0))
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
	_summary.add_theme_color_override("font_color", Color("#f4d28b"))
	_refresh_loadout()
	_clear(_rows)
	for tier in Talents.TIERS:
		var level := int(tier[0])
		var row := HBoxContainer.new()
		row.custom_minimum_size.y = 125
		row.add_theme_constant_override("separation", 8)
		_rows.add_child(row)
		var marker := Control.new()
		marker.custom_minimum_size = Vector2(110, 128)
		row.add_child(marker)
		var rail := ColorRect.new()
		rail.color = Color("#d6b56c") if _profile.level >= level else Color("#496655")
		rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
		marker.add_child(rail)
		rail.position = Vector2(53, -3)
		rail.size = Vector2(4, 145)
		var medal := PanelContainer.new()
		medal.custom_minimum_size = Vector2(82, 82)
		medal.add_theme_stylebox_override("panel", Royal.surface(_reference("marker", LEVEL_FRAME), 0.0, Color.WHITE if _profile.level >= level else Color("#758b79")))
		marker.add_child(medal)
		medal.position = Vector2(14, 20)
		medal.size = Vector2(82, 82)
		var level_label := _column_heading(medal, str(level), 0)
		level_label.add_theme_font_size_override("font_size", 35)
		level_label.add_theme_color_override("font_color", Color("#dec18b") if _profile.level >= level else Color("#65766c"))
		for id in tier[1]:
			_talent_button(row, str(id), false)
		if tier[2].is_empty():
			var empty := Control.new()
			empty.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(empty)
		else:
			_talent_button(row, str(tier[2][0]), true)
		var separator := HSeparator.new()
		separator.modulate = Color("#42604d")
		_rows.add_child(separator)
	_scroll.set_deferred("scroll_vertical", old_scroll)
	_refresh_detail()

func _column_heading(parent: Control, value: String, width: float, stretch: float = 0.0) -> Label:
	var label := _label(parent, value, 22)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.custom_minimum_size.x = width
	if stretch > 0.0:
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.size_flags_stretch_ratio = stretch
	return label

func _talent_button(parent: Control, id: String, active: bool) -> void:
	var rank := Talents.display_rank(_profile.talent_ranks, id)
	var locked := _profile.level < Talents.required_level(id) and rank == 0
	var cell := VBoxContainer.new()
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cell.alignment = BoxContainer.ALIGNMENT_CENTER
	cell.add_theme_constant_override("separation", 2)
	parent.add_child(cell)
	var center := CenterContainer.new()
	cell.add_child(center)
	var button := Button.new()
	button.custom_minimum_size = Vector2(116, 104)
	button.tooltip_text = _name_for(id)
	var border := Color("#c7a46a") if active else Color("#628b76")
	if rank >= Talents.display_max(id) or id == _selected:
		border = Color("#ffe0a0")
	if locked:
		border = Color("#46574d")
	button.add_theme_stylebox_override("normal", Emerald.panel_style(Color("#483823") if active else Color("#234737"), border))
	button.add_theme_stylebox_override("hover", Emerald.panel_style(Color("#375b48"), Color("#f3d59b")))
	button.add_theme_stylebox_override("pressed", Emerald.panel_style(Color("#172c24"), Color("#f3d59b")))
	var frame_texture := _reference("active", ACTIVE_FRAME) if active else _reference("passive", PASSIVE_FRAME)
	var painted := _reference(id, null)
	if painted != null:
		frame_texture = painted
	var tint := Color.WHITE
	if locked:
		tint = Color("#758b79")
	elif id == _selected or rank >= Talents.display_max(id):
		tint = Color("#fff0b7")
	button.add_theme_stylebox_override("normal", Royal.surface(frame_texture, 0.0, tint))
	button.add_theme_stylebox_override("hover", Royal.surface(frame_texture, 0.0, Color("#e3ffda")))
	button.add_theme_stylebox_override("pressed", Royal.surface(frame_texture, 0.0, Color("#a4cbb7")))
	button.pressed.connect(_select.bind(id))
	center.add_child(button)
	var texture := _talent_texture(id)
	if painted == null and texture != null:
		var artwork := TextureRect.new()
		artwork.texture = texture
		artwork.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		artwork.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		artwork.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(artwork)
		artwork.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		artwork.offset_left = 12
		artwork.offset_top = 12
		artwork.offset_right = -12
		artwork.offset_bottom = -12
		if locked:
			artwork.modulate = Color(0.48, 0.53, 0.50)
		elif not active:
			artwork.modulate = _talent_color(id)
	elif painted == null:
		button.text = _name_for(id).left(2).to_upper()
	var status := "%d/%d" % [rank, Talents.display_max(id)]
	if locked:
		status = "NV. %d" % Talents.required_level(id)
		Royal.art(button, Royal.icon("lock"), Rect2(80, 80, 30, 30))
	elif rank >= Talents.display_max(id):
		status = "MÁX."
	elif StringName(id) in _profile.equipped_skills:
		status += "  •"
	var rank_label := _label(cell, status, 22)
	rank_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rank_label.add_theme_color_override("font_color", Color("#77877b") if locked else Color("#dfc899"))

func _talent_color(id: String) -> Color:
	if id in ["force", "edge", "focus", "frenzy", "hunt", "duelist", "king"]:
		return Color("#f1b66e")
	if id in ["vigor", "armor", "balance", "skin", "guard", "last", "wall"]:
		return Color("#98d6bb")
	if id in ["step", "trail", "breath", "energy", "rhythm"]:
		return Color("#9ac9ee")
	return Color("#d1b4ec")

func _talent_texture(id: String) -> Texture2D:
	var asset := "res://skill_tree_ui/figma/" + str(ICONS.get(id, ""))
	var fallback: Texture2D
	if ResourceLoader.exists(asset):
		fallback = load(asset) as Texture2D
	if id not in Talents.STARTER_ACTIVES and id not in Talents.ADVANCED_ACTIVES:
		return fallback
	var reference := ""
	if preview_hero_id == &"tigran":
		reference = {"rush":"rush", "brutal":"brutal", "roots":"wild"}.get(id, "")
	elif preview_hero_id == &"luma":
		reference = {"roots":"wild", "blood":"heal"}.get(id, "")
	elif preview_hero_id == &"niko" and id in ["brutal", "quake", "rush"]:
		var path := "res://ui/emerald/dastan_%s.svg" % id
		if ResourceLoader.exists(path):
			fallback = load(path) as Texture2D
	return Emerald.art(reference, fallback)

func _refresh_loadout() -> void:
	_clear(_loadout)
	for index in range(2):
		var cell := VBoxContainer.new()
		_loadout.add_child(cell)
		var slot := Button.new()
		slot.custom_minimum_size = Vector2(112, 112)
		Royal.button(slot)
		slot.add_theme_stylebox_override("normal", Royal.surface(_reference("active", ACTIVE_FRAME), 0.0))
		slot.add_theme_stylebox_override("disabled", Royal.surface(_reference("passive", PASSIVE_FRAME), 0.0, Color("#82978a")))
		cell.add_child(slot)
		if index < _profile.equipped_skills.size():
			var id := String(_profile.equipped_skills[index])
			Royal.art(slot, _talent_texture(id), Rect2(12, 12, 88, 88))
			slot.pressed.connect(_select.bind(id))
		else:
			slot.text = "+"
			slot.add_theme_font_size_override("font_size", 52)
			slot.disabled = true
		var caption := _label(cell, "Slot %d" % (index + 1), 22)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _select(id: String) -> void:
	_selected = id
	_refresh()

func _refresh_detail() -> void:
	_clear(_actions)
	if _selected.is_empty():
		return
	var id := _selected
	_detail_icon.texture = _talent_texture(id)
	_detail_heading.text = _name_for(id)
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
