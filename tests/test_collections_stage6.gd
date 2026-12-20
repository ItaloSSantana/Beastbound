extends SceneTree

const ManagerScript = preload("res://scripts/collections/collection_manager.gd")
const ItemCatalog = preload("res://scripts/rewards/item_catalog.gd")
const TestCollectionPath := "user://stage6_collections_test.cfg"
const TestEconomyPath := "user://stage6_collections_economy.cfg"
const TestBestiaryPath := "user://stage6_collections_bestiary.cfg"
var _checks := 0
var _failures := 0

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	await process_frame
	var manager := ManagerScript.new()
	manager.persistence_test_path = TestCollectionPath
	root.add_child(manager)
	var economy := root.get_node("RewardManager")
	economy.set("persistence_test_path", TestEconomyPath)
	economy.call("_load_economy")
	var bestiary := root.get_node("BestiaryManager")
	bestiary.set("persistence_test_path", TestBestiaryPath)
	bestiary.call("_load_state")
	var enemies: Array[Dictionary] = manager.call("get_catalog", &"enemies")
	var public_ids: Array = []
	for entry in bestiary.call("get_catalog_entries", &"all"):
		public_ids.append(StringName(entry["enemy_id"]))
	var collection_ids: Array = []
	for entry in enemies:
		collection_ids.append(StringName(entry["id"]))
	public_ids.sort()
	collection_ids.sort()
	_check(collection_ids == public_ids and not public_ids.is_empty(), "coleção de inimigos reutiliza somente as entradas públicas do Bestiário")
	_check(not enemies[0].get("currently_owned", true), "inimigo não é tratado como posse de inventário")
	_check(not manager.call("record_item_obtained", &"invalid_item", 1, "bad:item"), "ID inexistente não entra na coleção")
	_check(not manager.call("record_item_obtained", &"slime_jelly", 0, "bad:quantity"), "quantidade inválida não entra na coleção")
	_check(manager.call("record_item_obtained", &"slime_jelly", 3, "loot:one"), "aquisição real de material é registrada")
	_check(manager.call("record_item_obtained", &"slime_jelly", 3, "loot:one"), "evento repetido é reconhecido sem duplicar histórico")
	var material: Dictionary = manager.call("get_entry", &"materials", &"slime_jelly")
	_check(bool(material.get("discovered", false)) and int(material.get("obtained_count", 0)) == 3, "descoberta e histórico permanecem separados da posse atual")
	_check(economy.call("grant_item", &"slime_jelly", 2), "fixture adiciona posse pelo RewardManager isolado")
	material = manager.call("get_entry", &"materials", &"slime_jelly")
	_check(bool(material.get("currently_owned", false)) and int(material.get("owned_quantity", 0)) == 2, "posse atual reflete Inventário/Reserva real")
	var rng := RandomNumberGenerator.new()
	rng.seed = 6106
	var rolled_gear := ItemCatalog._generate_from_template(rng, 10, 916106, ItemCatalog.TEMPLATES[0], 2)
	_check(manager.call("record_item_obtained", rolled_gear, 1, "loot:rolled-gear"), "equipamento aleatório registra aquisição na família do template")
	var equipment_entries: Array = manager.call("get_catalog", &"equipment")
	var gear_family: Dictionary = {}
	var individual_instance_listed := false
	for entry in equipment_entries:
		if entry.get("id") == rolled_gear:
			individual_instance_listed = true
		if entry.get("id") == manager.call("_equipment_collection_id", rolled_gear):
			gear_family = entry
	_check(equipment_entries.size() == ItemCatalog.get_item_ids().filter(func(id: StringName) -> bool: return ItemCatalog.get_item(id).category == "equipment").size() + ItemCatalog.TEMPLATES.size(), "quantidade de equipamentos da coleção é limitada aos itens fixos e templates")
	_check(not individual_instance_listed and not gear_family.is_empty(), "afixos aleatórios não criam entradas individuais")
	var family_id := StringName(gear_family.get("id", &""))
	ItemCatalog.instances.erase(rolled_gear)
	_check(manager.call("_load_state"), "estado reabre sem a instância aleatória desmontada")
	gear_family = manager.call("get_entry", &"equipment", family_id)
	_check(bool(gear_family.get("discovered", false)) and int(gear_family.get("obtained_count", 0)) == 1 and not bool(gear_family.get("currently_owned", true)), "família mantém descoberta e aquisição sem exigir posse do item antigo")
	_check(manager.call("record_hero_recruited", &"tigran", "recruit:tigran"), "herói recrutado é registrado pelo estado real do roster")
	_check(not manager.call("record_hero_recruited", &"luma", "recruit:luma:locked"), "herói bloqueado não pode ser registrado como obtido")
	var hero: Dictionary = manager.call("get_entry", &"heroes", &"tigran")
	_check(bool(hero.get("currently_owned", false)) and int(hero.get("obtained_count", 0)) == 1, "herói possuído mostra estado atual e aquisição histórica")
	var bond_manager := root.get_node("BondManager")
	var previous_bonds: Dictionary = bond_manager.get("_xp").duplicate(true)
	bond_manager.set("_xp", {"brutus|tigran": 500})
	_check(manager.call("record_bond_progress", &"brutus|tigran", "bond:war-bastion"), "vínculo válido com progresso é registrado")
	_check(not manager.call("record_bond_progress", &"unknown|pair", "bond:bad"), "vínculo inexistente é rejeitado")
	bond_manager.set("_xp", previous_bonds)
	_check(bestiary.call("record_encountered", &"slime", 1), "fixture descobre inimigo somente pelo Bestiário existente")
	enemies = manager.call("get_catalog", &"enemies")
	var slime: Dictionary = {}
	for entry in enemies:
		if entry.get("id") == &"slime":
			slime = entry
	_check(bool(slime.get("discovered", false)) and str(slime.get("display_name")) == "Slime", "coleção lê descoberta do Bestiário sem manter contador duplicado")
	_check(manager.call("_load_state"), "estado da coleção pode ser recarregado")
	material = manager.call("get_entry", &"materials", &"slime_jelly")
	_check(int(material.get("obtained_count", 0)) == 3, "contagem histórica persiste após recarga")
	_cleanup()
	manager.queue_free()
	print("Stage 6 collections: %d checks, %d failures" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)

func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		push_error("FAIL: " + label)
	else:
		print("PASS: " + label)

func _cleanup() -> void:
	for path in [TestCollectionPath, TestEconomyPath, TestBestiaryPath]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
