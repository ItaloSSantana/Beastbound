extends RefCounted
# Inventory-specific presentation built from the approved Emerald shared plates.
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
	var texture: Texture2D = Plates.SLOT
	var margin: int = 18
	match kind:
		"gold":
			texture = Plates.GOLD_BUTTON
		"panel":
			texture = Plates.PANEL
			margin = 26
		"selected":
			texture = SELECTED
		"glass":
			texture = GLASS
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
	Emerald.rect(icon, Rect2(52, 27, 120, 120))
	var name_label := node.get_node("Name") as Label
	name_label.show()
	Type.label(name_label, Type.FONT_TITLE, 27, Type.INK, true)
	name_label.clip_text = true
	name_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Emerald.rect(name_label, Rect2(9, 148, 206, 32))
	Type.fit_width(name_label, 202.0, 27, 20)
	var amount := node.get_node("Quantity") as Label
	Type.label(amount, Type.FONT_SMALL, 23, rarity.lightened(0.18) if item.has("rarity") else Type.SECONDARY)
	amount.show()
	amount.clip_text = true
	amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Emerald.rect(amount, Rect2(9, 182, 206, 30))
	Type.fit_width(amount, 202.0, 23, 18)
