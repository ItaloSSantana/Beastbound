extends SceneTree

const Attributes = preload("res://scripts/combat/combat_attributes.gd")

func _initialize() -> void:
	var base := Attributes.base_values(&"tigran", 100, 20, 5, 1.0)
	var modifiers := {"equipment": {"physical": 10.0, "percent": {"physical": 0.2}}, "skills": {"multiply": {"physical": 1.5}}}
	var resolved := Attributes.resolve(base, modifiers)
	if not is_equal_approx(float(resolved["physical"]), 54.0) or float(base["physical"]) != 20.0:
		printerr("FAIL: composição de modificadores")
		quit(1)
		return
	var target := Attributes.base_values(&"slime", 100, 10, 5, 1.0)
	if Attributes.damage(resolved, target, 0.0, 1.0, 1.0) != 49:
		printerr("FAIL: dano físico")
		quit(1)
		return
	var critical_stats := base.duplicate()
	critical_stats["crit"] = 1.0
	var critical := Attributes.resolve_attack(critical_stats, target, 0.0, 0.0, 1.0)
	if int(critical["damage"]) != 25 or not bool(critical["critical"]):
		printerr("FAIL: crítico antes da defesa")
		quit(1)
		return
	target["dodge"] = 1.0
	var avoided := Attributes.resolve_attack(resolved, target, 0.9, 0.0, 0.0)
	if int(avoided["damage"]) != 0 or not bool(avoided["dodged"]):
		printerr("FAIL: esquiva causou dano")
		quit(1)
		return
	target["dodge"] = 0.0
	var elemental := Attributes.base_values(&"fyra", 100, 0, 0, 1.0)
	elemental["damage_fire"] = 100.0
	target["resist_fire"] = -0.25
	if Attributes.damage(elemental, target, 0.0, 1.0, 1.0) != 125:
		printerr("FAIL: vulnerabilidade elemental")
		quit(1)
		return
	target["block"] = 1.0
	target["block_efficiency"] = 0.5
	if Attributes.damage(elemental, target, 0.0, 1.0, 0.0) != 63:
		printerr("FAIL: bloqueio elemental")
		quit(1)
		return
	var hero := CharacterCatalog.create_profile(&"tigran")
	hero.level = 3
	hero.refresh_level_stats()
	hero.attribute_modifiers = {"equipment": {"physical": 10.0, "percent": {"physical": 0.2}}, "skills": {"multiply": {"physical": 1.5}}}
	var breakdown := hero.attribute_breakdown("physical")
	var total := 0.0
	for part in ["base", "growth", "equipment", "skills", "affinity", "temporary"]:
		total += float(breakdown[part])
	if not is_equal_approx(total, float(breakdown["total"])) or not is_equal_approx(total, float(hero.effective_attributes()["physical"])):
		printerr("FAIL: composição não corresponde ao total")
		quit(1)
		return
	hero.attribute_modifiers = {}
	var power_before := Attributes.combat_power(hero.effective_attributes())
	hero.attribute_modifiers = {"equipment": {"physical": 10.0}}
	if Attributes.combat_power(hero.effective_attributes()) <= power_before:
		printerr("FAIL: poder não reflete aumento ofensivo")
		quit(1)
		return
	var unit := hero.create_combatant()
	if hero.effective_attributes() != unit.attributes():
		printerr("FAIL: perfil e combatente divergem")
		quit(1)
		return
	unit.attribute_modifiers["equipment"]["physical"] = 99.0
	if float(hero.attribute_modifiers["equipment"]["physical"]) != 10.0:
		printerr("FAIL: modificadores compartilhados por referência")
		quit(1)
		return
	hero.attribute_modifiers = {"equipment": {"hp": 100.0}}
	var health_unit := hero.create_combatant()
	if health_unit.max_hp != hero.max_hp + 100 or health_unit.current_hp != health_unit.max_hp:
		printerr("FAIL: vida máxima efetiva")
		quit(1)
		return
	health_unit.current_hp = 0
	health_unit.attribute_modifiers = {}
	health_unit.refresh_max_hp()
	if health_unit.current_hp != 0 or health_unit.max_hp != hero.max_hp:
		printerr("FAIL: remover bônus ressuscitou combatente ou acumulou vida")
		quit(1)
		return
	health_unit.current_hp = 10
	health_unit.attribute_modifiers = {"temporary": {"regen": 2.0, "healing_received": -0.5}}
	health_unit.refresh_max_hp()
	health_unit.current_hp = 10
	if health_unit.advance_regeneration(0.5) != 0 or health_unit.advance_regeneration(0.5) != 1:
		printerr("FAIL: regeneração fracionária")
		quit(1)
		return
	health_unit.current_hp = 0
	if health_unit.receive_healing(100.0) != 0:
		printerr("FAIL: cura ressuscitou combatente")
		quit(1)
		return
	print("PASS: atributos, modificadores, dano, esquiva, vulnerabilidade e bloqueio")
	quit(0)
