extends Control

const Design = preload("res://scripts/ui/modern_design.gd")

const ROUTES := {
	&"adventure": "res://Gameplay_Mobile_1080x1920.tscn",
	&"heroes": "res://Heroes.tscn",
	&"equipment": "res://Equipment.tscn",
	&"missions": "res://scenes/missions/Missions.tscn",
	&"map": "res://scenes/map/Map.tscn",
}
var active_tab: StringName = &""
var screen: Node
var tab_bar: Control
var marker: TextureRect
var global_header: Control
var modern_indicator: Panel
var indicator_tween: Tween

func _ready() -> void:
	var source := (load(ROUTES[&"equipment"]) as PackedScene).instantiate()
	global_header = source.get_node("Cabecalho").duplicate() as Control
	global_header.name = "GlobalHeader"
	add_child(global_header)
	var rewards := get_node("/root/RewardManager")
	rewards.currency_changed.connect(_refresh_currency)
	_refresh_currency(rewards.get_currency_balance())
	_setup_energy_header()
	rewards.energy_changed.connect(_refresh_energy)
	_refresh_energy(rewards.get_energy())
	tab_bar = source.get_node("Navegacao").duplicate() as Control
	tab_bar.name = "GlobalTabBar"
	add_child(tab_bar)
	marker = tab_bar.get_node("NavTab3/Selected") as TextureRect
	source.free()
	_apply_modern_shell()
	var navigation := preload("res://scripts/ui/scene_navigation.gd").new()
	navigation.name = "GlobalNavigation"
	var feedback := preload("res://scripts/ui/press_feedback.gd").new()
	feedback.name = "PressFeedback"
	add_child(feedback)
	add_child(navigation)
	navigate(&"adventure")

func navigate(route: StringName) -> void:
	if not ROUTES.has(route):
		return
	if route == active_tab:
		if route == &"heroes" and is_instance_valid(screen):
			var controller := screen.get_node_or_null("HeroSelectionController")
			if controller != null and controller.has_method("close_bonds"):
				controller.call("close_bonds")
		return
	var packed := load(ROUTES[route]) as PackedScene
	if packed == null:
		push_error("Falha ao carregar tela: %s" % ROUTES[route])
		return
	var next := packed.instantiate()
	if screen != null:
		$ScreenContainer.remove_child(screen)
		screen.queue_free()
	screen = next
	if route != &"map":
		var local_header := screen.get_node_or_null("Cabecalho") as Control
		if local_header != null:
			screen.remove_child(local_header)
			local_header.free()
	global_header.visible = route != &"map"
	var local_nav := screen.get_node_or_null("Navegacao") as Control
	if local_nav != null:
		screen.remove_child(local_nav)
		local_nav.free()
	var local_controller := screen.get_node_or_null("Navegacao_Telas")
	if local_controller != null:
		screen.remove_child(local_controller)
		local_controller.free()
	$ScreenContainer.add_child(screen)
	active_tab = route
	_update_selected()

func _update_selected() -> void:
	var selected := {&"adventure": 1, &"heroes": 2, &"equipment": 3, &"missions": 4, &"map": 1}.get(active_tab, 1) as int
	if is_instance_valid(modern_indicator):
		var target_tab := tab_bar.get_node("NavTab%d" % selected) as Control
		var target_x := target_tab.position.x + (target_tab.size.x - modern_indicator.size.x) * 0.5
		if indicator_tween != null and indicator_tween.is_valid():
			indicator_tween.kill()
		indicator_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		indicator_tween.tween_property(modern_indicator, "position:x", target_x, Design.STANDARD_TRANSITION)
	if marker != null:
		var target := tab_bar.get_node("NavTab%d" % selected)
		if marker.get_parent() != target:
			marker.reparent(target, false)
		target.move_child(marker, 0)
	for i in range(1, 6):
		var caption := tab_bar.get_node("NavTab%d/Caption" % i) as Label
		var icon := tab_bar.get_node("NavTab%d/Icon" % i) as TextureRect
		icon.modulate = Color.WHITE if i == selected else Color(0.84, 0.80, 0.88)
		caption.add_theme_color_override("font_color", Color(1.0, 0.886275, 0.682353) if i == selected else Color(0.803922, 0.705882, 0.831373))

func navigation_blocked() -> bool:
	if get_node_or_null("HeroDetailsModal") != null:
		return true
	if get_node_or_null("SkillTreePreview") != null:
		return true
	if screen == null:
		return false
	var feedback := screen.get_node_or_null("VisualFeedback")
	return feedback != null and feedback.has_method("has_confirmation_modal") and feedback.call("has_confirmation_modal")

func apply_navigation_safe_inset(bottom_inset: float) -> void:
	if is_instance_valid(tab_bar):
		tab_bar.position.y = 1720.8 - maxf(0.0, bottom_inset)

func _refresh_currency(balance: int) -> void:
	(global_header.get_node("GoldAmount") as Label).text = get_node("/root/RewardManager").format_currency(balance)

func apply_header_safe_inset(top_inset: float) -> void:
	if is_instance_valid(global_header):
		global_header.position.y = maxf(0.0, top_inset)


func _shell_surface(parent: Control, rect: Rect2, color: Color, radius: int = 0) -> Panel:
	var panel := Panel.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	panel.add_theme_stylebox_override("panel", style)
	parent.add_child(panel)
	panel.position = rect.position
	panel.size = rect.size
	return panel


func _apply_modern_shell() -> void:
	var header_bg := global_header.get_node("PlayerInfoPanel") as TextureRect
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	gradient.colors = PackedColorArray([Design.SHELL_HEADER, Design.SHELL_NAVIGATION, Design.BACKGROUND])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 8
	texture.height = 256
	texture.fill_from = Vector2(0.5, 0.0)
	texture.fill_to = Vector2(0.5, 1.0)
	header_bg.texture = texture
	(tab_bar.get_node("NavigationPanel") as Control).hide()
	var nav_surface := _shell_surface(tab_bar, Rect2(Vector2.ZERO, tab_bar.size), Design.SURFACE)
	tab_bar.move_child(nav_surface, 0)
	_shell_surface(tab_bar, Rect2(0, 0, tab_bar.size.x, 2), Design.BORDER)
	marker.hide()
	for i in range(1, 6):
		var tab := tab_bar.get_node("NavTab%d" % i) as Control
		var icon := tab.get_node("Icon") as TextureRect
		icon.size = Vector2(82, 82)
		icon.position = Vector2((tab.size.x - 82) * 0.5, 17)
		var caption := tab.get_node("Caption") as Label
		caption.position.y = 105
	modern_indicator = _shell_surface(tab_bar, Rect2(80, 8, 94, 7), Design.GOLD, 4)

func _setup_energy_header() -> void:
	for entry in [["GoldChip", 510, 188], ["GoldIcon", 518, 42], ["GoldAmount", 562, 128], ["CrystalChip", 708, 145], ["CrystalIcon", 715, 42], ["CrystalAmount", 760, 85]]:
		var node := global_header.get_node(entry[0]) as Control
		node.position.x = float(entry[1])
		node.size.x = float(entry[2])
		if node is Label:
			node.add_theme_font_size_override("font_size", 30)
	var chip := global_header.get_node("CrystalChip").duplicate() as Control
	chip.name = "EnergyChip"
	global_header.add_child(chip)
	chip.position.x = 863
	chip.size.x = 179
	var icon := TextureRect.new()
	icon.name = "EnergyIcon"
	icon.texture = preload("res://ui/energy_bolt.svg")
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.position = Vector2(875, 69)
	icon.size = Vector2(34, 40)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	global_header.add_child(icon)
	var amount := global_header.get_node("CrystalAmount").duplicate() as Label
	amount.name = "EnergyAmount"
	global_header.add_child(amount)
	amount.position.x = 910
	amount.size.x = 125
	amount.add_theme_font_size_override("font_size", 28)
	amount.add_theme_color_override("font_color", Color("#79dca0"))
	amount.position.y = 72.3
	var hit := Button.new()
	hit.name = "EnergyButton"
	hit.flat = true
	hit.focus_mode = Control.FOCUS_NONE
	hit.position = Vector2(863, 50.8)
	hit.size = Vector2(179, 77.8)
	global_header.add_child(hit)
	hit.pressed.connect(_toggle_energy_popup)

var _energy_popup: PopupPanel
var _energy_details: Label

func _refresh_energy(balance: int) -> void:
	(global_header.get_node("EnergyAmount") as Label).text = "%d/100" % balance
	_update_energy_countdown()

func _process(_delta: float) -> void:
	if is_instance_valid(_energy_popup) and _energy_popup.visible:
		_update_energy_countdown()

func _toggle_energy_popup() -> void:
	if is_instance_valid(_energy_popup) and _energy_popup.visible:
		_energy_popup.hide()
		return
	if not is_instance_valid(_energy_popup):
		_energy_popup = PopupPanel.new()
		_energy_popup.name = "EnergyDetails"
		add_child(_energy_popup)
		var style := StyleBoxFlat.new()
		style.bg_color = Design.SURFACE
		style.border_color = Design.BORDER
		style.set_border_width_all(2)
		style.set_corner_radius_all(16)
		style.content_margin_left = 24
		style.content_margin_right = 24
		style.content_margin_top = 20
		style.content_margin_bottom = 20
		_energy_popup.add_theme_stylebox_override("panel", style)
		_energy_details = Label.new()
		_energy_details.add_theme_font_override("font", Design.FONT_BODY)
		_energy_details.add_theme_font_size_override("font_size", 26)
		_energy_details.add_theme_color_override("font_color", Design.TEXT)
		_energy_popup.add_child(_energy_details)
	_update_energy_countdown()
	var anchor := global_header.get_node("EnergyButton") as Control
	var rect := anchor.get_screen_transform() * Rect2(Vector2.ZERO, anchor.size)
	_energy_popup.popup(Rect2i(Vector2i(maxf(0, rect.end.x - 340), rect.end.y + 8), Vector2i(340, 160)))

func _update_energy_countdown() -> void:
	if not is_instance_valid(_energy_details):
		return
	var rewards := get_node("/root/RewardManager")
	var balance := int(rewards.call("get_energy"))
	var seconds := int(rewards.call("get_energy_seconds_left"))
	if balance >= 100:
		_energy_details.text = "Energia: 100/100\nEnergia completa"
		return
	var total := seconds + (99 - balance) * 300
	_energy_details.text = "Energia: %d/100\nPróxima: %02d:%02d\nCompleta em: %dh %02dmin" % [balance, floori(float(seconds) / 60.0), seconds % 60, floori(float(total) / 3600.0), floori(float(total % 3600) / 60.0)]
