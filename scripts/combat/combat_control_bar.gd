extends Control

const Services = preload("res://scripts/core/service_access.gd")

const Design = preload("res://scripts/ui/modern_design.gd")
const Emerald = preload("res://scripts/ui/emerald_skin.gd")
const Cartoon = preload("res://scripts/ui/cartoon_adventure_skin.gd")
var _cartoon_adventure := false
const Type = preload("res://scripts/ui/emerald_typography.gd")

const PAUSE_ICON: Texture2D = preload("res://ui/emerald/adventure_icons/pause.png")
const RESUME_ICON: Texture2D = preload("res://ui/emerald/adventure_icons/resume.png")
const REPEAT_ICON: Texture2D = preload("res://ui/emerald/adventure_icons/repeat.png")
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
	_cartoon_adventure = Cartoon.available()
	_pause_icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_repeat_icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var panel := $Panel as TextureRect
	panel.hide()
	$ContentMargin/ButtonRow/SeparatorMargin.hide()
	for button in [_pause_button, _repeat_button]:
		var surface := Design.backdrop(button)
		surface.add_theme_stylebox_override("panel", Cartoon.button() if _cartoon_adventure else Emerald.secondary_style("button"))
		_action_surfaces[button] = surface
		# One surface per control; avoid overlapping opaque legacy plates.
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
		Type.label(caption, Type.FONT_SMALL, 28, Type.INK, true)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.custom_minimum_size.x = 130.0
		caption.clip_text = true
	if _cartoon_adventure:
		_cartoon_horizontal_content(_pause_icon, _pause_label)
		_cartoon_horizontal_content(_repeat_icon, _repeat_label)
	get_tree().root.focus_exited.connect(_cancel_button_feedback)
	visibility_changed.connect(_on_visibility_changed)
	_controls_ready = true
	if _has_pending_state:
		set_control_state(_pending_paused, _pending_repeat)
		return
	var manager := Services.resolve(self, &"GameManager")
	if manager != null:
		set_control_state(bool(manager.call("is_paused")), bool(manager.call("is_repeat_enabled")))

func _on_pause_button_down() -> void:
	animate_button_scale(_pause_button, BUTTON_PRESS_SCALE, PRESS_DURATION)

func _on_pause_button_up() -> void:
	animate_button_scale(_pause_button, Vector2.ONE, RELEASE_DURATION)

func _on_pause_button_pressed() -> void:
	var manager := Services.resolve(self, &"GameManager")
	if manager != null:
		manager.call("toggle_pause")

func _on_repeat_button_down() -> void:
	animate_button_scale(_repeat_button, BUTTON_PRESS_SCALE, PRESS_DURATION)

func _on_repeat_button_up() -> void:
	animate_button_scale(_repeat_button, Vector2.ONE, RELEASE_DURATION)

func _on_repeat_button_pressed() -> void:
	var manager := Services.resolve(self, &"GameManager")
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
	tween.finished.connect(_forget_button_scale_tween.bind(button, tween.get_instance_id()))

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
	_pause_icon.texture = RESUME_ICON if is_paused else PAUSE_ICON
	_repeat_icon.texture = REPEAT_ICON
	_pause_icon.modulate = Color.WHITE
	_pause_selected_chip.hide()
	(_action_surfaces[_pause_button] as Panel).add_theme_stylebox_override("panel", Cartoon.button(is_paused) if _cartoon_adventure else Emerald.secondary_style("button", is_paused))
	_pause_label.text = "Retomar" if is_paused else "Pausar"
	_pause_label.add_theme_color_override("font_color", ACTIVE_COLOR if is_paused else Type.INK)
	_repeat_selected_chip.hide()
	(_action_surfaces[_repeat_button] as Panel).add_theme_stylebox_override("panel", Cartoon.button(repeat_enabled) if _cartoon_adventure else Emerald.secondary_style("button", repeat_enabled))
	_repeat_icon.modulate = Color.WHITE
	_repeat_label.text = "Loop ativo" if repeat_enabled else "Repetir"
	for caption in [_pause_label, _repeat_label]:
		caption.clip_text = true
		Type.fit_width(caption, 180.0 if _cartoon_adventure else 130.0, 32 if _cartoon_adventure else 28, 20)
	_repeat_label.add_theme_color_override("font_color", ACTIVE_COLOR if repeat_enabled else Type.INK)
	if _cartoon_adventure:
		Cartoon.caption(_pause_label, is_paused)
		Cartoon.caption(_repeat_label, repeat_enabled)

func _forget_button_scale_tween(button: Control, tween_id: int) -> void:
	if is_instance_valid(_button_scale_tweens.get(button)) and (_button_scale_tweens.get(button) as Tween).get_instance_id() == tween_id:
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

# Replace just the layout container, preserving both existing child names,
# references, event button and scene-tree paths.
func _cartoon_horizontal_content(icon: TextureRect, caption: Label) -> void:
	var old_row := icon.get_parent() as BoxContainer
	var wrapper := old_row.get_parent()
	var row_name := old_row.name
	old_row.remove_child(icon)
	old_row.remove_child(caption)
	wrapper.remove_child(old_row)
	old_row.queue_free()
	var row := HBoxContainer.new()
	row.name = row_name
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	wrapper.add_child(row)
	row.add_child(icon)
	row.add_child(caption)
	icon.custom_minimum_size = Vector2(48, 48)
	caption.custom_minimum_size.x = 180.0
