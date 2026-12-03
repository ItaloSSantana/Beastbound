extends RefCounted

const ChapterDataScript = preload("res://scripts/map/chapter_data.gd")

const CHAPTER_DEFINITIONS := [
	{
		"id": 1,
		"name": "Floresta Esmeralda",
		"biome": "forest_terrain.svg",
		"emblem": "chapter_esmeralda.svg",
	},
	{
		"id": 2,
		"name": "Cavernas de Cristal",
		"biome": "crystal_caverns.svg",
		"emblem": "chapter_cristal.svg",
	},
	{
		"id": 3,
		"name": "Vale das Cinzas",
		"biome": "ash_valley.svg",
		"emblem": "chapter_cinzas.svg",
	},
	{
		"id": 4,
		"name": "Montanhas Congeladas",
		"biome": "frozen_mountains.svg",
		"emblem": "chapter_gelo.svg",
	},
]

static func create_chapters() -> Array:
	var chapters: Array = []
	for definition in CHAPTER_DEFINITIONS:
		var chapter_id := int(definition["id"])
		var requirement := "Requisito de desbloqueio ainda não configurado."
		chapters.append(
			ChapterDataScript.new(
				chapter_id,
				String(definition["name"]),
				String(definition["biome"]),
				String(definition["emblem"]),
				requirement
			)
		)
	return chapters
