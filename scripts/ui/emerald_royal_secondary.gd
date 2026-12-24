extends RefCounted
# Opt-in illustrated skin for Profile and permanent records. No gameplay dependencies.
const FigmaSkin = preload("res://scripts/ui/figma_screen_skin.gd")
const Type = preload("res://scripts/ui/emerald_typography.gd")
const ROOT := "res://ui/emerald/premium/"
const FRAME = preload("res://ui/emerald/premium/secondary_royal_frame.svg")
const CARD = preload("res://ui/emerald/premium/secondary_royal_card.svg")
const TITLE = preload("res://ui/emerald/premium/secondary_royal_title.svg")
const GEM = preload("res://ui/emerald/premium/secondary_royal_gem.svg")
const MEDAL = preload("res://ui/emerald/premium/secondary_royal_medal.svg")
const MEDAL_CRIMSON = preload("res://ui/emerald/premium/secondary_royal_medal_crimson.svg")
const MEDAL_VIOLET = preload("res://ui/emerald/premium/secondary_royal_medal_violet.svg")
const PORTRAIT = preload("res://ui/emerald/premium/secondary_royal_portrait.svg")
const TILE = preload("res://ui/emerald/premium/secondary_royal_tile.svg")
const SECTION = preload("res://ui/emerald/premium/secondary_royal_section.svg")
const SECTION_STATS = preload("res://ui/emerald/premium/secondary_royal_section_stats.svg")
const SECTION_SHORTCUTS = preload("res://ui/emerald/premium/secondary_royal_section_shortcuts.svg")
const IDENTITY = preload("res://ui/emerald/premium/secondary_royal_identity.svg")
const CLOSE = preload("res://ui/emerald/premium/secondary_royal_close.svg")
const EMBLEM_PLATE = preload("res://ui/emerald/premium/secondary_royal_emblem_plate.svg")
const SHORTCUT = preload("res://ui/emerald/premium/secondary_royal_shortcut.svg")
const STATUS = preload("res://ui/emerald/premium/secondary_royal_status.svg")
const LAURELS = preload("res://ui/emerald/premium/secondary_royal_laurels.svg")

static func surface(texture: Texture2D, margin: float = 24.0, tint: Color = Color.WHITE) -> StyleBoxTexture:
	var figma := FigmaSkin.legacy_surface(texture, tint)
	if figma != null:
		return figma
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

static func decorate(frame: Panel, rule_y: float, emblem: Texture2D, achievement: bool = false) -> void:
	frame.add_theme_stylebox_override("panel", FigmaSkin.style("dialog"))
	var emblem_plate := TextureRect.new()
	emblem_plate.name = "RoyalEmblemPlate"
	emblem_plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emblem_plate.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	emblem_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(emblem_plate)
	emblem_plate.position = Vector2(38, 24)
	emblem_plate.size = Vector2(66, 66)
	var symbol := TextureRect.new()
	symbol.name = "RoyalEmblem"
	symbol.texture = emblem
	symbol.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	symbol.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	symbol.mouse_filter = Control.MOUSE_FILTER_IGNORE
	emblem_plate.add_child(symbol)
	symbol.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var rule := ColorRect.new()
	rule.color = Color("#28515d")
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(rule)
	rule.position = Vector2(40, rule_y)
	rule.size = Vector2(944, 2)

static func close_button(control: Button) -> void:
	control.text = ""
	control.tooltip_text = "Fechar"
	control.icon = FigmaSkin.icon("close", null)
	control.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	control.add_theme_constant_override("icon_max_width", 40)
	control.custom_minimum_size = Vector2(92, 92)
	control.size = Vector2(92, 92)
	control.add_theme_stylebox_override("normal", FigmaSkin.style("button"))
	control.add_theme_stylebox_override("hover", FigmaSkin.style("button"))
	control.add_theme_stylebox_override("pressed", FigmaSkin.style("selected"))

static func shortcut(control: Button) -> void:
	for state in ["normal", "hover", "pressed"]:
		var tint := Color("#e0ffcb") if state == "hover" else Color("#8eb8a0") if state == "pressed" else Color.WHITE
		var style := surface(SHORTCUT, 24.0, tint)
		style.content_margin_top = 13.0
		style.content_margin_bottom = 10.0
		style.content_margin_left = 8.0
		style.content_margin_right = 8.0
		control.add_theme_stylebox_override(state, style)

static func status(panel: PanelContainer, active: bool = false) -> void:
	panel.add_theme_stylebox_override("panel", surface(STATUS, 20.0, Color("#c9ffd0") if active else Color.WHITE))

static func scroll_skin(scroll: ScrollContainer) -> void:
	var vertical := scroll.get_v_scroll_bar()
	var track := StyleBoxFlat.new()
	track.bg_color = Color("#0b302c")
	track.set_corner_radius_all(6)
	track.content_margin_left = 5
	track.content_margin_right = 5
	var grabber := StyleBoxFlat.new()
	grabber.bg_color = Color("#d4ac66")
	grabber.border_color = Color("#f3dca0")
	grabber.set_border_width_all(1)
	grabber.set_corner_radius_all(5)
	grabber.content_margin_left = 5
	grabber.content_margin_right = 5
	vertical.add_theme_stylebox_override("scroll", track)
	vertical.add_theme_stylebox_override("grabber", grabber)
	vertical.add_theme_stylebox_override("grabber_highlight", grabber)
	vertical.add_theme_stylebox_override("grabber_pressed", grabber)

static func card(panel: PanelContainer, emphasized: bool = false) -> void:
	panel.add_theme_stylebox_override("panel", surface(CARD, 30.0, Color("#e2ffd7") if emphasized else Color.WHITE))

static func button(control: Button, highlighted: bool = false) -> void:
	control.add_theme_stylebox_override("normal", FigmaSkin.style("selected" if highlighted else "button"))
	control.add_theme_stylebox_override("hover", FigmaSkin.style("button"))
	control.add_theme_stylebox_override("pressed", FigmaSkin.style("selected"))
	control.add_theme_stylebox_override("disabled", FigmaSkin.style("tile"))
	control.add_theme_font_override("font", Type.FONT_TITLE)
	control.add_theme_color_override("font_color", Type.INK)
	control.add_theme_color_override("font_hover_color", Type.GOLD_INK)

static func badge(parent: Control, icon: Texture2D, extent: float = 126.0, active: bool = true, variant: String = "emerald") -> Control:
	var box := Control.new()
	box.custom_minimum_size = Vector2(extent, extent)
	box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(box)
	var medal: Texture2D = MEDAL
	if variant == "crimson":
		medal = MEDAL_CRIMSON
	elif variant == "violet":
		medal = MEDAL_VIOLET
	art(box, medal, Rect2(0, 0, extent, extent))
	var symbol := art(box, icon, Rect2(extent * 0.19, extent * 0.16, extent * 0.62, extent * 0.62))
	symbol.modulate = Color.WHITE if active else Color("#e8e2cd")
	return box

static func progress(bar: ProgressBar, purple: bool = false) -> void:
	var track := StyleBoxFlat.new()
	track.bg_color = Color("#041c18")
	track.border_color = Color("#8eab8e")
	track.set_border_width_all(2)
	track.set_corner_radius_all(12)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		track.set_content_margin(side, 0.0)
	var texture: Texture2D = preload("res://ui/emerald/premium/secondary_royal_fill_purple.svg") if purple else preload("res://ui/emerald/premium/secondary_royal_fill_green.svg")
	bar.add_theme_stylebox_override("background", track)
	bar.add_theme_stylebox_override("fill", surface(texture, 0.0))
	bar.show_percentage = false

static func icon(key: String) -> Texture2D:
	var icons := {
		"party": preload("res://ui/emerald/premium/royal_icon_party.svg"),
		"pencil": preload("res://ui/emerald/premium/royal_icon_pencil.svg"),
		"lightning": preload("res://ui/emerald/premium/royal_icon_lightning.svg"),
		"difficulty_normal": preload("res://ui/emerald/premium/royal_icon_difficulty_normal.svg"),
		"difficulty_hard": preload("res://ui/emerald/premium/royal_icon_difficulty_hard.svg"),
		"difficulty_extreme": preload("res://ui/emerald/premium/royal_icon_difficulty_extreme.svg"),
		"help": preload("res://ui/emerald/premium/royal_icon_help.svg"),
		"bestiary": preload("res://ui/emerald/premium/royal_icon_bestiary.svg"),
		"gear": preload("res://ui/emerald/premium/royal_icon_gear.svg"),
		"scroll": preload("res://ui/emerald/premium/royal_icon_scroll.svg"),
		"stats": preload("res://ui/emerald/premium/royal_icon_stats.svg"),
		"compass": preload("res://ui/emerald/premium/royal_icon_compass.svg"),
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
	return FigmaSkin.icon(key, icons.get(key, icons["trophy"]) as Texture2D)

static func tile(panel: PanelContainer) -> void:
	panel.add_theme_stylebox_override("panel", FigmaSkin.style("tile"))
