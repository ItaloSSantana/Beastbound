extends RefCounted

const ChapterDataScript = preload("res://scripts/map/chapter_data.gd")

const CHAPTER_DEFINITIONS := [
	{
		"id": 1,
		"name": "Floresta Esmeralda",
		"biome": "forest_terrain.svg",
		"emblem": "chapter_esmeralda.svg",
		"requirement": "Disponível desde o início.",
	},
	{
		"id": 2,
		"name": "Cavernas de Cristal",
		"biome": "crystal_caverns.svg",
		"emblem": "chapter_cristal.svg",
		"requirement": "Conclua a fase 1-10.",
	},
	{
		"id": 3,
		"name": "Vale das Cinzas",
		"biome": "ash_valley.svg",
		"emblem": "chapter_cinzas.svg",
		"requirement": "Conclua a fase 2-10.",
	},
	{
		"id": 4,
		"name": "Montanhas Congeladas",
		"biome": "frozen_mountains.svg",
		"emblem": "chapter_gelo.svg",
		"requirement": "Conclua a fase 3-10.",
	},
]

static func create_chapters() -> Array:
	var chapters: Array = []
	for definition in CHAPTER_DEFINITIONS:
		var chapter_id := int(definition["id"])
		var requirement := String(definition["requirement"])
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
