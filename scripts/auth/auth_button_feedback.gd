extends Node
## Presentation adapter for a native button with a fixed hit rectangle.
const Design = preload("res://scripts/ui/modern_design.gd")
const HOVER_TIME := 0.15
const PRESS_TIME := 0.08
const EXIT_TIME := 0.18
const RIPPLE_TIME := 0.35
const SWEEP_TIME := 0.45
const HOVER_SCALE := Vector2(1.015, 1.015)
const PRESS_SCALE := Vector2(0.97, 0.97)
const POINTER := "auth_visual"

var button: Button
var visual: Control
var effect: ShaderMaterial
var feedback: Node
var is_tab := false
var is_primary := false
var selected := false
var _hover := false
var _held := false
var _disabled := false
var _pending_origin := Vector2(-1.0, -1.0)
var _cancelled_press := false
var _tweens: Dictionary = {}

func configure(owner: Button, artwork: Control, material: ShaderMaterial, shared_feedback: Node, kind: String) -> void:
	button = owner
	visual = artwork
	effect = material
	feedback = shared_feedback
	is_tab = kind == "tab"
	is_primary = kind == "primary"
	_disabled = owner.disabled
	set_process_input(false)
	owner.mouse_entered.connect(_on_hover)
	owner.mouse_exited.connect(_on_exit)
	owner.button_down.connect(_on_down)
	owner.button_up.connect(_on_up)
	owner.gui_input.connect(_on_gui_input)
	owner.focus_entered.connect(_refresh)
	owner.focus_exited.connect(_on_focus_lost)
	owner.visibility_changed.connect(_on_visibility)
	owner.draw.connect(_on_draw)
	owner.tree_exiting.connect(cancel)
	get_tree().root.focus_exited.connect(cancel)

func set_selected(value: bool) -> void:
	selected = value
	_refresh()

func _on_hover() -> void:
	if button.disabled or _hover or DisplayServer.is_touchscreen_available():
		return
	_begin_hover()

func _begin_hover() -> void:
	if button.disabled or _hover:
		return
	_hover = true
	_refresh()
	if is_primary:
		_stop_effect("sweep_amount", 1.0)
		_start_effect("sweep_progress", SWEEP_TIME)

func _on_exit() -> void:
	_hover = false
	_refresh()
	if is_primary:
		_animate_parameter("sweep_amount", 0.0, EXIT_TIME)

func _on_down() -> void:
	if button.disabled or _held:
		return
	_held = true
	_cancelled_press = false
	set_process_input(true)
	if effect != null:
		var origin := _pending_origin
		if origin.x < 0.0:
			origin = Vector2(0.5, 0.5)
		effect.set_shader_parameter("ripple_origin", origin)
		_pending_origin = Vector2(-1.0, -1.0)
		_start_effect("ripple_progress", RIPPLE_TIME)
	_refresh()

func _on_gui_input(event: InputEvent) -> void:
	# Native Button signals own the press lifecycle. Pointer events only supply
	# the origin, so touch-generated mouse events do not launch another tween.
	if event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION:
		if Rect2(Vector2.ZERO, button.size).has_point(event.position):
			_begin_hover()
		elif _hover:
			_on_exit()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.device == InputEvent.DEVICE_ID_EMULATION:
			_hover = false
			_stop_effect("sweep_progress", 1.0)
			_stop_effect("sweep_amount", 0.0)
			_refresh()
		if event.pressed:
			_record_origin(event.position)
		elif not Rect2(Vector2.ZERO, button.size).has_point(event.position):
			_on_exit()
	elif event is InputEventScreenTouch:
		if event.is_canceled():
			cancel()
		elif event.pressed:
			_hover = false
			_record_origin(event.position)
			_refresh()

func _record_origin(position: Vector2) -> void:
	var origin := (position / button.size).clamp(Vector2.ZERO, Vector2.ONE)
	if _held and effect != null:
		effect.set_shader_parameter("ripple_origin", origin)
	else:
		_pending_origin = origin

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.is_canceled():
		cancel()

func _on_up() -> void:
	_held = false
	set_process_input(false)
	_refresh(true)

func allows_activation() -> bool:
	return not _cancelled_press and not button.disabled

func _on_focus_lost() -> void:
	if _held:
		cancel()
	else:
		_refresh()

func _on_visibility() -> void:
	if not button.is_visible_in_tree():
		cancel()

func _on_draw() -> void:
	if _disabled != button.disabled:
		_disabled = button.disabled
		cancel()

func _refresh(released: bool = false) -> void:
	if not is_instance_valid(visual) or not button.is_inside_tree():
		return
	var enabled := not button.disabled
	var held := enabled and _held
	var hovered := enabled and _hover
	var duration := PRESS_TIME if held else (HOVER_TIME if hovered else EXIT_TIME)
	if not is_tab:
		if held or hovered:
			feedback.press(visual, POINTER, PRESS_SCALE if held else HOVER_SCALE, duration, released)
		else:
			feedback.release(visual, POINTER, HOVER_TIME if released else EXIT_TIME, released)
	if effect != null:
		# Only the selected tab has persistent illumination; inactive tabs
		# retain their supplied surface even while crossing them with a mouse.
		var top := 0.0
		if enabled:
			if is_tab:
				top = 0.64 if selected else 0.0
			else:
				top = 0.50 if hovered else (0.20 if button.has_focus() else 0.0)
		_animate_parameter("strength", top, duration)
		_animate_parameter("hover_amount", 0.45 if hovered and not is_tab else (0.64 if enabled and is_tab and selected else 0.0), duration)
		_animate_parameter("pressed_amount", 1.0 if held else 0.0, duration)
	else:
		# Links and password visibility have no ornate surface to illuminate.
		var previous := _tweens.get("plain") as Tween
		if previous != null and previous.is_valid():
			previous.kill()
		var tween := Design.motion(self, visual)
		_tweens["plain"] = tween
		var shade := 0.86 if held else (1.05 if hovered else 1.0)
		tween.tween_property(visual, "modulate", Color(shade, shade, shade), duration)

func _animate_parameter(parameter: String, value: float, duration: float) -> void:
	var previous := _tweens.get(parameter) as Tween
	if previous != null and previous.is_valid():
		previous.kill()
	var current := float(effect.get_shader_parameter(parameter))
	if is_equal_approx(current, value):
		return
	var tween := Design.motion(self, visual)
	_tweens[parameter] = tween
	tween.tween_method(func(amount: float): effect.set_shader_parameter(parameter, amount), current, value, duration)

func _start_effect(parameter: String, duration: float) -> void:
	if effect == null or button.disabled:
		return
	_stop_effect(parameter, 0.0)
	_animate_parameter(parameter, 1.0, duration)

func _stop_effect(parameter: String, value: float) -> void:
	var previous := _tweens.get(parameter) as Tween
	if previous != null and previous.is_valid():
		previous.kill()
	_tweens.erase(parameter)
	if effect != null:
		effect.set_shader_parameter(parameter, value)

func cancel() -> void:
	if _held:
		_cancelled_press = true
	_hover = false
	_held = false
	_pending_origin = Vector2(-1.0, -1.0)
	set_process_input(false)
	for tween: Tween in _tweens.values():
		if tween.is_valid():
			tween.kill()
	_tweens.clear()
	if is_instance_valid(visual):
		if is_instance_valid(feedback):
			feedback.cancel(visual)
		visual.modulate = Color(0.58, 0.61, 0.58) if button.disabled else Color.WHITE
	if effect != null:
		effect.set_shader_parameter("strength", 0.64 if selected and not button.disabled else 0.0)
		effect.set_shader_parameter("hover_amount", 0.64 if selected and not button.disabled else 0.0)
		effect.set_shader_parameter("pressed_amount", 0.0)
		effect.set_shader_parameter("ripple_progress", 1.0)
		effect.set_shader_parameter("sweep_progress", 1.0)
		effect.set_shader_parameter("sweep_amount", 0.0)
