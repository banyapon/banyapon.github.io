extends "res://tools/pack_repaired_sprites.gd"
func _initialize() -> void:
	for who in ["nessa","bram","mera","torv","lira","edrick"]:
		pack("villager_"+who,"villager_"+who,["idle","walk"],Vector2i(280,360),280.0,who)
	quit()
