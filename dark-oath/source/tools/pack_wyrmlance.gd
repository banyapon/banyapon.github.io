extends "res://tools/pack_repaired_sprites.gd"
func _initialize() -> void:
	pack("boss7_complete_redraw", "boss7", ["idle","walk","attack","hurt","death"], Vector2i(640,360), 300.0)
	quit()
