extends RefCounted
var _manager: Node
func configure(manager: Node) -> void:
	_manager = manager
func claim() -> Dictionary:
	return _manager.call("claim_pending_report") if is_instance_valid(_manager) else {"ok": false}
static func duration(seconds: int) -> String:
	return "%dh %02dmin" % [floori(float(seconds) / 3600.0), floori(float(seconds % 3600) / 60.0)]
static func team_text(report: Dictionary) -> String:
	var team: Variant = report.get("team", [])
	var names := PackedStringArray()
	for hero_variant in team:
		if hero_variant is Dictionary:
			names.append(str(hero_variant.get("id", "Herói")).capitalize())
	return " · ".join(names)
static func rewards_text(report: Dictionary) -> String:
	var rewards_text := PackedStringArray()
	for award_variant in report.get("experience_by_hero", []):
		var award: Dictionary = award_variant
		rewards_text.append("%s  +%s XP" % [str(award.get("display_name", "Herói")), String.num_int64(int(award.get("experience", 0)))])
	if int(report.get("coins", 0)) > 0:
		rewards_text.append("Moedas  +%s" % String.num_int64(int(report["coins"])))
	for material_variant in report.get("materials", {}):
		var quantity := int(report["materials"][material_variant])
		if quantity > 0:
			rewards_text.append("%s  ×%d" % [str(material_variant), quantity])
	for gear_variant in report.get("equipment", []):
		var gear: Dictionary = gear_variant
		rewards_text.append("%s  [%s]" % [str(gear.get("name", "Equipamento")), str(gear.get("rarity", "comum"))])
	if int(report.get("energy_recovered", 0)) > 0:
		rewards_text.append("Energia  +%d" % int(report["energy_recovered"]))
	if int(report.get("affinity_experience", 0)) > 0:
		rewards_text.append("Afinidade  +%d XP" % int(report["affinity_experience"]))
	if not (report.get("reserve_items", []) as Array).is_empty():
		rewards_text.append("Itens encaminhados à reserva  %d" % (report["reserve_items"] as Array).size())
	if int(report.get("pending_storage_count", 0)) > 0:
		rewards_text.append("Recompensas pendentes  %d" % int(report["pending_storage_count"]))
	return "\n".join(rewards_text) if not rewards_text.is_empty() else "Nenhuma recompensa de combate elegível."
