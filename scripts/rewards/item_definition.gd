class_name ItemDefinition
extends RefCounted

var id: StringName
var display_name: String
var description: String
var category: String
var icon_path: String

func _init(
	p_id: StringName,
	p_display_name: String,
	p_description: String = "",
	p_category: String = "",
	p_icon_path: String = ""
) -> void:
	id = p_id
	display_name = p_display_name
	description = p_description
	category = p_category
	icon_path = p_icon_path
