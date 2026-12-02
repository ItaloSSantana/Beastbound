class_name CharacterCatalog
extends RefCounted

static func create_party() -> Array[CombatantData]:
	var party: Array[CombatantData] = []
	# Current HP begins at the values shown in the supplied Figma screen.
	party.append(CombatantData.new(&"tigran", "Tigran", false, 960, 130, 48, 0.95, 12, 840))
	party.append(CombatantData.new(&"fyra", "Fyra", false, 780, 142, 34, 1.15, 11, 615))
	return party
