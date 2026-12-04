extends Node

const PRESS_SCALE := Vector2(0.96, 0.96)
const CLICK_DRAG_DEADZONE := 16.0
const CARD_WIDTH := 221.4
const CARD_HEIGHT := 186.3
const CARD_STEP_X := 234.9
const CARD_STEP_Y := 199.8
const GRID_WIDTH := 950.4
const CHECKBOX_EMPTY_TEXTURE := preload("res://inventory_ui/Components/beastbound/inventory/checkbox_empty.svg")
const CHECKBOX_MARKED_TEXTURE := preload("res://inventory_ui/Components/beastbound/inventory/checkbox_marked.svg")
const LOCK_TEXTURE := preload("res://inventory_ui/Components/beastbound/icons/heroes_lock.svg")
const SLOT_OCCUPIED_TEXTURE := preload("res://inventory_ui/Components/beastbound/inventory/slot_occupied.svg")
const SLOT_SELECTED_TEXTURE := preload("res://inventory_ui/Components/beastbound/inventory_slots/slot_selected.svg")
const CATEGORY_SELECTED_TEXTURE := preload("res://inventory_ui/Components/beastbound/inventory/category_current.svg")
const MODAL_PANEL_TEXTURE := preload("res://inventory_ui/Components/beastbound/inventory/panel_expanded.svg")
const MODAL_BUTTON_TEXTURE := preload("res://inventory_ui/Components/beastbound/inventory_actions/button_secondary.svg")
const ItemCatalogScript = preload("res://scripts/rewards/item_catalog.gd")

@onready var _screen: Control = get_parent() as Control
@onready var _press_feedback: Node = get_node("PressFeedback")
@onready var _item_viewport: ScrollContainer = _screen.get_node("Conteudo/ItemViewport") as ScrollContainer
@onready var _item_grid: Control = _item_viewport.get_node("ItemGrid") as Control
@onready var _scroll_track: Control = _screen.get_node("Conteudo/ScrollbarTrack") as Control
@onready var _scroll_thumb: Control = _screen.get_node("Conteudo/ScrollbarThumb") as Control
@onready var _selection_checkbox: TextureRect = _screen.get_node("Conteudo/SelectionCheckbox") as TextureRect
@onready var _selection_label: Label = _screen.get_node("Conteudo/SelectionLabel") as Label
@onready var _panel_title: Label = _screen.get_node("Conteudo/PanelTitle") as Label
@onready var _capacity_count: Label = _screen.get_node("Conteudo/CapacityCount") as Label
@onready var _capacity_text: Label = _screen.get_node("Conteudo/CapacityText") as Label
@onready var _selected_caption: Label = _screen.get_node("Conteudo/SelectedCaption") as Label
@onready var _selected_item_name: Label = _screen.get_node("Conteudo/SelectedItemName") as Label
@onready var _selected_quantity: Label = _screen.get_node("Conteudo/SelectedQuantity") as Label

var _reward_manager: Node
var _card_template: Control
var _font_exo: Font
var _font_nunito: Font
var _targets: Array[Dictionary] = []
var _pressed_by_pointer: Dictionary = {}
var _card_by_item_id: Dictionary = {}
var _inventory_items: Array[Dictionary] = []
var _selected_item_id: StringName = &""
var _selected_item_ids: Dictionary = {}
var _active_filter := "all"
var _multi_select := false
var _refresh_queued := false
var _confirmation_overlay: Control
var _confirmation_panel: Control
var _confirmation_items: Array[Dictionary] = []


func _ready() -> void:
	_reward_manager = get_node("/root/RewardManager")
	_font_exo = load("res://inventory_ui/Components/beastbound/fonts/Exo2.ttf") as Font
	_font_nunito = load("res://inventory_ui/Components/beastbound/fonts/Nunito.ttf") as Font
	_card_template = _item_grid.get_node_or_null("ItemCard01") as Control
	if _card_template == null:
		push_error("A cena de Inventário não contém o cartão visual ItemCard01.")
		return
	_card_template.visible = false
	_card_template.size = Vector2(CARD_WIDTH, CARD_HEIGHT)
	_register_base_targets()
	_connect_reward_signals()
	_refresh_inventory()
	_update_mode_visuals()

	var vertical_bar := _item_viewport.get_v_scroll_bar()
	if not vertical_bar.value_changed.is_connected(_sync_scroll_indicator):
		vertical_bar.value_changed.connect(_sync_scroll_indicator)
	if not _item_viewport.resized.is_connected(_sync_scroll_indicator):
		_item_viewport.resized.connect(_sync_scroll_indicator)
	if not _item_grid.resized.is_connected(_sync_scroll_indicator):
		_item_grid.resized.connect(_sync_scroll_indicator)
	call_deferred("_sync_scroll_indicator")
	get_tree().root.focus_exited.connect(_cancel_presses)
	tree_exiting.connect(_cancel_presses)
	tree_exiting.connect(_close_confirmation_overlay)


func _connect_reward_signals() -> void:
	if not _reward_manager.inventory_changed.is_connected(_on_inventory_changed):
		_reward_manager.inventory_changed.connect(_on_inventory_changed)
	if not _reward_manager.item_lock_changed.is_connected(_on_item_lock_changed):
		_reward_manager.item_lock_changed.connect(_on_item_lock_changed)


func _register_base_targets() -> void:
	_register_named_group(
		"Conteudo/SelectionButton",
		["Conteudo/SelectionButton", "Conteudo/SelectionCheckbox", "Conteudo/SelectionLabel"],
		"selection"
	)
	_register_named_group("Conteudo/CategoryLabel1", ["Conteudo/CategorySelected", "Conteudo/CategoryLabel1"], "filter_all")
	_register_named_group("Conteudo/CategoryLabel2", ["Conteudo/CategoryLabel2"], "filter_materials")
	_register_named_group("Conteudo/CategoryLabel3", ["Conteudo/CategoryLabel3"], "filter_equipment")
	_register_named_group("Conteudo/ActionEquip", ["Conteudo/ActionEquip"], "select_all")
	_register_named_group("Conteudo/ActionDiscard", ["Conteudo/ActionDiscard"], "discard")
	_register_named_group("Conteudo/ActionLock", ["Conteudo/ActionLock"], "lock")
	_register_named_group("Conteudo/ActionDetails", ["Conteudo/ActionDetails"], "details")
	_register_named_group(
		"Conteudo/CraftingButton",
		["Conteudo/CraftingButton", "Conteudo/CraftingIcon", "Conteudo/CraftingLabel"],
		"crafting"
	)


func _register_named_group(hit_path: String, visual_paths: Array[String], kind: String) -> void:
	var hit := _screen.get_node_or_null(hit_path) as Control
	if hit == null:
		return
	var visuals: Array[Control] = []
	for visual_path in visual_paths:
		var visual := _screen.get_node_or_null(visual_path) as Control
		if visual != null:
			visuals.append(visual)
	_register_target(hit, visuals, kind)


func _register_target(hit: Control, visuals: Array[Control], kind: String, data: Dictionary = {}) -> void:
	if hit == null or visuals.is_empty():
		return
	var target := {"hit": hit, "visuals": visuals, "kind": kind}
	target.merge(data, true)
	_targets.append(target)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_handle_pointer("mouse", event.position, event.pressed)
	elif event is InputEventScreenTouch:
		_handle_pointer("touch_%d" % event.index, event.position, event.pressed)
	elif event is InputEventScreenDrag:
		_mark_pointer_as_drag("touch_%d" % event.index, event.position)
	elif event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		_mark_pointer_as_drag("mouse", event.position)


func _handle_pointer(pointer_id: String, point: Vector2, pressed: bool) -> void:
	if pressed:
		if _pressed_by_pointer.has(pointer_id):
			_release_pointer(pointer_id, false)
		var target := _target_at(point)
		if target.is_empty():
			if _confirmation_overlay != null:
				if not _confirmation_panel.get_global_rect().has_point(point):
					cancel_pending_discard()
				var modal_viewport := get_viewport()
				if modal_viewport != null:
					modal_viewport.set_input_as_handled()
			return
		_pressed_by_pointer[pointer_id] = {
			"target": target,
			"origin": point,
			"hit_rect": _visible_hit_rect(target),
			"dragged": false,
		}
		for visual_variant in target["visuals"]:
			var visual := visual_variant as Control
			if is_instance_valid(visual):
				_press_feedback.call("press", visual, pointer_id, PRESS_SCALE)
		if _confirmation_overlay != null:
			var modal_viewport := get_viewport()
			if modal_viewport != null:
				modal_viewport.set_input_as_handled()
		return

	if _pressed_by_pointer.has(pointer_id):
		_release_pointer(pointer_id, true, point)
		if _confirmation_overlay != null:
			var modal_viewport := get_viewport()
			if modal_viewport != null:
				modal_viewport.set_input_as_handled()


func _mark_pointer_as_drag(pointer_id: String, point: Vector2) -> void:
	if not _pressed_by_pointer.has(pointer_id):
		return
	var pointer_state: Dictionary = _pressed_by_pointer[pointer_id]
	if pointer_state["dragged"]:
		return
	if Vector2(pointer_state["origin"]).distance_to(point) < CLICK_DRAG_DEADZONE:
		return
	pointer_state["dragged"] = true
	_pressed_by_pointer[pointer_id] = pointer_state


func _release_pointer(pointer_id: String, activate: bool, point: Vector2 = Vector2.ZERO) -> void:
	var pointer_state: Dictionary = _pressed_by_pointer[pointer_id]
	_pressed_by_pointer.erase(pointer_id)
	var target: Dictionary = pointer_state["target"]
	for visual_variant in target["visuals"]:
		var visual := visual_variant as Control
		if not is_instance_valid(visual):
			continue
		if activate:
			_press_feedback.call("release", visual, pointer_id)
		else:
			_press_feedback.call("cancel", visual)
	if not activate or pointer_state["dragged"]:
		return
	var pressed_rect: Rect2 = pointer_state["hit_rect"]
	if not pressed_rect.has_point(point):
		return
	_activate_target(target)


func _target_at(point: Vector2) -> Dictionary:
	for index in range(_targets.size() - 1, -1, -1):
		var target: Dictionary = _targets[index]
		var hit := target["hit"] as Control
		if not is_instance_valid(hit) or not hit.visible:
			continue
		if String(target.get("kind", "")) == "select_all" and not _multi_select:
			continue
		if _visible_hit_rect(target).has_point(point):
			return target
	return {}


func _visible_hit_rect(target: Dictionary) -> Rect2:
	var hit := target["hit"] as Control
	var rect := hit.get_global_rect()
	if String(target.get("kind", "")).begins_with("item"):
		rect = rect.intersection(_item_viewport.get_global_rect())
	return rect.intersection(Rect2(Vector2.ZERO, _screen.get_viewport_rect().size))


func _activate_target(target: Dictionary) -> void:
	match String(target.get("kind", "")):
		"item":
			select_item(StringName(target.get("item_id", &"")))
		"selection":
			toggle_multi_select()
		"filter_all":
			set_filter("all")
		"filter_materials":
			set_filter("materials")
		"filter_equipment":
			set_filter("equipment")
		"select_all":
			if _multi_select:
				select_all_visible()
		"discard":
			request_discard_selected()
		"lock":
			if _multi_select:
				toggle_multi_select()
			else:
				toggle_selected_lock()
		"details", "crafting":
			pass
		"modal_cancel":
			cancel_pending_discard()
		"modal_confirm":
			confirm_pending_discard()


func _on_inventory_changed(_item_id: StringName, _quantity: int) -> void:
	_queue_refresh()


func _on_item_lock_changed(_item_id: StringName, _is_locked: bool) -> void:
	_queue_refresh()


func _queue_refresh() -> void:
	if _refresh_queued:
		return
	_refresh_queued = true
	call_deferred("_run_queued_refresh")


func _run_queued_refresh() -> void:
	_refresh_queued = false
	if is_inside_tree():
		_refresh_inventory()


func _refresh_inventory() -> void:
	var previous_scroll := _item_viewport.scroll_vertical
	_inventory_items.clear()
	var inventory: Dictionary = _reward_manager.call("get_inventory")
	for item_variant in inventory.keys():
		var item_id := StringName(item_variant)
		var quantity := int(inventory[item_variant])
		if quantity <= 0:
			continue
		var definition := ItemCatalogScript.get_item(item_id) as ItemDefinition
		if definition == null:
			continue
		_inventory_items.append({"id": item_id, "quantity": quantity, "definition": definition})
	_inventory_items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return String(a["definition"].display_name).naturalnocasecmp_to(String(b["definition"].display_name)) < 0
	)

	var available_ids: Dictionary = {}
	for item in _inventory_items:
		available_ids[item["id"]] = true
	for item_id_variant in _selected_item_ids.keys():
		if not available_ids.has(StringName(item_id_variant)):
			_selected_item_ids.erase(item_id_variant)
	if not available_ids.has(_selected_item_id):
		_selected_item_id = &""

	_capacity_count.text = "%d / %d" % [int(_reward_manager.call("get_inventory_used_slots")), int(_reward_manager.call("get_inventory_capacity"))]
	_capacity_text.text = "espaços ocupados"
	_rebuild_cards()
	_update_mode_visuals()
	_refresh_selected_details()
	call_deferred("_restore_scroll_position", previous_scroll)
	call_deferred("_sync_scroll_indicator")


func _rebuild_cards() -> void:
	for target_index in range(_targets.size() - 1, -1, -1):
		if String(_targets[target_index].get("kind", "")) == "item":
			_targets.remove_at(target_index)
	for child in _item_grid.get_children():
		if child != _card_template:
			_item_grid.remove_child(child)
			child.queue_free()
	_card_by_item_id.clear()
	_card_template.visible = false

	var visible_items: Array[Dictionary] = []
	for item in _inventory_items:
		if _active_filter == "all" or String(item["definition"].category) == _active_filter:
			visible_items.append(item)

	for index in range(visible_items.size()):
		var item: Dictionary = visible_items[index]
		var card: Control
		if index == 0:
			card = _card_template
		else:
			card = _card_template.duplicate() as Control
			_item_grid.add_child(card)
		card.visible = true
		card.name = "ItemCard_%s" % String(item["id"])
		card.position = Vector2(float(index % 4) * CARD_STEP_X, float(index / 4) * CARD_STEP_Y)
		card.size = Vector2(CARD_WIDTH, CARD_HEIGHT)
		card.set_meta("item_id", item["id"])
		var definition: ItemDefinition = item["definition"]
		var icon := card.get_node("Icon") as TextureRect
		icon.texture = load(definition.icon_path) as Texture2D
		(card.get_node("Name") as Label).text = definition.display_name
		(card.get_node("Quantity") as Label).text = "×%d" % int(item["quantity"])
		var slot := card.get_node("Slot") as TextureRect
		slot.texture = SLOT_SELECTED_TEXTURE if item["id"] == _selected_item_id else SLOT_OCCUPIED_TEXTURE
		_add_card_state_icons(card, item["id"])
		_card_by_item_id[item["id"]] = card
		_register_target(card, [card], "item", {"item_id": item["id"]})

	var rows := ceili(float(visible_items.size()) / 4.0)
	var desired_height := maxf(_item_viewport.size.y, float(rows) * CARD_STEP_Y + (CARD_HEIGHT - 13.5 if rows > 0 else 0.0))
	_item_grid.custom_minimum_size = Vector2(GRID_WIDTH, desired_height)
	_item_grid.size = _item_grid.custom_minimum_size
	if visible_items.is_empty():
		var empty_label := Label.new()
		empty_label.name = "EmptyState"
		empty_label.position = Vector2(24.0, 36.0)
		empty_label.size = Vector2(GRID_WIDTH - 48.0, 70.0)
		empty_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		empty_label.text = "Nenhum item nesta categoria."
		empty_label.add_theme_font_override("font", _font_nunito)
		empty_label.add_theme_font_size_override("font_size", 30)
		empty_label.add_theme_color_override("font_color", Color(0.8078, 0.7216, 0.8392, 1.0))
		_item_grid.add_child(empty_label)


func _add_card_state_icons(card: Control, item_id: StringName) -> void:
	var stale_checkbox := card.get_node_or_null("MultiCheckbox")
	if stale_checkbox != null:
		card.remove_child(stale_checkbox)
		stale_checkbox.queue_free()
	var stale_lock := card.get_node_or_null("LockIndicator")
	if stale_lock != null:
		card.remove_child(stale_lock)
		stale_lock.queue_free()
	var is_locked := bool(_reward_manager.call("is_item_locked", item_id))
	if _multi_select:
		var checkbox := TextureRect.new()
		checkbox.name = "MultiCheckbox"
		checkbox.position = Vector2(174.0, 9.0)
		checkbox.size = Vector2(38.0, 38.0)
		checkbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		checkbox.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		checkbox.texture = LOCK_TEXTURE if is_locked else (CHECKBOX_MARKED_TEXTURE if _selected_item_ids.has(item_id) else CHECKBOX_EMPTY_TEXTURE)
		card.add_child(checkbox)
	elif is_locked:
		var lock_icon := TextureRect.new()
		lock_icon.name = "LockIndicator"
		lock_icon.position = Vector2(177.0, 9.0)
		lock_icon.size = Vector2(32.0, 32.0)
		lock_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lock_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		lock_icon.texture = LOCK_TEXTURE
		card.add_child(lock_icon)


func _restore_scroll_position(previous_scroll: int) -> void:
	if not is_instance_valid(_item_viewport):
		return
	var max_scroll := maxi(0, int(_item_grid.size.y - _item_viewport.size.y))
	_item_viewport.scroll_vertical = mini(previous_scroll, max_scroll)


func set_filter(filter_id: String) -> void:
	if not ["all", "materials", "equipment"].has(filter_id):
		return
	_active_filter = filter_id
	_item_viewport.scroll_vertical = 0
	_rebuild_cards()
	_update_filter_visuals()
	_refresh_selected_details()
	_sync_scroll_indicator()


func select_item(item_id: StringName) -> bool:
	if not _card_by_item_id.has(item_id):
		return false
	if _multi_select and bool(_reward_manager.call("is_item_locked", item_id)):
		return false
	if _multi_select:
		if _selected_item_ids.has(item_id):
			_selected_item_ids.erase(item_id)
		else:
			_selected_item_ids[item_id] = true
	else:
		_selected_item_id = &"" if _selected_item_id == item_id else item_id
	if _multi_select:
		_apply_card_states()
		_refresh_selected_details()
	else:
		_update_mode_visuals()
	return true


func toggle_multi_select() -> void:
	if _multi_select:
		_multi_select = false
		_selected_item_ids.clear()
	else:
		_multi_select = true
		_selected_item_ids.clear()
		_selected_item_id = &""
	_rebuild_cards()
	_update_mode_visuals()
	_refresh_selected_details()


func select_all_visible() -> void:
	if not _multi_select:
		return
	var eligible_ids := _eligible_visible_ids()
	var every_item_selected := not eligible_ids.is_empty()
	for item_id in eligible_ids:
		if not _selected_item_ids.has(item_id):
			every_item_selected = false
			break
	if every_item_selected:
		for item_id in eligible_ids:
			_selected_item_ids.erase(item_id)
	else:
		for item_id in eligible_ids:
			_selected_item_ids[item_id] = true
	_apply_card_states()
	_refresh_selected_details()


func _eligible_visible_ids() -> Array[StringName]:
	var result: Array[StringName] = []
	for item_id_variant in _card_by_item_id.keys():
		var item_id := StringName(item_id_variant)
		if not bool(_reward_manager.call("is_item_locked", item_id)):
			result.append(item_id)
	return result


func toggle_selected_lock() -> bool:
	if _multi_select or _selected_item_id == &"":
		return false
	var locked := bool(_reward_manager.call("is_item_locked", _selected_item_id))
	return bool(_reward_manager.call("set_item_locked", _selected_item_id, not locked))


func request_discard_selected() -> bool:
	var ids: Array[StringName] = []
	if _multi_select:
		for item_id_variant in _selected_item_ids.keys():
			ids.append(StringName(item_id_variant))
	else:
		if _selected_item_id == &"":
			return false
		ids.append(_selected_item_id)
	return _open_discard_confirmation(ids)


func _open_discard_confirmation(item_ids: Array[StringName]) -> bool:
	if item_ids.is_empty() or _confirmation_overlay != null:
		return false
	_confirmation_items.clear()
	for item_id in item_ids:
		var quantity := int(_reward_manager.call("get_item_quantity", item_id))
		if quantity <= 0 or bool(_reward_manager.call("is_item_locked", item_id)):
			continue
		var definition := ItemCatalogScript.get_item(item_id) as ItemDefinition
		if definition == null:
			continue
		_confirmation_items.append({"id": item_id, "name": definition.display_name, "quantity": quantity})
	if _confirmation_items.is_empty():
		return false
	_create_confirmation_overlay()
	return true


func _create_confirmation_overlay() -> void:
	var viewport_size := _screen.get_viewport_rect().size
	_confirmation_overlay = Control.new()
	_confirmation_overlay.name = "InventoryDiscardConfirmation"
	_confirmation_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_confirmation_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_confirmation_overlay.z_index = 100
	_screen.add_child(_confirmation_overlay)

	var scrim := ColorRect.new()
	scrim.name = "Scrim"
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color(0.05, 0.025, 0.075, 0.84)
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	_confirmation_overlay.add_child(scrim)

	var panel_size := Vector2(minf(viewport_size.x - 96.0, 900.0), 700.0)
	_confirmation_panel = TextureRect.new()
	_confirmation_panel.name = "ConfirmationPanel"
	_confirmation_panel.texture = MODAL_PANEL_TEXTURE
	_confirmation_panel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_confirmation_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_confirmation_panel.position = (viewport_size - panel_size) * 0.5
	_confirmation_panel.size = panel_size
	_confirmation_overlay.add_child(_confirmation_panel)

	var title := _new_modal_label("Confirmar descarte", 36, Color(1.0, 0.86, 0.61, 1.0), true)
	title.position = Vector2(54.0, 48.0)
	title.size = Vector2(panel_size.x - 108.0, 64.0)
	_confirmation_panel.add_child(title)

	var quantity_total := 0
	for item in _confirmation_items:
		quantity_total += int(item["quantity"])
	var question_text := "Descartar %d item(ns) e %d unidades?" % [_confirmation_items.size(), quantity_total]
	var question := _new_modal_label(question_text, 29, Color(0.96, 0.91, 0.94, 1.0), false)
	question.position = Vector2(54.0, 128.0)
	question.size = Vector2(panel_size.x - 108.0, 56.0)
	_confirmation_panel.add_child(question)

	var list_text := ""
	var visible_count := mini(_confirmation_items.size(), 7)
	for index in range(visible_count):
		var item: Dictionary = _confirmation_items[index]
		list_text += "• %s  ×%d" % [String(item["name"]), int(item["quantity"])]
		if index < visible_count - 1:
			list_text += "\n"
	if _confirmation_items.size() > visible_count:
		list_text += "\n+ %d outros itens" % (_confirmation_items.size() - visible_count)
	var item_list := _new_modal_label(list_text, 27, Color(0.92, 0.86, 0.93, 1.0), false)
	item_list.position = Vector2(70.0, 210.0)
	item_list.size = Vector2(panel_size.x - 140.0, 340.0)
	item_list.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	item_list.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_confirmation_panel.add_child(item_list)

	var button_y := panel_size.y - 142.0
	var button_width := (panel_size.x - 156.0) * 0.5
	_add_confirmation_button("Cancelar", "modal_cancel", Vector2(52.0, button_y), Vector2(button_width, 92.0), false)
	_add_confirmation_button("Confirmar descarte", "modal_confirm", Vector2(104.0 + button_width, button_y), Vector2(button_width, 92.0), true)


func _add_confirmation_button(label_text: String, kind: String, button_position: Vector2, button_size: Vector2, highlighted: bool) -> void:
	var button := Control.new()
	button.name = "ConfirmButton" if kind == "modal_confirm" else "CancelButton"
	button.position = button_position
	button.size = button_size
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	var background := TextureRect.new()
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.texture = MODAL_BUTTON_TEXTURE
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if highlighted:
		background.modulate = Color(1.0, 0.79, 0.55, 1.0)
	button.add_child(background)
	var label := _new_modal_label(label_text, 24, Color(1.0, 0.89, 0.7, 1.0), true)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(label)
	_confirmation_panel.add_child(button)
	_register_target(button, [button], kind)


func _new_modal_label(text_value: String, font_size: int, color: Color, use_exo: bool) -> Label:
	var label := Label.new()
	label.text = text_value
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_override("font", _font_exo if use_exo else _font_nunito)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func confirm_pending_discard() -> bool:
	if _confirmation_overlay == null or _confirmation_items.is_empty():
		return false
	var success := false
	if _multi_select:
		var ids: Array[StringName] = []
		for item in _confirmation_items:
			ids.append(StringName(item["id"]))
		success = bool(_reward_manager.call("discard_items", ids))
	else:
		var item: Dictionary = _confirmation_items[0]
		success = bool(_reward_manager.call("discard_item", StringName(item["id"]), int(item["quantity"])))
	if not success:
		return false
	_close_confirmation_overlay()
	if _multi_select:
		_selected_item_ids.clear()
		_multi_select = false
		_update_mode_visuals()
	_refresh_inventory()
	return true


func cancel_pending_discard() -> void:
	_close_confirmation_overlay()


func _close_confirmation_overlay() -> void:
	if _confirmation_overlay == null:
		return
	for target_index in range(_targets.size() - 1, -1, -1):
		if String(_targets[target_index].get("kind", "")).begins_with("modal_"):
			_targets.remove_at(target_index)
	if is_instance_valid(_confirmation_overlay):
		_screen.remove_child(_confirmation_overlay)
		_confirmation_overlay.queue_free()
	_confirmation_overlay = null
	_confirmation_panel = null
	_confirmation_items.clear()


func _update_mode_visuals() -> void:
	_selection_checkbox.texture = CHECKBOX_MARKED_TEXTURE if _multi_select else CHECKBOX_EMPTY_TEXTURE
	_panel_title.text = "SELEÇÃO MÚLTIPLA" if _multi_select else "MEU INVENTÁRIO"
	_selection_label.text = "CANCELAR" if _multi_select else "SELECIONAR"
	var equip_action := _screen.get_node("Conteudo/ActionEquip") as Control
	var equip_icon := equip_action.get_node("Icon") as Control
	var equip_tint := equip_action.get_node("DisabledTint") as Control
	var equip_caption := equip_action.get_node("Caption") as Label
	var lock_action := _screen.get_node("Conteudo/ActionLock") as Control
	var lock_icon := lock_action.get_node("Icon") as Control
	var lock_caption := lock_action.get_node("Caption") as Label
	var details_action := _screen.get_node("Conteudo/ActionDetails") as Control
	var crafting_button := _screen.get_node("Conteudo/CraftingButton") as Control
	var crafting_icon := _screen.get_node("Conteudo/CraftingIcon") as Control
	var crafting_label := _screen.get_node("Conteudo/CraftingLabel") as Control
	if _multi_select:
		equip_icon.hide()
		equip_tint.hide()
		equip_caption.text = "SELECIONAR TODOS"
		equip_caption.add_theme_font_size_override("font_size", 21)
		equip_caption.position.y = 25.0
		equip_caption.size.y = 66.0
		lock_icon.hide()
		lock_caption.text = "CANCELAR"
		lock_caption.position.y = 31.0
		lock_caption.size.y = 54.0
		details_action.hide()
		crafting_button.hide()
		crafting_icon.hide()
		crafting_label.hide()
	else:
		equip_icon.modulate.a = 0.54
		equip_icon.show()
		equip_tint.show()
		equip_caption.text = "EQUIPAR"
		equip_caption.add_theme_font_size_override("font_size", 24)
		equip_caption.position.y = 66.0
		equip_caption.size.y = 32.0
		lock_icon.show()
		lock_caption.text = "DESBLOQUEAR" if _is_selected_item_locked() else "BLOQUEAR"
		lock_caption.position.y = 66.0
		lock_caption.size.y = 32.0
		details_action.show()
		crafting_button.show()
		crafting_icon.show()
		crafting_label.show()
	_update_filter_visuals()
	_apply_card_states()


func _is_selected_item_locked() -> bool:
	return _selected_item_id != &"" and bool(_reward_manager.call("is_item_locked", _selected_item_id))


func _update_filter_visuals() -> void:
	var category_data := {
		"all": {"path": "Conteudo/CategoryLabel1", "x": 71.8},
		"materials": {"path": "Conteudo/CategoryLabel2", "x": 386.25},
		"equipment": {"path": "Conteudo/CategoryLabel3", "x": 700.7},
	}
	var selected: Dictionary = category_data[_active_filter]
	var selector := _screen.get_node("Conteudo/CategorySelected") as Control
	selector.position.x = float(selected["x"])
	for key in category_data:
		var label := _screen.get_node(str(category_data[key]["path"])) as Label
		label.add_theme_color_override("font_color", Color(0.9608, 0.8235, 0.6, 1.0) if key == _active_filter else Color(0.8078, 0.7216, 0.8392, 1.0))


func _apply_card_states() -> void:
	for item_id_variant in _card_by_item_id.keys():
		var item_id := StringName(item_id_variant)
		var card := _card_by_item_id[item_id] as Control
		var slot := card.get_node("Slot") as TextureRect
		slot.texture = SLOT_SELECTED_TEXTURE if (not _multi_select and item_id == _selected_item_id) else SLOT_OCCUPIED_TEXTURE
		_add_card_state_icons(card, item_id)
	_refresh_selected_details()


func _refresh_selected_details() -> void:
	if _multi_select:
		var selected_count := _selected_item_ids.size()
		var eligible_count := _eligible_visible_ids().size()
		_selected_caption.text = "ITENS SELECIONADOS"
		_selected_item_name.text = "%d item(ns)" % selected_count
		_selected_quantity.text = "%d disponíveis" % eligible_count
		return
	_selected_caption.text = "ITEM SELECIONADO"
	if _selected_item_id == &"":
		_selected_item_name.text = "Selecione um item"
		_selected_quantity.text = ""
		return
	var definition := ItemCatalogScript.get_item(_selected_item_id) as ItemDefinition
	var quantity := int(_reward_manager.call("get_item_quantity", _selected_item_id))
	if definition == null or quantity <= 0:
		_selected_item_id = &""
		_selected_item_name.text = "Selecione um item"
		_selected_quantity.text = ""
		return
	_selected_item_name.text = definition.display_name
	_selected_quantity.text = "%d unidade%s" % [quantity, "" if quantity == 1 else "s"]


func _sync_scroll_indicator(_value: float = 0.0) -> void:
	if not is_instance_valid(_item_grid) or not is_instance_valid(_item_viewport):
		return
	var track_height := _scroll_track.size.y
	var view_height := _item_viewport.size.y
	var content_height := maxf(_item_grid.size.y, _item_grid.get_combined_minimum_size().y)
	if track_height <= 0.0 or view_height <= 0.0 or content_height <= 0.0:
		return
	var visible_ratio := minf(view_height / content_height, 1.0)
	var thumb_height := clampf(track_height * visible_ratio, minf(48.0, track_height), track_height)
	var max_scroll := maxf(0.0, content_height - view_height)
	var scroll_ratio := 0.0
	if max_scroll > 0.0:
		scroll_ratio = clampf(float(_item_viewport.scroll_vertical) / max_scroll, 0.0, 1.0)
	_scroll_thumb.visible = max_scroll > 0.0
	_scroll_thumb.position.y = _scroll_track.position.y + (track_height - thumb_height) * scroll_ratio
	_scroll_thumb.size.y = thumb_height


func _cancel_presses() -> void:
	for pointer_variant in _pressed_by_pointer.keys():
		_release_pointer(str(pointer_variant), false)


func get_visible_item_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for item_id_variant in _card_by_item_id.keys():
		ids.append(StringName(item_id_variant))
	return ids


func get_selected_item_id() -> StringName:
	return _selected_item_id


func get_selected_item_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for item_id_variant in _selected_item_ids.keys():
		ids.append(StringName(item_id_variant))
	return ids


func is_multi_select_enabled() -> bool:
	return _multi_select


func get_active_filter() -> String:
	return _active_filter


func has_confirmation_modal() -> bool:
	return _confirmation_overlay != null
