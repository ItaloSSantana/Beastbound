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
	if marker != null:
		var target := tab_bar.get_node("NavTab%d" % selected)
		if marker.get_parent() != target:
			marker.reparent(target, false)
		target.move_child(marker, 0)
	for i in range(1, 6):
		var caption := tab_bar.get_node("NavTab%d/Caption" % i) as Label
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
