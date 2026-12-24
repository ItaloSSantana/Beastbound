extends RefCounted
# Presentation resources extracted from the supplied Figma frames.
const ROOT := "res://ui/figma_screens/"
const PANEL = preload("res://ui/figma_screens/panel.png")
const DIALOG = preload("res://ui/figma_screens/dialog.png")
const TILE = preload("res://ui/figma_screens/tile.png")
const BUTTON = preload("res://ui/figma_screens/button.png")
const SELECTED = preload("res://ui/figma_screens/selected.png")
const TABS = preload("res://ui/figma_screens/tabs.png")
const FOREST = preload("res://ui/figma_screens/bg_forest.png")
const INVENTORY = preload("res://ui/figma_screens/bg_inventory.png")
const MISSIONS = preload("res://ui/figma_screens/bg_missions.png")
const SKILLS = preload("res://ui/figma_screens/bg_skills.png")
const BONDS = preload("res://ui/figma_screens/bg_bonds.png")
static var _styles: Dictionary = {}

static func style(kind: String = "panel", tint: Color = Color.WHITE) -> StyleBoxTexture:
	var key := kind + str(tint)
	if _styles.has(key):
		return _styles[key] as StyleBoxTexture
	var texture: Texture2D = PANEL
	var margin := 96.0
	var padding := 24.0
	match kind:
		"dialog":
			texture = DIALOG
		"tile":
			texture = TILE
			margin = 60.0
			padding = 9.0
		"button":
			texture = BUTTON
			margin = 68.0
			padding = 12.0
		"selected":
			texture = SELECTED
			margin = 68.0
			padding = 12.0
		"tabs":
			texture = TABS
			margin = 68.0
			padding = 12.0
	var box := StyleBoxTexture.new()
	box.texture = texture
	box.modulate_color = tint
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		box.set_texture_margin(side, margin)
		box.set_expand_margin(side, padding)
		box.set_content_margin(side, 0.0)
	_styles[key] = box
	return box

## The supplied 1080-coordinate nine-patches are not suitable for narrow 390 px
## cards: their source corners overlap when compressed. Use their sampled Figma
## surface and border colors with native rounded controls at this scale.
static func compact_surface(kind: String = "panel", tint: Color = Color.WHITE) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	var fill := Color("#0E2C39")
	var stroke := Color("#2B646B")
	var radius := 12
	match kind:
		"tile":
			fill = Color("#071922")
			stroke = Color("#1F474A")
			radius = 9
		"button":
			fill = Color("#133B4A")
			stroke = Color("#2B646B")
			radius = 8
		"selected":
			fill = Color("#CB3723")
			stroke = Color("#8C1D10")
			radius = 8
		"tabs":
			fill = Color("#0B3542")
			radius = 8
		"dialog":
			radius = 14
	box.bg_color = fill * tint
	box.border_color = stroke * tint
	box.set_border_width_all(1)
	box.set_corner_radius_all(radius)
	box.anti_aliasing = true
	return box

static func apply_button(button: Button, primary: bool = false) -> void:
	button.add_theme_stylebox_override("normal", style("selected" if primary else "button"))
	button.add_theme_stylebox_override("hover", style("selected" if primary else "button"))
	button.add_theme_stylebox_override("pressed", style("selected"))
	button.add_theme_stylebox_override("disabled", style("tile"))

static func apply_compact_button(button: Button, primary: bool = false) -> void:
	button.add_theme_stylebox_override("normal", compact_surface("selected" if primary else "button"))
	button.add_theme_stylebox_override("hover", compact_surface("selected" if primary else "button"))
	button.add_theme_stylebox_override("pressed", compact_surface("selected"))
	button.add_theme_stylebox_override("disabled", compact_surface("tile"))

static func legacy_surface(texture: Texture2D, tint: Color = Color.WHITE) -> StyleBoxTexture:
	if texture == null:
		return null
	var path := texture.resource_path
	var file := path.get_file().get_basename()
	if path.begins_with("res://ui/figma_screens/"):
		return null
	if not (path.begins_with("res://ui/emerald/") or path.begins_with("res://ui/adventure/")):
		return null
	if file.begins_with("talent_royal_"):
		return style("tile", tint).duplicate() as StyleBoxTexture
	if file.contains("progress") or file.contains("track") or file.contains("fill") or file.contains("marker") or file.contains("gem") or file.contains("portrait") or file.contains("icon"):
		return null
	if file.contains("frame"):
		return style("dialog", tint).duplicate() as StyleBoxTexture
	if file.contains("selected") or file.contains("active"):
		return style("selected", tint).duplicate() as StyleBoxTexture
	if file.contains("button") or file.contains("shortcut") or file.contains("title"):
		return style("button", tint).duplicate() as StyleBoxTexture
	if file.contains("tile") or file.contains("slot") or file.contains("status") or file.contains("passive") or file.contains("identity"):
		return style("tile", tint).duplicate() as StyleBoxTexture
	if file.contains("card") or file.contains("panel") or file.contains("section") or file.contains("detail") or file.contains("loadout"):
		return style("panel", tint).duplicate() as StyleBoxTexture
	return null

static func icon(key: String, fallback: Texture2D) -> Texture2D:
	var aliases := {"person":"profile", "gear":"gear", "bestiary":"bestiary", "trophy":"trophy", "target":"target", "armor":"armor", "shield":"shield", "hammer":"forge", "book":"book", "close":"close", "helmet":"helmet", "boots":"boots", "trousers":"trousers", "amulet":"amulet", "potion":"potion", "spore":"spore"}
	if not aliases.has(key):
		return fallback
	return load(ROOT + "icon_" + str(aliases[key]) + ".png") as Texture2D
