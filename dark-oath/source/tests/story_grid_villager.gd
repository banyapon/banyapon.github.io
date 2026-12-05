extends SceneTree
var failures: Array[String] = []
func _initialize() -> void:
	call_deferred("run")
func check(value: bool, message: String) -> void:
	if not value:
		failures.append(message)
		push_error(message)
func capture(name: String) -> void:
	if DisplayServer.get_name() != "headless":
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://client_%s.png" % name)
func run() -> void:
	root.size = Vector2i(1280, 720)
	var patch = root.get_node("PatchManager")
	var cat: Array = patch.chapters_catalog()
	check(cat.size() == 6, "Story catalog has 6 Act slots")
	check(cat[0]["roman"] == "ACT I" and cat[0]["installed"], "Act I always installed")

	var title = load("res://scenes/title.tscn").instantiate()
	root.add_child(title)
	await process_frame
	title._open_story_grid()
	await process_frame
	check(title._story_overlay.visible, "Story (Continue Mode) overlay opens")
	check(title._story_grid.get_child_count() == 6, "Story grid renders 6 Act cards")
	await capture("story_grid")
	title.queue_free()
	await process_frame

	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game._spawn_villagers()
	check(game.villagers.size() >= 2, "Villagers spawned")
	var elder = null
	var regular = null
	for v in game.villagers:
		if v.is_elder:
			elder = v
		elif regular == null:
			regular = v
	check(elder != null and regular != null, "Both elder and regular villagers present")
	check(regular.z_index < 0 and regular.z_as_relative, "Villagers render behind characters (z_index < 0)")
	elder.take_poke(999.0)
	check(not elder.dead and elder.hp >= 1.0, "Village elder Nessa cannot be killed")
	regular.take_poke(999.0)
	check(regular.dead and not regular._sprite.visible, "Regular villager dies and shatters (gib)")
	game.queue_free()
	await process_frame
	print("CLIENT_STORY_VILLAGER_TEST ", "PASS" if failures.is_empty() else failures)
	quit(0 if failures.is_empty() else 1)
