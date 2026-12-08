extends Control

const Design = preload("res://scripts/ui/modern_design.gd")
const EXO = preload("res://inventory_ui/Components/beastbound/fonts/Exo2.ttf")
const NUNITO = preload("res://fonts/typography_test/Nunito-ExtraBold.ttf")

func configure(title: String, artwork: Texture2D, filled: bool, unavailable: bool, selected: bool, rarity: Color, status: String, status_color: Color, locked: bool) -> void:
	($Surface as Panel).add_theme_stylebox_override("panel", Design.surface(Color(0.1725, 0.1412, 0.2196, 0.88), Design.GOLD if selected else Design.BORDER))
	if filled and not unavailable:
		var frame := _picture(Design.rarity_texture(rarity), Rect2(Vector2(8, 8), size - Vector2(16, 16)))
		frame.name = "RarityFrame"
	var icon := _picture(artwork, Rect2(78.9, 11.5, 48.6, 48.6))
	Design.center_ink(icon, Rect2(78.9, 11.5, 48.6, 48.6) if filled or unavailable else Rect2(53.2, 15, 100, 100))
	if filled or unavailable:
		var font := FontVariation.new()
		font.base_font = EXO
		font.variation_opentype = {2003265652: 800}
		_caption(title, font, 23 if title in ["Arma principal", "Mão secundária"] else 27, Color(0.973, 0.89, 0.925), Rect2(5, 68.9, 196.4, 31))
		_caption(status, NUNITO, 22 if unavailable else 25, status_color, Rect2(5, 100.2, 196.4, 27))
	if locked:
		var lock_icon := _picture(preload("res://icons/heroes_lock.svg"), Rect2(167, 8, 31.3, 31.3))
		lock_icon.name = "ProtectionLock"

func _picture(texture: Texture2D, area: Rect2) -> TextureRect:
	var node := TextureRect.new()
	node.texture = texture
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(node)
	node.position = area.position
	node.size = area.size
	return node

func _caption(value: String, font: Font, font_size: int, color: Color, area: Rect2) -> void:
	var label := Label.new()
	label.text = value
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	add_child(label)
	label.position = area.position
	label.size = area.size
