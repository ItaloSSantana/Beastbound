extends Control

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
var _roster: Node
var _manager: Node
var hero_id: StringName
var partner_id: StringName
var _rebuild_pending := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	_roster = get_node("/root/HeroRoster")
	_manager = get_node("/root/BondManager")
	_roster.connect("selected_hero_changed", _on_hero_changed)
	_roster.connect("team_changed", _queue_rebuild)
	_manager.connect("bond_changed", _on_bond_changed)
	_on_hero_changed(StringName(_roster.call("get_selected_hero_id")))

func _on_hero_changed(id: StringName) -> void:
	hero_id = id
	partner_id = &""
	var team: Array = _roster.call("get_team_ids")
	if hero_id in team:
		for member in team:
			if member != hero_id and not Catalog.pair_key(hero_id, member).is_empty():
				partner_id = member
				break
	if partner_id == &"":
		for member in ORDER:
			if member != hero_id:
				partner_id = member
				break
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
	if Catalog.pair_key(hero_id, id).is_empty():
		return
	partner_id = id
	_queue_rebuild()

func _name(id: StringName) -> String:
	var profile := _roster.call("get_profile", id) as HeroProfile
	return profile.display_name if profile != null else String(id)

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
	preload("res://scripts/ui/emerald_royal_secondary.gd").progress(bar, true)
	parent.add_child(bar)
	bar.position = rect.position
	bar.size = rect.size

func _percent(value: float) -> String:
	var percent := value * 100.0
	return ("%d%%" % roundi(percent)) if is_equal_approx(percent, roundf(percent)) else ("%.2f" % percent).rstrip("0").rstrip(".").replace(".", ",") + "%"

func _rebuild() -> void:
	_rebuild_pending = false
	if not is_inside_tree():
		return
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var bounds := Rect2(0, 0, 1004, 1240)
	RoyalArt.page_chrome(self, bounds, "VÍNCULOS DE " + _name(hero_id).to_upper(), "chain", BOND_ICON)
	RoyalArt.page_close(self, RoyalArt.page_close_rect(bounds), func() -> void: close_requested.emit(), "BackToHeroes")
	var body := Control.new()
	body.name = "BondBody"
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(body)
	body.position = Vector2(18, 142)
	body.size = Vector2(1004, 1064)
	body.scale = Vector2.ONE * (968.0 / 1004.0)
	var map := _panel(body, Rect2(0, 0, 1004, 515))
	map.name = "BondMap"
	ScreenBackdrop.mount(map, ScreenBackdrop.RUNIC, 0.54, 1)
	var positions := [Vector2(18, 18), Vector2(672, 18), Vector2(18, 267), Vector2(672, 267)]
	var center := Vector2(502, 257.5)
	var circle := _panel(map, Rect2(343, 92, 318, 331), Design.BACKGROUND, Design.ACTION_OUTLINE)
	_portrait(circle, hero_id, Rect2(26, 16, 266, 246))
	_label(circle, _name(hero_id), Rect2(0, 262, 318, 55), 34, Design.MODAL_GOLD, true)
	var index := 0
	var team: Array = _roster.call("get_team_ids")
	for id in ORDER:
		if id == hero_id:
			continue
		var at: Vector2 = positions[index]
		var line := Line2D.new()
		var in_team: bool = team.has(hero_id) and team.has(id)
		var recruited := bool(_roster.call("is_unlocked", id))
		line.width = 4.0 if in_team or id == partner_id else 2.0
		line.default_color = Type.GOLD_INK if in_team else XP_COLOR if recruited else Color("#49615b")
		line.points = PackedVector2Array([center, at + Vector2(157, 115)])
		map.add_child(line)
		map.move_child(line, 1)
		var bond: Dictionary = _manager.call("describe", hero_id, id)
		var card := Button.new()
		card.name = "Partner_" + String(id)
		card.focus_mode = Control.FOCUS_NONE
		RoyalArt.adapted_button(card, id == partner_id)
		map.add_child(card)
		card.position = at
		card.size = Vector2(314, 230)
		card.pressed.connect(select_partner.bind(id))
		_portrait(card, id, Rect2(10, 12, 84, 84))
		_label(card, _name(id), Rect2(102, 12, 200, 42), 30)
		_label(card, "Nv. %d/5" % int(bond["level"]), Rect2(102, 54, 200, 35), 25, Design.MODAL_GOLD)
		_label(card, str(bond["name"]), Rect2(12, 100, 290, 61), 25, Design.TEXT, false, true)
		_bar(card, Rect2(15, 166, 284, 18), bond)
		var tag := "Na equipe · +" + _percent(float(bond["power"])) if in_team else "+" + _percent(float(bond["power"])) + " potencial"
		if not bool(_roster.call("is_unlocked", id)):
			tag = "Não recrutado"
		_label(card, tag, Rect2(12, 186, 290, 34), 23, Design.MODAL_GOLD if hero_id in team and id in team else Design.MUTED)
		index += 1
	var bond: Dictionary = _manager.call("describe", hero_id, partner_id)
	if bond.is_empty():
		return
	var details := _panel(body, Rect2(0, 527, 1004, 415), Design.SURFACE, Design.ACTION_OUTLINE)
	details.name = "BondDetails"
	_portrait(details, hero_id, Rect2(16, 15, 99, 99))
	var icon := TextureRect.new()
	icon.texture = BOND_ICON
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	details.add_child(icon)
	Design.center_ink(icon, Rect2(116, 43, 44, 44))
	_portrait(details, partner_id, Rect2(161, 15, 99, 99))
	_label(details, str(bond["name"]), Rect2(280, 12, 700, 62), 40, Design.TEXT, false, true)
	_label(details, _name(hero_id) + " + " + _name(partner_id), Rect2(280, 76, 700, 38), 27, Design.MUTED)
	_label(details, str(bond["description"]), Rect2(24, 122, 956, 83), 31, Design.TEXT, false, true)
	var level := int(bond["level"])
	var progress := "Nível 5/5 · Vínculo máximo" if level == 5 else "Nível %d/5  ·  %d / %d XP" % [level, int(bond["xp"]), int(bond["next_xp"])]
	_label(details, progress, Rect2(24, 210, 956, 43), 30, Design.MODAL_GOLD)
	_bar(details, Rect2(24, 257, 956, 22), bond)
	_label(details, ("Bônus em equipe: +" if hero_id in team and partner_id in team else "Bônus potencial: +") + _percent(float(bond["power"])), Rect2(24, 285, 500, 47), 33, Design.MODAL_GOLD)
	_label(details, "Máximo: +" + _percent(float(bond["max"])), Rect2(540, 285, 440, 47), 29, Design.MUTED)
	for i in range(5):
		var step := _panel(details, Rect2(24 + i * 193, 341, 184, 58), Design.ELEVATED, Design.GOLD if i + 1 == level else Design.BORDER)
		_label(step, "%d · +%s" % [i + 1, _percent(float(bond["max"]) * float(i) / 4.0)], Rect2(0, 0, 184, 58), 25, Design.MODAL_GOLD if i + 1 <= level else Design.MUTED, true)
	var footer := _panel(body, Rect2(0, 954, 1004, 110))
	var names: PackedStringArray = []
	for id in team:
		names.append(_name(StringName(id)))
	_label(footer, "Equipe: " + " + ".join(names), Rect2(20, 5, 964, 44), 30, Design.MODAL_GOLD)
	_label(footer, "Toque em outro parceiro para consultar. O bônus exige ambos vivos em combate.", Rect2(20, 49, 964, 56), 25, Design.MUTED, false, true)
