extends Control

const Design = preload("res://scripts/ui/modern_design.gd")
const Emerald = preload("res://scripts/ui/emerald_skin.gd")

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
var _original_header: Dictionary = {}
var _original_tab: Dictionary = {}
var _emerald_header_extras: Array[Control] = []
var _emerald_nav_surface: Panel
var _emerald_nav_line: Panel
var _emerald_selected: Panel
var _emerald_mode := false
var _safe_bottom := 0.0
var _original_nav_height := 199.2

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
	_capture_emerald_shell()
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
	_apply_emerald_shell(route == &"adventure")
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
	if is_instance_valid(_emerald_selected):
		_emerald_selected.visible = _emerald_mode
		var current := tab_bar.get_node("NavTab%d" % selected) as Control
		_emerald_selected.position = current.position
		_emerald_selected.size = current.size
	if marker != null:
		var target := tab_bar.get_node("NavTab%d" % selected)
		if marker.get_parent() != target:
			marker.reparent(target, false)
		target.move_child(marker, 0)
	for i in range(1, 6):
		var caption := tab_bar.get_node("NavTab%d/Caption" % i) as Label
		var icon := tab_bar.get_node("NavTab%d/Icon" % i) as TextureRect
		icon.modulate = Color.WHITE if i == selected or _emerald_mode else Color(0.84, 0.80, 0.88)
		caption.add_theme_color_override("font_color", Color(1.0, 0.886275, 0.682353) if i == selected else (Emerald.PALE if _emerald_mode else Color(0.803922, 0.705882, 0.831373)))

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
	_safe_bottom = maxf(0.0, bottom_inset)
	if is_instance_valid(tab_bar):
		tab_bar.position.y = (1765.0 if _emerald_mode else 1720.8) - _safe_bottom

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

func _capture_emerald_shell() -> void:
	for child in global_header.get_children():
		if child is Control:
			var control := child as Control
			var entry := {"position": control.position, "size": control.size, "visible": control.visible, "modulate": control.modulate}
			if control is TextureRect:
				entry["texture"] = control.texture
				entry["stretch_mode"] = control.stretch_mode
				entry["expand_mode"] = control.expand_mode
				entry["texture_filter"] = control.texture_filter
			elif control is Label:
				entry["size_font"] = control.get_theme_font_size("font_size")
				entry["font_color"] = control.get_theme_color("font_color")
			_original_header[control.name] = entry
	_original_nav_height = tab_bar.size.y
	for i in range(1, 6):
		var tab := tab_bar.get_node("NavTab%d" % i) as Control
		var icon := tab.get_node("Icon") as TextureRect
		var caption := tab.get_node("Caption") as Label
		_original_tab[i] = {"texture": icon.texture, "position": tab.position, "size": tab.size, "icon_position": icon.position, "icon_size": icon.size, "caption_position": caption.position, "caption_size": caption.size, "caption_font": caption.get_theme_font_size("font_size")}
	var header_panel := Panel.new()
	header_panel.name = "EmeraldHeaderPanel"
	header_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	global_header.add_child(header_panel)
	global_header.move_child(header_panel, 0)
	Emerald.rect(header_panel, Rect2(0, 0, 1080, 154))
	header_panel.add_theme_stylebox_override("panel", Emerald.panel_style(Emerald.DARK, Emerald.DARK))
	Emerald.add_plate(header_panel, "teal")
	_emerald_header_extras.append(header_panel)
	var resources := Panel.new()
	resources.name = "EmeraldResources"
	resources.mouse_filter = Control.MOUSE_FILTER_IGNORE
	global_header.add_child(resources)
	global_header.move_child(resources, 1)
	Emerald.rect(resources, Rect2(10, 154, 212, 230))
	resources.add_theme_stylebox_override("panel", Emerald.panel_style(Emerald.DARK, Emerald.EDGE))
	Emerald.add_plate(resources, "teal", 2)
	_emerald_header_extras.append(resources)
	for i in range(3):
		var chip := Panel.new()
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		global_header.add_child(chip)
		global_header.move_child(chip, 2)
		Emerald.rect(chip, Rect2(25, 166 + i * 65, 182, 54))
		chip.add_theme_stylebox_override("panel", Emerald.panel_style(Color("#11272d"), Color("#3b5554")))
		_emerald_header_extras.append(chip)
	for i in range(4):
		var names := ["events", "options", "ranking", "mail"]
		var captions := ["Eventos", "Opções", "Ranking", "Correio"]
		var shortcuts := ["res://ui/emerald/events.svg", "res://ui/emerald/options.svg", "res://ui/emerald/ranking.svg", "res://ui/emerald/mail.svg"]
		var holder := Control.new()
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		global_header.add_child(holder)
		Emerald.rect(holder, Rect2(660 + i * 100, 22, 96, 106))
		var icon := TextureRect.new()
		icon.texture = Emerald.art(names[i], load(shortcuts[i]) as Texture2D)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(icon)
		Emerald.fit(icon, Rect2(16, 0, 64, 64))
		var caption := Emerald.label(holder, captions[i], Rect2(0, 64, 96, 38), 24, Emerald.PALE)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		holder.modulate.a = 0.94
		_emerald_header_extras.append(holder)
	_emerald_nav_surface = _shell_surface(tab_bar, Rect2(Vector2.ZERO, tab_bar.size), Emerald.DARK)
	Emerald.add_plate(_emerald_nav_surface, "teal")
	Emerald.frame(_emerald_nav_surface)
	tab_bar.move_child(_emerald_nav_surface, 0)
	# Existing background is above index zero; move the emerald layer above it, below tabs.
	tab_bar.move_child(_emerald_nav_surface, 2)
	_emerald_nav_line = _shell_surface(tab_bar, Rect2(0, 0, tab_bar.size.x, 5), Emerald.GOLD)
	_emerald_selected = _shell_surface(tab_bar, Rect2(0, 0, 216, tab_bar.size.y), Color("#594c32"), 12)
	Emerald.add_plate(_emerald_selected, "gold", 2)
	var diamond := TextureRect.new()
	diamond.texture = preload("res://ui/emerald/selection_diamond.svg")
	diamond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_emerald_selected.add_child(diamond)
	Emerald.fit(diamond, Rect2(93, -13, 30, 30))
	diamond.z_index = 4
	tab_bar.move_child(_emerald_selected, 3)
	for child in _emerald_header_extras:
		child.hide()
	_emerald_nav_surface.hide()
	_emerald_nav_line.hide()
	_emerald_selected.hide()

func _apply_emerald_shell(enabled: bool) -> void:
	_emerald_mode = enabled
	for child in _emerald_header_extras:
		child.visible = enabled
	_emerald_nav_surface.visible = enabled
	_emerald_nav_line.visible = enabled
	_emerald_selected.visible = enabled
	for key in _original_header:
		var node := global_header.get_node(String(key)) as Control
		var entry: Dictionary = _original_header[key]
		node.position = entry["position"]
		node.size = entry["size"]
		node.visible = bool(entry["visible"])
		node.modulate = entry["modulate"]
		if node is TextureRect:
			node.texture = entry["texture"]
			node.stretch_mode = int(entry["stretch_mode"])
			node.expand_mode = int(entry["expand_mode"])
			node.texture_filter = int(entry["texture_filter"])
		elif node is Label:
			node.add_theme_font_size_override("font_size", int(entry["size_font"]))
			node.add_theme_color_override("font_color", entry["font_color"])
	tab_bar.size.y = 155.0 if enabled else _original_nav_height
	_emerald_nav_surface.size.y = tab_bar.size.y
	apply_navigation_safe_inset(_safe_bottom)
	for i in range(1, 6):
		var tab := tab_bar.get_node("NavTab%d" % i) as Control
		var icon := tab.get_node("Icon") as TextureRect
		var caption := tab.get_node("Caption") as Label
		var saved: Dictionary = _original_tab[i]
		var name_key: String = ["nav_adventure", "nav_heroes", "nav_equipment", "nav_missions", "chest"][i - 1]
		icon.texture = Emerald.art(name_key, saved["texture"]) if enabled else saved["texture"]
		tab.position = Vector2(float(i - 1) * 216.0, 4.0) if enabled else saved["position"]
		tab.size = Vector2(216, 147) if enabled else saved["size"]
		icon.position = Vector2(62, 8) if enabled else saved["icon_position"]
		icon.size = Vector2(92, 88) if enabled else saved["icon_size"]
		caption.position = Vector2(0, 98) if enabled else saved["caption_position"]
		caption.size = Vector2(216, 42) if enabled else saved["caption_size"]
		caption.add_theme_font_size_override("font_size", 27 if enabled else int(saved["caption_font"]))
	if not enabled:
		return
	for key in ["PlayerInfoPanel", "GoldChip", "CrystalChip", "EnergyChip"]:
		(global_header.get_node(key) as Control).hide()
	var avatar := global_header.get_node("Avatar") as TextureRect
	avatar.texture = Emerald.art("avatar", preload("res://ui/emerald/avatar_fallback.svg"))
	Emerald.fit(avatar, Rect2(24, 12, 132, 132))
	var xp_fill_size: Vector2 = _original_header[&"ExperienceFill"]["size"]
	var xp_track_size: Vector2 = _original_header[&"ExperienceTrack"]["size"]
	var xp_width := 285.0 * xp_fill_size.x / maxf(1.0, xp_track_size.x)
	for entry in [["PlayerName",162,21,280,58],["LevelChip",398,32,92,38],["Level",398,32,92,38],["ExperienceIcon",160,88,28,28],["ExperienceTrack",194,93,285,20],["ExperienceFill",194,93,xp_width,20]]:
		var node := global_header.get_node(entry[0]) as Control
		Emerald.rect(node, Rect2(float(entry[1]), float(entry[2]), float(entry[3]), float(entry[4])))
		if node is Label:
			node.add_theme_font_size_override("font_size", 44 if entry[0] == "PlayerName" else 28)
	var level_chip := global_header.get_node("LevelChip") as TextureRect
	level_chip.texture = preload("res://ui/emerald/level_chip.svg")
	(global_header.get_node("Level") as Label).add_theme_color_override("font_color", Emerald.TEXT)
	(global_header.get_node("PlayerName") as Label).add_theme_color_override("font_color", Emerald.TEXT)
	for i in range(3):
		var icon_names := ["GoldIcon", "CrystalIcon", "EnergyIcon"]
		var amount_names := ["GoldAmount", "CrystalAmount", "EnergyAmount"]
		var asset_names := ["gold", "crystal", "energy"]
		var icon := global_header.get_node(icon_names[i]) as TextureRect
		icon.texture = Emerald.art(asset_names[i], icon.texture)
		Emerald.fit(icon, Rect2(37, 173 + i * 65, 38, 38))
		var amount := global_header.get_node(amount_names[i]) as Label
		Emerald.rect(amount, Rect2(84, 169 + i * 65, 121, 48))
		amount.add_theme_font_size_override("font_size", 30)
		amount.add_theme_color_override("font_color", [Color("#f0d18a"), Color("#c5a0ed"), Color("#9ce6b4")][i])
	Emerald.rect(global_header.get_node("EnergyButton") as Control, Rect2(25, 296, 182, 54))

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
