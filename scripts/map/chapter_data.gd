extends RefCounted

const Balance = preload("res://scripts/combat/combat_balance.gd")
const PhaseDataScript = preload("res://scripts/map/phase_data.gd")

var chapter_id: int
var display_name: String
var biome_asset: String
var emblem_asset: String
var unlock_requirement: String
var phases: Array = []

func _init(
	p_chapter_id: int,
	p_display_name: String,
	p_biome_asset: String,
	p_emblem_asset: String,
	p_unlock_requirement: String
) -> void:
	chapter_id = p_chapter_id
	display_name = p_display_name
	biome_asset = p_biome_asset
	emblem_asset = p_emblem_asset
	unlock_requirement = p_unlock_requirement
	for phase_number in range(1, 11):
		phases.append(PhaseDataScript.new(chapter_id, phase_number, Balance.wave_count(phase_number)))

func get_phase(phase_number: int) -> Variant:
	if phase_number < 1 or phase_number > phases.size():
		return null
	return phases[phase_number - 1]

func get_phase_by_id(phase_id: StringName) -> Variant:
	for phase in phases:
		if phase.phase_id == phase_id:
			return phase
	return null

func to_dictionary() -> Dictionary:
	return {
		"chapter_id": chapter_id,
		"display_name": display_name,
		"biome_asset": biome_asset,
		"emblem_asset": emblem_asset,
		"unlock_requirement": unlock_requirement,
		"phase_count": phases.size(),
	}
