extends SceneTree
## Verifies enemy walk animation selection, cycle continuity and planted feet.
class WalkStage extends Node2D:
	var paused := true
	var range_indicator_mode := "off"
	func depth_to_y(_depth: float) -> float:
		return 300.0

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var stage := WalkStage.new()
	root.add_child(stage)
	var script = load("res://scripts/fighter.gd")
	var failures: Array[String] = []
	for row in 2:
		var id := "enemy1" if row == 0 else "boss1"
		var fighter = script.new()
		fighter.char_id = id
		fighter.game = stage
		fighter.team = 1
		fighter.is_boss = id == "boss1"
		stage.add_child(fighter)
		fighter.hide()
		var idle_height: float = fighter._frames["idle"][0]["tex"].get_image().get_used_rect().size.y
		fighter.state = script.State.WALK
		fighter._move_mag = 1.0
		fighter._walk_cycle_t = 0.001
		var seen: Array = []
		for step in 8:
			fighter._animate(0.0 if step == 0 else 1.0 / 9.6)
			fighter._sync(1.0)
			var texture: Texture2D = fighter._sprite.texture
			if fighter._anim != "walk":
				failures.append(id + " fell back to idle")
			if step < 4:
				seen.append(texture)
				var image := texture.get_image()
				var bottom := 0
				for y in image.get_height():
					for x in image.get_width():
						if image.get_pixel(x, y).a > 0.35:
							bottom = maxi(bottom, y)
				var foot: float = bottom - texture.get_height() * 0.5 + fighter._sprite.offset.y
				if absf(foot) > 2.0:
					failures.append(id + " foot anchor drift")
				preview(texture, fighter._sprite.offset, fighter._sprite.scale.abs() * 1.30, Vector2(385 + step * 240, 300 + row * 350))
			elif texture != seen[step % 4]:
				failures.append(id + " did not loop forward after four steps")
		for a in 4:
			for b in range(a + 1, 4):
				if seen[a] == seen[b]:
					failures.append(id + " repeated a frame within one cycle")
		fighter.state = script.State.IDLE
		fighter._animate(0)
		fighter._sync(1)
		preview(fighter._sprite.texture, fighter._sprite.offset, fighter._sprite.scale.abs() * 1.30, Vector2(130, 300 + row * 350))
		if idle_height <= 0:
			failures.append(id + " invalid reference texture")
	await process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://test_enemy_walk.png")
	print("ENEMY_WALK_TESTS: ", "PASS" if failures.is_empty() else failures)
	quit(0 if failures.is_empty() else 1)

func preview(texture: Texture2D, offset: Vector2, scale_vec: Vector2, pos: Vector2) -> void:
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.offset = offset
	sprite.scale = scale_vec
	sprite.position = pos
	root.add_child(sprite)
