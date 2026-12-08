extends Control

const ROUTES := {
	&"adventure": "res://Gameplay_Mobile_1080x1920.tscn",
	&"heroes": "res://Heroes.tscn",
	&"equipment": "res://Equipment.tscn",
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
	if not ROUTES.has(route) or route == active_tab:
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
	var selected := {&"adventure": 1, &"heroes": 2, &"equipment": 3, &"map": 1}.get(active_tab, 1) as int
	if is_instance_valid(modern_indicator):
		var target_tab := tab_bar.get_node("NavTab%d" % selected) as Control
		var target_x := target_tab.position.x + (target_tab.size.x - modern_indicator.size.x) * 0.5
		if indicator_tween != null and indicator_tween.is_valid():
			indicator_tween.kill()
		indicator_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		indicator_tween.tween_property(modern_indicator, "position:x", target_x, 0.22)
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
	var header_bg := global_header.get_node("PlayerInfoPanel") as Control
	header_bg.hide()
	var header_surface := _shell_surface(global_header, Rect2(Vector2.ZERO, global_header.size), Color("#2c2438"))
	global_header.move_child(header_surface, 0)
	for node_name in ["GoldChip", "CrystalChip", "LevelChip"]:
		(global_header.get_node(node_name) as Control).hide()
	var level := global_header.get_node("Level") as Label
	level.text = "Nv. 12"
	level.add_theme_color_override("font_color", Color("#a99db8"))
	var avatar := global_header.get_node("Avatar") as TextureRect
	avatar.position = Vector2(38, 30)
	avatar.size = Vector2(100, 100)
	var xp_track := global_header.get_node("ExperienceTrack") as TextureRect
	var xp_fill := global_header.get_node("ExperienceFill") as TextureRect
	xp_track.hide()
	xp_fill.hide()
	_shell_surface(global_header, Rect2(xp_track.position, Vector2(xp_track.size.x, 9)), Color("#483c54"), 5)
	_shell_surface(global_header, Rect2(xp_fill.position, Vector2(xp_fill.size.x, 9)), Color("#ac79d8"), 5)
	(tab_bar.get_node("NavigationPanel") as Control).hide()
	var nav_surface := _shell_surface(tab_bar, Rect2(Vector2.ZERO, tab_bar.size), Color("#2c2438"))
	tab_bar.move_child(nav_surface, 0)
	_shell_surface(tab_bar, Rect2(0, 0, tab_bar.size.x, 2), Color("#483c54"))
	marker.hide()
	for i in range(1, 6):
		var tab := tab_bar.get_node("NavTab%d" % i) as Control
		var icon := tab.get_node("Icon") as TextureRect
		icon.size = Vector2(82, 82)
		icon.position = Vector2((tab.size.x - 82) * 0.5, 17)
		var caption := tab.get_node("Caption") as Label
		caption.position.y = 105
	modern_indicator = _shell_surface(tab_bar, Rect2(80, 8, 94, 7), Color("#c5a06b"), 4)
