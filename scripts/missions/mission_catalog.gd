extends RefCounted

# IDs are stable save keys. Goals and rewards are provisional until Balance Lab.
const DEFINITIONS := [
	{"id":"d_kills","category":"daily","metric":"kills","title":"Caçador diário","description":"Derrote 30 inimigos","goal":30,"coins":120,"items":{"slime_jelly":3},"energy":0},
	{"id":"d_waves","category":"daily","metric":"waves","title":"Em marcha","description":"Vença 10 ondas","goal":10,"coins":100,"items":{},"energy":5},
	{"id":"d_chest","category":"daily","metric":"chests","title":"Tesouro do dia","description":"Abra 1 baú","goal":1,"coins":150,"items":{"mushroom_spore":2},"energy":0},
	{"id":"d_phase","category":"daily","metric":"phases","title":"Mais um passo","description":"Vença 1 fase","goal":1,"coins":150,"items":{"slime_jelly":4},"energy":0},
	{"id":"w_kills","category":"weekly","metric":"kills","title":"Caçada prolongada","description":"Derrote 300 inimigos","goal":300,"coins":700,"items":{"slime_jelly":12},"energy":0},
	{"id":"w_waves","category":"weekly","metric":"waves","title":"Marcha incansável","description":"Vença 100 ondas","goal":100,"coins":700,"items":{},"energy":10},
	{"id":"w_chests","category":"weekly","metric":"chests","title":"Colecionador de tesouros","description":"Abra 5 baús","goal":5,"coins":650,"items":{"mushroom_spore":10},"energy":0},
	{"id":"w_phases","category":"weekly","metric":"phases","title":"Exploradores","description":"Vença 10 fases","goal":10,"coins":800,"items":{"slime_jelly":10},"energy":0},
	{"id":"w_reforge","category":"weekly","metric":"reforges","title":"Novas possibilidades","description":"Realize 1 reforja","goal":1,"coins":250,"items":{"mushroom_spore":4},"energy":0},
	{"id":"w_enhance","category":"weekly","metric":"enhancements","title":"Aço fortalecido","description":"Aprimore equipamentos 5 vezes","goal":5,"coins":400,"items":{"slime_jelly":10},"energy":0},
	{"id":"j_first_phase","category":"journey","metric":"unique_phases","title":"Primeiros passos","description":"Conclua 1 fase inédita","goal":1,"coins":200,"items":{"slime_jelly":5},"energy":0},
	{"id":"j_chapter","category":"journey","metric":"chapters","title":"Uma nova região","description":"Conclua 1 capítulo","goal":1,"coins":1000,"items":{"mushroom_spore":10},"energy":0},
	{"id":"j_level","category":"journey","metric":"hero_level","title":"Herói em ascensão","description":"Alcance nível 10 com um herói","goal":10,"coins":600,"items":{"slime_jelly":10},"energy":0},
	{"id":"j_talents","category":"journey","metric":"talents","title":"Caminho escolhido","description":"Invista 5 pontos de talento em um herói","goal":5,"coins":400,"items":{"mushroom_spore":5},"energy":0},
	{"id":"j_bond","category":"journey","metric":"bond_level","title":"Laços fortalecidos","description":"Alcance nível 2 em um vínculo","goal":2,"coins":400,"items":{"slime_jelly":5},"energy":0},
	{"id":"j_reforge","category":"journey","metric":"reforges","title":"Mestre da transformação","description":"Realize sua primeira reforja","goal":1,"coins":200,"items":{"slime_jelly":5},"energy":0},
	{"id":"j_enhance","category":"journey","metric":"enhancements","title":"O primeiro aprimoramento","description":"Realize seu primeiro aprimoramento","goal":1,"coins":100,"items":{"slime_jelly":3},"energy":0},
]
const PERIODS := ["daily", "weekly", "journey"]
const EVENTS := ["kills","waves","phases","chests","reforges","enhancements"]

static func definition(id: String) -> Dictionary:
	for entry in DEFINITIONS:
		if entry["id"] == id:
			return entry.duplicate(true)
	return {}

# UTC midnight; Unix day zero is Thursday. Monday boundaries use day + 3.
static func period_key(category: String, now: int) -> int:
	var day := floori(float(now) / 86400.0)
	if category == "daily":
		return day
	if category == "weekly":
		return floori(float(day + 3) / 7.0)
	return 0

static func reset_at(category: String, key: int) -> int:
	if category == "daily":
		return (key + 1) * 86400
	if category == "weekly":
		return ((key + 1) * 7 - 3) * 86400
	return 0
