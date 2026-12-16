extends SceneTree

const EnemyAnimation = preload("res://scripts/combat/enemy_sprite_animation.gd")
var failures := 0

func _init() -> void:
	call_deferred("_run")

func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _run() -> void:
	var texture := ImageTexture.create_from_image(Image.create(1536, 800, false, Image.FORMAT_RGBA8))
	var first := EnemyAnimation.new()
	var second := EnemyAnimation.new()
	root.add_child(first)
	root.add_child(second)
	first.setup(texture, Vector2(108, 88))
	second.setup(texture, Vector2(108, 88))
	_check(first.sprite_frames == second.sprite_frames, "Atlas frames should be shared")
	for key in [&"idle", &"walk", &"attack", &"hit", &"die"]:
		_check(first.sprite_frames.get_frame_count(key) == 12, "Expected 12 frames per row")
	first.advance(0.25, &"encounter", Vector2.ZERO)
	_check(first.animation == &"walk" and second.animation == &"idle", "Independent animation state")
	first.set_alive(false)
	first.advance(0.6, &"victory", Vector2.ZERO)
	_check(is_zero_approx(first.modulate.a) and is_equal_approx(second.modulate.a, 1.0), "Independent death fade")
	first.set_alive(true)
	_check(first.animation == &"idle" and is_equal_approx(first.modulate.a, 1.0), "Respawn resets opacity")
	first.queue_free()
	second.queue_free()
	print("Enemy sprite animation: %d failures" % failures)
	quit(1 if failures > 0 else 0)
