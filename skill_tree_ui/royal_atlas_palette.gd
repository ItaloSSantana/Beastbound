extends RefCounted
## Presentation-only adapter for legacy Figma skill atlas assets.
## Keep warm offense, blue defense, green utility and learned gold.
## Re-map the obsolete mauve UI family; alpha and geometry are preserved.
const BOARD := Color("#071e19")
const SURFACE := Color("#10372e")
const ELEVATED := Color("#1d4a3d")
const TRIM := Color("#8a9b75")

static func from_legacy(ink: Color) -> Color:
	if ink.a <= 0.0:
		return ink
	var hue := ink.h
	var old_violet := hue >= 0.68 and hue <= 0.92 and ink.s > 0.035
	var old_pink_neutral := hue > 0.92 and ink.s < 0.20 and ink.s > 0.035 and ink.v > 0.65
	if not old_violet and not old_pink_neutral:
		return ink
	# Dark violet surfaces become deep emerald. Bright legacy ink becomes
	# sage ivory, avoiding confusion with learned/gold or offense/red.
	var result := Color.from_hsv(0.43 if ink.v < 0.72 else 0.37, clampf(ink.s * 0.82, 0.13, 0.55) if ink.v < 0.72 else clampf(ink.s * 0.45, 0.08, 0.24), ink.v, ink.a)
	return result

static func recolor_svg(source: String) -> String:
	var regex := RegEx.new()
	if regex.compile("#[0-9a-fA-F]{6}(?![0-9a-fA-F])") != OK:
		return source
	var result := ""
	var cursor := 0
	for found in regex.search_all(source):
		var start := found.get_start()
		var finish := found.get_end()
		var original := found.get_string()
		var ink := Color.from_string(original, Color.TRANSPARENT)
		var changed := from_legacy(ink)
		result += source.substr(cursor, start - cursor)
		result += original if changed == ink else "#" + changed.to_html(false)
		cursor = finish
	return result + source.substr(cursor)
