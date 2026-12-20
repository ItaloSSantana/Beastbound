extends RefCounted
const Content = preload("res://scripts/combat/enemy_content_catalog.gd")
signal state_changed
var _manager: Node
func configure(manager: Node) -> void:
	if is_instance_valid(_manager) and _manager.has_signal("state_changed") and _manager.state_changed.is_connected(_on_state_changed):
		_manager.state_changed.disconnect(_on_state_changed)
	_manager = manager
	if is_instance_valid(_manager) and _manager.has_signal("state_changed"):
		_manager.state_changed.connect(_on_state_changed)
func available() -> bool:
	return is_instance_valid(_manager)
func summary() -> String:
	var overview: Dictionary = _manager.call("get_overview")
	return "%d / %d descobertos   ·   %d derrotas registradas" % [int(overview.get("discovered_count", 0)), int(overview.get("catalog_count", 0)), int(overview.get("total_defeats", 0))]
func entries(category: StringName) -> Array[Dictionary]:
	return _manager.call("get_catalog_entries", category)
func _on_state_changed() -> void:
	state_changed.emit()

static func role_label(role: StringName) -> String:
	match role:
		&"common": return "Comum"
		&"elite": return "Elite"
		&"boss": return "Chefe"
	return "Desconhecido"

static func trait_summary(entry: Dictionary) -> String:
	var parts := PackedStringArray()
	var resistances: Dictionary = entry.get("resistances", {})
	for key in resistances:
		parts.append("%s %+.0f%%" % [stat_name(str(key)), float(resistances[key]) * 100.0])
	var weaknesses: Dictionary = entry.get("weaknesses", {})
	for key in weaknesses:
		parts.append("Fraqueza: %s %+.0f%%" % [stat_name(str(key)), absf(float(weaknesses[key])) * 100.0])
	for raw_id in entry.get("abilities", []):
		var ability := Content.get_ability(StringName(raw_id))
		parts.append("Habilidade: %s" % (ability.display_name if ability != null else str(raw_id)))
	for raw_id in entry.get("passives", []):
		var passive := Content.get_passive(StringName(raw_id))
		parts.append("Passiva: %s" % (passive.display_name if passive != null else str(raw_id)))
	for raw_id in entry.get("effects", []):
		parts.append("Efeito: %s" % str(raw_id))
	return "   ·   ".join(parts)

static func stat_name(key: String) -> String:
	return key.trim_prefix("resist_").replace("_", " ").capitalize()

static func reward_summary(rewards: Variant) -> String:
	if not rewards is Dictionary or rewards.is_empty():
		return ""
	var result := "%d–%d moedas, %d XP" % [int(rewards.get("coins_min", 0)), int(rewards.get("coins_max", 0)), int(rewards.get("experience", 0))]
	var drops: Variant = rewards.get("drops", [])
	for drop in drops:
		if drop is Dictionary:
			result += ", " + String(drop.get("item_id", &""))
	return result
