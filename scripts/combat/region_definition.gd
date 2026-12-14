class_name RegionDefinition
extends Resource

@export var region_id := 0
@export var display_name := ""
@export_multiline var description := ""
@export_file("*.svg", "*.png", "*.webp") var backdrop_path := ""
@export var parallax_paths: PackedStringArray = []
@export_file("*.ogg", "*.wav", "*.mp3") var music_path := ""
@export var enemy_ids: Array[StringName] = []
@export var material_ids: Array[StringName] = []
@export var boss_id: StringName = &""
@export var environment_effect_ids: Array[StringName] = []
@export var visual_identity: StringName = &""
