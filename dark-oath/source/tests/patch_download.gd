extends SceneTree
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var patch = root.get_node("PatchManager")
	var backup: Variant = FileAccess.get_file_as_bytes(patch.META) if FileAccess.file_exists(patch.META) else null
	patch.update_patch("http://127.0.0.1:8765/bundle/manifest.json")
	var deadline := Time.get_ticks_msec() + 30000
	while patch.busy and Time.get_ticks_msec() < deadline:
		await process_frame
	var success: bool = patch.installed and not patch.busy
	print("HTTP_PATCH_DOWNLOAD ", success, " ", patch.status)
	if success:
		var second = load("res://scripts/patch_manager.gd").new()
		root.add_child(second)
		success = second.installed
		print("HTTP_PATCH_CACHE_RESTORE ", success)
		second.queue_free()
		patch.update_patch("http://127.0.0.1:8765/bundle/missing-manifest.json")
		while patch.busy:
			await process_frame
		success = success and patch.installed and patch.content["actors"].size() == 7
		print("HTTP_PATCH_FAILURE_PRESERVES_INSTALLED ", success)
	if backup != null:
		FileAccess.open(patch.META,FileAccess.WRITE).store_buffer(backup)
	else:
		DirAccess.remove_absolute(patch.META)
	quit(0 if success else 1)
