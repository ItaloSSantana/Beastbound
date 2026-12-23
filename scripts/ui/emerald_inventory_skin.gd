extends RefCounted
# Inventory-specific presentation built from the approved Emerald shared plates.
const FigmaSkin = preload("res://scripts/ui/figma_screen_skin.gd")
const Emerald = preload("res://scripts/ui/emerald_skin.gd")
const Type = preload("res://scripts/ui/emerald_typography.gd")
const Plates = preload("res://scripts/ui/emerald_heroes_skin.gd")
const Design = preload("res://scripts/ui/modern_design.gd")
const BACKGROUND := Color("#0a2628")
const SELECTED = preload("res://ui/emerald/inventory_selected.svg")
const GLASS = preload("res://ui/emerald/hero_team_glass.svg")
static var _plates: Dictionary = {}

static func plate(kind: String) -> StyleBoxTexture:
	if _plates.has(kind):
		return _plates[kind] as StyleBoxTexture
	var texture: Texture2D = Plates.LIGHT_SLOT
	var margin: int = 18
	match kind:
		"gold":
			texture = Plates.LIGHT_SELECTED
			margin = 18
		"capacity_track":
			texture = preload("res://ui/emerald/inventory_capacity_track.svg")
			margin = 12
		"capacity_fill":
			texture = preload("res://ui/emerald/inventory_capacity_fill.svg")
			margin = 7
		"panel":
			texture = Plates.LIGHT_PANEL
			margin = 26
		"selected":
			texture = Plates.LIGHT_SELECTED
		"glass":
			texture = Plates.LIGHT_PANEL
			margin = 24
	var style := Plates.textured_plate(texture, margin)
	_plates[kind] = style
	return style

static func ink(color: Color) -> Color:
	if color == Design.DESTRUCTIVE_TEXT or color == Design.DESTRUCTIVE_OUTLINE:
		return color
	if color == Design.TEXT or color == Design.MUTED:
		return Type.INK if color == Design.TEXT else Type.SECONDARY
	# Old pale mauve labels, not saturated rarity colors.
	if color.r > 0.65 and color.b > color.g and color.b - color.g < 0.22 and color.r - color.g < 0.24:
		return Type.SECONDARY
	return color

static func restyle_labels(root: Control) -> void:
	for item in root.find_children("*", "Label", true, false):
		var label := item as Label
		if label.name in [&"PageTitle", &"CapacityCount", &"CapacityText", &"CraftingLabel"]:
			continue
		if not label.is_visible_in_tree():
			continue
		var font_size: int = label.get_theme_font_size("font_size")
		Type.label(label, Type.FONT_BODY, font_size, ink(label.get_theme_color("font_color")))

static func card(node: Control, item: Dictionary, rarity: Color) -> void:
	# Keep icons and their rarity/quantity real. Reserve two clean lines under art.
	var icon := node.get_node("Icon") as TextureRect
	Emerald.rect(icon, Rect2(53, 19, 118, 118))
	var definition: ItemDefinition = item["definition"]
	var icons := {&"head":"helmet", &"helmet":"helmet", &"chest":"armor", &"armor":"armor", &"legs":"trousers", &"boots":"boots", &"feet":"boots", &"amulet":"amulet"}
	if icons.has(definition.equipment_slot):
		icon.texture = FigmaSkin.icon(str(icons[definition.equipment_slot]), icon.texture)
	# Replace generic lightning only for known item types, not item identity or data.
	if definition.equipment_slot == &"amulet":
		icon.texture = preload("res://inventory_ui/Components/beastbound/equipment/icons/amulet.svg")
	elif definition.equipment_slot == &"offhand" and definition.display_name.to_lower().begins_with("foco"):
		icon.texture = preload("res://ui/emerald/inventory_focus.svg")
	var name_label := node.get_node("Name") as Label
	name_label.show()
	Type.label(name_label, Type.FONT_TITLE, 30, Type.INK, true)
	name_label.clip_text = true
	name_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Emerald.rect(name_label, Rect2(9, 143, 206, 39))
	Type.fit_width(name_label, 202.0, 30, 23)
	var amount := node.get_node("Quantity") as Label
	Type.label(amount, Type.FONT_BODY, 25, rarity.lightened(0.35) if item.has("rarity") else Type.SECONDARY)
	amount.show()
	amount.clip_text = true
	amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Emerald.rect(amount, Rect2(9, 182, 206, 30))
	Type.fit_width(amount, 202.0, 25, 20)
