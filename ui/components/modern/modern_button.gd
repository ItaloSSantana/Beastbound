@tool
extends Button

const Design = preload("res://scripts/ui/modern_design.gd")

@export_enum("Primary", "Secondary", "Tertiary", "Destructive") var variant: int = 1:
	set(value):
		variant = value
		if is_node_ready():
			_apply_style()

func _ready() -> void:
	_apply_style()

func _apply_style() -> void:
	var fill := Design.ELEVATED
	var outline := Design.ACTION_OUTLINE
	var ink := Design.TEXT
	match variant:
		0:
			fill = Color("#b18a55")
			outline = Design.GOLD
		2:
			fill = Color.TRANSPARENT
			outline = Design.BORDER
		3:
			fill = Color("#382630")
			outline = Color("#79505b")
			ink = Color("#d98888")
	add_theme_stylebox_override("normal", Design.surface(fill, outline))
	add_theme_stylebox_override("hover", Design.surface(fill.lightened(0.08), outline))
	add_theme_stylebox_override("pressed", Design.surface(fill.darkened(0.15), Design.GOLD))
	add_theme_stylebox_override("disabled", Design.surface(Design.SURFACE, Design.BORDER))
	var focus_style := Design.surface(Color.TRANSPARENT, Design.GOLD)
	focus_style.set_border_width_all(3)
	add_theme_stylebox_override("focus", focus_style)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		add_theme_color_override(state, ink)
	add_theme_color_override("font_disabled_color", Design.MUTED.darkened(0.25))
	add_theme_constant_override("h_separation", 12)
	add_theme_constant_override("icon_max_width", 48)
