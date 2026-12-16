extends RefCounted
const Catalog = preload("res://scripts/rewards/item_catalog.gd")
const Presentation = preload("res://scripts/ui/equipment_presentation.gd")
var _rewards: Node
var _roster: Node
func configure(rewards: Node, roster: Node) -> void:
	_rewards = rewards
	_roster = roster
func available() -> bool:
	return is_instance_valid(_rewards) and _rewards.has_method("preview_equipment_transfer") and _rewards.has_method("transfer_equipment")
func destinations(source_id: StringName) -> Array:
	var result: Array = []
	for profile in _roster.call("get_roster"):
		if profile.is_unlocked and profile.id != source_id:
			result.append(profile)
	return result
func hero_name(hero_id: StringName) -> String:
	var profile := _roster.call("get_profile", hero_id) as HeroProfile
	return profile.display_name if profile != null else String(hero_id)
func preview(source_id: StringName, destination_id: StringName, item_id: StringName) -> Dictionary:
	if not available():
		return {"ok": false, "error": "Transferência indisponível."}
	var result: Dictionary = _rewards.call("preview_equipment_transfer", source_id, destination_id, item_id)
	if not bool(result.get("ok", false)):
		return result
	var lines := PackedStringArray(["Origem · %s" % hero_name(source_id), "Destino · %s" % hero_name(destination_id)])
	var source_before: Dictionary = result.get("source_before", {})
	var source_after: Dictionary = result.get("source_after", {})
	var destination_before: Dictionary = result.get("destination_before", {})
	var destination_after: Dictionary = result.get("destination_after", {})
	for stat in ["hp", "physical", "magic", "armor", "magic_defense"]:
		var source_delta := float(source_after.get(stat, 0.0)) - float(source_before.get(stat, 0.0))
		var destination_delta := float(destination_after.get(stat, 0.0)) - float(destination_before.get(stat, 0.0))
		if is_zero_approx(source_delta) and is_zero_approx(destination_delta):
			continue
		lines.append("%s: origem %s · destino %s" % [Catalog.STAT_LABELS.get(stat, stat), Presentation.stat_value(stat, source_delta, true), Presentation.stat_value(stat, destination_delta, true)])
	for displaced in result.get("displaced_item_ids", []):
		var displaced_item := Catalog.get_item(StringName(displaced))
		if displaced_item != null:
			lines.append("Retorna ao inventário: %s" % displaced_item.display_name)
	return {"ok": true, "text": "\n".join(lines)}
func confirm(source_id: StringName, destination_id: StringName, item_id: StringName) -> Dictionary:
	if not available() or destination_id.is_empty():
		return {"ok": false, "error": "Transferência indisponível."}
	return _rewards.call("transfer_equipment", source_id, destination_id, item_id)
