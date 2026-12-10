class_name ItemDefinition
extends RefCounted

var id: StringName
var display_name: String
var description: String
var category: String
var icon_path: String
var equipment_slot: StringName
var modifiers: Dictionary

func _init(
	p_id: StringName,
	p_display_name: String,
	p_description: String = "",
	p_category: String = "",
	p_icon_path: String = "",
	p_equipment_slot: StringName = &"",
	p_modifiers: Dictionary = {}
) -> void:
	id = p_id
	display_name = p_display_name
	description = p_description
	category = p_category
	icon_path = p_icon_path
	equipment_slot = p_equipment_slot
	modifiers = p_modifiers.duplicate(true)
