extends Control

const Design = preload("res://scripts/ui/modern_design.gd")
const Emerald = preload("res://scripts/ui/emerald_skin.gd")
const Type = preload("res://scripts/ui/emerald_typography.gd")

const PAUSE_ICON: Texture2D = preload("res://controls/button_pause.svg")
const RESUME_ICON: Texture2D = preload("res://controls/icon_resume.svg")
const ACTIVE_COLOR := Color(1.0, 0.84, 0.57, 1.0)
const BUTTON_PRESS_SCALE := Design.PRESS_SCALE
const PRESS_DURATION := Design.PRESS_DURATION
const RELEASE_DURATION := Design.RELEASE_DURATION

@onready var _pause_icon: TextureRect = $ContentMargin/ButtonRow/Pausa/Content/PauseRow/PauseIcon
@onready var _pause_label: Label = $ContentMargin/ButtonRow/Pausa/Content/PauseRow/PauseLabel
@onready var _pause_button: Button = $ContentMargin/ButtonRow/Pausa
@onready var _pause_selected_chip: TextureRect = $ContentMargin/ButtonRow/Pausa/PauseSelectedChip
@onready var _repeat_button: Button = $ContentMargin/ButtonRow/RepetirCombate
@onready var _repeat_selected_chip: TextureRect = $ContentMargin/ButtonRow/RepetirCombate/RepeatSelectedChip
@onready var _repeat_icon: TextureRect = $ContentMargin/ButtonRow/RepetirCombate/Content/RepeatRow/RepeatIcon
@onready var _repeat_label: Label = $ContentMargin/ButtonRow/RepetirCombate/Content/RepeatRow/RepeatLabel

var _button_scale_tweens: Dictionary = {}
var _action_surfaces: Dictionary = {}
var _controls_ready := false
var _last_visual_state := Vector2i(-1, -1)
var _has_pending_state := false
var _pending_paused := false
var _pending_repeat := false

func _ready() -> void:
	var panel := $Panel as TextureRect
	panel.hide()
	$ContentMargin/ButtonRow/SeparatorMargin.hide()
	for button in [_pause_button, _repeat_button]:
		var surface := Design.backdrop(button)
		surface.add_theme_stylebox_override("panel", Emerald.panel_style())
		_action_surfaces[button] = surface
		Emerald.add_plate(button, "teal", 3)
		(button.get_node("EmeraldPlate") as CanvasItem).modulate.a = 0.65
	for chip in [_pause_selected_chip, _repeat_selected_chip]:
		chip.texture = null
		Design.backdrop(chip, Design.ELEVATED.lightened(0.08), Design.GOLD)
	_pause_button.button_down.connect(_on_pause_button_down)
	_pause_button.button_up.connect(_on_pause_button_up)
	_pause_button.pressed.connect(_on_pause_button_pressed)
	_repeat_button.button_down.connect(_on_repeat_button_down)
	_repeat_button.button_up.connect(_on_repeat_button_up)
	_repeat_button.pressed.connect(_on_repeat_button_pressed)
	for caption in [_pause_label, _repeat_label]:
		Type.label(caption, Type.FONT_SMALL, 25, Type.INK, true)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	get_tree().root.focus_exited.connect(_cancel_button_feedback)
	visibility_changed.connect(_on_visibility_changed)
	_controls_ready = true
	if _has_pending_state:
		set_control_state(_pending_paused, _pending_repeat)
		return
	var manager := get_node_or_null("/root/GameManager") as Node
	if manager != null:
		set_control_state(bool(manager.call("is_paused")), bool(manager.call("is_repeat_enabled")))

func _on_pause_button_down() -> void:
	animate_button_scale(_pause_button, BUTTON_PRESS_SCALE, PRESS_DURATION)

func _on_pause_button_up() -> void:
	animate_button_scale(_pause_button, Vector2.ONE, RELEASE_DURATION)

func _on_pause_button_pressed() -> void:
	var manager := get_node_or_null("/root/GameManager") as Node
	if manager != null:
		manager.call("toggle_pause")

func _on_repeat_button_down() -> void:
	animate_button_scale(_repeat_button, BUTTON_PRESS_SCALE, PRESS_DURATION)

func _on_repeat_button_up() -> void:
	animate_button_scale(_repeat_button, Vector2.ONE, RELEASE_DURATION)

func _on_repeat_button_pressed() -> void:
	var manager := get_node_or_null("/root/GameManager") as Node
	if manager != null:
		manager.call("toggle_repeat")

func animate_button_scale(button: Control, destination: Vector2, duration: float) -> void:
	if button != _pause_button and button != _repeat_button:
		return
	var active_tween := _button_scale_tweens.get(button) as Tween
	if active_tween != null and active_tween.is_running():
		active_tween.kill()
	button.pivot_offset = button.size * 0.5
	var tween := Design.motion(self, button)
	_button_scale_tweens[button] = tween
	tween.tween_property(button, "scale", destination, duration)
	tween.finished.connect(_forget_button_scale_tween.bind(button, tween))

func set_control_state(is_paused: bool, repeat_enabled: bool) -> void:
	if not _controls_ready:
		_has_pending_state = true
		_pending_paused = is_paused
		_pending_repeat = repeat_enabled
		return
	var visual_state := Vector2i(int(is_paused), int(repeat_enabled))
	if visual_state == _last_visual_state:
		return
	_last_visual_state = visual_state
	_pause_icon.texture = RESUME_ICON if is_paused else Emerald.art("pause", PAUSE_ICON)
	_repeat_icon.texture = Emerald.art("repeat", _repeat_icon.texture)
	_pause_icon.modulate = ACTIVE_COLOR if is_paused else Design.GOLD
	_pause_selected_chip.hide()
	(_action_surfaces[_pause_button] as Panel).add_theme_stylebox_override("panel", Emerald.panel_style(Color("#72512c") if is_paused else Emerald.SURFACE, Emerald.GOLD if is_paused else Emerald.EDGE))
	_pause_label.text = "Retomar" if is_paused else "Pausar"
	_pause_label.add_theme_color_override("font_color", ACTIVE_COLOR if is_paused else Type.INK)
	_repeat_selected_chip.hide()
	(_action_surfaces[_repeat_button] as Panel).add_theme_stylebox_override("panel", Emerald.panel_style(Color("#72512c") if repeat_enabled else Emerald.SURFACE, Emerald.GOLD if repeat_enabled else Emerald.EDGE))
	_repeat_icon.modulate = ACTIVE_COLOR if repeat_enabled else Design.GOLD
	_repeat_label.text = "Ativo" if repeat_enabled else "Repetir"
	for button in [_pause_button, _repeat_button]:
		var plate := button.get_node("EmeraldPlate") as NinePatchRect
		var enabled := is_paused if button == _pause_button else repeat_enabled
		plate.texture = preload("res://ui/emerald/plate_gold.svg") if enabled else preload("res://ui/emerald/plate_teal.svg")
	_repeat_label.add_theme_color_override("font_color", ACTIVE_COLOR if repeat_enabled else Type.INK)

func _forget_button_scale_tween(button: Control, tween: Tween) -> void:
	if _button_scale_tweens.get(button) == tween:
		_button_scale_tweens.erase(button)

func _on_visibility_changed() -> void:
	if not is_visible_in_tree():
		_cancel_button_feedback()

func _cancel_button_feedback() -> void:
	for button in [_pause_button, _repeat_button]:
		var tween := _button_scale_tweens.get(button) as Tween
		if tween != null and tween.is_running():
			tween.kill()
		button.scale = Vector2.ONE
	_button_scale_tweens.clear()
