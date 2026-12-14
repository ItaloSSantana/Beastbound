extends RefCounted
# Opt-in illustrated skin for Profile and permanent records. No gameplay dependencies.
const Type = preload("res://scripts/ui/emerald_typography.gd")
const ROOT := "res://ui/emerald/premium/"
const FRAME = preload("res://ui/emerald/premium/secondary_royal_frame.svg")
const CARD = preload("res://ui/emerald/premium/secondary_royal_card.svg")
const TITLE = preload("res://ui/emerald/premium/secondary_royal_title.svg")
const GEM = preload("res://ui/emerald/premium/secondary_royal_gem.svg")
const MEDAL = preload("res://ui/emerald/premium/secondary_royal_medal.svg")
const PORTRAIT = preload("res://ui/emerald/premium/secondary_royal_portrait.svg")
const TILE = preload("res://ui/emerald/premium/secondary_royal_tile.svg")
const SECTION = preload("res://ui/emerald/premium/secondary_royal_section.svg")
const IDENTITY = preload("res://ui/emerald/premium/secondary_royal_identity.svg")

static func surface(texture: Texture2D, margin: float = 24.0, tint: Color = Color.WHITE) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = texture
	style.modulate_color = tint
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		style.set_texture_margin(side, margin)
		style.set_content_margin(side, 0.0)
	return style

static func art(parent: Control, texture: Texture2D, rect: Rect2) -> TextureRect:
	var image := TextureRect.new()
	image.texture = texture
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(image)
	image.position = rect.position
	image.size = rect.size
	return image

static func decorate(frame: Panel, rule_y: float, emblem: Texture2D) -> void:
	frame.add_theme_stylebox_override("panel", surface(FRAME, 56.0))
	var title_plate := art(frame, TITLE, Rect2(102, 8, 804, 104))
	title_plate.stretch_mode = TextureRect.STRETCH_SCALE
	art(frame, GEM, Rect2(484, -22, 56, 56))
	art(frame, GEM, Rect2(484, 1640, 56, 56))
	art(frame, emblem, Rect2(42, 27, 72, 72))
	var rule := ColorRect.new()
	rule.color = Color("#a48650")
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(rule)
	rule.position = Vector2(36, rule_y)
	rule.size = Vector2(952, 2)

static func card(panel: PanelContainer, emphasized: bool = false) -> void:
	panel.add_theme_stylebox_override("panel", surface(CARD, 30.0, Color("#e2ffd7") if emphasized else Color.WHITE))

static func button(control: Button, highlighted: bool = false) -> void:
	control.add_theme_stylebox_override("normal", surface(CARD, 22.0, Color("#e3ffda") if highlighted else Color.WHITE))
	control.add_theme_stylebox_override("hover", surface(CARD, 22.0, Color("#d6ffce")))
	control.add_theme_stylebox_override("pressed", surface(CARD, 22.0, Color("#a4cbb7")))
	control.add_theme_stylebox_override("disabled", surface(CARD, 22.0, Color("#7c9285")))
	control.add_theme_font_override("font", Type.FONT_TITLE)
	control.add_theme_color_override("font_color", Type.INK)
	control.add_theme_color_override("font_hover_color", Type.GOLD_INK)

static func badge(parent: Control, icon: Texture2D, extent: float = 126.0, active: bool = true) -> Control:
	var box := Control.new()
	box.custom_minimum_size = Vector2(extent, extent)
	box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(box)
	art(box, MEDAL, Rect2(0, 0, extent, extent))
	var symbol := art(box, icon, Rect2(extent * 0.19, extent * 0.16, extent * 0.62, extent * 0.62))
	symbol.modulate = Color.WHITE if active else Color("#d1bd8e")
	return box

static func progress(bar: ProgressBar, purple: bool = false) -> void:
	var track := StyleBoxFlat.new()
	track.bg_color = Color("#041c18")
	track.border_color = Color("#8eab8e")
	track.set_border_width_all(2)
	track.set_corner_radius_all(12)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("#af66ef") if purple else Color("#64d78d")
	fill.border_color = Color("#e5c4ff") if purple else Color("#bbffd0")
	fill.set_border_width_all(2)
	fill.set_corner_radius_all(12)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		track.set_content_margin(side, 0.0)
		fill.set_content_margin(side, 0.0)
	bar.add_theme_stylebox_override("background", track)
	bar.add_theme_stylebox_override("fill", fill)
	bar.show_percentage = false

static func icon(key: String) -> Texture2D:
	var icons := {
		"trophy": preload("res://ui/emerald/premium/royal_icon_trophy.svg"),
		"chain": preload("res://ui/emerald/premium/royal_icon_chain.svg"),
		"shield": preload("res://ui/emerald/premium/royal_icon_shield.svg"),
		"swords": preload("res://ui/emerald/premium/royal_icon_swords.svg"),
		"flag": preload("res://ui/emerald/premium/royal_icon_flag.svg"),
		"hammer": preload("res://ui/emerald/premium/royal_icon_hammer.svg"),
		"skull": preload("res://ui/emerald/premium/royal_icon_skull.svg"),
		"book": preload("res://ui/emerald/premium/royal_icon_book.svg"),
		"target": preload("res://ui/emerald/premium/royal_icon_target.svg"),
		"armor": preload("res://ui/emerald/premium/royal_icon_armor.svg"),
		"hourglass": preload("res://ui/emerald/premium/royal_icon_hourglass.svg"),
		"person": preload("res://ui/emerald/premium/royal_icon_person.svg"),
		"lock": preload("res://ui/emerald/premium/royal_icon_lock.svg"),
		"check": preload("res://ui/emerald/premium/royal_icon_check.svg"),
		"info": preload("res://ui/emerald/premium/royal_icon_info.svg"),
		"cards": preload("res://ui/emerald/premium/royal_icon_cards.svg"),
	}
	return icons.get(key, icons["trophy"]) as Texture2D

static func tile(panel: PanelContainer) -> void:
	panel.add_theme_stylebox_override("panel", surface(TILE, 20.0))
