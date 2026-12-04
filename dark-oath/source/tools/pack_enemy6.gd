extends "res://tools/pack_repaired_sprites.gd"
func _initialize() -> void:
	pack("enemy6_complete_redraw", "enemy6", ["idle", "walk", "attack", "hurt", "death"], Vector2i(520, 360), 285.0)
	pack("enemy6_walk_redraw", "enemy6", ["walk"], Vector2i(520, 360), 285.0)
	quit()
