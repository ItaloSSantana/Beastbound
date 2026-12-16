extends RefCounted
const Catalog = preload("res://scripts/rewards/item_catalog.gd")
var _manager: Node
func configure(manager: Node) -> void:
	_manager = manager
func available() -> bool:
	return is_instance_valid(_manager)

func list_presets(hero: StringName) -> Array:
	return _manager.call("list_presets", hero)

func preview_apply(hero: StringName, id: StringName) -> Dictionary:
	return _manager.call("preview_apply", hero, id)

func create_from_current(hero: StringName, value: String) -> Dictionary:
	return _manager.call("create_from_current", hero, value)

func update_from_current(hero: StringName, id: StringName) -> Dictionary:
	return _manager.call("update_from_current", hero, id)

func rename_preset(hero: StringName, id: StringName, value: String) -> Dictionary:
	return _manager.call("rename_preset", hero, id, value)

func duplicate_preset(hero: StringName, id: StringName, value: String) -> Dictionary:
	return _manager.call("duplicate_preset", hero, id, value)

func delete_preset(hero: StringName, id: StringName) -> bool:
	return _manager.call("delete_preset", hero, id)

func apply_preset(hero: StringName, id: StringName) -> Dictionary:
	return _manager.call("apply_preset", hero, id)

static func preset_summary(preset: Dictionary) -> String:
	var equipment: Dictionary = preset.get("equipment", {})
	var equipment_names: Array[String] = []
	for slot in equipment:
		var item := Catalog.get_item(StringName(equipment[slot]))
		equipment_names.append("%s: %s" % [str(slot), item.display_name if item != null else "indisponível"])
	if equipment_names.is_empty():
		equipment_names.append("Sem equipamentos associados")
	var skills: Array[String] = []
	for skill in preset.get("skills", []):
		skills.append(String(skill))
	return "%s\nTalentos: %d pontos • Habilidades: %s" % [" • ".join(equipment_names), talent_points(preset.get("talents", {})), ", ".join(skills) if not skills.is_empty() else "nenhuma"]

static func talent_points(talents: Dictionary) -> int:
	var total := 0
	for value in talents.values():
		total += int(value)
	return total

static func format_stat(value: float) -> String:
	return ("%.2f" % value).trim_suffix(".00").replace(".", ",")
