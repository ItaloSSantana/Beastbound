extends Control

const ItemCatalogScript = preload("res://scripts/rewards/item_catalog.gd")
const InventoryDemoDataScript = preload("res://scripts/ui/inventory_demo_data.gd")
const NUNITO_BOLD = preload("res://fonts/typography_test/Nunito-Bold.ttf")
const NUNITO_EXTRABOLD = preload("res://fonts/typography_test/Nunito-ExtraBold.ttf")
const EMPTY_SLOT_TEXTURE = preload("res://equipment_ui_assets/inventory_slots/slot_empty.svg")
const OCCUPIED_SLOT_TEXTURE = preload("res://equipment_ui_assets/inventory_slots/slot_occupied.svg")
const SELECTED_SLOT_TEXTURE = preload("res://equipment_ui_assets/inventory_slots/slot_selected.svg")
const SOCKET_TEXTURE = preload("res://equipment_ui_assets/equipment/slot_socket.svg")
const QUANTITY_TEXTURE = preload("res://equipment_ui_assets/inventory/quantity_chip.svg")
const LOCK_TEXTURE = preload("res://equipment_ui_assets/icons/heroes_lock.svg")
const EQUIPMENT_SCENE_PATH := "res://Equipment.tscn"

var _reward_manager: Node
var _press_feedback: Node
var _demo_enabled := false
var _slot_views: Array[Dictionary] = []
var _slot_item_ids: Array[StringName] = []
var _selected_item_id: StringName = &""
var _pending_discard_id: StringName = &""
var _confirmation_layer: CanvasLayer
var _pressed_targets: Dictionary = {}

func _ready() -> void:
	_reward_manager = get_node("/root/RewardManager")
	_press_feedback = get_node("PressFeedback")
	_demo_enabled = InventoryDemoDataScript.is_enabled()
	get_tree().root.focus_exited.connect(_cancel_pressed_targets)
	tree_exiting.connect(_cancel_pressed_targets)
	_disable_background_input()
	_build_expanded_slots()
	_reward_manager.inventory_changed.connect(_on_inventory_changed)
	_reward_manager.item_lock_changed.connect(_on_item_lock_changed)
	_refresh_inventory()

func _input(event: InputEvent) -> void:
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
		&"close":
			close_expanded_inventory()
		&"slot":
			select_item(StringName(target.get("item_id", &"")))
		&"equip":
			pass
		&"discard":
			request_discard(_selected_item_id)
		&"lock":
			toggle_selected_item_lock()
		&"details":
			pass
		&"category":
			pass

func close_expanded_inventory() -> void:
	get_tree().change_scene_to_file(EQUIPMENT_SCENE_PATH)

func select_item(item_id: StringName) -> bool:
	if _get_display_entry(item_id).is_empty():
		return false
	_selected_item_id = item_id
	_refresh_inventory()
	return true

func toggle_selected_item_lock() -> bool:
	if _selected_item_id == &"" or _is_demo_item(_selected_item_id):
		return false
	var changed: bool = _reward_manager.call("toggle_item_lock", _selected_item_id)
	_refresh_inventory()
	return changed

func request_discard(item_id: StringName) -> bool:
	if item_id == &"" or item_id != _selected_item_id:
		return false
	if _is_demo_item(item_id):
		return false
	if int(_reward_manager.call("get_item_quantity", item_id)) <= 0:
		return false
	if bool(_reward_manager.call("is_item_locked", item_id)):
		_refresh_selected_item()
		return false
	_pending_discard_id = item_id
	_show_discard_confirmation(item_id)
	return true

func confirm_pending_discard() -> bool:
	var item_id := _pending_discard_id
	_pending_discard_id = &""
	_close_discard_confirmation()
	if item_id == &"" or _is_demo_item(item_id) or bool(_reward_manager.call("is_item_locked", item_id)):
		_refresh_inventory()
		return false
	var discarded: bool = _reward_manager.call("discard_item", item_id, 1)
	if int(_reward_manager.call("get_item_quantity", item_id)) <= 0:
		_selected_item_id = &""
	_refresh_inventory()
	return discarded

func cancel_pending_discard() -> void:
	_pending_discard_id = &""
	_close_discard_confirmation()

func _target_at(point: Vector2) -> Dictionary:
	if is_instance_valid(_confirmation_layer):
		return {}
	var close_button := get_node("Sobreposicao/Painel_Inventario/Cabecalho_Inventario/Fechar") as Control
	if close_button.get_global_rect().has_point(point):
		return {"kind": &"close", "node": close_button}
	for category_name in [&"Todos", &"Materiais", &"Equipamentos"]:
		var category := get_node("Sobreposicao/Painel_Inventario/Categorias/%s" % String(category_name)) as Control
		if category.get_global_rect().has_point(point):
			return {"kind": &"category", "category_id": category_name, "node": category}
	for index in range(_slot_views.size()):
		var slot := _slot_views[index]["root"] as Control
		if slot.get_global_rect().has_point(point) and _slot_item_ids[index] != &"":
			return {"kind": &"slot", "item_id": _slot_item_ids[index], "node": slot}
	var action_paths := {
		&"equip": "Sobreposicao/Painel_Inventario/Acoes_Do_Item/Equipar",
		&"discard": "Sobreposicao/Painel_Inventario/Acoes_Do_Item/Descartar",
		&"lock": "Sobreposicao/Painel_Inventario/Acoes_Do_Item/Bloquear",
		&"details": "Sobreposicao/Painel_Inventario/Acoes_Do_Item/Detalhes",
	}
	for kind_variant in action_paths:
		var action := get_node(action_paths[kind_variant]) as Control
		if action.visible and action.get_global_rect().has_point(point):
			return {"kind": kind_variant, "node": action}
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

func _build_expanded_slots() -> void:
	var grid := get_node("Sobreposicao/Painel_Inventario/Grade_De_Itens") as Control
	for slot_variant in grid.get_children():
		_slot_views.append(_create_slot_view(slot_variant as Control))
		_slot_item_ids.append(&"")

func _create_slot_view(slot: Control) -> Dictionary:
	for child in slot.get_children():
		child.visible = false
	var background := TextureRect.new()
	background.name = "InventorySlotBackground"
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	slot.add_child(background)
	var socket := TextureRect.new()
	socket.name = "EmptySlotMarker"
	socket.texture = SOCKET_TEXTURE
	socket.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	socket.position = Vector2(90.5, 66.5)
	socket.size = Vector2(34.0, 27.0)
	socket.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(socket)
	var icon_frame := Panel.new()
	icon_frame.name = "ReservedItemIcon"
	icon_frame.position = Vector2(75.5, 8.0)
	icon_frame.size = Vector2(64.0, 64.0)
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
	item_name.position = Vector2(7.0, 72.0)
	item_name.size = Vector2(201.0, slot.size.y - 73.0)
	item_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	item_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	item_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item_name.clip_text = true
	item_name.add_theme_font_override("font", NUNITO_BOLD)
	item_name.add_theme_font_size_override("font_size", 21)
	item_name.add_theme_color_override("font_color", Color(0.97, 0.9, 0.94, 1.0))
	item_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(item_name)
	var quantity_chip := TextureRect.new()
	quantity_chip.name = "QuantityChip"
	quantity_chip.texture = QUANTITY_TEXTURE
	quantity_chip.position = Vector2(153.0, 8.0)
	quantity_chip.size = Vector2(56.0, 35.0)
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
	quantity_label.add_theme_font_size_override("font_size", 20)
	quantity_label.add_theme_color_override("font_color", Color(1.0, 0.87, 0.67, 1.0))
	quantity_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quantity_chip.add_child(quantity_label)
	var lock_icon := TextureRect.new()
	lock_icon.name = "ItemLockIcon"
	lock_icon.texture = LOCK_TEXTURE
	lock_icon.position = Vector2(6.0, 6.0)
	lock_icon.size = Vector2(25.0, 25.0)
	lock_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	lock_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(lock_icon)
	return {
		"root": slot,
		"background": background,
		"empty_marker": socket,
		"icon_frame": icon_frame,
		"item_name": item_name,
		"quantity_chip": quantity_chip,
		"quantity_label": quantity_label,
		"lock_icon": lock_icon,
	}

func _refresh_inventory() -> void:
	var entries := _get_display_entries()
	var occupied_ids: Array[StringName] = []
	for entry_variant in entries:
		var entry: Dictionary = entry_variant
		occupied_ids.append(StringName(entry.get("item_id", &"")))
	if _selected_item_id != &"" and _get_display_entry(_selected_item_id).is_empty():
		_selected_item_id = &""
	for index in range(_slot_views.size()):
		var item_id := occupied_ids[index] if index < occupied_ids.size() else &""
		_slot_item_ids[index] = item_id
		_render_slot(_slot_views[index], _get_display_entry(item_id))
	var used_slots := entries.size() if _demo_enabled else int(_reward_manager.call("get_inventory_used_slots"))
	var capacity: int = _reward_manager.call("get_inventory_capacity")
	(get_node("Sobreposicao/Painel_Inventario/Cabecalho_Inventario/Capacidade/2_40") as Label).text = "%d / %d" % [used_slots, capacity]
	_refresh_selected_item()


func _get_display_entries() -> Array[Dictionary]:
	if _demo_enabled:
		return InventoryDemoDataScript.get_entries()
	var entries: Array[Dictionary] = []
	for item_id in ItemCatalogScript.get_item_ids():
		var quantity := int(_reward_manager.call("get_item_quantity", item_id))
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

func _get_display_entry(item_id: StringName) -> Dictionary:
	if item_id == &"":
		return {}
	if _demo_enabled:
		return InventoryDemoDataScript.get_entry(item_id)
	var quantity := int(_reward_manager.call("get_item_quantity", item_id))
	if quantity <= 0:
		return {}
	var item := ItemCatalogScript.get_item(item_id) as ItemDefinition
	if item == null:
		return {}
	return {
		"item_id": item_id,
		"display_name": item.display_name,
		"quantity": quantity,
		"is_locked": bool(_reward_manager.call("is_item_locked", item_id)),
		"is_demo_data": false,
	}

func _is_demo_item(item_id: StringName) -> bool:
	return _demo_enabled and InventoryDemoDataScript.has_entry(item_id)

func _render_slot(slot_view: Dictionary, entry: Dictionary) -> void:
	var item_id := StringName(entry.get("item_id", &""))
	var quantity := int(entry.get("quantity", 0))
	var occupied := item_id != &"" and quantity > 0
	var selected := occupied and item_id == _selected_item_id
	(slot_view["background"] as TextureRect).texture = SELECTED_SLOT_TEXTURE if selected else OCCUPIED_SLOT_TEXTURE if occupied else EMPTY_SLOT_TEXTURE
	(slot_view["empty_marker"] as Control).visible = not occupied
	(slot_view["icon_frame"] as Control).visible = occupied
	(slot_view["item_name"] as Control).visible = occupied
	(slot_view["quantity_chip"] as Control).visible = occupied
	(slot_view["lock_icon"] as Control).visible = occupied and bool(entry.get("is_locked", false))
	var quantity_label := slot_view["quantity_label"] as Label
	quantity_label.text = "×%d" % quantity
	if not occupied:
		(slot_view["item_name"] as Label).text = ""
		(slot_view["item_name"] as Label).add_theme_font_size_override("font_size", 21)
		return
	var item_name := str(entry.get("display_name", String(item_id)))
	(slot_view["item_name"] as Label).text = item_name
	(slot_view["item_name"] as Label).add_theme_font_size_override(
		"font_size",
		18 if item_name.length() > 36 else 20 if item_name.length() > 26 else 21
	)

func _refresh_selected_item() -> void:
	var panel := get_node("Sobreposicao/Painel_Inventario/Item_Selecionado") as Control
	var selected_heading := panel.get_node("Item_selecionado") as Label
	var selected_name := panel.get_node("Gelatina_de_Slime") as Label
	var quantity_panel := panel.get_node("Quantidade_Selecionada") as Control
	var actions := get_node("Sobreposicao/Painel_Inventario/Acoes_Do_Item") as Control
	if _selected_item_id == &"":
		selected_heading.text = "DADOS DE TESTE" if _demo_enabled else "INVENTÁRIO"
		selected_name.text = "Selecione um item"
		quantity_panel.visible = false
		actions.visible = false
		return
	var entry := _get_display_entry(_selected_item_id)
	var quantity := int(entry.get("quantity", 0))
	var demo_item := _is_demo_item(_selected_item_id)
	var locked := not demo_item and bool(_reward_manager.call("is_item_locked", _selected_item_id))
	selected_heading.text = "ITEM DE TESTE" if demo_item else "ITEM BLOQUEADO" if locked else "ITEM SELECIONADO"
	selected_name.text = str(entry.get("display_name", String(_selected_item_id)))
	quantity_panel.visible = true
	(quantity_panel.get_node("2") as Label).text = str(quantity)
	(quantity_panel.get_node("unidades") as Label).text = "unidade" if quantity == 1 else "unidades"
	actions.visible = true
	(actions.get_node("Descartar/Descartar") as Label).text = "PROTEGIDO" if locked else "DESCARTAR"
	(actions.get_node("Bloquear/Bloquear") as Label).text = "DESBLOQUEAR" if locked else "BLOQUEAR"

func _show_discard_confirmation(item_id: StringName) -> void:
	_close_discard_confirmation()
	var item := ItemCatalogScript.get_item(item_id) as ItemDefinition
	var quantity := int(_reward_manager.call("get_item_quantity", item_id))
	var item_name := item.display_name if item != null else String(item_id)
	_confirmation_layer = CanvasLayer.new()
	_confirmation_layer.name = "DiscardConfirmation"
	_confirmation_layer.layer = 30
	add_child(_confirmation_layer)
	var scrim := ColorRect.new()
	scrim.color = Color(0.04, 0.025, 0.07, 0.82)
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_confirmation_layer.add_child(scrim)
	var dialog := PanelContainer.new()
	dialog.name = "Dialog"
	dialog.custom_minimum_size = Vector2(800.0, 360.0)
	dialog.size = dialog.custom_minimum_size
	dialog.position = (get_viewport_rect().size - dialog.size) * 0.5
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.17, 0.12, 0.23, 0.99)
	panel_style.border_color = Color(0.84, 0.64, 0.39, 1.0)
	panel_style.set_border_width_all(3)
	panel_style.set_corner_radius_all(22)
	panel_style.content_margin_left = 28.0
	panel_style.content_margin_right = 28.0
	panel_style.content_margin_top = 22.0
	panel_style.content_margin_bottom = 22.0
	dialog.add_theme_stylebox_override("panel", panel_style)
	_confirmation_layer.add_child(dialog)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 18)
	dialog.add_child(content)
	var heading := Label.new()
	heading.text = "CONFIRMAR DESCARTE"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_override("font", NUNITO_EXTRABOLD)
	heading.add_theme_font_size_override("font_size", 31)
	heading.add_theme_color_override("font_color", Color(1.0, 0.87, 0.67, 1.0))
	content.add_child(heading)
	var message := Label.new()
	message.text = "Descartar 1 unidade de %s?\nRestarão %d unidade(s)." % [item_name, maxi(0, quantity - 1)]
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.add_theme_font_override("font", NUNITO_BOLD)
	message.add_theme_font_size_override("font_size", 25)
	message.add_theme_color_override("font_color", Color(0.95, 0.89, 0.94, 1.0))
	content.add_child(message)
	var button_row := HBoxContainer.new()
	button_row.alignment = BoxContainer.ALIGNMENT_CENTER
	button_row.add_theme_constant_override("separation", 20)
	content.add_child(button_row)
	var cancel_button := _make_confirmation_button("CANCELAR", false)
	cancel_button.pressed.connect(cancel_pending_discard)
	button_row.add_child(cancel_button)
	var discard_button := _make_confirmation_button("DESCARTAR 1", true)
	discard_button.pressed.connect(confirm_pending_discard)
	button_row.add_child(discard_button)

func _make_confirmation_button(label_text: String, primary: bool) -> Button:
	var button := Button.new()
	button.text = label_text
	button.custom_minimum_size = Vector2(310.0, 72.0)
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_override("font", NUNITO_EXTRABOLD)
	button.add_theme_font_size_override("font_size", 22)
	button.add_theme_color_override("font_color", Color(0.22, 0.14, 0.25, 1.0) if primary else Color(0.96, 0.88, 0.93, 1.0))
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.92, 0.69, 0.4, 1.0) if primary else Color(0.28, 0.21, 0.34, 1.0)
	style.border_color = Color(0.95, 0.77, 0.49, 1.0) if primary else Color(0.58, 0.43, 0.62, 1.0)
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	button.add_theme_stylebox_override("normal", style)
	button.add_theme_stylebox_override("hover", style)
	button.add_theme_stylebox_override("pressed", style)
	return button

func _close_discard_confirmation() -> void:
	if is_instance_valid(_confirmation_layer):
		_confirmation_layer.queue_free()
	_confirmation_layer = null

func _disable_background_input() -> void:
	var background := get_node_or_null("Equipamentos_Ao_Fundo") as Control
	if background == null:
		return
	background.set("interactive", false)
	background.set_process_input(false)
	background.set_process_unhandled_input(false)
	var navigation := background.get_node_or_null("Navegacao_Telas")
	if navigation != null:
		navigation.set_process_input(false)
		navigation.set_process_unhandled_input(false)

func _on_inventory_changed(_item_id: StringName, _quantity: int) -> void:
	_refresh_inventory()

func _on_item_lock_changed(_item_id: StringName, _is_locked: bool) -> void:
	_refresh_inventory()
