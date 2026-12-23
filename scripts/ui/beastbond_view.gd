extends Control
const FigmaSkin = preload("res://scripts/ui/figma_screen_skin.gd")

signal close_requested
const Design = preload("res://scripts/ui/modern_design.gd")
const Emerald = preload("res://scripts/ui/emerald_skin.gd")
const RoyalArt = preload("res://scripts/profile/profile_reference_art.gd")
const ScreenBackdrop = preload("res://scripts/ui/emerald_screen_backdrop.gd")
const Type = preload("res://scripts/ui/emerald_typography.gd")
const Visuals = preload("res://scripts/heroes/hero_visuals.gd")
const Catalog = preload("res://scripts/heroes/bond_catalog.gd")
const BOND_ICON = preload("res://icons/heroes_bond.svg")
const XP_COLOR := Color("#65b88a")
const ORDER := [&"tigran", &"fyra", &"luma", &"brutus", &"niko"]
const BondVM = preload("res://scripts/ui/bond_view_model.gd")
const Services = preload("res://scripts/core/service_access.gd")
var _vm := BondVM.new()
var _roster: Node
var _manager: Node
var hero_id: StringName
var partner_id: StringName
var _rebuild_pending := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	_roster = Services.resolve(self, &"HeroRoster")
	_manager = Services.resolve(self, &"BondManager")
	if _roster == null or _manager == null:
		push_error("BeastbondView: HeroRoster/BondManager indisponíveis.")
		return
	_vm.configure(_roster, _manager)
	_roster.connect("selected_hero_changed", _on_hero_changed)
	_roster.connect("team_changed", _queue_rebuild)
	_manager.connect("bond_changed", _on_bond_changed)
	_on_hero_changed(_vm.selected())

func _on_hero_changed(id: StringName) -> void:
	hero_id = id
	partner_id = _vm.default_partner(hero_id, ORDER)
	_queue_rebuild()

func _on_bond_changed(key: String) -> void:
	if String(hero_id) in key.split("|"):
		_queue_rebuild()

func _queue_rebuild() -> void:
	if _rebuild_pending:
		return
	_rebuild_pending = true
	call_deferred("_rebuild")

func select_partner(id: StringName) -> void:
	if not _vm.valid_pair(hero_id, id):
		return
	partner_id = id
	_queue_rebuild()



func _panel(parent: Control, rect: Rect2, fill: Color = Design.SURFACE, outline: Color = Design.BORDER) -> Control:
	var node := Control.new()
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(node)
	node.position = rect.position
	node.size = rect.size
	var surface := Design.backdrop(node, fill, outline)
	surface.add_theme_stylebox_override("panel", RoyalArt.adapted_style("tile" if fill == Design.BACKGROUND else "card", outline == Design.GOLD))
	return node

func _label(parent: Control, value: String, rect: Rect2, font_size: int = 30, color: Color = Design.TEXT, centered: bool = false, wrapped: bool = false) -> Label:
	var node := Design.make_label(value, Type.FONT_TITLE if font_size >= 34 else Type.FONT_BODY, font_size, color)
	node.position = rect.position
	node.size = rect.size
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT
	if wrapped:
		node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	else:
		node.autowrap_mode = TextServer.AUTOWRAP_OFF
		node.clip_text = true
		Type.fit_width(node, rect.size.x - 4.0, font_size, mini(font_size, 20))
	parent.add_child(node)
	return node

func _portrait(parent: Control, id: StringName, rect: Rect2) -> void:
	var art := TextureRect.new()
	art.texture = Visuals.portrait(id)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(art)
	Design.center_ink(art, rect)

func _button(parent: Control, rect: Rect2, caption: String, callback: Callable) -> Button:
	var button := preload("res://ui/components/modern/ModernButton.tscn").instantiate() as Button
	button.custom_minimum_size = Vector2.ZERO
	button.focus_mode = Control.FOCUS_NONE
	parent.add_child(button)
	button.position = rect.position
	button.size = rect.size
	button.text = caption
	button.add_theme_font_override("font", Type.FONT_BODY)
	button.add_theme_font_size_override("font_size", 30)
	RoyalArt.adapted_button(button)
	button.pressed.connect(callback)
	return button

func _bar(parent: Control, rect: Rect2, bond: Dictionary) -> void:
	var level := int(bond["level"])
	var xp := int(bond["xp"])
	var floor_xp := int(Catalog.THRESHOLDS[level - 1])
	var next_xp := int(bond["next_xp"])
	var bar := ProgressBar.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.show_percentage = false
	bar.max_value = maxi(1, next_xp - floor_xp)
	bar.value = bar.max_value if level == 5 else xp - floor_xp
	var track := Design.surface(Design.BACKGROUND, Design.BORDER)
	track.set_corner_radius_all(8)
	var fill := Design.surface(XP_COLOR, XP_COLOR.lightened(0.2))
	fill.set_corner_radius_all(8)
	bar.add_theme_stylebox_override("background", track)
	bar.add_theme_stylebox_override("fill", fill)
	preload("res://scripts/ui/emerald_royal_secondary.gd").progress(bar)
	parent.add_child(bar)
	bar.position = rect.position
	bar.size = rect.size



const PageUI = preload("res://scripts/ui/figma_adventure_ui.gd")

func _figma_texture(parent: Control, tex: Texture2D, rect: Rect2) -> void:
	var t := TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(t)
	t.position = rect.position
	t.size = rect.size

func _rebuild() -> void:
	_rebuild_pending = false
	if not is_inside_tree():
		return
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var frame := Control.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(frame)
	frame.size = Vector2(390, 724)
	frame.scale = Vector2(1004.0 / 390.0, 1240.0 / 724.0)
	var crop := AtlasTexture.new()
	crop.atlas = preload("res://ui/figma_pages/bonds.png")
	crop.region = Rect2(0, 0, 1170, 2172)
	var art := TextureRect.new()
	art.texture = crop
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(art)
	art.size = Vector2(390, 724)
	PageUI.label(frame, "Back", "Voltar", Rect2(49, 24, 34, 12), 12, PageUI.INK, PageUI.DISPLAY, HORIZONTAL_ALIGNMENT_CENTER)
	PageUI.label(frame, "Title", "Vínculos", Rect2(143, 21, 85, 18), 18)
	PageUI.hit(frame, "BackToHeroes", Rect2(12, 12, 83, 36), func(): close_requested.emit())
	var team := _vm.team()
	var active_count := 0
	for member in team:
		if member != hero_id and _vm.valid_pair(hero_id, StringName(member)):
			active_count += 1
	PageUI.label(frame, "Active", "%d/4 ativos" % active_count, Rect2(293, 24, 72, 12), 12, PageUI.GOLD, PageUI.MONO)
	PageUI.label(frame, "MapTitle", "Vínculos de " + _vm.hero_name(hero_id), Rect2(33, 77, 175, 16), 11, PageUI.INK)
	var positions := [Vector2(29, 45), Vector2(241, 45), Vector2(29, 269), Vector2(241, 269)]
	var index := 0
	for id in ORDER:
		if id == hero_id:
			continue
		var at: Vector2 = positions[index]
		var line := Line2D.new()
		line.width = 2
		line.default_color = PageUI.GOLD if id == partner_id else Color("#3c7278")
		line.points = PackedVector2Array([Vector2(195, 213), at + Vector2(48, 51)])
		frame.add_child(line)
		var card := Button.new()
		card.name = "Partner_" + String(id)
		FigmaSkin.apply_button(card, id == partner_id)
		card.focus_mode = Control.FOCUS_NONE
		frame.add_child(card)
		card.position = at
		card.size = Vector2(96, 102)
		card.pressed.connect(select_partner.bind(id))
		_figma_texture(card, Visuals.portrait(id), Rect2(13, 5, 70, 65))
		PageUI.label(card, "Name", _vm.hero_name(id), Rect2(3, 71, 90, 15), 11, PageUI.INK, PageUI.DISPLAY, HORIZONTAL_ALIGNMENT_CENTER)
		PageUI.label(card, "State", "Recrutado" if _vm.unlocked(id) else "Não recrutado", Rect2(3, 86, 90, 13), 9, PageUI.MUTED, PageUI.MONO, HORIZONTAL_ALIGNMENT_CENTER)
		index += 1
	var center := Panel.new()
	center.add_theme_stylebox_override("panel", FigmaSkin.style("tile"))
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(center)
	center.position = Vector2(134, 146)
	center.size = Vector2(96, 96)
	_figma_texture(center, Visuals.portrait(hero_id), Rect2(9, 5, 78, 68))
	PageUI.label(center, "Name", _vm.hero_name(hero_id), Rect2(3, 74, 90, 18), 12, PageUI.GOLD, PageUI.DISPLAY, HORIZONTAL_ALIGNMENT_CENTER)
	PageUI.label(frame, "Hint", "Toque em um parceiro para consultar o vínculo", Rect2(58, 440, 274, 16), 11, PageUI.MUTED, PageUI.BODY, HORIZONTAL_ALIGNMENT_CENTER)
	var bond: Dictionary = _vm.describe(hero_id, partner_id)
	if bond.is_empty():
		return
	var detail := Panel.new()
	detail.add_theme_stylebox_override("panel", FigmaSkin.style("panel"))
	detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(detail)
	detail.position = Vector2(12, 477)
	detail.size = Vector2(366, 240)
	PageUI.label(detail, "Bond", str(bond.name), Rect2(15, 12, 230, 22), 15, PageUI.GOLD)
	PageUI.label(detail, "Pair", _vm.hero_name(hero_id) + " + " + _vm.hero_name(partner_id), Rect2(15, 35, 330, 18), 12)
	PageUI.label(detail, "Level", "Nível %d/5" % int(bond.level), Rect2(250, 12, 100, 22), 11, PageUI.GOLD, PageUI.MONO, HORIZONTAL_ALIGNMENT_RIGHT)
	PageUI.label(detail, "XP", "Experiência · %d / %d XP" % [int(bond.xp), int(bond.next_xp)], Rect2(15, 76, 335, 21), 11, PageUI.INK, PageUI.MONO)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.max_value = maxi(1, int(bond.next_xp))
	bar.value = int(bond.xp)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	detail.add_child(bar)
	bar.position = Vector2(15, 103)
	bar.size = Vector2(336, 8)
	PageUI.label(detail, "Bonus", "Bônus atual: +%s" % BondVM.percent(float(bond.power)), Rect2(15, 128, 220, 20), 12, PageUI.GOLD)
	PageUI.label(detail, "Max", "Máximo: +%s" % BondVM.percent(float(bond.max)), Rect2(230, 128, 120, 20), 10, PageUI.MUTED, PageUI.MONO, HORIZONTAL_ALIGNMENT_RIGHT)
	for i in range(5):
		var step := Panel.new()
		step.add_theme_stylebox_override("panel", FigmaSkin.style("selected" if i + 1 == int(bond.level) else "tile"))
		step.mouse_filter = Control.MOUSE_FILTER_IGNORE
		detail.add_child(step)
		step.position = Vector2(15 + i * 68, 155)
		step.size = Vector2(64, 38)
		PageUI.label(step, "Rank", "Nv. %d" % (i + 1), Rect2(2, 1, 60, 17), 10, PageUI.INK, PageUI.MONO, HORIZONTAL_ALIGNMENT_CENTER)
		PageUI.label(step, "Power", "+%s" % BondVM.percent(float(bond.max) * float(i) / 4.0), Rect2(2, 18, 60, 17), 10, PageUI.GOLD, PageUI.MONO, HORIZONTAL_ALIGNMENT_CENTER)
	PageUI.label(detail, "Rule", "O bônus exige ambos vivos em combate.", Rect2(15, 204, 336, 24), 11, PageUI.MUTED, PageUI.BODY, HORIZONTAL_ALIGNMENT_CENTER)
