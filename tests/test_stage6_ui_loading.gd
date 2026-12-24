extends SceneTree

const RecordsScene = preload("res://scenes/profile/Stage6Records.tscn")
const PresetsScene = preload("res://scenes/hero_details/BuildPresets.tscn")
const BestiaryScene = preload("res://scenes/bestiary/Bestiary.tscn")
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
			var title_icon := view.get_node_or_null("Stage6Frame/Stage6TitleIcon") as Control
			var close_button := view.get_node_or_null("Stage6Frame/CloseStage6") as Control
			var frame := view.get_node("Stage6Frame") as Panel
			var style := frame.get_theme_stylebox("panel") as StyleBoxTexture
			_check(style != null and style.texture == preload("res://ui/figma_screens/dialog.png"), "registros usam a moldura do Figma")
			_check(title_icon != null and close_button != null, "cabeçalho Figma mantém ícone e fechamento nativos")
		if mode == &"achievements" and root.get_node_or_null("PermanentProgressManager") != null:
			_check(view.find_child("AchievementOverview", true, false) != null, "conquistas exibem resumo real de progresso")
		if mode == &"objectives":
			_check(view.find_child("AchievementOverview", true, false) == null and view.find_child("Stage6CategoryFilter", true, false) != null, "objetivos usam resumo compacto e filtro da referência")
		view.queue_free()
		await process_frame
	var bestiary := BestiaryScene.instantiate() as Control
	root.add_child(bestiary)
	await process_frame
	_check(bestiary.get_node_or_null("BestiaryFrame/BestiaryHeader") != null, "Bestiário usa o cabeçalho compacto da referência")
	_check(bestiary.find_child("BestiaryScroll", true, false) != null and bestiary.find_child("BestiaryFilters", true, false) != null, "Bestiário disponibiliza filtros e lista rolável")
	_check(bestiary.find_child("BestiaryEntries", true, false) != null and bestiary.find_child("CloseBestiary", true, false) != null, "Bestiário renderiza entradas e botão de fechar")
	var bestiary_header := bestiary.get_node("BestiaryFrame/BestiaryHeader") as PanelContainer
	_check(bestiary_header.get_theme_stylebox("panel") is StyleBoxFlat, "cabeçalho compacto evita comprimir os nove-patches da interface em 390 px")
	var close_bestiary := bestiary.get_node("BestiaryFrame/CloseBestiary") as Button
	var close_icon := close_bestiary.get_node_or_null("BestiaryCloseIcon") as TextureRect
	_check(close_icon != null and close_icon.texture != null and close_icon.size == Vector2(16, 16), "fechamento do Bestiário usa o ícone Figma em tamanho compacto")
	bestiary.queue_free()
	await process_frame
	var host := Control.new()
	root.add_child(host)
	var shade := ColorRect.new()
	host.add_child(shade)
	var chrome := Art.page_chrome(host, Rect2(28, 76, 1024, 1768), "TESTE", "party", preload("res://ui/emerald/hero_crest.svg"))
	var body := Control.new()
	host.add_child(body)
	_check(shade.get_index() < chrome.get_index() and chrome.get_index() < body.get_index(), "moldura Royal fica acima do véu e abaixo do conteúdo")
	_check(chrome.get_node_or_null("RoyalPageTitle") != null and chrome.get_theme_stylebox("panel") is StyleBoxTexture, "páginas funcionais usam a moldura compartilhada")
	_check(chrome.mouse_filter == Control.MOUSE_FILTER_IGNORE, "moldura não captura interação")
	var royal_title := chrome.get_node("RoyalPageTitle") as Label
	_check(chrome.get_global_rect().encloses(royal_title.get_global_rect()), "título fica dentro da moldura")
	host.queue_free()
	await process_frame
	var presets := PresetsScene.instantiate() as Control
	presets.call("setup", &"tigran")
	root.add_child(presets)
	await process_frame
	_check(presets.get_node_or_null("BuildPresetsFrame") != null, "modal de presets abre para o herói selecionado")
	_check(presets.get_node_or_null("RoyalPageChrome/RoyalPageTitle") != null and presets.get_node_or_null("ClosePresets") != null, "presets usam a moldura compartilhada")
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
