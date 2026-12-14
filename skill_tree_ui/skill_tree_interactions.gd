extends Node

const ModernDesign = preload("res://scripts/ui/modern_design.gd")
const Emerald = preload("res://scripts/ui/emerald_skin.gd")
const Type = preload("res://scripts/ui/emerald_typography.gd")
const RoyalArt = preload("res://scripts/profile/profile_reference_art.gd")
const TalentCatalog = preload("res://scripts/heroes/talent_catalog.gd")
const SkillDefinitions = preload("res://scripts/combat/skill_catalog.gd")

const MIN_ZOOM := 1.0
const MAX_ZOOM := 2.2
const ZOOM_STEP := 1.2
const DRAG_THRESHOLD := 18.0
const ANIMATION_TIME := 0.18
const MAP_MARGIN_RATIO := 0.04
var preview: Control
var chart: Control
var map_window: Control
var sheet: Control
var chart_position := Vector2.ZERO
var chart_base_position := Vector2.ZERO
var content_bounds := Rect2()
var zoom := 1.0
var pointers: Dictionary = {}
var pointer_start: Dictionary = {}
var dragged := false
var pinching := false
var selected_id := "brutal"
var sheet_open := false
var previous_state := 0
var controls: Array[Control] = []
var interactive_nodes: Dictionary = {}
var animation: Tween
var popup: Control
var feedback_tweens: Dictionary = {}
var modal_tween: Tween
var sheet_transition := false
var popup_closing := false
var selection_active := false
var sheet_scroll: ScrollContainer
var sheet_body: Control
var sheet_sections: Array[Control] = []
var sheet_section_positions: Dictionary = {}
var sheet_description_label: Label
var sheet_description_height := 0.0
var sheet_description_baseline := 0.0
var sheet_touch_id := -1
var sheet_touch_position := Vector2.ZERO
const SESSION_LOADOUT_META := "skill_tree_session_loadouts"
var equipped_slots: Array[String] = ["", ""]
var loadout_owner: Node
var loadout_hero := "tigran"
var read_only_preview := false
var replacement_candidate := ""
var mode_button: Button

func _ready() -> void:
	preview = get_parent() as Control
	read_only_preview = bool(preview.get("read_only_preview"))
	loadout_owner = get_tree().current_scene
	if loadout_owner == null:
		loadout_owner = preview
	var roster := get_node_or_null("/root/HeroRoster")
	if roster != null:
		var requested_hero := StringName(preview.get("preview_hero_id"))
		loadout_hero = str(requested_hero if not requested_hero.is_empty() else roster.call("get_selected_hero_id"))
		if read_only_preview:
			equipped_slots = ["", ""]
		else:
			_sync_loadout_from_roster()
	else:
		var stored: Dictionary = loadout_owner.get_meta(SESSION_LOADOUT_META, {})
		var existing: Array = stored.get(loadout_hero, ["", ""])
		if existing.size() == 2:
			equipped_slots = [str(existing[0]), str(existing[1])]

func bind_layout() -> void:
	if preview == null:
		preview = get_parent() as Control
	for control in controls:
		if is_instance_valid(control):
			control.hide()
			control.queue_free()
	controls.clear()
	interactive_nodes.clear()
	sheet_scroll = null
	sheet_body = null
	sheet_sections.clear()
	sheet_section_positions.clear()
	sheet_description_label = null
	sheet_touch_id = -1
	chart = null
	map_window = null
	sheet = null
	mode_button = null
	for item: Control in preview.get("elements").values():
		var name := str(item.get_meta("figma_name", ""))
		var state: Dictionary = item.get_meta("figma_state", {})
		if name.begins_with("atlas-chart") and not name.begins_with("atlas-chart-art"):
			chart = item
		elif name == "Recorte do mapa de talentos":
			map_window = item
		elif name.begins_with("Ficha:"):
			sheet = item
		if state.has("data-node") and state["data-node"] != "origin":
			interactive_nodes[str(state["data-node"])] = item
	if chart != null:
		chart.pivot_offset = Vector2.ZERO
		chart_base_position = Vector2.ZERO if selection_active else chart.position
		chart.position = chart_base_position + chart_position
		chart.scale = Vector2.ONE * zoom
		content_bounds = _calculate_content_bounds()
		_apply_transform()
	var back := preview.get_node_or_null("BackButton") as Button
	if back != null:
		back.disabled = int(preview.get("estado")) in [8, 9] or is_instance_valid(popup)
	if int(preview.get("estado")) in [8, 9]:
		_add_popup_buttons()
		popup_closing = false
		for element: Control in preview.get("elements").values():
			if str(element.get_meta("figma_name", "")) == "atlas-modal-layer":
				element.modulate.a = 0.0
				modal_tween = create_tween().bind_node(element).set_parallel(true)
				modal_tween.tween_property(element, "modulate:a", 1.0, ANIMATION_TIME)
				var dialog := _find_dialog()
				if dialog != null:
					dialog.pivot_offset = dialog.size * 0.5
					dialog.scale = Vector2(0.97, 0.97)
					modal_tween.tween_property(dialog, "scale", Vector2.ONE, ANIMATION_TIME)
				break
		return
	_configure_sheet_scroll()
	_add_named_button("Aproximar", func() -> void: change_zoom(zoom * ZOOM_STEP, _map_center()))
	_add_named_button("Afastar", func() -> void: change_zoom(zoom / ZOOM_STEP, _map_center()))
	_add_named_button("Centralizar", center_map)
	_add_named_button("Informações", func() -> void: _open_info(false))
	_add_named_button("Legenda de tipos", func() -> void: _open_info(true))
	if not read_only_preview:
		_add_named_button("atlas-reset", func() -> void: _open_export_popup(9))
	_add_named_button("atlas-chevron", toggle_sheet)
	_add_named_button("Slot 1 · Golpe brutal", func() -> void: _select_slot(0))
	_add_named_button("Slot 2 · Impacto sísmico", func() -> void: _select_slot(1))
	_add_sheet_buttons()
	_add_mode_button()
	_update_selection()
	_update_sheet()
	_update_loadout()
	if sheet_transition and is_instance_valid(sheet):
		sheet_transition = false
		var end_position := sheet.position
		var end_size := sheet.size
		var start_height := 101.0 if sheet_open else 410.0
		sheet.clip_contents = true
		sheet.position.y = end_position.y + end_size.y - start_height
		sheet.size.y = start_height
		var tween := create_tween().bind_node(sheet).set_parallel(true)
		tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		tween.tween_property(sheet, "position", end_position, ANIMATION_TIME)
		tween.tween_property(sheet, "size", end_size, ANIMATION_TIME)
		for element: Control in preview.get("elements").values():
			if str(element.get_meta("figma_name", "")) == "atlas-chevron":
				element.pivot_offset = element.size * 0.5
				element.rotation = PI
				tween.tween_property(element, "rotation", 0.0, ANIMATION_TIME)
				break

func _configure_sheet_scroll() -> void:
	if not is_instance_valid(sheet):
		return
	var description: Control
	var actions: Control
	for child in sheet.get_children():
		if child is not Control:
			continue
		var part := child as Control
		match str(part.get_meta("figma_name", "")):
			"atlas-desc": description = part
			"atlas-effects", "atlas-requirement": sheet_sections.append(part)
			"atlas-sheet-actions": actions = part
	if description == null or actions == null:
		return
	sheet_sections.push_front(description)
	var top := description.position.y
	var bottom := actions.position.y - 10.0
	if bottom <= top:
		return
	sheet_scroll = ScrollContainer.new()
	sheet_scroll.name = "SkillDetailScroll"
	sheet_scroll.position = Vector2(description.position.x, top)
	sheet_scroll.size = Vector2(description.size.x, bottom - top)
	sheet_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sheet_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	sheet_scroll.follow_focus = true
	sheet.add_child(sheet_scroll)
	var stack := VBoxContainer.new()
	stack.name = "NativeDetailStack"
	stack.mouse_filter = Control.MOUSE_FILTER_PASS
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.add_theme_constant_override("separation", 12)
	sheet_scroll.add_child(stack)
	sheet_body = stack
	for section in sheet_sections:
		var original_height := section.size.y
		section.reparent(stack, false)
		section.custom_minimum_size = Vector2(0, original_height)
		section.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		section.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var labels := description.find_children("*", "Label", true, false)
	if not labels.is_empty():
		sheet_description_label = labels[0] as Label
		sheet_description_height = description.size.y
		sheet_description_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sheet_description_label.position = Vector2.ZERO
		sheet_description_label.size.x = description.size.x
		sheet_description_baseline = sheet_description_label.get_minimum_size().y
		sheet_description_label.minimum_size_changed.connect(_queue_sheet_refresh)
		description.resized.connect(_queue_sheet_refresh)
	_queue_sheet_refresh()

func _queue_sheet_refresh() -> void:
	call_deferred("_refresh_sheet_content")

func _refresh_sheet_content() -> void:
	if not is_instance_valid(sheet_scroll) or not is_instance_valid(sheet_body) or not is_instance_valid(sheet_description_label):
		return
	var description := sheet_sections[0]
	var width := description.size.x
	if width <= 0.0:
		return
	if not is_equal_approx(sheet_description_label.size.x, width):
		sheet_description_label.size.x = width
	var needed := maxf(sheet_description_height, sheet_description_label.get_minimum_size().y)
	if not is_equal_approx(description.custom_minimum_size.y, needed):
		description.custom_minimum_size.y = needed
	if not is_equal_approx(sheet_description_label.size.y, needed):
		sheet_description_label.size.y = needed


func _add_named_button(name: String, action: Callable) -> void:
	for element: Control in preview.get("elements").values():
		if str(element.get_meta("figma_name", "")) == name:
			_add_hit(element.get_meta("figma_origin", Vector2.ZERO), element.size, action, element)
			return

func _add_hit(pos: Vector2, dimensions: Vector2, action: Callable, visual: Control = null) -> void:
	var button := Button.new()
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE
	button.position = pos
	button.size = dimensions.max(Vector2(70, 70))
	button.pressed.connect(action)
	if visual != null:
		button.button_down.connect(_feedback.bind(visual, true))
		button.button_up.connect(_feedback.bind(visual, false))
	preview.add_child(button)
	controls.append(button)

func _add_sheet_buttons() -> void:
	if read_only_preview:
		return
	for element: Control in preview.get("elements").values():
		var name := str(element.get_meta("figma_name", ""))
		if name.contains("atlas-sheet-actions"):
			for child in element.get_children():
				if child is Control and str(child.get_meta("figma_name", "")).contains("atlas-action"):
					var labels := child.find_children("*", "Label", true, false)
					for label: Label in labels:
						if label.text.to_lower().contains("equipar"):
							_add_hit(child.get_meta("figma_origin", Vector2.ZERO), child.size, toggle_active_skill, child)
						elif label.text.to_lower() in ["aprender", "melhorar"]:
							_add_hit(child.get_meta("figma_origin", Vector2.ZERO), child.size, _invest_selected_talent, child)
			return

func _invest_selected_talent() -> void:
	if read_only_preview:
		return
	var roster := get_node_or_null("/root/HeroRoster")
	if roster == null or not TalentCatalog.DEFINITIONS.has(selected_id):
		return
	if roster.call("invest_talent", StringName(loadout_hero), selected_id):
		_update_sheet()
		_update_loadout()

func _add_mode_button() -> void:
	if not is_instance_valid(sheet):
		return
	mode_button = Button.new()
	mode_button.name = "SkillModeButton"
	mode_button.position = (sheet.get_meta("figma_origin", Vector2.ZERO) as Vector2) + Vector2(755, 10)
	mode_button.size = Vector2(210, 70)
	mode_button.focus_mode = Control.FOCUS_NONE
	mode_button.add_theme_font_override("font", Type.FONT_SMALL)
	Emerald.glass_button(mode_button, true)
	mode_button.add_theme_font_size_override("font_size", 23)
	mode_button.pressed.connect(_toggle_skill_mode)
	preview.add_child(mode_button)
	controls.append(mode_button)
	_update_mode_button()

func _update_mode_button() -> void:
	if not is_instance_valid(mode_button):
		return
	mode_button.visible = not read_only_preview and sheet_open and (selected_id in equipped_slots or TalentCatalog.DEFINITIONS.has(selected_id))
	var roster := get_node_or_null("/root/HeroRoster")
	var profile := roster.call("get_profile", StringName(loadout_hero)) as HeroProfile if roster != null else null
	mode_button.disabled = false
	if TalentCatalog.DEFINITIONS.has(selected_id) and selected_id not in equipped_slots:
		var rank := TalentCatalog.display_rank(profile.talent_ranks, selected_id) if profile != null else 0
		var maximum := TalentCatalog.display_max(selected_id)
		mode_button.text = "MÁXIMO" if rank >= maximum else ("APRENDER" if rank == 0 else "MELHORAR")
		mode_button.disabled = profile == null or not TalentCatalog.can_invest(profile.talent_ranks, selected_id, profile.talent_budget_level())
		return
	var automatic := bool(profile.skill_modes.get(StringName(selected_id), true)) if profile != null else true
	mode_button.text = "AUTOMÁTICO" if automatic else "MANUAL"

func _toggle_skill_mode() -> void:
	var roster := get_node_or_null("/root/HeroRoster")
	if roster == null:
		return
	if TalentCatalog.DEFINITIONS.has(selected_id) and selected_id not in equipped_slots:
		_invest_selected_talent()
		return
	if selected_id not in equipped_slots:
		return
	var profile := roster.call("get_profile", StringName(loadout_hero)) as HeroProfile
	if profile != null:
		roster.call("set_skill_mode", profile.id, StringName(selected_id), not bool(profile.skill_modes.get(StringName(selected_id), true)))
	_update_mode_button()

func _add_popup_buttons() -> void:
	if read_only_preview:
		return
	var replacement_index := 0
	for element: Control in preview.get("elements").values():
		var name := str(element.get_meta("figma_name", ""))
		if name == "atlas-modal-layer":
			for label: Label in element.find_children("*", "Label", true, false):
				var text := label.text.to_lower()
				if text == "cancelar" or text == "confirmar" or text == "substituir":
					var parent := label.get_parent() as Control
					if text == "substituir" and int(preview.get("estado")) == 8:
						_add_hit(parent.get_meta("figma_origin", Vector2.ZERO), parent.size, _replace_slot.bind(replacement_index), parent)
						replacement_index += 1
					else:
						_add_hit(parent.get_meta("figma_origin", Vector2.ZERO), parent.size, _confirm_talent_reset if text == "confirmar" and int(preview.get("estado")) == 9 else _close_export_popup, parent)
			_update_loadout()
			_update_replacement_popup(element)
			if int(preview.get("estado")) == 9:
				_update_reset_popup(element)
			return

func _skill(id: String) -> Dictionary:
	for item in preview.get("nodes") + preview.get("modifiers"):
		if str(item.get("id", "")) == id:
			var result: Dictionary = item.duplicate()
			var talent := TalentCatalog.get_definition(StringName(loadout_hero), id)
			var ranks := _current_ranks()
			var active := SkillDefinitions.get_skill(StringName(id), StringName(loadout_hero), ranks)
			if not active.is_empty():
				result["state"] = "learned" if TalentCatalog.active_unlocked(ranks, StringName(id)) else "locked"
				result["level"] = "%d/%d" % [TalentCatalog.display_rank(ranks, id), TalentCatalog.display_max(id)]
			if not active.is_empty():
				result["name"] = active["name"]
			elif talent.has("name"):
				result["name"] = talent["name"]
			return result
	return {}

func _select_slot(index: int) -> void:
	if index >= 0 and index < equipped_slots.size() and not equipped_slots[index].is_empty():
		select_node(equipped_slots[index])

func toggle_active_skill() -> void:
	if read_only_preview:
		return
	var skill := _skill(selected_id)
	if skill.is_empty() or skill.get("kind") != "active" or skill.get("state") == "locked":
		return
	var index := equipped_slots.find(selected_id)
	if index >= 0:
		equipped_slots[index] = ""
	else:
		index = equipped_slots.find("")
		if index < 0:
			replacement_candidate = selected_id
			_open_export_popup(8)
			return
		equipped_slots[index] = selected_id
	_store_loadout()
	_refresh_after_loadout_change()

func _replace_slot(index: int) -> void:
	if index < 0 or index >= equipped_slots.size() or replacement_candidate.is_empty():
		return
	var candidate := _skill(replacement_candidate)
	if candidate.is_empty() or candidate.get("kind") != "active" or candidate.get("state") == "locked":
		return
	equipped_slots[index] = replacement_candidate
	replacement_candidate = ""
	_store_loadout()
	_close_export_popup()

func _sync_loadout_from_roster() -> void:
	var roster := get_node_or_null("/root/HeroRoster")
	var profile := roster.call("get_profile", StringName(loadout_hero)) as HeroProfile if roster != null else null
	if profile == null:
		return
	equipped_slots = ["", ""]
	for i in range(mini(2, profile.equipped_skills.size())):
		equipped_slots[i] = str(profile.equipped_skills[i])

func _store_loadout() -> void:
	if read_only_preview:
		return
	var roster := get_node_or_null("/root/HeroRoster")
	if roster != null:
		if not bool(roster.call("set_equipped_skills", StringName(loadout_hero), equipped_slots)):
			push_warning("Não foi possível sincronizar habilidades de %s" % loadout_hero)
		_sync_loadout_from_roster()
		return
	if is_instance_valid(loadout_owner):
		var data: Dictionary = loadout_owner.get_meta(SESSION_LOADOUT_META, {})
		data[loadout_hero] = equipped_slots.duplicate()
		loadout_owner.set_meta(SESSION_LOADOUT_META, data)

func _refresh_after_loadout_change() -> void:
	_update_loadout()

func _update_loadout() -> void:
	_update_mode_button()
	_update_real_talent_labels()
	var slot_index := 0
	for item: Control in preview.get("elements").values():
		var name := str(item.get_meta("figma_name", ""))
		if name.begins_with("Slot 1 ·") or name.begins_with("Slot 2 ·"):
			slot_index = 0 if name.begins_with("Slot 1 ·") else 1
			_update_slot(item, slot_index)
		elif name == "atlas-loadout-heading":
			for label: Label in item.find_children("*", "Label", true, false):
				if str(label.get_meta("figma_text", "")) == "2/2":
					label.text = "%d/2" % (2 - equipped_slots.count(""))
	for id in interactive_nodes:
		var node := interactive_nodes[id] as Control
		var skill := _skill(id)
		if skill.get("kind") != "active":
			continue
		for mark: Control in node.find_children("*", "Control", true, false):
			if str(mark.get_meta("figma_name", "")) in ["Equipada", "learned", "available"]:
				for icon: TextureRect in mark.find_children("*", "TextureRect", true, false):
					var path := "Components/beastbound/skill_atlas/marks/equipped.svg" if id in equipped_slots else "Components/beastbound/icons/heroes_check.svg"
					icon.texture = preview.call("_texture", path)
	if not is_instance_valid(sheet):
		return
	var selected := _skill(selected_id)
	if selected.get("kind") == "active":
		for label: Label in sheet.find_children("*", "Label", true, false):
			var text := str(label.get_meta("figma_text", ""))
			if text.to_lower() in ["equipar", "desequipar"]:
				label.text = "DESEQUIPAR" if selected_id in equipped_slots else ("BLOQUEADA" if selected.get("state") == "locked" else "EQUIPAR")
			elif text in ["Equipada", "Não equipada"]:
				label.text = "Equipada" if selected_id in equipped_slots else ("Bloqueada" if selected.get("state") == "locked" else "Não equipada")

func _update_slot(slot: Control, index: int) -> void:
	var id := equipped_slots[index]
	var item := _skill(id)
	var empty := item.is_empty()
	var original_name := "Golpe brutal" if index == 0 else "Impacto sísmico"
	var active := SkillDefinitions.get_skill(StringName(id), StringName(loadout_hero), _current_ranks())
	for label: Label in slot.find_children("*", "Label", true, false):
		var text := str(label.get_meta("figma_text", ""))
		label.visible = true
		if text == original_name:
			label.text = "Espaço vazio" if empty else str(item.get("name", ""))
		elif text.begins_with("Nv."):
			label.visible = not empty
			label.text = "Nv. " + str(item.get("level", "1/5"))
		elif text in ["·", "5 s", "12 s", "1", "2"]:
			label.visible = not empty
			if text in ["5 s", "12 s"]:
				label.text = "%s s" % str(active.get("cooldown", 0.0))
	for image: TextureRect in slot.find_children("*", "TextureRect", true, false):
		var asset := str(image.get_meta("figma_asset", ""))
		if asset.contains("skill_atlas/icons/"):
			image.visible = not empty
			if not empty:
				image.texture = preview.call("_texture", str(item.get("icon", "")))
		elif asset.ends_with("skill_atlas/marks/equipped.svg"):
			image.visible = not empty

func _update_replacement_popup(layer: Control) -> void:
	if int(preview.get("estado")) != 8 or replacement_candidate.is_empty():
		return
	var slot_index := 0
	for panel: Control in layer.find_children("*", "Control", true, false):
		var name := str(panel.get_meta("figma_name", ""))
		var id := ""
		if name == "atlas-replacement":
			id = replacement_candidate
		elif name == "atlas-replace-slot" and slot_index < 2:
			id = equipped_slots[slot_index]
			slot_index += 1
		else:
			continue
		var item := _skill(id)
		for label: Label in panel.find_children("*", "Label", true, false):
			if str(label.get_meta("figma_text", "")) in ["Investida bestial", "Golpe brutal", "Impacto sísmico"]:
				label.text = str(item.get("name", ""))
		for image: TextureRect in panel.find_children("*", "TextureRect", true, false):
			if str(image.get_meta("figma_asset", "")).contains("skill_atlas/icons/"):
				image.texture = preview.call("_texture", str(item.get("icon", "")))

func _feedback(target: Control, pressed: bool) -> void:
	if not is_instance_valid(target):
		return
	var old: Tween = feedback_tweens.get(target)
	if old != null and old.is_valid():
		old.kill()
	var tween := create_tween().bind_node(target)
	feedback_tweens[target] = tween
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(target, "modulate", Color(0.82, 0.82, 0.82, 1) if pressed else Color.WHITE, 0.1)

func back_feedback(pressed: bool) -> void:
	for element: Control in preview.get("elements").values():
		if str(element.get_meta("figma_name", "")) == "Voltar":
			_feedback(element, pressed)
			return

func _input(event: InputEvent) -> void:
	if not is_instance_valid(chart) or not is_instance_valid(map_window) or is_instance_valid(popup) or int(preview.get("estado")) in [8, 9]:
		return
	if _handle_sheet_input(event):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton:
		var point: Vector2 = preview.get_global_transform_with_canvas().affine_inverse() * event.position
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed and _inside_map(point):
			change_zoom(zoom * ZOOM_STEP, point)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed and _inside_map(point):
			change_zoom(zoom / ZOOM_STEP, point)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			_pointer("mouse", point, event.pressed)
	elif event is InputEventMouseMotion and pointers.has("mouse"):
		_move_pointer("mouse", preview.get_global_transform_with_canvas().affine_inverse() * event.position)
	elif event is InputEventScreenTouch:
		_pointer(event.index, preview.get_global_transform_with_canvas().affine_inverse() * event.position, event.pressed)
	elif event is InputEventScreenDrag and pointers.has(event.index):
		_move_pointer(event.index, preview.get_global_transform_with_canvas().affine_inverse() * event.position)

func _handle_sheet_input(event: InputEvent) -> bool:
	if not is_instance_valid(sheet_scroll):
		return false
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var point: Vector2 = preview.get_global_transform_with_canvas().affine_inverse() * event.position
		if _sheet_contains(point):
			var amount := 90 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -90
			sheet_scroll.scroll_vertical += amount
			return true
	elif event is InputEventScreenTouch:
		var point: Vector2 = preview.get_global_transform_with_canvas().affine_inverse() * event.position
		if event.pressed and sheet_touch_id < 0 and _sheet_contains(point):
			pointers.clear()
			pointer_start.clear()
			sheet_touch_id = event.index
			sheet_touch_position = point
			return true
		if not event.pressed and sheet_touch_id == event.index:
			sheet_touch_id = -1
			return true
		if sheet_touch_id >= 0:
			return true
	elif event is InputEventScreenDrag and event.index == sheet_touch_id:
		var point: Vector2 = preview.get_global_transform_with_canvas().affine_inverse() * event.position
		sheet_scroll.scroll_vertical -= roundi(point.y - sheet_touch_position.y)
		sheet_touch_position = point
		return true
	elif event is InputEventScreenDrag and sheet_touch_id >= 0:
		return true
	return false

func _sheet_contains(point: Vector2) -> bool:
	if not is_instance_valid(sheet_scroll):
		return false
	var relative := preview.get_global_transform().affine_inverse() * sheet_scroll.get_global_transform()
	return (relative * Rect2(Vector2.ZERO, sheet_scroll.size)).has_point(point)

func _inside_map(point: Vector2) -> bool:
	if not is_instance_valid(map_window):
		return false
	var rect := Rect2(map_window.get_meta("figma_origin", Vector2.ZERO), map_window.size)
	if not rect.has_point(point):
		return false
	for control in controls:
		if is_instance_valid(control) and Rect2(control.position, control.size).has_point(point):
			return false
	return true

func _pointer(id: Variant, point: Vector2, pressed: bool) -> void:
	if pressed:
		if not _inside_map(point):
			return
		pointers[id] = point
		pointer_start[id] = point
		dragged = false if pointers.size() == 1 else true
		pinching = pointers.size() >= 2
	else:
		if not pointers.has(id):
			return
		var tap := not dragged and not pinching and pointers.size() == 1
		pointers.erase(id)
		pointer_start.erase(id)
		if tap:
			_select_at(point)
		if pointers.is_empty():
			pinching = false

func _move_pointer(id: Variant, point: Vector2) -> void:
	var previous: Vector2 = pointers[id]
	if point.distance_to(pointer_start[id]) > DRAG_THRESHOLD:
		dragged = true
	if pointers.size() >= 2:
		var other_id: Variant = pointers.keys().filter(func(key: Variant) -> bool: return key != id)[0]
		var other: Vector2 = pointers[other_id]
		var old_distance := previous.distance_to(other)
		if old_distance > 1.0:
			change_zoom(zoom * point.distance_to(other) / old_distance, (point + other) * 0.5)
		pinching = true
		dragged = true
	elif dragged:
		_cancel_motion()
		chart_position += point - previous
		_apply_transform()
	pointers[id] = point

func change_zoom(value: float, focal: Vector2) -> void:
	if not is_instance_valid(chart) or not is_instance_valid(map_window):
		return
	_cancel_motion()
	var next := clampf(value, MIN_ZOOM, MAX_ZOOM)
	var local := focal - Vector2(map_window.get_meta("figma_origin", Vector2.ZERO)) - chart_base_position
	chart_position = local - (local - chart_position) * (next / zoom)
	zoom = next
	_apply_transform()

func _apply_transform() -> void:
	chart_position = _bounded_position(chart_position, zoom)
	chart.position = chart_base_position + chart_position
	chart.scale = Vector2.ONE * zoom

func _calculate_content_bounds() -> Rect2:
	var bounds := Rect2()
	var initialized := false
	var chart_inverse := chart.get_global_transform().affine_inverse()
	for element: Control in preview.get("elements").values():
		var state: Dictionary = element.get_meta("figma_state", {})
		if not state.has("data-node"):
			continue
		var pending: Array[Node] = [element]
		while not pending.is_empty():
			var current: Node = pending.pop_back()
			if current is Control:
				var control := current as Control
				var relative := chart_inverse * control.get_global_transform()
				var rect := relative * Rect2(Vector2.ZERO, control.size)
				if rect.size.x > 0.0 and rect.size.y > 0.0:
					bounds = bounds.merge(rect) if initialized else rect
					initialized = true
			for child in current.get_children():
				pending.append(child)
	var topology: Dictionary = preview.call("_read_json", "res://skill_tree_ui/figma/atlas-topology.json")
	var atlas: Dictionary = topology.get("size", {})
	var factor := Vector2(chart.size.x / float(atlas.get("width", 1000)), chart.size.y / float(atlas.get("height", 1120)))
	var number_pattern := RegEx.new()
	number_pattern.compile("[-+]?[0-9]*\\.?[0-9]+")
	for edge in topology.get("connections", []) + topology.get("modifierConnections", []):
		var matches := number_pattern.search_all(str(edge.get("d", "")))
		for i in range(0, matches.size() - 1, 2):
			var point := Vector2(float(matches[i].get_string()), float(matches[i + 1].get_string())) * factor
			bounds = bounds.expand(point) if initialized else Rect2(point, Vector2.ZERO)
			initialized = true
	return bounds if initialized else Rect2(Vector2.ZERO, chart.size)

func _bounded_position(desired: Vector2, scale: float) -> Vector2:
	var result := desired
	for axis in 2:
		var viewport_size := map_window.size[axis]
		var margin := viewport_size * MAP_MARGIN_RATIO
		var first := content_bounds.position[axis] * scale
		var last := content_bounds.end[axis] * scale
		if last - first <= viewport_size:
			result[axis] = (viewport_size - first - last) * 0.5 - chart_base_position[axis]
		else:
			var minimum := viewport_size - margin - last - chart_base_position[axis]
			var maximum := margin - first - chart_base_position[axis]
			result[axis] = clampf(desired[axis], minimum, maximum)
	return result

func _map_center() -> Vector2:
	return Vector2(map_window.get_meta("figma_origin", Vector2.ZERO)) + map_window.size * 0.5

func center_map() -> void:
	if animation != null and animation.is_valid():
		animation.kill()
	animation = create_tween().set_parallel(true)
	animation.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var target := _bounded_position(Vector2.ZERO, 1.0)
	animation.tween_property(chart, "position", chart_base_position + target, ANIMATION_TIME)
	animation.tween_property(chart, "scale", Vector2.ONE, ANIMATION_TIME)
	chart_position = target
	zoom = 1.0

func _cancel_motion() -> void:
	if animation != null and animation.is_valid() and animation.is_running():
		animation.kill()
		chart_position = chart.position - chart_base_position
		zoom = chart.scale.x

func _select_at(point: Vector2) -> void:
	var local := chart.get_global_transform().affine_inverse() * (preview.get_global_transform() * point)
	var best := ""
	var distance := 65.0 / zoom
	for id in interactive_nodes:
		var node := interactive_nodes[id] as Control
		var center := chart.get_global_transform().affine_inverse() * (node.get_global_transform() * (node.size * 0.5))
		var d := local.distance_to(center)
		if d < distance:
			best = id
			distance = d
	if not best.is_empty():
		select_node(best)

func select_node(id: String) -> void:
	var found: Dictionary = {}
	for skill in preview.get("nodes") + preview.get("modifiers"):
		if skill.id == id:
			found = skill
			break
	if found.is_empty():
		return
	if id == selected_id and selection_active and sheet_open and int(preview.get("estado")) != 0:
		return
	selected_id = id
	selection_active = true
	var kind := str(found.kind)
	var state := 1 if kind == "basic" else 2 if kind == "passive" else 5 if kind == "modifier" else 7 if kind == "ultimate" else 3 if id == "brutal" or id == "quake" else 4 if id == "rush" else 6 if kind == "active" else 2
	if not sheet_open:
		sheet_open = true
		sheet_transition = true
	if int(preview.get("estado")) == state:
		_update_selection()
		_update_sheet()
		_update_loadout()
		if is_instance_valid(sheet_scroll):
			sheet_scroll.scroll_vertical = 0
	else:
		preview.set("estado", state)

func _update_selection() -> void:
	for id in interactive_nodes:
		var node := interactive_nodes[id] as Control
		var previous := node.get_node_or_null("TemporarySelection")
		if previous != null:
			node.remove_child(previous)
			previous.queue_free()
		for child in node.find_children("*", "TextureRect", true, false):
			if str(child.get_meta("figma_name", "")) == "atlas-focus":
				child.visible = false
		if id == selected_id:
			var focus := TextureRect.new()
			focus.name = "TemporarySelection"
			focus.mouse_filter = Control.MOUSE_FILTER_IGNORE
			focus.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			focus.texture = preview.call("_texture", "Components/beastbound/skill_atlas/marks/selected.svg")
			focus.size = node.size
			focus.pivot_offset = node.size * 0.5
			focus.scale = Vector2.ONE * 1.12
			node.add_child(focus)
			focus.modulate.a = 0.0
			var tween := create_tween().bind_node(focus).set_parallel(true)
			tween.tween_property(focus, "modulate:a", 1.0, ANIMATION_TIME)
			tween.tween_property(focus, "scale", Vector2.ONE, ANIMATION_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _update_sheet() -> void:
	if not is_instance_valid(sheet):
		return
	var selected := _skill(selected_id)
	if selected.is_empty():
		if selected_id.is_empty():
			for element: Control in preview.get("elements").values():
				if sheet.is_ancestor_of(element) and str(element.get_meta("figma_name", "")) == "atlas-sheet-title":
					for child in element.get_children():
						if child is Label:
							child.text = "Nenhuma habilidade ativa"
				if sheet.is_ancestor_of(element) and str(element.get_meta("figma_name", "")) == "atlas-sheet-status":
					element.visible = false
		return
	var official_examples := ["force", "skin", "brutal", "rush", "brutal-force", "blood", "wild"]
	for element: Control in preview.get("elements").values():
		if element == sheet or sheet.is_ancestor_of(element):
			if element is TextureRect and str(element.get_meta("figma_asset", "")).contains("skill_atlas/icons/"):
				(element as TextureRect).texture = preview.call("_texture", str(selected.get("icon", "")))
			if str(element.get_meta("figma_name", "")) == "atlas-sheet-title":
				for child in element.get_children():
					if child is Label:
						child.text = str(selected.name)
	if selected_id not in official_examples and sheet_open:
		var names := {"basic": "ATRIBUTO BÁSICO", "passive": "PASSIVA AVANÇADA", "active": "HABILIDADE ATIVA OFENSIVA", "modifier": "MODIFICADOR", "conditional": "HABILIDADE CONDICIONAL", "affinity": "AFINIDADE E SINERGIA", "ultimate": "PASSIVA SUPREMA"}
		if selected.kind == "modifier":
			for active in preview.get("nodes"):
				if active.id == selected.get("parent", ""):
					names["modifier"] = "MODIFICADOR · " + str(active.name).to_upper()
					break
		for label: Label in sheet.find_children("*", "Label", true, false):
			var old_text := str(label.get_meta("figma_text", ""))
			if old_text in ["Atributo básico", "Passiva avançada", "Habilidade ativa ofensiva", "Modificador · Golpe brutal", "Passiva suprema"]:
				label.text = str(names.get(str(selected.kind), "HABILIDADE"))
			elif old_text.begins_with("Nv."):
				label.text = "Nv. " + str(selected.get("level", "0/1"))
			elif old_text.begins_with("Fortalece ") or old_text.begins_with("Reduz o impacto") or old_text.begins_with("Um golpe") or old_text.begins_with("Um corte") or old_text.begins_with("Melhoria opcional") or old_text.begins_with("Concede vigor"):
				label.text = "Consulte os requisitos e efeitos deste talento."
			elif old_text in ["+2% de dano físico", "+4% de dano físico", "−6% de dano no primeiro golpe", "Vigor aprendido", "Nó de origem conectado", "180% de dano", "210% de dano", "145% de dano físico", "Fio da lâmina alcançado", "Frenesi não aprendido", "Golpe brutal 2/5", "+12% contra alvo isolado", "+8% de energia inicial", "8 pontos investidos"]:
				label.text = "Não informado"

func toggle_sheet() -> void:
	sheet_open = not sheet_open
	sheet_transition = true
	if sheet_open and not selected_id.is_empty():
		selection_active = false
		select_node(selected_id)
	else:
		sheet_open = false
		preview.set("estado", 0)

func _open_export_popup(state: int) -> void:
	if int(preview.get("estado")) in [8, 9] or is_instance_valid(popup):
		return
	previous_state = int(preview.get("estado"))
	pointers.clear()
	preview.set("estado", state)

func _close_export_popup() -> void:
	if popup_closing:
		return
	popup_closing = true
	for element: Control in preview.get("elements").values():
		if str(element.get_meta("figma_name", "")) == "atlas-modal-layer":
			if modal_tween != null and modal_tween.is_valid():
				modal_tween.kill()
			modal_tween = create_tween().bind_node(element).set_parallel(true)
			modal_tween.tween_property(element, "modulate:a", 0.0, ANIMATION_TIME)
			var dialog := _find_dialog()
			if dialog != null:
				modal_tween.tween_property(dialog, "scale", Vector2(0.97, 0.97), ANIMATION_TIME)
			modal_tween.chain().tween_callback(func() -> void: preview.set("estado", previous_state))
			return
	preview.set("estado", previous_state)

func _find_dialog() -> Control:
	for element: Control in preview.get("elements").values():
		if str(element.get_meta("figma_name", "")) in ["Substituir habilidade", "Redefinir habilidades?"]:
			return element
	return null

func _open_info(legend: bool) -> void:
	if is_instance_valid(popup):
		return
	pointers.clear()
	popup = ColorRect.new()
	popup_closing = false
	popup.color = Color(0.02, 0.09, 0.08, 0.85)
	popup.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	popup.mouse_filter = Control.MOUSE_FILTER_STOP
	preview.add_child(popup)
	var back := preview.get_node_or_null("BackButton") as Button
	if back != null:
		back.disabled = true
	var panel := PanelContainer.new()
	panel.position = Vector2(100, 500)
	panel.size = Vector2(880, 720)
	var panel_style := RoyalArt.adapted_style("frame")
	panel_style.content_margin_left = 35
	panel_style.content_margin_right = 35
	panel_style.content_margin_top = 35
	panel_style.content_margin_bottom = 35
	panel.add_theme_stylebox_override("panel", panel_style)
	popup.add_child(panel)
	panel.pivot_offset = panel.size * 0.5
	panel.scale = Vector2(0.97, 0.97)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 24)
	panel.add_child(content)
	var title := Label.new()
	title.text = "LEGENDA DE NÓS" if legend else "ÁRVORE DE HABILIDADES"
	Type.label(title, Type.FONT_DISPLAY, 42, Type.GOLD_INK, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(title)
	var details := Label.new()
	details.text = "Dourado: talento aprendido\nÍcone claro: disponível para investir\nÍcone atenuado: bloqueado ou sem pontos\nAs cores distinguem os caminhos." if legend else "Explore os caminhos, aprenda talentos com seus pontos e equipe habilidades ativas. Toque nos nós para consultar requisitos e efeitos do herói selecionado."
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.add_theme_font_override("font", Type.FONT_BODY)
	details.add_theme_font_size_override("font_size", 30)
	content.add_child(details)
	var close := Button.new()
	close.text = "FECHAR"
	close.add_theme_font_override("font", Type.FONT_BODY)
	close.add_theme_font_size_override("font_size", 30)
	RoyalArt.adapted_button(close, true)
	close.custom_minimum_size.y = 68
	close.pressed.connect(func() -> void:
		if popup_closing:
			return
		popup_closing = true
		if modal_tween != null and modal_tween.is_valid():
			modal_tween.kill()
		var fade := create_tween().bind_node(popup).set_parallel(true)
		modal_tween = fade
		fade.tween_property(popup, "modulate:a", 0.0, ANIMATION_TIME)
		fade.tween_property(panel, "scale", Vector2(0.97, 0.97), ANIMATION_TIME)
		fade.chain().tween_callback(func() -> void:
			if is_instance_valid(popup):
				popup.queue_free()
			popup = null
			if is_instance_valid(back):
				back.disabled = false))
	content.add_child(close)
	popup.modulate.a = 0.0
	var tween := create_tween().bind_node(popup).set_parallel(true)
	modal_tween = tween
	tween.tween_property(popup, "modulate:a", 1.0, ANIMATION_TIME)
	tween.tween_property(panel, "scale", Vector2.ONE, ANIMATION_TIME)

func _exit_tree() -> void:
	pointers.clear()
	sheet_touch_id = -1
	if animation != null and animation.is_valid():
		animation.kill()
	if modal_tween != null and modal_tween.is_valid():
		modal_tween.kill()
	for tween: Tween in feedback_tweens.values():
		if tween != null and tween.is_valid():
			tween.kill()

# Replace exported example values without altering the native atlas geometry.
func _update_real_talent_labels() -> void:
	var roster := get_node_or_null("/root/HeroRoster")
	var profile := roster.call("get_profile", StringName(loadout_hero)) as HeroProfile if roster != null else null
	if profile == null:
		return
	for item: Control in preview.get("elements").values():
		var role := str(item.get_meta("figma_name", ""))
		if role == "atlas-hero":
			for label: Label in item.find_children("*", "Label", true, false):
				match str(label.get_meta("figma_text", "")):
					"Tigran": label.text = profile.display_name
					"Guerreiro": label.text = profile.hero_class
					"Nível 24": label.text = "Nível %d" % profile.level
		elif role == "atlas-points":
			var invested := false
			for label: Label in item.find_children("*", "Label", true, false):
				if str(label.get_meta("figma_text", "")) == "Pontos investidos":
					invested = true
			for label: Label in item.find_children("*", "Label", true, false):
				if str(label.get_meta("figma_text", "")).is_valid_int():
					label.text = str(TalentCatalog.spent(profile.talent_ranks) if invested else profile.talent_points())
	for id in interactive_nodes:
		var node := interactive_nodes[id] as Control
		var named := _skill(str(id))
		for label: Label in node.find_children("*", "Label", true, false):
			if str(label.get_parent().get_meta("figma_name", "")) == "atlas-node-name":
				label.text = str(named.get("name", label.text))
		if not TalentCatalog.DEFINITIONS.has(id):
			continue
		var rank := TalentCatalog.display_rank(profile.talent_ranks, str(id))
		var available := rank > 0 or TalentCatalog.can_invest(profile.talent_ranks, str(id), profile.talent_budget_level())
		for icon: TextureRect in node.find_children("*", "TextureRect", true, false):
			var asset := str(icon.get_meta("figma_asset", ""))
			if asset.contains("/skill_atlas/icons/") or asset.contains("/skill_atlas/frames/"):
				icon.self_modulate.a = 1.0 if available else (0.58 if asset.contains("/icons/") else 0.72)
		for label: Label in node.find_children("*", "Label", true, false):
			var parent := label.get_parent()
			if str(parent.get_meta("figma_name", "")) == "atlas-rank":
				label.text = "%d/%d" % [rank, TalentCatalog.display_max(str(id))]
				label.add_theme_color_override("font_color", Type.GOLD_INK if rank > 0 else Type.INK if available else Type.SECONDARY.darkened(0.25))
	if not is_instance_valid(sheet):
		return
	if not TalentCatalog.DEFINITIONS.has(selected_id):
		return
	if _skill(selected_id).get("kind") == "active":
		_update_active_details()
		return
	var definition: Dictionary = TalentCatalog.DEFINITIONS[selected_id]
	var rank := TalentCatalog.display_rank(profile.talent_ranks, selected_id)
	var maximum := TalentCatalog.display_max(selected_id)
	var effect := TalentCatalog.get_effect(profile.id, selected_id)
	var prerequisite := str(definition["requires"])
	var requirement := "Origem" if prerequisite.is_empty() else str(_skill(prerequisite).get("name", prerequisite))
	for item: Control in preview.get("elements").values():
		if not sheet.is_ancestor_of(item):
			continue
		var role := str(item.get_meta("figma_name", ""))
		if role == "atlas-effects" or role == "atlas-requirement":
			for label: Label in item.find_children("*", "Label", true, false):
				if str(label.get_parent().get_meta("figma_name", "")) != "strong":
					continue
				var group := label.get_parent().get_parent()
				var heading := ""
				for sibling: Label in group.find_children("*", "Label", true, false):
					var original := str(sibling.get_meta("figma_text", ""))
					if original in ["Efeito atual", "Próximo nível", "Requisito"]:
						heading = original
				match heading:
					"Efeito atual": label.text = "Não aprendido" if rank == 0 else "%d × %s" % [rank, effect]
					"Próximo nível": label.text = "Máximo" if rank >= maximum else "%d × %s" % [rank + 1, effect]
					"Requisito": label.text = requirement
	for label: Label in sheet.find_children("*", "Label", true, false):
		var original := str(label.get_meta("figma_text", ""))
		if original.begins_with("Nv."):
			label.text = "Nv. %d/%d" % [rank, maximum]
		elif original in ["1 ponto", "2 pontos"]:
			label.text = "1 ponto"
		elif original in ["Aprender", "Melhorar"]:
			label.text = "MÁXIMO" if rank >= maximum else ("APRENDER" if rank == 0 else "MELHORAR")
		elif original.begins_with("Fortalece ") or original.begins_with("Reduz o impacto") or original.begins_with("Melhoria opcional") or original.begins_with("Concede vigor") or original == "Descrição não disponível na prévia.":
			label.text = effect + " por ponto investido."

func _update_active_details() -> void:
	var ranks := _current_ranks()
	var active := SkillDefinitions.get_skill(StringName(selected_id), StringName(loadout_hero), ranks)
	if active.is_empty():
		return
	var summary := "%d%% de dano · %s s de recarga" % [roundi(float(active["multiplier"]) * 100.0), str(active["cooldown"])]
	if active.has("heal_factor"):
		var recipient_text := "Cura aliados" if bool(active.get("heal_all", false)) else "Cura aliado ferido"
		summary = "%s: %d%% de ataque mágico · %s s" % [recipient_text, roundi(float(active["heal_factor"]) * 100.0), str(active["cooldown"])]
	if active.has("guard_factor"):
		summary += " · proteção %d%% por %s s" % [roundi(float(active["guard_factor"]) * 100.0), str(active["guard_duration"])]
		if bool(active.get("guard_party", false)):
			summary += " (equipe)"
	if bool(active.get("area", false)):
		summary += " · área"
	if active.has("effect"):
		var effect_names := {"stun": "atordoar", "slow": "lentidão", "bleed": "sangramento", "burn": "queimadura", "root": "enraizamento", "curse": "maldição", "blind": "cegueira"}
		summary += " · %d%% de chance de %s" % [roundi(float(active.get("chance", 0.0)) * 100.0), str(effect_names.get(str(active["effect"]), active["effect"]))]
	for label: Label in sheet.find_children("*", "Label", true, false):
		var original := str(label.get_meta("figma_text", ""))
		if original.begins_with("Um golpe") or original.begins_with("Um corte") or original.begins_with("Tigran avança"):
			label.text = summary
		elif original.begins_with("Nv."):
			label.text = "Nv. %d/%d" % [TalentCatalog.display_rank(ranks, selected_id), TalentCatalog.display_max(selected_id)]
		elif original in ["180% de dano", "135% de dano", "Bloqueada"]:
			label.text = summary if TalentCatalog.active_unlocked(ranks, StringName(selected_id)) else "Bloqueada"
		elif original in ["210% de dano", "145% de dano físico", "160% de dano"]:
			label.text = TalentCatalog.get_effect(StringName(loadout_hero), selected_id)
		elif original in ["5 s · Físico", "9 s · Físico", "10 s · Físico"]:
			label.text = "%s s" % str(active["cooldown"])
		elif original in ["Frenesi não aprendido", "Fio da lâmina alcançado", "Energia alcançada"]:
			var requirement := str(TalentCatalog.DEFINITIONS[selected_id].get("requires", ""))
			label.text = str(_skill(requirement).get("name", requirement))

func _current_ranks() -> Dictionary:
	var roster := get_node_or_null("/root/HeroRoster")
	var profile := roster.call("get_profile", StringName(loadout_hero)) as HeroProfile if roster != null else null
	return profile.talent_ranks if profile != null else {}

func _confirm_talent_reset() -> void:
	var roster := get_node_or_null("/root/HeroRoster")
	if roster != null and roster.call("reset_talents", StringName(loadout_hero)):
		equipped_slots = ["", ""]
		_store_loadout()
		_close_export_popup()

func _update_reset_popup(layer: Control) -> void:
	var economy := get_node_or_null("/root/RewardManager")
	if economy == null:
		return
	for label: Label in layer.find_children("*", "Label", true, false):
		match str(label.get_meta("figma_text", "")):
			"8 pontos": label.text = "%d pontos" % TalentCatalog.spent(_current_ranks())
			"12.450 moedas": label.text = "%d moedas" % int(economy.call("get_currency_balance"))
