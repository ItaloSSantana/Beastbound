extends RefCounted

var phase_id: StringName
var chapter_id: int
var phase_number: int
var wave_count: int
var is_boss: bool

func _init(p_chapter_id: int, p_phase_number: int, p_wave_count: int) -> void:
	chapter_id = p_chapter_id
	phase_number = p_phase_number
	phase_id = StringName("%d-%d" % [chapter_id, phase_number])
	is_boss = phase_number == 10
	wave_count = 1 if is_boss else clampi(p_wave_count, 10, 20)

func to_dictionary() -> Dictionary:
	return {
		"phase_id": phase_id,
		"chapter_id": chapter_id,
		"phase_number": phase_number,
		"wave_count": wave_count,
		"is_boss": is_boss,
	}
