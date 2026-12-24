extends SceneTree

const UI = preload("res://tests/talent_ui_fixture.gd")
const Talents = preload("res://scripts/heroes/talent_catalog.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", message])
	if not ok:
		failures += 1

func _run() -> void:
	var preview := await UI.open(self)
	check(preview != null, "Tela de progressão abre")
	if preview == null:
		quit(1)
		return
	var scroll := preview.get("_scroll") as ScrollContainer
	var detail := preview.get("_detail") as Label
	check(UI.select(preview, "force"), "Seleciona talento")
	await process_frame
	await process_frame
	var panel := detail.get_parent().get_parent() as Control
	var position_before := panel.global_position
	var bar := scroll.get_v_scroll_bar()
	var limit := maxi(0, int(ceilf(bar.max_value - bar.page)))
	scroll.scroll_vertical = limit
	await process_frame
	check(scroll.scroll_vertical > 0 and panel.global_position.is_equal_approx(position_before), "Detalhes permanecem fixos durante a rolagem dos níveis")
	var before := scroll.scroll_vertical
	check(UI.select(preview, "king"), "Seleciona talento do nível 100")
	await process_frame
	await process_frame
	var expected_effect := Talents.get_effect(StringName(preview.get("preview_hero_id")), &"king")
	check(detail.text == expected_effect, "Descrição corresponde ao talento selecionado")
	check(absi(scroll.scroll_vertical - before) <= 3, "Seleção preserva rolagem")
	quit(1 if failures else 0)
