extends RefCounted
# Profile-only raster artwork, imported from the approved concept.
# Safe fallback while the external PNG pack has not been installed.
const Royal = preload("res://scripts/ui/emerald_royal_secondary.gd")
const ROOT := "res://ui/emerald/profile_reference/"

const EXPECTED_KEYS := ["action_tile", "campaign_tile", "close", "emblem", "frame", "icon_armor", "icon_bestiary", "icon_cards", "icon_chain", "icon_chest", "icon_extreme", "icon_gear", "icon_hard", "icon_help", "icon_hourglass", "icon_lightning", "icon_mission", "icon_normal", "icon_party", "icon_pencil", "icon_scroll", "icon_skull", "icon_swords", "icon_target", "icon_trophy", "identity", "section_campaign", "section_shortcuts", "section_stats", "shortcut_bestiary", "shortcut_cards", "shortcut_gear", "shortcut_help", "shortcut_scroll", "shortcut_swords", "shortcut_target", "shortcut_trophy", "stat_tile", "title"]
static var _cache: Dictionary = {}
static var _icon_cache: Dictionary = {}
static var _slim_frame: Texture2D
static var _blank_title: Texture2D
static var _matching_gem: Texture2D
const TITLE_RECT := Rect2(142, -10, 706, 132)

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
static func _rgba_copy(raster: Texture2D) -> Image:
	if raster == null:
		return null
	var pixels := raster.get_image()
	if pixels == null or pixels.is_empty():
		return null
	if pixels.is_compressed() and pixels.decompress() != OK:
		return null
	pixels.convert(Image.FORMAT_RGBA8)
	return pixels

# The installed title PNG contains its own painted crystal. Extract that
# same crystal for the lower edge instead of squeezing the one in frame.png.
static func matching_gem_texture() -> Texture2D:
	if _matching_gem != null:
		return _matching_gem
	var source := _rgba_copy(texture("title"))
	if source == null:
		return Royal.GEM
	var w := source.get_width()
	var h := source.get_height()
	if w < 100 or h < 40:
		return Royal.GEM
	var bounds := Rect2i(roundi(w * 299.0 / 635.0), 0, roundi(w * 67.0 / 635.0), roundi(h * 61.0 / 128.0))
	var gem := source.get_region(bounds)
	for y in range(gem.get_height()):
		for x in range(gem.get_width()):
			var u := absf((float(x) + 0.5) / float(gem.get_width()) * 2.0 - 1.0)
			var v := absf((float(y) + 0.5) / float(gem.get_height()) * 2.0 - 1.0)
			var pixel := gem.get_pixel(x, y)
			pixel.a *= clampf((1.035 - u - v) * 28.0, 0.0, 1.0)
			gem.set_pixel(x, y, pixel)
	_matching_gem = ImageTexture.create_from_image(gem)
	return _matching_gem

# The original title is painted with "PERFIL DO JOGADOR". For other
# screens remove only that lettering, keeping its plate, inlays and gem.
static func blank_title_texture() -> Texture2D:
	if _blank_title != null:
		return _blank_title
	var source := _rgba_copy(texture("title"))
	if source == null:
		return null
	var w := source.get_width()
	var h := source.get_height()
	if w < 100 or h < 40:
		return null
	var left := roundi(w * 92.0 / 635.0)
	var right := roundi(w * 546.0 / 635.0)
	var top := roundi(h * 60.0 / 128.0)
	var bottom := roundi(h * 103.0 / 128.0)
	# The previous vertical interpolation sampled letter shadows. Sample
	# the clean left/right portions of the plate instead.
	for y in range(top, bottom):
		var a := source.get_pixel(left - 1, y)
		var b := source.get_pixel(right, y)
		for x in range(left, right):
			var weight := float(x - left + 1) / float(right - left + 1)
			source.set_pixel(x, y, a.lerp(b, weight))
	_blank_title = ImageTexture.create_from_image(source)
	return _blank_title

static func secondary_title_rect() -> Rect2:
	return Rect2(220, 49, 584, 53) if blank_title_texture() != null else Rect2(190, 9, 646, 94)

static func _remove_baked_bottom_gem(source: Image) -> void:
	# Remove the old central gem before edge compression; the two golden
	# flourishes stay in the artwork and the new gem is drawn independently.
	var w := source.get_width()
	var h := source.get_height()
	var left := roundi(w * 397.0 / 879.0)
	var right := roundi(w * 481.0 / 879.0)
	var top := roundi(h * 1451.0 / 1522.0)
	for y in range(top, h):
		var a := source.get_pixel(left - 1, y)
		var b := source.get_pixel(right, y)
		for x in range(left, right):
			source.set_pixel(x, y, a.lerp(b, float(x - left + 1) / float(right - left + 1)))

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
	_remove_baked_bottom_gem(source)
	var sx := [0, roundi(w * 0.055), w - roundi(w * 0.055), w]
	var sy := [0, roundi(h * 0.032), h - roundi(h * 0.046), h]
	var dx := [0, roundi(w * 0.018), w - roundi(w * 0.018), w]
	var dy := [0, roundi(h * 0.013), h - roundi(h * 0.026), h]
	var result := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for row in range(3):
		for column in range(3):
			var region := Rect2i(sx[column], sy[row], sx[column + 1] - sx[column], sy[row + 1] - sy[row])
			var part := source.get_region(region)
			part.resize(dx[column + 1] - dx[column], dy[row + 1] - dy[row], Image.INTERPOLATE_LANCZOS)
			result.blit_rect(part, Rect2i(Vector2i.ZERO, part.get_size()), Vector2i(dx[column], dy[row]))
	_slim_frame = ImageTexture.create_from_image(result)
	return _slim_frame

static func _apply_shared_frame(frame: Panel, raster_title: Texture2D) -> void:
	var raster_frame := texture("frame")
	if raster_frame != null:
		frame.add_theme_stylebox_override("panel", Royal.surface(slim_frame_texture(raster_frame), 0.0))
		_restore_top_rail(frame, raster_frame)
	var title := frame.get_node_or_null("RoyalTitlePlate") as TextureRect
	if raster_title != null and title != null:
		title.texture = raster_title
		title.position = TITLE_RECT.position
		title.size = TITLE_RECT.size
		var top_gem := frame.get_node_or_null("RoyalTopGem") as TextureRect
		if top_gem != null:
			top_gem.hide()
	var bottom_gem := frame.get_node_or_null("RoyalBottomGem") as TextureRect
	if bottom_gem != null:
		bottom_gem.texture = matching_gem_texture()
		var extent := Vector2(54, 54)
		if bottom_gem.texture != Royal.GEM:
			extent = Vector2(TITLE_RECT.size.x * 67.0 / 635.0, TITLE_RECT.size.y * 61.0 / 128.0)
		bottom_gem.stretch_mode = TextureRect.STRETCH_SCALE
		bottom_gem.size = extent
		bottom_gem.position = Vector2((frame.size.x - extent.x) * 0.5, frame.size.y - 26.0 - extent.y * 0.5)
		bottom_gem.show()

static func header(frame: Panel) -> void:
	var raster_title := texture("title")
	_apply_shared_frame(frame, raster_title)
	if raster_title != null:
		for child in frame.get_children():
			if child is ColorRect:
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
	rail.position = Vector2(frame.size.x * 82.0 / 879.0, 0.0)
	rail.size = Vector2(frame.size.x * 715.0 / 879.0, frame.size.y * 6.0 / 1522.0)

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
	_apply_shared_frame(frame, blank_title_texture())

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


# Compact Royal family for functional subviews. Preserve each view's existing
# layout, click targets and rarity/semantic colors. Do not use in TabBar pages.
# Unlike the full profile frame, the compact style uses a nine-patch panel
# without large fixed ornaments, so short dialogs and list rows remain light.
static func adapted_style(kind: String = "card", emphasized: bool = false, tint: Color = Color.WHITE) -> StyleBoxTexture:
	var key := "campaign_tile"
	var fallback: Texture2D = Royal.CARD
	var margin := 20.0
	if kind == "tile":
		key = "stat_tile"
		fallback = Royal.TILE
		margin = 12.0
	elif kind == "button":
		key = "action_tile"
		fallback = Royal.TILE
		margin = 16.0
	elif kind == "frame":
		margin = 24.0
	var raster := texture(key)
	var source: Texture2D = raster if raster != null else fallback
	var safe_margin := minf(margin, maxf(0.0, minf(float(source.get_width()), float(source.get_height())) * 0.5 - 1.0))
	return Royal.surface(source, safe_margin, tint * (Color("#e3ffdb") if emphasized else Color.WHITE))

static func adapted_button(control: Button, emphasized: bool = false) -> void:
	for state in ["normal", "hover", "pressed", "disabled"]:
		var tint := Color.WHITE
		match state:
			"hover": tint = Color("#efffdc")
			"pressed": tint = Color("#9ebca8")
			"disabled": tint = Color("#7c9589")
		var style := adapted_style("button", emphasized, tint)
		style.content_margin_left = 8.0
		style.content_margin_right = 8.0
		style.content_margin_top = 4.0
		style.content_margin_bottom = 4.0
		control.add_theme_stylebox_override(state, style)

static func adapted_heading(parent: Control, caption: String, bounds: Rect2, emblem: Texture2D = null, font_size: int = 38) -> Label:
	var plate := Panel.new()
	plate.name = "RoyalCompactHeading"
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.position = bounds.position
	plate.size = bounds.size
	plate.add_theme_stylebox_override("panel", adapted_style("button"))
	parent.add_child(plate)
	var inset := 16.0
	if emblem != null:
		var extent := minf(58.0, bounds.size.y - 12.0)
		Royal.art(plate, emblem, Rect2(12, (bounds.size.y - extent) * 0.5, extent, extent))
		inset += extent + 10.0
	var title := Label.new()
	title.text = caption
	title.position = Vector2(inset, 0)
	title.size = Vector2(maxf(20.0, bounds.size.x - inset - 16.0), bounds.size.y)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	title.clip_text = true
	var typography = preload("res://scripts/ui/emerald_typography.gd")
	typography.label(title, typography.FONT_DISPLAY, font_size, typography.GOLD_INK, true)
	typography.fit_width(title, title.size.x, font_size, 22)
	plate.add_child(title)
	return title

static func adapted_close_art(target: Control) -> void:
	var raster := texture("close")
	if raster == null:
		return
	# Legacy inventory/hero hit regions are Controls, not Buttons. Change
	# their appearance without changing the registered pointer target.
	for child in target.get_children():
		if child is CanvasItem:
			child.hide()
	var visual := Royal.art(target, raster, Rect2(Vector2.ZERO, target.size))
	visual.name = "RoyalCloseArtwork"


# Full Royal chrome for navigable subpages, independent of the body layout.
# Use a 1024-unit reference width so every page reuses the Profile artwork
# with the same proportions; only the height of the outer frame varies.
# Decorative nodes never consume pointer input.
static func page_chrome(parent: Control, bounds: Rect2, caption: String, emblem_key: String, fallback: Texture2D, show_emblem: bool = true, rule_y: float = 118.0) -> Panel:
	var frame := Panel.new()
	frame.name = "RoyalPageChrome"
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var factor := bounds.size.x / 1024.0
	# Insert above an existing dimming veil. Callers with existing body
	# content explicitly move the chrome behind it.
	parent.add_child(frame)
	frame.position = bounds.position
	frame.size = Vector2(1024, bounds.size.y / factor)
	frame.scale = Vector2.ONE * factor
	secondary_header(frame, emblem_key, fallback, rule_y)
	var title := Label.new()
	title.name = "RoyalPageTitle"
	title.text = caption
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	title.clip_text = true
	frame.add_child(title)
	var area := secondary_title_rect()
	title.position = area.position
	title.size = area.size
	var typography = preload("res://scripts/ui/emerald_typography.gd")
	typography.label(title, typography.FONT_DISPLAY, 48, typography.GOLD_INK, true)
	typography.fit_width(title, area.size.x - 16.0, 48, 28)
	if not show_emblem:
		frame.get_node("RoyalEmblemPlate").hide()
	return frame

static func page_close(parent: Control, bounds: Rect2, callback: Callable, node_name: String = "RoyalPageClose") -> Button:
	var button := Button.new()
	button.name = node_name
	button.focus_mode = Control.FOCUS_NONE
	Royal.close_button(button)
	close_button(button)
	# Preserve the reference-size touch area and scale the entire button.
	var factor := bounds.size.x / 92.0
	parent.add_child(button)
	button.position = bounds.position
	button.size = Vector2(92, 92)
	button.scale = Vector2.ONE * factor
	button.pressed.connect(callback)
	return button

static func page_close_rect(bounds: Rect2) -> Rect2:
	var factor := bounds.size.x / 1024.0
	return Rect2(bounds.position + Vector2(909, 12) * factor, Vector2(92, 92) * factor)
