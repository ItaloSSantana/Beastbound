extends RefCounted
# Profile-only raster artwork, imported from the approved concept.
# Safe fallback while the external PNG pack has not been installed.
const Royal = preload("res://scripts/ui/emerald_royal_secondary.gd")
const ROOT := "res://ui/emerald/profile_reference/"

const EXPECTED_KEYS := ["action_tile", "campaign_tile", "close", "emblem", "frame", "icon_armor", "icon_bestiary", "icon_cards", "icon_chain", "icon_chest", "icon_extreme", "icon_gear", "icon_hard", "icon_help", "icon_hourglass", "icon_lightning", "icon_mission", "icon_normal", "icon_party", "icon_pencil", "icon_scroll", "icon_skull", "icon_swords", "icon_target", "icon_trophy", "identity", "section_campaign", "section_shortcuts", "section_stats", "shortcut_bestiary", "shortcut_cards", "shortcut_gear", "shortcut_help", "shortcut_scroll", "shortcut_swords", "shortcut_target", "shortcut_trophy", "stat_tile", "title"]
static var _cache: Dictionary = {}
static var _icon_cache: Dictionary = {}
static var _slim_frame: Texture2D

static func texture(key: String) -> Texture2D:
	if _cache.has(key):
		return _cache[key] as Texture2D
	var path := ROOT + key + ".png"
	var raster: Texture2D
	if ResourceLoader.exists(path, "Texture2D"):
		raster = load(path) as Texture2D
	# Desktop development: permit freshly extracted PNGs even before the
	# editor has finished importing them. Exported builds use imported assets.
	if raster == null and OS.is_debug_build() and FileAccess.file_exists(path):
		var image := Image.load_from_file(ProjectSettings.globalize_path(path))
		if image != null and not image.is_empty():
			raster = ImageTexture.create_from_image(image)
	if raster != null:
		_cache[key] = raster
	return raster

static func missing_keys() -> PackedStringArray:
	var missing := PackedStringArray()
	for key in EXPECTED_KEYS:
		if texture(key) == null:
			missing.append(key)
	return missing

static func icon(key: String, fallback: Texture2D) -> Texture2D:
	if _icon_cache.has(key):
		return _icon_cache[key] as Texture2D
	var raster := texture("icon_" + key)
	if raster == null:
		return fallback
	# Trim excess transparent padding from the approved PNG without altering
	# the actual painted symbol. Keep two pixels of breathing room.
	var pixels := raster.get_image()
	if pixels == null or pixels.is_empty():
		return raster
	if pixels.is_compressed() and pixels.decompress() != OK:
		return raster
	var bounds := pixels.get_used_rect()
	if bounds.size.x <= 0 or bounds.size.y <= 0:
		return raster
	var padded := bounds.grow(2).intersection(Rect2i(Vector2i.ZERO, pixels.get_size()))
	var crop := AtlasTexture.new()
	crop.atlas = raster
	crop.region = Rect2(padded)
	crop.filter_clip = true
	_icon_cache[key] = crop
	return crop

static func panel(control: Control, key: String, margin: float = 0.0) -> void:
	var raster := texture(key)
	if raster != null:
		control.add_theme_stylebox_override("panel", Royal.surface(raster, margin))

# Retain the painted PNG, but compress only the decorated edge bands.
# The center expands to compensate. This leaves the layout and hit areas intact.
# Cached once, without overwriting the original reference art.
static func slim_frame_texture(raster: Texture2D) -> Texture2D:
	if _slim_frame != null:
		return _slim_frame
	var source := raster.get_image()
	if source == null or source.is_empty():
		return raster
	if source.is_compressed() and source.decompress() != OK:
		return raster
	source.convert(Image.FORMAT_RGBA8)
	var w := source.get_width()
	var h := source.get_height()
	if w < 160 or h < 200:
		return raster
	var sx := [0, roundi(w * 0.055), w - roundi(w * 0.055), w]
	var sy := [0, roundi(h * 0.032), h - roundi(h * 0.046), h]
	var dx := [0, roundi(w * 0.030), w - roundi(w * 0.030), w]
	var dy := [0, roundi(h * 0.020), h - roundi(h * 0.036), h]
	var result := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for row in range(3):
		for column in range(3):
			var region := Rect2i(sx[column], sy[row], sx[column + 1] - sx[column], sy[row + 1] - sy[row])
			var part := source.get_region(region)
			part.resize(dx[column + 1] - dx[column], dy[row + 1] - dy[row], Image.INTERPOLATE_LANCZOS)
			result.blit_rect(part, Rect2i(Vector2i.ZERO, part.get_size()), Vector2i(dx[column], dy[row]))
	_slim_frame = ImageTexture.create_from_image(result)
	return _slim_frame

static func header(frame: Panel) -> void:
	var raster_frame := texture("frame")
	var raster_title := texture("title")
	if raster_frame != null:
		frame.add_theme_stylebox_override("panel", Royal.surface(slim_frame_texture(raster_frame), 0.0))
		_restore_top_rail(frame, raster_frame)
	var title := frame.get_node_or_null("RoyalTitlePlate") as TextureRect
	if raster_title != null and title != null:
		title.texture = raster_title
		title.position = Vector2(146, -15)
		title.size = Vector2(734, 141)
	for child in frame.get_children():
		if child is TextureRect and child.texture == Royal.GEM:
			if (child.position.y < 0.0 and raster_title != null) or (child.position.y > 100.0 and raster_frame != null):
				child.hide()
		if child is ColorRect and raster_title != null:
			child.hide()
	var emblem := frame.get_node_or_null("RoyalEmblemPlate") as TextureRect
	var raster_emblem := texture("emblem")
	if emblem != null and raster_emblem != null:
		emblem.texture = raster_emblem
		var symbol := emblem.get_node_or_null("RoyalEmblem") as Control
		if symbol != null:
			symbol.hide()

static func _restore_top_rail(frame: Panel, raster: Texture2D) -> void:
	# The 879 x 1522 reference frame has a deliberately erased top edge
	# beneath the separately cropped title. Reuse its own gold pixels to
	# bridge the gap, below (not over) the title and emblem.
	var width := float(raster.get_width())
	var height := float(raster.get_height())
	var strip := AtlasTexture.new()
	strip.atlas = raster
	strip.region = Rect2(width * 80.0 / 879.0, 0.0, width * 24.0 / 879.0, height * 12.0 / 1522.0)
	strip.filter_clip = true
	var rail := TextureRect.new()
	rail.name = "ReferenceTopRail"
	rail.texture = strip
	rail.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rail.stretch_mode = TextureRect.STRETCH_SCALE
	rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(rail)
	frame.move_child(rail, 0)
	rail.position = Vector2(frame.size.x * 94.0 / 879.0, 0.0)
	rail.size = Vector2(frame.size.x * 691.0 / 879.0, frame.size.y * 8.0 / 1522.0)

static func close_button(control: Button) -> void:
	var raster := texture("close")
	if raster == null:
		return
	for state in ["normal", "hover", "pressed"]:
		var tint := Color("#e4ffcf") if state == "hover" else Color("#abc9ad") if state == "pressed" else Color.WHITE
		control.add_theme_stylebox_override(state, Royal.surface(raster, 0.0, tint))

static func action_button(control: Button) -> void:
	var raster := texture("action_tile")
	if raster == null:
		return
	for state in ["normal", "hover", "pressed"]:
		var tint := Color("#e4ffcf") if state == "hover" else Color("#abc9ad") if state == "pressed" else Color.WHITE
		var style := Royal.surface(raster, 16.0, tint)
		style.content_margin_left = 10.0
		style.content_margin_right = 10.0
		style.content_margin_top = 5.0
		style.content_margin_bottom = 5.0
		control.add_theme_stylebox_override(state, style)

static func shortcut(control: Button, key: String) -> void:
	var raster := texture("shortcut_" + key)
	if raster == null:
		return
	control.tooltip_text = control.text
	control.icon = null
	for state in ["normal", "hover", "pressed", "disabled"]:
		var tint := Color("#dcffd7") if state == "hover" else Color("#93b9a0") if state == "pressed" else Color("#859889") if state == "disabled" else Color.WHITE
		control.add_theme_stylebox_override(state, Royal.surface(raster, 0.0, tint))
	# The approved art already contains the static caption; keep the real
	# Button text for accessibility, signals and tests without drawing twice.
	for key_name in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color", "font_hover_pressed_color", "font_outline_color"]:
		control.add_theme_color_override(key_name, Color.TRANSPARENT)
	control.add_theme_constant_override("outline_size", 0)

# Shared secondary-screen art. The profile title and shortcut captions
# are baked into their PNGs, so other screens must never reuse those.
static func secondary_header(frame: Panel, emblem_key: String, fallback: Texture2D, rule_y: float = 158.0) -> void:
	Royal.decorate(frame, rule_y, icon(emblem_key, fallback))
	var raster := texture("frame")
	if raster != null:
		frame.add_theme_stylebox_override("panel", Royal.surface(slim_frame_texture(raster), 0.0))
		_restore_top_rail(frame, raster)
		for child in frame.get_children():
			if child is TextureRect and child.texture == Royal.GEM and child.position.y > 100.0:
				child.hide()

static func secondary_card(control: PanelContainer, emphasized: bool = false) -> void:
	Royal.card(control, emphasized)
	var raster := texture("campaign_tile")
	if raster != null:
		control.add_theme_stylebox_override("panel", Royal.surface(raster, 20.0, Color("#d9ffdf") if emphasized else Color.WHITE))

static func secondary_button(control: Button, highlighted: bool = false) -> void:
	Royal.button(control, highlighted)
	var raster := texture("action_tile")
	if raster == null:
		return
	for state in ["normal", "hover", "pressed", "disabled"]:
		var tint := Color.WHITE
		match state:
			"normal": tint = Color("#d9ffd0") if highlighted else Color.WHITE
			"hover": tint = Color("#e4ffcf")
			"pressed": tint = Color("#abc9ad")
			"disabled": tint = Color("#859889")
		var style := Royal.surface(raster, 16.0, tint)
		style.content_margin_left = 14.0
		style.content_margin_right = 14.0
		style.content_margin_top = 6.0
		style.content_margin_bottom = 6.0
		control.add_theme_stylebox_override(state, style)

static func secondary_status(control: PanelContainer, active: bool = false) -> void:
	Royal.status(control, active)
	var raster := texture("action_tile")
	if raster != null:
		control.add_theme_stylebox_override("panel", Royal.surface(raster, 16.0, Color("#d4ffcf") if active else Color.WHITE))
