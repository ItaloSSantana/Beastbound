extends Control

const HERO_IDS: Array[StringName] = [&"tigran", &"fyra", &"luma", &"brutus", &"niko"]
const PORTRAIT_NAMES := {
	&"tigran": "Retrato_Tigran",
	&"fyra": "Retrato_Fyra",
	&"luma": "Retrato_Luma",
	&"brutus": "Retrato_Brutus",
	&"niko": "Retrato_Niko",
}
const ItemCatalogScript = preload("res://scripts/rewards/item_catalog.gd")
const InventoryDemoDataScript = preload("res://scripts/ui/inventory_demo_data.gd")
const NUNITO_BOLD = preload("res://fonts/typography_test/Nunito-Bold.ttf")
const NUNITO_EXTRABOLD = preload("res://fonts/typography_test/Nunito-ExtraBold.ttf")
const EMPTY_SLOT_TEXTURE = preload("res://equipment_ui_assets/equipment_screen/inventory/slot_empty.svg")
const OCCUPIED_SLOT_TEXTURE = preload("res://equipment_ui_assets/equipment_screen/inventory/slot_occupied.svg")
const SOCKET_TEXTURE = preload("res://equipment_ui_assets/equipment_screen/equipment/slot_socket.svg")
const QUANTITY_TEXTURE = preload("res://equipment_ui_assets/equipment_screen/inventory/quantity_chip.svg")
const LOCK_TEXTURE = preload("res://equipment_ui_assets/equipment_screen/icons/heroes_lock.svg")
const SELECTED_PORTRAIT_TEXTURE = preload("res://equipment_ui_assets/equipment_screen/ui/heroes_portrait_selected.svg")
const AVAILABLE_PORTRAIT_TEXTURE = preload("res://equipment_ui_assets/equipment_screen/ui/heroes_portrait_available.svg")
const LOCKED_PORTRAIT_TEXTURE = preload("res://equipment_ui_assets/equipment_screen/ui/heroes_portrait_locked.svg")
const EXPANDED_SCENE_PATH := "res://InventoryExpanded.tscn"

@export var interactive := true

var _hero_roster: Node
var _reward_manager: Node
var _press_feedback: Node
var _demo_enabled := false
var _compact_slots: Array[Dictionary] = []
var _pressed_targets: Dictionary = {}

func _ready() -> void:
	_hero_roster = get_node("/root/HeroRoster")
	_reward_manager = get_node("/root/RewardManager")
	_press_feedback = get_node("PressFeedback")
	_demo_enabled = InventoryDemoDataScript.is_enabled()
	get_tree().root.focus_exited.connect(_cancel_pressed_targets)
	tree_exiting.connect(_cancel_pressed_targets)
	_hero_roster.selected_hero_changed.connect(_refresh_selected_hero)
	_reward_manager.currency_changed.connect(_refresh_currency)
	_reward_manager.inventory_changed.connect(_on_inventory_changed)
	_reward_manager.item_lock_changed.connect(_on_item_lock_changed)
	_build_compact_slots()
	_create_expand_button()
	_create_demo_badge()
	_refresh_selected_hero(StringName(_hero_roster.call("get_selected_hero_id")))
	_refresh_currency(int(_reward_manager.call("get_currency_balance")))
	_refresh_inventory()

func _input(event: InputEvent) -> void:
	if not interactive:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_handle_pointer("mouse", event.position, event.pressed)
	elif event is InputEventScreenTouch:
		_handle_pointer("touch_%d" % event.index, event.position, event.pressed)

func _handle_pointer(pointer_id: String, point: Vector2, is_pressed: bool) -> void:
	if is_pressed:
		if _pressed_targets.has(pointer_id):
			_release_pointer(pointer_id, Vector2(-INF, -INF))
		var target := _target_at(point)
		if target.is_empty():
			return
		var target_node := target.get("node") as Control
		if not is_instance_valid(target_node):
			return
		target["pressed_rect"] = target_node.get_global_rect()
		_pressed_targets[pointer_id] = target
		_press_feedback.call("press", target_node, pointer_id)
		return
	if not _pressed_targets.has(pointer_id):
		return
	_release_pointer(pointer_id, point)

func _release_pointer(pointer_id: String, point: Vector2) -> void:
	var target: Dictionary = _pressed_targets[pointer_id]
	_pressed_targets.erase(pointer_id)
	var target_node := target.get("node") as Control
	if is_instance_valid(target_node):
		_press_feedback.call("release", target_node, pointer_id)
	if target.is_empty() or not _target_contains(target, point):
		return
	match StringName(target.get("kind", &"")):
		&"hero":
			_hero_roster.call("select_hero", StringName(target.get("hero_id", &"")))

func open_expanded_inventory() -> void:
	get_tree().change_scene_to_file(EXPANDED_SCENE_PATH)

func _target_at(point: Vector2) -> Dictionary:
	for hero_id in HERO_IDS:
		var portrait_path := "Conteudo/Selecao_Do_Heroi/%s" % PORTRAIT_NAMES[hero_id]
		var portrait := get_node_or_null(portrait_path) as Control
		if portrait != null and portrait.get_global_rect().has_point(point):
			return {"kind": &"hero", "hero_id": hero_id, "node": portrait}
	for slot_path in [
		"Conteudo/Equipamento_Do_Heroi/Slots_De_Equipamento/Arma",
		"Conteudo/Equipamento_Do_Heroi/Slots_De_Equipamento/Armadura",
		"Conteudo/Equipamento_Do_Heroi/Slots_De_Equipamento/Acessorio",
	]:
		var equipment_slot := get_node_or_null(slot_path) as Control
		if equipment_slot != null and equipment_slot.get_global_rect().has_point(point):
			return {"kind": &"equipment_slot", "node": equipment_slot}
	var expand_button := get_node_or_null("Conteudo/Meu_Inventario/Titulo/ExpandInventoryButton") as Control
	if expand_button != null and expand_button.get_global_rect().has_point(point):
		return {"kind": &"expand", "node": expand_button}
	for slot_view in _compact_slots:
		var slot := slot_view["root"] as Control
		if slot.get_global_rect().has_point(point):
			return {"kind": &"inventory_slot", "node": slot}
	var crafting := get_node_or_null("Conteudo/Meu_Inventario/Crafting") as Control
	if crafting != null and crafting.get_global_rect().has_point(point):
		return {"kind": &"crafting", "node": crafting}
	return {}

func _target_contains(target: Dictionary, point: Vector2) -> bool:
	if target.has("pressed_rect"):
		var pressed_rect: Rect2 = target["pressed_rect"]
		return pressed_rect.has_point(point)
	var target_node := target.get("node") as Control
	return is_instance_valid(target_node) and target_node.get_global_rect().has_point(point)

func _cancel_pressed_targets() -> void:
	for target_variant in _pressed_targets.values():
		var target: Dictionary = target_variant
		var target_node := target.get("node") as Control
		if is_instance_valid(target_node):
			_press_feedback.call("cancel", target_node)
	_pressed_targets.clear()

func _refresh_selected_hero(hero_id: StringName) -> void:
	var profile := _hero_roster.call("get_profile", hero_id) as HeroProfile
	if profile == null:
		return
	var identity := get_node("Conteudo/Selecao_Do_Heroi/Identidade")
	(identity.get_node("Tigran") as Label).text = profile.display_name.to_upper()
	(identity.get_node("Guerreiro") as Label).text = profile.hero_class.to_upper()
	(identity.get_node("Nivel_1") as Label).text = "NÍVEL %d" % profile.level
	(get_node("Cabecalho/Perfil/NV_12") as Label).text = "NV. %d" % profile.level
	var progress_bar := get_node("Cabecalho/Perfil/Experiencia/Barra_XP") as Control
	var fill := progress_bar.get_node("bar_xp_fill") as Control
	fill.offset_left = 0.0
	fill.offset_right = progress_bar.size.x * clampf(
		float(profile.experience) / float(profile.experience_needed_for_next_level()),
		0.0,
		1.0
	)
	var hero_sprite := get_node("Conteudo/Equipamento_Do_Heroi/Oficina/placeholder_tigran") as TextureRect
	hero_sprite.texture = load("res://equipment_ui_assets/equipment_screen/equipment/portraits/placeholder_%s.svg" % String(hero_id)) as Texture2D
	for portrait_id in HERO_IDS:
		var portrait := get_node("Conteudo/Selecao_Do_Heroi/%s" % PORTRAIT_NAMES[portrait_id]) as Control
		var hero := _hero_roster.call("get_profile", portrait_id) as HeroProfile
		var unlocked := hero != null and hero.is_unlocked
		var frame: TextureRect
		var portrait_texture: TextureRect
		var lock_icon := portrait.get_node_or_null("heroes_lock") as TextureRect
		for child in portrait.get_children():
			if child is TextureRect and String(child.name).begins_with("heroes_portrait_"):
				frame = child as TextureRect
			elif child is TextureRect and String(child.name).begins_with("placeholder_"):
				portrait_texture = child as TextureRect
		if frame != null:
			if not unlocked:
				frame.texture = LOCKED_PORTRAIT_TEXTURE
			elif portrait_id == hero_id:
				frame.texture = SELECTED_PORTRAIT_TEXTURE
			else:
				frame.texture = AVAILABLE_PORTRAIT_TEXTURE
		if lock_icon != null:
			lock_icon.visible = not unlocked
		if portrait_texture != null:
			portrait_texture.modulate = Color.WHITE if unlocked else Color(1.0, 1.0, 1.0, 0.45)

func _refresh_currency(balance: int) -> void:
	var label := get_node_or_null("Cabecalho/Recursos/Moedas/12_450") as Label
	if label != null:
		label.text = str(_reward_manager.call("format_currency", balance))

func _build_compact_slots() -> void:
	var grid := get_node("Conteudo/Meu_Inventario/Grade_De_Inventario") as Control
	for slot_variant in grid.get_children():
		var slot := slot_variant as Control
		_compact_slots.append(_create_slot_view(slot, true))

func _create_slot_view(slot: Control, compact: bool) -> Dictionary:
	for child in slot.get_children():
		child.visible = false
	var slot_size := slot.size
	if slot_size.x <= 0.0 or slot_size.y <= 0.0:
		slot_size = Vector2(308.0 if compact else 215.0, 156.0 if compact else 161.0)
	var background := TextureRect.new()
	background.name = "InventorySlotBackground"
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	slot.add_child(background)
	var empty_marker := TextureRect.new()
	empty_marker.name = "EmptySlotMarker"
	empty_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	empty_marker.texture = SOCKET_TEXTURE
	empty_marker.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	empty_marker.position = Vector2((slot_size.x - 34.0) * 0.5, 39.0 if compact else 65.0)
	empty_marker.size = Vector2(34.0, 27.0)
	slot.add_child(empty_marker)
	var empty_label := Label.new()
	empty_label.name = "EmptySlotLabel"
	empty_label.text = "Vazio"
	empty_label.position = Vector2(8.0, slot_size.y - 50.0)
	empty_label.size = Vector2(slot_size.x - 16.0, 34.0)
	empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	empty_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	empty_label.add_theme_font_override("font", NUNITO_BOLD)
	empty_label.add_theme_font_size_override("font_size", 20)
	empty_label.add_theme_color_override("font_color", Color(0.74, 0.63, 0.76, 1.0))
	empty_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(empty_label)
	var icon_size := 64.0
	var icon_frame := Panel.new()
	icon_frame.name = "ReservedItemIcon"
	icon_frame.position = Vector2((slot_size.x - icon_size) * 0.5, 8.0)
	icon_frame.size = Vector2(icon_size, icon_size)
	icon_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame_style := StyleBoxFlat.new()
	frame_style.bg_color = Color(0.16, 0.12, 0.2, 1.0)
	frame_style.border_color = Color(0.62, 0.47, 0.62, 1.0)
	frame_style.set_border_width_all(2)
	frame_style.set_corner_radius_all(8)
	icon_frame.add_theme_stylebox_override("panel", frame_style)
	slot.add_child(icon_frame)
	var icon_texture := TextureRect.new()
	icon_texture.name = "ItemIcon"
	icon_texture.position = Vector2(5.0, 5.0)
	icon_texture.size = Vector2(54.0, 54.0)
	icon_texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_texture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_texture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_frame.add_child(icon_texture)
	var item_name := Label.new()
	item_name.name = "ItemName"
	item_name.position = Vector2(7.0, 77.0)
	item_name.size = Vector2(slot_size.x - 14.0, slot_size.y - 82.0)
	item_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	item_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	item_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item_name.clip_text = true
	item_name.add_theme_font_override("font", NUNITO_BOLD)
	item_name.add_theme_font_size_override("font_size", 23 if compact else 20)
	item_name.add_theme_color_override("font_color", Color(0.97, 0.9, 0.94, 1.0))
	item_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(item_name)
	var quantity_chip := TextureRect.new()
	quantity_chip.name = "QuantityChip"
	quantity_chip.texture = QUANTITY_TEXTURE
	quantity_chip.position = Vector2(slot_size.x - (70.0 if compact else 61.0), 7.0)
	quantity_chip.size = Vector2(64.0 if compact else 56.0, 35.0)
	quantity_chip.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	quantity_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(quantity_chip)
	var quantity_label := Label.new()
	quantity_label.name = "ItemQuantity"
	quantity_label.text = "×0"
	quantity_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	quantity_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	quantity_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	quantity_label.add_theme_font_override("font", NUNITO_EXTRABOLD)
	quantity_label.add_theme_font_size_override("font_size", 21)
	quantity_label.add_theme_color_override("font_color", Color(1.0, 0.87, 0.67, 1.0))
	quantity_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quantity_chip.add_child(quantity_label)
	var lock_icon := TextureRect.new()
	lock_icon.name = "ItemLockIcon"
	lock_icon.texture = LOCK_TEXTURE
	lock_icon.position = Vector2(7.0, 7.0)
	lock_icon.size = Vector2(25.0, 25.0)
	lock_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	lock_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(lock_icon)
	return {
		"root": slot,
		"background": background,
		"empty_marker": empty_marker,
		"empty_label": empty_label,
		"icon_frame": icon_frame,
		"item_name": item_name,
		"quantity_chip": quantity_chip,
		"quantity_label": quantity_label,
		"lock_icon": lock_icon,
		"compact": compact,
		"item_id": &"",
	}

func _refresh_inventory() -> void:
	if _reward_manager == null:
		return
	var entries := _get_display_entries()
	for index in range(_compact_slots.size()):
		var entry: Dictionary = entries[index] if index < entries.size() else {}
		_render_slot(_compact_slots[index], entry)

func _get_display_entries() -> Array[Dictionary]:
	if _demo_enabled:
		return InventoryDemoDataScript.get_entries()
	var entries: Array[Dictionary] = []
	var inventory: Dictionary = _reward_manager.call("get_inventory")
	for item_id in ItemCatalogScript.get_item_ids():
		var quantity := int(inventory.get(item_id, 0))
		if quantity <= 0:
			continue
		var item := ItemCatalogScript.get_item(item_id) as ItemDefinition
		entries.append({
			"item_id": item_id,
			"display_name": item.display_name if item != null else String(item_id),
			"quantity": quantity,
			"is_locked": bool(_reward_manager.call("is_item_locked", item_id)),
			"is_demo_data": false,
		})
	return entries

func _render_slot(slot_view: Dictionary, entry: Dictionary) -> void:
	var item_id := StringName(entry.get("item_id", &""))
	var quantity := int(entry.get("quantity", 0))
	var occupied := item_id != &"" and quantity > 0
	var compact := bool(slot_view["compact"])
	slot_view["item_id"] = item_id if occupied else &""
	(slot_view["background"] as TextureRect).texture = OCCUPIED_SLOT_TEXTURE if occupied else EMPTY_SLOT_TEXTURE
	(slot_view["empty_marker"] as Control).visible = not occupied
	(slot_view["empty_label"] as Control).visible = not occupied and compact
	(slot_view["icon_frame"] as Control).visible = occupied
	(slot_view["quantity_chip"] as Control).visible = occupied
	(slot_view["lock_icon"] as Control).visible = occupied and bool(entry.get("is_locked", false))
	var name_label := slot_view["item_name"] as Label
	name_label.visible = occupied
	var quantity_label := slot_view["quantity_label"] as Label
	quantity_label.text = "×%d" % quantity
	if not occupied:
		name_label.text = ""
		return
	name_label.text = str(entry.get("display_name", String(item_id)))

func _create_expand_button() -> void:
	var title := get_node("Conteudo/Meu_Inventario/Titulo") as Control
	var button := Button.new()
	button.name = "ExpandInventoryButton"
	button.text = "VER TUDO"
	button.position = Vector2(796.0, -5.0)
	button.size = Vector2(160.0, 46.0)
	button.custom_minimum_size = button.size
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_override("font", NUNITO_BOLD)
	button.add_theme_font_size_override("font_size", 22)
	button.add_theme_color_override("font_color", Color(1.0, 0.88, 0.68, 1.0))
	button.add_theme_color_override("font_hover_color", Color(1.0, 0.94, 0.82, 1.0))
	button.add_theme_stylebox_override("normal", _expand_button_style(Color(0.22, 0.16, 0.29, 0.96)))
	button.add_theme_stylebox_override("hover", _expand_button_style(Color(0.32, 0.22, 0.37, 1.0)))
	button.add_theme_stylebox_override("pressed", _expand_button_style(Color(0.16, 0.12, 0.22, 1.0)))
	button.pressed.connect(open_expanded_inventory)
	title.add_child(button)

func _create_demo_badge() -> void:
	if not _demo_enabled:
		return
	var badge := Label.new()
	badge.name = "DemoInventoryBadge"
	badge.text = "DADOS DE TESTE"
	badge.position = Vector2(510.0, 3.0)
	badge.size = Vector2(260.0, 46.0)
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.add_theme_font_override("font", NUNITO_BOLD)
	badge.add_theme_font_size_override("font_size", 20)
	badge.add_theme_color_override("font_color", Color(1.0, 0.78, 0.45, 1.0))
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_node("Conteudo/Meu_Inventario/Titulo").add_child(badge)

func _expand_button_style(fill: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = Color(0.75, 0.57, 0.39, 1.0)
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.content_margin_left = 10.0
	style.content_margin_right = 10.0
	return style

func _on_inventory_changed(_item_id: StringName, _quantity: int) -> void:
	_refresh_inventory()

func _on_item_lock_changed(_item_id: StringName, _is_locked: bool) -> void:
	_refresh_inventory()
