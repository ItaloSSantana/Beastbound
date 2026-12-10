extends SceneTree

func _initialize() -> void:
	var hero := CharacterCatalog.create_profile(&"tigran")
	hero.current_hp = 0
	hero.level = 2
	hero.refresh_level_stats()
	if hero.current_hp != 0:
		printerr("FAIL: crescimento ressuscitou herói derrotado")
		quit(1)
		return
	hero.current_hp = 100
	var previous_max := hero.max_hp
	hero.level = 3
	hero.refresh_level_stats()
	if hero.current_hp != 100 + hero.max_hp - previous_max:
		printerr("FAIL: crescimento não preservou dano recebido")
		quit(1)
		return
	print("PASS: saúde após crescimento de nível")
	quit(0)
