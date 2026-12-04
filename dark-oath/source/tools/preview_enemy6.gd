extends SceneTree
func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	root.size = Vector2i(1280, 960)
	var scene := Control.new()
	root.add_child(scene)
	var background := ColorRect.new()
	background.color = Color("25232b")
	background.size = Vector2(1280, 960)
	scene.add_child(background)
	var rows := ["idle", "walk", "attack", "hurt", "death"]
	for row in 5:
		for col in 4:
			var sprite := Sprite2D.new()
			sprite.texture = load("res://art/sprites/enemy6/enemy6_%s_%d.png" % [rows[row],col+1])
			sprite.position = Vector2(160+col*320, 86+row*190)
			sprite.scale = Vector2.ONE * 0.5
			scene.add_child(sprite)
			var label := Label.new()
			label.text = "%s %d" % [rows[row].to_upper(), col+1]
			label.position = Vector2(130+col*320, 167+row*190)
			scene.add_child(label)
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://enemy6_redraw_preview.png")
	quit()
