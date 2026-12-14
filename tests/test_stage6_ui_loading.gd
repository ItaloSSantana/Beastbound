extends SceneTree

const RecordsScene = preload("res://scenes/profile/Stage6Records.tscn")
const PresetsScene = preload("res://scenes/hero_details/BuildPresets.tscn")
const Art = preload("res://scripts/profile/profile_reference_art.gd")

var _checks := 0
var _failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	await process_frame
	for resource_path in [
		"res://ui/emerald/boss_diamond.svg",
		"res://ui/energy_bolt.svg",
		"res://ui/emerald/hero_selected.svg",
		"res://fonts/emerald/body.tres",
		"res://ui/emerald/premium/secondary_royal_frame.svg",
		"res://ui/emerald/premium/secondary_royal_card.svg",
		"res://ui/emerald/premium/secondary_royal_medal.svg",
		"res://ui/emerald/premium/secondary_royal_portrait.svg",
	]:
		_check(ResourceLoader.load(resource_path) != null, "recurso usado pela interface carrega: %s" % resource_path)
	_check(ResourceLoader.load("res://Main.tscn") != null, "shell principal pode ser carregado com as dependências da aventura")
	for mode in [&"achievements", &"objectives", &"collections", &"history"]:
		var view := RecordsScene.instantiate() as Control
		view.call("setup", mode)
		root.add_child(view)
		await process_frame
		_check(view.get_node_or_null("Stage6Frame/Stage6Scroll/Stage6Content") != null, "%s renderiza a estrutura principal" % String(mode))
		_check(view.get_node_or_null("Stage6Frame/CloseStage6") != null, "%s disponibiliza fechamento" % String(mode))
		if mode in [&"achievements", &"objectives", &"collections", &"history"]:
			var emblem_plate := view.get_node_or_null("Stage6Frame/RoyalEmblemPlate") as Control
			var title_plate := view.get_node_or_null("Stage6Frame/RoyalTitlePlate") as Control
			var close_button := view.get_node_or_null("Stage6Frame/CloseStage6") as Control
			var bottom_gem := view.get_node_or_null("Stage6Frame/RoyalBottomGem") as TextureRect
			_check(bottom_gem != null and bottom_gem.visible and bottom_gem.texture == Art.matching_gem_texture(), "registros usam a mesma gema inferior do Perfil")
			_check(emblem_plate != null and title_plate != null and close_button != null, "conquistas possuem placas independentes no cabeçalho")
			if emblem_plate != null and title_plate != null and close_button != null:
				_check(not emblem_plate.get_global_rect().intersects(title_plate.get_global_rect()) and not title_plate.get_global_rect().intersects(close_button.get_global_rect()), "ornamentos e fechamento não invadem placas vizinhas")
		if mode == &"achievements" and root.get_node_or_null("PermanentProgressManager") != null:
			_check(view.find_child("AchievementOverview", true, false) != null, "conquistas exibem resumo real de progresso")
		if mode == &"objectives":
			_check(view.find_child("AchievementOverview", true, false) == null, "objetivos preservam apresentação anterior")
		view.queue_free()
		await process_frame
	var host := Control.new()
	root.add_child(host)
	var shade := ColorRect.new()
	host.add_child(shade)
	var chrome := Art.page_chrome(host, Rect2(28, 76, 1024, 1768), "TESTE", "party", preload("res://ui/emerald/hero_crest.svg"))
	var body := Control.new()
	host.add_child(body)
	_check(shade.get_index() < chrome.get_index() and chrome.get_index() < body.get_index(), "moldura Royal fica acima do véu e abaixo do conteúdo")
	_check(chrome.get_node_or_null("RoyalTitlePlate") != null and chrome.get_node_or_null("RoyalBottomGem") != null, "páginas funcionais usam os ornamentos compartilhados")
	_check(chrome.mouse_filter == Control.MOUSE_FILTER_IGNORE, "moldura não captura interação")
	var royal_title := chrome.get_node("RoyalPageTitle") as Label
	var royal_plate := chrome.get_node("RoyalTitlePlate") as TextureRect
	_check(royal_plate.get_global_rect().encloses(royal_title.get_global_rect()), "título fica dentro da placa ilustrada")
	host.queue_free()
	await process_frame
	var presets := PresetsScene.instantiate() as Control
	presets.call("setup", &"tigran")
	root.add_child(presets)
	await process_frame
	_check(presets.get_node_or_null("BuildPresetsFrame") != null, "modal de presets abre para o herói selecionado")
	_check(presets.get_node_or_null("RoyalPageChrome/RoyalTitlePlate") != null and presets.get_node_or_null("RoyalPageChrome/RoyalBottomGem") != null and presets.get_node_or_null("ClosePresets") != null, "presets usam a moldura Royal completa")
	_check(presets.find_child("BuildPresetListScroll", true, false) != null, "lista de presets é rolável")
	_check(presets.find_child("BuildPresetPreview", true, false) != null, "prévia de atributos e restrições está disponível")
	_check(presets.find_child("ApplyPresetDialog", true, false) != null or _has_confirmation(presets), "aplicar preset exige confirmação")
	presets.queue_free()
	await process_frame
	print("Stage 6 UI loading: %d checks, %d failures" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)

func _has_confirmation(root_node: Node) -> bool:
	for child in root_node.get_children():
		if child is ConfirmationDialog:
			return true
		if _has_confirmation(child):
			return true
	return false

func _check(condition: bool, label: String) -> void:
	_checks += 1
	if condition:
		print("PASS: " + label)
	else:
		_failures += 1
		push_error("FAIL: " + label)
