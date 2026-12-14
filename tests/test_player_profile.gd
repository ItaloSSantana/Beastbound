extends SceneTree

const ProfileManagerScript = preload("res://scripts/profile/player_profile_manager.gd")
const ProfileScene = preload("res://scenes/profile/PlayerProfile.tscn")
const WelcomeGuide = preload("res://scripts/tutorial/tutorial_guide_overlay.gd")

class DummyHero:
	extends RefCounted
	var id: StringName
	var display_name: String
	var is_unlocked: bool
	func _init(p_id: StringName, p_name: String, p_unlocked: bool) -> void:
		id = p_id
		display_name = p_name
		is_unlocked = p_unlocked

class DummyRoster:
	extends Node
	func is_unlocked(hero_id: StringName) -> bool:
		return hero_id in [&"tigran", &"fyra"]
	func get_roster() -> Array:
		return [DummyHero.new(&"tigran", "Maeron", true), DummyHero.new(&"fyra", "Nyrelle", true), DummyHero.new(&"brutus", "Bramor", false)]

var _failures := 0
var _assertions := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var roster := DummyRoster.new()
	roster.name = "HeroRoster"
	root.add_child(roster)
	if FileAccess.file_exists("user://profile_stage4_test.cfg"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://profile_stage4_test.cfg"))
	var manager := ProfileManagerScript.new()
	manager.name = "PlayerProfile"
	manager.persistence_test_path = "user://profile_stage4_test.cfg"
	root.add_child(manager)
	await process_frame

	var fresh: Dictionary = manager.call("get_profile")
	_check(not str(fresh.get("profile_id", "")).is_empty(), "novo perfil tem id local")
	_check(fresh.get("level", 0) == 1 and fresh.get("experience", -1) == 0, "perfil começa no nível 1 sem XP")
	_check(fresh.get("statistics", {}).is_empty(), "estatísticas históricas não são inventadas")

	var invalid: Variant = manager.call("update_identity", "x", &"tigran")
	_check(invalid == false, "nome curto rejeitado")
	_check(not manager.call("update_identity", "Bea", &"brutus"), "avatar não recrutado rejeitado")
	_check(manager.call("update_identity", " Bea   Silva ", &"fyra"), "nome normalizado e avatar recrutado salvos")

	var awarded: Dictionary = manager.call("grant_account_xp", "phase:first:normal:1-1", &"phase_victory", 120)
	_check(bool(awarded.get("ok", false)) and int(awarded.get("level", 0)) == 2, "XP real sobe nível da conta")
	var duplicate: Dictionary = manager.call("grant_account_xp", "phase:first:normal:1-1", &"phase_victory", 120)
	_check(bool(duplicate.get("duplicate", false)), "repetição de evento não duplica XP")
	_check(manager.call("grant_account_xp", "bad:source", &"debug", 999).get("ok", false) == false, "origem de XP desconhecida rejeitada")
	_check(manager.call("record_stat", &"phases_won", "phase:first:normal:1-1", 1), "evento registra métrica de fase")
	_check(manager.call("record_stat", &"phases_won", "phase:first:normal:1-1", 1), "evento repetido de estatística idempotente")
	_check(not manager.call("record_stat", &"damage_dealt", "damage:1", 1), "métrica não configurada é rejeitada")
	_check(manager.call("add_offline_time", 3600, "offline:sample:1"), "tempo offline confirmado é registrado")
	_check(manager.call("add_offline_time", 3600, "offline:sample:1"), "tempo offline repetido não duplica")
	var gameplay_event: Dictionary = manager.call("record_gameplay_event", "enemy:reward-unique-1", &"enemy_defeat", 15, {"enemies_defeated": 1, "equipment_obtained": 2})
	_check(bool(gameplay_event.get("ok", false)), "evento de gameplay registra XP e múltiplas métricas atomicamente")
	var duplicate_gameplay_event: Dictionary = manager.call("record_gameplay_event", "enemy:reward-unique-1", &"enemy_defeat", 15, {"enemies_defeated": 1, "equipment_obtained": 2})
	_check(bool(duplicate_gameplay_event.get("duplicate", false)), "evento de gameplay repetido não duplica XP nem métricas")
	manager.call("_process", 62.4)
	var before_reload: Dictionary = manager.call("get_profile")
	_check(int(before_reload.get("time_active_seconds", 0)) >= 62, "tempo ativo é persistido em lotes")
	root.remove_child(manager)
	manager.free()
	manager = ProfileManagerScript.new()
	manager.name = "PlayerProfile"
	manager.persistence_test_path = "user://profile_stage4_test.cfg"
	root.add_child(manager)
	await process_frame
	var reloaded: Dictionary = manager.call("get_profile")
	_check(reloaded.get("profile_id") == fresh.get("profile_id"), "id persiste após recarga")
	_check(reloaded.get("display_name") == "Bea Silva" and reloaded.get("avatar_id") == "fyra", "identidade persiste")
	_check(int(reloaded.get("level", 0)) == 2 and int(reloaded.get("experience", -1)) == 15, "nível e XP persistem")
	_check(int(reloaded.get("statistics", {}).get("phases_won", 0)) == 1, "estatística persiste exatamente uma vez")
	_check(int(reloaded.get("statistics", {}).get("enemies_defeated", 0)) == 1 and int(reloaded.get("statistics", {}).get("equipment_obtained", 0)) == 2, "métricas de gameplay persistem sem duplicação")
	_check(int(reloaded.get("time_offline_seconds", 0)) == 3600, "tempo offline persiste exatamente uma vez")
	_check(int(reloaded.get("time_active_seconds", 0)) >= 62, "tempo ativo persiste")

	var view := ProfileScene.instantiate() as Control
	view.name = "ProfileViewTest"
	view.call("setup", manager)
	root.add_child(view)
	await process_frame
	_check(view.find_child("AccountExperienceBar", true, false) != null, "cena do perfil cria barra real de XP")
	_check(view.find_child("CampaignSection", true, false) != null, "cena mostra progressão da campanha")
	_check(view.find_child("StatisticsSection", true, false) != null, "cena mostra estatísticas registradas")
	_check(view.has_signal("close_requested") and view.has_signal("settings_requested") and view.has_signal("help_requested"), "cena expõe integração ao shell")
	_check(view.get_node_or_null("ProfileFrame/ProfileScroll") is ScrollContainer, "tela acomoda conteúdo em rolagem interna")
	var emblem_plate := view.get_node_or_null("ProfileFrame/RoyalEmblemPlate") as Control
	var title_plate := view.get_node_or_null("ProfileFrame/RoyalTitlePlate") as Control
	var close_button := view.get_node_or_null("ProfileFrame/CloseProfile") as Control
	_check(emblem_plate != null and title_plate != null and close_button != null, "cabeçalho separa ícone, título e fechamento")
	if emblem_plate != null and title_plate != null and close_button != null:
		var emblem := emblem_plate.get_node_or_null("RoyalEmblem") as Control
		_check(emblem != null and emblem_plate.get_global_rect().encloses(emblem.get_global_rect()), "ícone fica dentro de sua placa")
		_check(not emblem_plate.get_global_rect().intersects(title_plate.get_global_rect()) and not title_plate.get_global_rect().intersects(close_button.get_global_rect()), "placas do cabeçalho não se sobrepõem")
	var identity_actions := view.find_child("ProfileIdentityActions", true, false) as HBoxContainer
	_check(identity_actions != null and identity_actions.get_theme_constant("separation") >= 14, "ações do perfil têm espaçamento interno")
	var reference := preload("res://scripts/profile/profile_reference_art.gd")
	if reference.texture("frame") != null:
		var original := reference.texture("frame") as Texture2D
		var slim := reference.slim_frame_texture(original) as Texture2D
		_check(slim != null and slim != original and slim.get_size() == original.get_size(), "moldura fina mantém resolução sem sobrescrever o PNG original")
		_check(reference.slim_frame_texture(original) == slim, "moldura fina usa cache compartilhado")
		var rail := view.get_node_or_null("ProfileFrame/ReferenceTopRail") as TextureRect
		_check(rail != null and rail.texture is AtlasTexture, "moldura PNG possui continuidade superior")
	var bottom_gem := view.get_node_or_null("ProfileFrame/RoyalBottomGem") as TextureRect
	_check(bottom_gem != null and bottom_gem.visible and bottom_gem.texture == reference.matching_gem_texture(), "gema inferior usa a mesma pintura do título")
	if bottom_gem != null:
		_check(absf(bottom_gem.position.x + bottom_gem.size.x * 0.5 - 512.0) < 1.0, "gema inferior centralizada")
	var editor := view.find_child("IdentityEditor", true, false) as VBoxContainer
	var edit := view.find_child("EditIdentity", true, false) as Button
	_check(editor != null and not editor.visible and edit != null, "editor de identidade inicia recolhido")
	if editor != null and edit != null:
		edit.pressed.emit()
		_check(editor.visible, "ação de edição revela os campos")
		edit.pressed.emit()
		_check(not editor.visible, "ação de edição recolhe os campos")
	var shortcuts := view.find_child("ProfileShortcutGrid", true, false) as GridContainer
	_check(shortcuts != null and shortcuts.columns == 4 and shortcuts.get_child_count() == 8, "atalhos mantêm oito ações em duas linhas")
	await process_frame
	await process_frame
	var xp_bar := view.find_child("AccountExperienceBar", true, false) as ProgressBar
	var xp_value := view.find_child("AccountExperienceValue", true, false) as Label
	_check(xp_bar != null and xp_value != null, "XP possui barra e contador")
	if xp_bar != null and xp_value != null:
		_check(not xp_bar.get_global_rect().intersects(xp_value.get_global_rect()), "contador de XP não fica encoberto pelo preenchimento")
	var active_value := view.find_child("ProfileActiveTimeValue", true, false) as Label
	var offline_value := view.find_child("ProfileOfflineTimeValue", true, false) as Label
	_check(active_value != null and offline_value != null and active_value.autowrap_mode == TextServer.AUTOWRAP_OFF and offline_value.autowrap_mode == TextServer.AUTOWRAP_OFF, "tempos permanecem em linhas horizontais")
	if active_value != null and offline_value != null:
		_check(active_value.size.y <= 64 and offline_value.size.y <= 64, "valores de tempo não expandem a altura das linhas")
	var profile_scroll := view.get_node_or_null("ProfileFrame/ProfileScroll") as ScrollContainer
	if profile_scroll != null and shortcuts != null:
		_check(shortcuts.get_global_rect().end.y <= profile_scroll.get_global_rect().end.y + 2.0, "oito atalhos cabem no perfil fechado sem rolagem")
		var frame := view.get_node_or_null("ProfileFrame") as Control
		if frame != null:
			_check(frame.get_global_rect().end.y - profile_scroll.get_global_rect().end.y >= 65.0, "conteúdo mantém respiro antes do ornamento inferior")
	var welcome := WelcomeGuide.new() as Control
	welcome.call("setup", null, &"first_access", {"id": "welcome", "title": "Boas-vindas", "body": "Comece sua aventura."}, view)
	root.add_child(welcome)
	await process_frame
	var welcome_name := welcome.find_child("WelcomePlayerName", true, false) as LineEdit
	_check(welcome_name != null and welcome.find_child("WelcomeAvatar", true, false) is OptionButton, "primeiro acesso permite personalização opcional de nome e avatar")
	if welcome_name != null:
		welcome_name.text = "Nova Jornada"
		welcome.call("_continue")
		_check(str(root.get_node("PlayerProfile").call("get_profile").get("display_name", "")) == "Nova Jornada", "nome do primeiro acesso é salvo pelo gerenciador de perfil")
	var optional_welcome := WelcomeGuide.new() as Control
	optional_welcome.call("setup", null, &"first_access", {"id": "welcome", "title": "Boas-vindas", "body": "Comece sua aventura."}, view)
	root.add_child(optional_welcome)
	await process_frame
	optional_welcome.call("_continue")
	_check(str(root.get_node("PlayerProfile").call("get_profile").get("display_name", "")) == "Nova Jornada", "continuar sem nome mantém a personalização opcional")
	root.remove_child(view)
	view.free()
	root.remove_child(manager)
	manager.free()
	var corrupt_path := "user://profile_corrupt_test.cfg"
	var corrupt_file := FileAccess.open(corrupt_path, FileAccess.WRITE)
	corrupt_file.store_string("[profile\ndata = broken = [\n")
	corrupt_file.close()
	var corrupt_manager := ProfileManagerScript.new()
	corrupt_manager.name = "PlayerProfileCorruptTest"
	corrupt_manager.persistence_test_path = corrupt_path
	root.add_child(corrupt_manager)
	await process_frame
	_check(not corrupt_manager.call("update_identity", "Should Not Save", &"tigran"), "save corrompido fica somente leitura")
	_check(FileAccess.get_file_as_string(corrupt_path) == "[profile\ndata = broken = [\n", "arquivo corrompido não é sobrescrito")

	print("Player profile assertions: %d, failures: %d" % [_assertions, _failures])
	if _failures > 0:
		quit(1)
	else:
		quit(0)

func _check(condition: bool, description: String) -> void:
	_assertions += 1
	if not condition:
		_failures += 1
		push_error("FAIL: " + description)
	else:
		print("PASS: " + description)
