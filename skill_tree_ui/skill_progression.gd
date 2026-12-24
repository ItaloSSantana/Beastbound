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

const FigmaSkin = preload("res://scripts/ui/figma_screen_skin.gd")
const Backdrop = preload("res://scripts/ui/emerald_screen_backdrop.gd")
var _loadout: HBoxContainer
var _detail_heading: Label
var preview_hero_id: StringName = &""
var read_only_preview := false
const ICONS := {"force":"Components/beastbound/skill_atlas/icons/fist.svg","edge":"Components/beastbound/skill_atlas/icons/blade.svg","brutal":"Components/beastbound/skill_atlas/icons/brutal.svg","focus":"Components/beastbound/skill_atlas/icons/target.svg","frenzy":"Components/beastbound/skill_atlas/icons/flare.svg","blood":"Components/beastbound/skill_atlas/icons/blood.svg","duelist":"Components/beastbound/skill_atlas/icons/blade.svg","king":"Components/beastbound/skill_atlas/icons/crown.svg","vigor":"Components/beastbound/skill_atlas/icons/heart.svg","armor":"Components/beastbound/skill_atlas/icons/shield.svg","balance":"Components/beastbound/skill_atlas/icons/rock.svg","skin":"Components/beastbound/skill_atlas/icons/rock.svg","quake":"Components/beastbound/skill_atlas/icons/quake.svg","guard":"Components/beastbound/skill_atlas/icons/shield.svg","last":"Components/beastbound/skill_atlas/icons/fort.svg","bastion":"Components/beastbound/skill_atlas/icons/shield.svg","wall":"Components/beastbound/skill_atlas/icons/fort.svg","step":"Components/beastbound/skill_atlas/icons/wind.svg","energy":"Components/beastbound/skill_atlas/icons/spark.svg","rush":"Components/beastbound/skill_atlas/icons/rush.svg","breath":"Components/beastbound/skill_atlas/icons/leaf.svg","trail":"Components/beastbound/skill_atlas/icons/wind.svg","hunt":"Components/beastbound/skill_atlas/icons/eye.svg","roots":"Components/beastbound/skill_atlas/icons/wild.svg","wild":"Components/beastbound/skill_atlas/icons/wild.svg","steel":"Components/beastbound/skill_atlas/icons/link.svg","rhythm":"Components/beastbound/skill_atlas/icons/link.svg","accord":"Components/beastbound/skill_atlas/icons/link.svg"}
const TalentVM = preload("res://scripts/heroes/talent_view_model.gd")
var _vm := TalentVM.new()
var _profile: HeroProfile
var _scroll: ScrollContainer
var _rows: VBoxContainer
var _summary: Label
var _detail: Label
var _actions: HBoxContainer
var _selected := ""
var _reset: ConfirmationDialog

const PageUI = preload("res://scripts/ui/figma_adventure_ui.gd")
const PageLabels = preload("res://scripts/ui/figma_page_labels.gd")
var _frame: Control
var _tree_content: Control
var _detail_icon_rect: TextureRect
var _equipped_host: Control

func _ready() -> void:
	_vm.configure(get_node("/root/HeroRoster"), preview_hero_id, read_only_preview)
	_profile = _vm.profile()
	_frame = Control.new()
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)
	var bg := TextureRect.new()
	bg.texture = FigmaSkin.SKILLS
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.add_child(bg)
	bg.size = Vector2(390, 884)
	var art := TextureRect.new()
	art.texture = preload("res://ui/figma_pages/skills.png")
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.add_child(art)
	art.size = Vector2(390, 884)
	for entry in PageLabels.DATA.skills:
		PageUI.label(_frame, "Text%d" % int(entry.id), str(entry.text), Rect2(entry.x, entry.y, entry.w, entry.h), entry.font, Color(str(entry.color)), PageUI.DISPLAY if entry.font >= 13 else PageUI.BODY, HORIZONTAL_ALIGNMENT_CENTER if entry.align == "CENTER" else HORIZONTAL_ALIGNMENT_LEFT)
	PageUI.hit(_frame, "Back", Rect2(12, 12, 83, 36), queue_free)
	PageUI.hit(_frame, "Reset", Rect2(278, 12, 100, 36), _ask_reset)
	var identity := PageUI.group(_frame, "Identity")
	identity.position = Vector2(25, 71)
	_page_texture(identity, HeroVisuals.portrait(preview_hero_id), Rect2(0, 0, 54, 80))
	PageUI.label(identity, "Name", _profile.display_name if _profile else "Herói", Rect2(62, 3, 150, 23), 18)
	PageUI.label(identity, "Class", _profile.hero_class if _profile else "", Rect2(62, 28, 150, 18), 12, PageUI.MUTED, PageUI.BODY)
	_summary = PageUI.label(identity, "Points", "", Rect2(62, 48, 153, 22), 11, PageUI.GOLD, PageUI.MONO)
	var loadout := Panel.new()
	loadout.add_theme_stylebox_override("panel", FigmaSkin.style("tile"))
	_frame.add_child(loadout)
	loadout.position = Vector2(257, 71)
	loadout.size = Vector2(108, 84)
	PageUI.label(loadout, "Title", "EQUIPADAS", Rect2(4, 3, 100, 14), 10, PageUI.GOLD, PageUI.MONO, HORIZONTAL_ALIGNMENT_CENTER)
	_equipped_host = PageUI.group(loadout, "Slots")
	_equipped_host.position = Vector2(5, 20)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_frame.add_child(_scroll)
	_scroll.position = Vector2(25, 245)
	_scroll.size = Vector2(340, 465)
	_rows = VBoxContainer.new()
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_theme_constant_override("separation", 7)
	_scroll.add_child(_rows)
	var detail := Panel.new()
	detail.add_theme_stylebox_override("panel", FigmaSkin.style("panel"))
	_frame.add_child(detail)
	detail.position = Vector2(12, 733)
	detail.size = Vector2(366, 139)
	var socket := Panel.new()
	socket.add_theme_stylebox_override("panel", FigmaSkin.style("tile"))
	detail.add_child(socket)
	socket.position = Vector2(13, 13)
	socket.size = Vector2(54, 54)
	_detail_icon_rect = _page_texture(socket, FigmaSkin.icon("target", null), Rect2(9, 9, 36, 36))
	_detail_heading = PageUI.label(detail, "Heading", "DETALHES DO TALENTO", Rect2(76, 10, 276, 22), 14, PageUI.GOLD)
	_detail = PageUI.label(detail, "Description", "Selecione um talento para ver seus efeitos.", Rect2(76, 33, 276, 35), 11, PageUI.INK, PageUI.BODY)
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_actions = HBoxContainer.new()
	detail.add_child(_actions)
	_actions.position = Vector2(13, 77)
	_actions.size = Vector2(340, 49)
	_actions.add_theme_constant_override("separation", 6)
	_reset = ConfirmationDialog.new()
	_reset.title = "Redefinir talentos"
	_reset.dialog_text = "Devolver todos os pontos e limpar os slots por 500 moedas?"
	_reset.confirmed.connect(_do_reset)
	add_child(_reset)
	resized.connect(_layout_page)
	_layout_page()
	_refresh()

func _layout_page() -> void:
	if not is_instance_valid(_frame) or size.x <= 0 or size.y <= 0:
		return
	var m := PageUI.metrics(size)
	_frame.position = Vector2(m.x, 0)
	_frame.scale = Vector2(m.y, m.y * PageUI.VERTICAL_RATIO)

func _page_texture(parent: Control, texture: Texture2D, rect: Rect2) -> TextureRect:
	var t := TextureRect.new()
	t.texture = texture
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(t)
	t.position = rect.position
	t.size = rect.size
	return t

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
	_summary.text = "Nv. %d · %d pontos" % [_profile.level, _profile.talent_points()]
	_refresh_loadout()
	_clear(_rows)
	for tier in Talents.TIERS:
		var row := Control.new()
		row.custom_minimum_size = Vector2(338, 73)
		_rows.add_child(row)
		PageUI.label(row, "Level", "NV.%d" % int(tier[0]), Rect2(0, 23, 61, 25), 11, PageUI.GOLD, PageUI.MONO, HORIZONTAL_ALIGNMENT_CENTER)
		var ids: Array = [tier[1][0], tier[1][1], tier[2][0] if not tier[2].is_empty() else ""]
		for i in range(3):
			var id := str(ids[i])
			if id.is_empty():
				continue
			var locked := _profile.level < Talents.required_level(id)
			var cell := Button.new()
			cell.focus_mode = Control.FOCUS_NONE
			FigmaSkin.apply_button(cell, id == _selected)
			row.add_child(cell)
			cell.position = Vector2(91 + i * 90, 0)
			cell.size = Vector2(58, 53)
			cell.tooltip_text = _name_for(id)
			var icon := _page_texture(cell, _talent_texture(id), Rect2(11, 8, 36, 36))
			if locked: icon.modulate = Color(0.48, 0.56, 0.59)
			cell.pressed.connect(_select.bind(id))
			var rank := Talents.display_rank(_profile.talent_ranks, id)
			PageUI.label(row, "Rank%d" % i, "NV. %d" % Talents.required_level(id) if locked else "%d / %d" % [rank, Talents.display_max(id)], Rect2(81 + i * 90, 54, 78, 17), 10, PageUI.MUTED, PageUI.MONO, HORIZONTAL_ALIGNMENT_CENTER)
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
	_clear(_equipped_host)
	for index in range(2):
		var slot := Button.new()
		slot.focus_mode = Control.FOCUS_NONE
		FigmaSkin.apply_button(slot)
		_equipped_host.add_child(slot)
		slot.position = Vector2(index * 49, 0)
		slot.size = Vector2(43, 42)
		if index < _profile.equipped_skills.size():
			var id := String(_profile.equipped_skills[index])
			_page_texture(slot, _talent_texture(id), Rect2(6, 5, 31, 31))
			slot.pressed.connect(_select.bind(id))
		else:
			slot.text = "+"
		PageUI.label(_equipped_host, "Slot%d" % index, "Slot %d" % (index + 1), Rect2(index * 49, 43, 43, 17), 9, PageUI.MUTED, PageUI.MONO, HORIZONTAL_ALIGNMENT_CENTER)

func _select(id: String) -> void:
	_selected = id
	_refresh()

func _figma_action(caption: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = caption
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.y = 34
	b.add_theme_font_override("font", PageUI.DISPLAY)
	b.add_theme_font_size_override("font_size", 12)
	FigmaSkin.apply_button(b, true)
	_actions.add_child(b)
	b.pressed.connect(action)
	return b

func _refresh_detail() -> void:
	_clear(_actions)
	if _selected.is_empty():
		return
	var id := _selected
	_detail_icon_rect.texture = _talent_texture(id)
	_detail_heading.text = _name_for(id)
	_detail.text = Talents.get_effect(preview_hero_id, id)
	_figma_action("Investir", _invest).disabled = not _vm.can_invest(id)
	var active := id in Talents.STARTER_ACTIVES or id in Talents.ADVANCED_ACTIVES
	if active and Talents.active_unlocked(_profile.talent_ranks, StringName(id)):
		if StringName(id) in _profile.equipped_skills:
			_figma_action("Remover", _equip.bind(-1)).disabled = read_only_preview
			_figma_action("Auto" if bool(_profile.skill_modes.get(StringName(id), true)) else "Manual", _mode.bind(not bool(_profile.skill_modes.get(StringName(id), true)))).disabled = read_only_preview
		else:
			for slot in range(2):
				_figma_action("Equipar %d" % (slot + 1), _equip.bind(slot)).disabled = read_only_preview

func _invest() -> void:
	if _vm.invest(_selected):
		_refresh()

func _equip(slot: int) -> void:
	if _vm.equip(StringName(_selected), slot):
		_refresh()

func _mode(automatic: bool) -> void:
	if _vm.set_mode(StringName(_selected), automatic):
		_refresh_detail()

func _ask_reset() -> void:
	if not read_only_preview and _profile != null:
		_reset.popup_centered(Vector2i(680, 260))

func _do_reset() -> void:
	if _vm.reset():
		_refresh()
