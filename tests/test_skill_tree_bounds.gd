extends SceneTree

const UI = preload("res://tests/talent_ui_fixture.gd")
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
	var rows := preview.get("_rows") as VBoxContainer
	var bar := scroll.get_v_scroll_bar()
	var limit := maxi(0, int(ceilf(bar.max_value - bar.page)))
	check(scroll.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED, "Sem rolagem horizontal")
	check(limit > 0, "Lista de níveis possui área rolável")
	scroll.scroll_vertical = limit
	await process_frame
	await process_frame
	check(scroll.scroll_vertical > 0, "Alcança os níveis finais")
	var final_row := rows.get_child(rows.get_child_count() - 2) as Control
	check(final_row.get_global_rect().position.y < scroll.get_global_rect().end.y, "Último nível alcançável")
	scroll.scroll_vertical = 0
	await process_frame
	check(scroll.scroll_vertical == 0, "Retorna ao início")
	quit(1 if failures else 0)
