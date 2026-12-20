extends RefCounted
var _progress: Node
var _collections: Node
var _history: Node
var _roster: Node
func configure(progress: Node, collections: Node, history: Node, roster: Node) -> void:
	_progress = progress
	_collections = collections
	_history = history
	_roster = roster
func goals_available() -> bool:
	return is_instance_valid(_progress)
func collections_available() -> bool:
	return is_instance_valid(_collections)
func history_available() -> bool:
	return is_instance_valid(_history)
func goal_overview(kind: String) -> Dictionary:
	return _progress.call("get_overview", kind)
func goals(kind: String, category: StringName) -> Array:
	return _progress.call("get_entries", kind, category)
func collection_overview() -> Dictionary:
	return _collections.call("get_overview")
func collection_entries(category: StringName) -> Array:
	return _collections.call("get_catalog", category)
func lifetime() -> Dictionary:
	return _history.call("get_lifetime_stats")
func history(filters: Dictionary) -> Array:
	return _history.call("get_history", filters)
func report(id: String) -> Dictionary:
	return _history.call("get_report", id)
func compare_text(ids: Array[String]) -> String:
	if not history_available() or ids.size() != 2:
		return "Selecione exatamente dois relatórios."
	var comparison: Dictionary = _history.call("compare_reports", ids[0], ids[1])
	if not bool(comparison.get("comparable", false)):
		return str(comparison.get("reason", "Comparação indisponível."))
	var deltas: Dictionary = comparison.get("deltas", {})
	var lines: Array[String] = []
	for hero_id in deltas:
		var delta: Dictionary = deltas[hero_id]
		lines.append("%s: dano %+d • cura %+d" % [String(hero_id), int(delta.get("damage_dealt", 0)), int(delta.get("healing_effective", 0))])
	return "Relatório 2 menos relatório 1 • " + " | ".join(lines)

func metric_name(key: String) -> String:
	var names := {
		"bonds_developed": "Vínculos desenvolvidos",
		"bosses_defeated": "Chefes derrotados",
		"phases_won": "Fases vencidas",
		"difficulties_unlocked": "Dificuldades desbloqueadas",
		"enemies_defeated": "Inimigos derrotados",
		"equipment_enhancements": "Aprimoramentos",
		"equipment_equipped": "Equipamentos utilizados",
		"equipment_rarity_2": "Equipamentos de raridade 2",
		"equipment_rarity_4": "Equipamentos de raridade 4",
		"equipment_rarity_5": "Equipamentos de raridade 5",
		"forge_operations": "Operações no Ferreiro",
		"equipment_obtained": "Equipamentos obtidos",
		"hero_levels": "Níveis de heróis",
		"heroes_recruited": "Heróis recrutados",
		"effects_applied": "Efeitos aplicados",
		"talents_invested": "Talentos investidos",
		"formations_used": "Formações utilizadas",
		"bestiary_entries_discovered": "Descobertas no Bestiário",
		"regions_completed": "Regiões concluídas",
	}
	return str(names.get(key, key.replace("_", " ").capitalize()))

func format_metric(key: String, value: Variant) -> String:
	if key.ends_with("_rate") or key.ends_with("_share") or key.ends_with("_efficiency"):
		return "%.1f%%" % (float(value) * 100.0)
	if key.ends_with("_seconds"):
		return "%.1fs" % float(value)
	return str(value)

func current_history_filters(filters: Dictionary) -> Dictionary:
	var result := {}
	for key in ["difficulty", "phase", "result", "hero"]:
		var value := str(filters.get(key, ""))
		if not value.is_empty():
			result[key] = value
	return result

func hero_ids() -> Array[String]:
	var result: Array[String] = []
	if is_instance_valid(_roster):
		for profile in _roster.call("get_roster"):
			if profile != null and profile.is_unlocked:
				result.append(String(profile.id))
	return result

func hero_names() -> Array[String]:
	var result: Array[String] = []
	if is_instance_valid(_roster):
		for profile in _roster.call("get_roster"):
			if profile != null and profile.is_unlocked:
				result.append(String(profile.display_name))
	return result
