extends RefCounted
## Act III runner. Content lives in the Act III PCK. This script stays in the base game.
var game: Node
var _scenery_nodes: Array[Node2D] = []
var _parallax: Array[Dictionary] = []
var _tint_entries: Array[Dictionary] = []

func setup(entering: bool) -> void:
	_ensure_signal_yard()
	_ensure_sold_gate()
	_ensure_wall_watch()
	_ensure_seal_forge()
	game.act = 3
	game.stage = 14 + game.act3_chapter
	if str(chapter().get("name", "")) == "THE SOLD GATE":
		game.stage = 19
	elif str(chapter().get("name", "")) == "THE WALL OF THE WATCH":
		game.stage = 20
	elif str(chapter().get("name", "")) == "THE SEAL-FORGE":
		game.stage = 21
	game.stage_limit = 5200.0
	game.act_one_complete = true
	game.act2_complete = true
	game.skill_mode_unlocked = true
	game.campaign.obstacles.clear()
	for npc in game.villagers:
		if is_instance_valid(npc):
			npc.queue_free()
	game.villagers.clear()
	for child in game.world.get_children():
		if child is Node2D and child.get_script() == null and child != game._camp_sprite:
			child.hide()
	for child in game.fg_layer.get_children():
		if child is Node2D:
			child.hide()
	game.fg_layer.show()
	_setup_parallax_scenery()
	apply_look()
	scroll()
	if entering:
		clean_enemies()
		place_party()
		game.wave = 0
		game.boss_started = false
		game.boss = null
		game.flow = "a3_ready"
		game.save_checkpoint()
		cutscene("intro")
	elif game.act3_complete:
		finish()
	elif game.flow == "a3_ashfen" or game.flow == "a3_malrec" or game.flow == "a3_doom":
		begin_ashfen()
	elif game.flow == "a3_ready":
		cutscene("intro")
	elif game.flow == "a3_after":
		cutscene("outro")
	var chap_name := str(chapter().get("name", ""))
	if chap_name == "THE SEAL-FORGE":
		print("STAGE21_READY")
	elif chap_name == "THE WALL OF THE WATCH":
		print("STAGE20_READY")
	elif chap_name == "THE SOLD GATE":
		print("STAGE19_READY")
	elif chap_name == "THE SIGNAL YARD":
		print("STAGE18_READY")

func _load_env_tex(path: String, with_mipmaps: bool = false) -> Texture2D:
	if not FileAccess.file_exists(path):
		return null
	var bytes := FileAccess.get_file_as_bytes(path)
	if bytes.is_empty():
		return null
	var img := Image.new()
	if img.load_png_from_buffer(bytes) != OK:
		return null
	if with_mipmaps:
		img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func _setup_parallax_scenery() -> void:
	for n in _scenery_nodes:
		if is_instance_valid(n):
			n.queue_free()
	_scenery_nodes.clear()
	_parallax.clear()
	_tint_entries.clear()
	var sky_tex := _load_env_tex("res://dlc/act3/env/sky_siege_tile.png", false)
	var moon_tex := _load_env_tex("res://dlc/act3/env/siege_moon.png", false)
	var dirt_tex := _load_env_tex("res://dlc/act3/env/ground_siege_tile.png", true)
	if game.bg_mat:
		if sky_tex:
			game.bg_mat.set_shader_parameter("sky_tex", sky_tex)
		if moon_tex:
			game.bg_mat.set_shader_parameter("moon_tex", moon_tex)
		if dirt_tex:
			game.bg_mat.set_shader_parameter("dirt_tex", dirt_tex)
		game.bg_mat.set_shader_parameter("cloister", 0.0)
		game.bg_mat.set_shader_parameter("foundry", 0.0)
		game.bg_mat.set_shader_parameter("spire", 0.0)
		game.bg_mat.set_shader_parameter("mint", 0.0)
		game.bg_mat.set_shader_parameter("village", 0.0)
	var castle := _load_env_tex("res://dlc/act3/env/castle.png", true)
	var tower := _load_env_tex("res://dlc/act3/env/tower.png", true)
	var wall := _load_env_tex("res://dlc/act3/env/ruined_wall.png", true)
	var banner := _load_env_tex("res://dlc/act3/env/banner.png", true)
	var rubble := _load_env_tex("res://dlc/act3/env/rubble.png", true)
	var max_x := float(game.stage_limit) + 400.0
	var horizon_y := float(game.play_top) - 20.0
	var chap_name := str(chapter().get("name", ""))
	if chap_name == "THE SEAL-FORGE":
		_spawn_seal_forge(max_x, horizon_y)
		return
	if chap_name == "THE WALL OF THE WATCH":
		_spawn_wall_watch(max_x, horizon_y)
		return
	if chap_name == "THE SOLD GATE":
		_spawn_sold_gate(max_x, horizon_y)
		return
	if chap_name == "THE SIGNAL YARD":
		_spawn_signal_yard(max_x, horizon_y)
		return
	if castle:
		var x := -200.0
		while x < max_x:
			_spawn_prop(game.world, castle, Vector2(x, horizon_y - 30.0), 0.42, 0.16, Color(0.55, 0.52, 0.58, 0.92), -8, Vector2(0, -220))
			x += 980.0
	if tower:
		var x := -40.0
		while x < max_x:
			var sc := 0.34 + float(int(x) % 5) * 0.03
			_spawn_prop(game.world, tower, Vector2(x, horizon_y + 10.0), sc, 0.36, Color(0.72, 0.7, 0.74, 0.95), -5, Vector2(0, -250))
			x += 460.0
	if wall:
		var x := 80.0
		while x < max_x:
			var flip := -1.0 if int(x / 80.0) % 2 == 0 else 1.0
			_spawn_prop(game.world, wall, Vector2(x, horizon_y + 46.0), 0.46, 0.62, Color(0.82, 0.8, 0.78, 1.0), -3, Vector2(0, -70), flip)
			x += 640.0
	if banner:
		var x := 260.0
		while x < float(game.stage_limit):
			var y := float(game.depth_to_y(0.08))
			_spawn_prop(game.world, banner, Vector2(x, y), 0.28, 0.82, Color(0.9, 0.82, 0.8, 1.0), 0, Vector2(0, -160))
			x += 740.0
	if rubble:
		var x := 420.0
		while x < float(game.stage_limit) - 80.0:
			var y := float(game.play_bottom) + 150.0
			_spawn_prop(game.fg_layer, rubble, Vector2(x, y), 0.42, 1.08, Color(0.35, 0.32, 0.34, 0.72), 0, Vector2(0, -20))
			x += 860.0

func _spawn_prop(parent: Node, tex: Texture2D, pos: Vector2, sc: float, factor: float, tint: Color, z_idx: int, offset: Vector2, flip: float = 1.0) -> void:
	var holder := Node2D.new()
	holder.position = pos
	holder.z_index = z_idx
	var spr := Sprite2D.new()
	spr.centered = true
	spr.texture = tex
	spr.offset = offset
	spr.scale = Vector2(flip * sc, sc)
	spr.modulate = tint
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	holder.add_child(spr)
	parent.add_child(holder)
	_scenery_nodes.append(holder)
	_parallax.append({"node": holder, "base": pos, "factor": factor})
	_tint_entries.append({"spr": spr, "base": tint})


func _spawn_signal_yard(max_x: float, horizon_y: float) -> void:
	# Posts and sagging cords are drawn here, so the yard still reads in the
	# web export when the Act III environment pack is not mounted.
	var x := 220.0
	var prev := Vector2.ZERO
	var first := true
	while x < float(game.stage_limit) - 80.0:
		var depth := 0.18 + float(int(x / 220.0) % 3) * 0.07
		var base := Vector2(x, float(game.depth_to_y(depth)))
		var holder := Node2D.new()
		holder.position = base
		holder.z_index = -2
		var pole := Polygon2D.new()
		pole.polygon = PackedVector2Array([Vector2(-7, -248), Vector2(7, -248), Vector2(9, 16), Vector2(-9, 16)])
		pole.color = Color(0.24, 0.13, 0.12)
		holder.add_child(pole)
		var cap := Polygon2D.new()
		cap.polygon = PackedVector2Array([Vector2(-30, -254), Vector2(30, -254), Vector2(30, -238), Vector2(-30, -238)])
		cap.color = Color(0.40, 0.16, 0.13)
		holder.add_child(cap)
		var lamp := Polygon2D.new()
		lamp.polygon = PackedVector2Array([Vector2(-11, -238), Vector2(11, -238), Vector2(8, -208), Vector2(-8, -208)])
		lamp.color = Color(0.95, 0.42, 0.16, 0.95)
		holder.add_child(lamp)
		game.world.add_child(holder)
		_scenery_nodes.append(holder)
		_parallax.append({"node": holder, "base": base, "factor": 0.74})
		if not first:
			var cord := Line2D.new()
			cord.width = 3.0
			cord.default_color = Color(0.74, 0.14, 0.12, 0.92)
			cord.joint_mode = Line2D.LINE_JOINT_ROUND
			cord.begin_cap_mode = Line2D.LINE_CAP_ROUND
			cord.end_cap_mode = Line2D.LINE_CAP_ROUND
			var a := prev + Vector2(0, -246)
			var b := base + Vector2(0, -246)
			var mid := (a + b) * 0.5 + Vector2(0, 42)
			cord.points = PackedVector2Array([a, a.lerp(mid, 0.5) + Vector2(0, 12), mid, mid.lerp(b, 0.5) + Vector2(0, 12), b])
			cord.z_index = -3
			game.world.add_child(cord)
			_scenery_nodes.append(cord)
			_parallax.append({"node": cord, "base": Vector2.ZERO, "factor": 0.74})
		prev = base
		first = false
		x += 560.0
	var coil := Line2D.new()
	coil.width = 4.0
	coil.default_color = Color(0.48, 0.10, 0.09, 0.75)
	var pts := PackedVector2Array()
	var cx := 260.0
	var ground := float(game.play_bottom) + 36.0
	while cx < float(game.stage_limit):
		pts.append(Vector2(cx, ground))
		pts.append(Vector2(cx + 48.0, ground + 28.0))
		cx += 96.0
	coil.points = pts
	coil.z_index = 2
	game.fg_layer.add_child(coil)
	_scenery_nodes.append(coil)
	_parallax.append({"node": coil, "base": Vector2.ZERO, "factor": 1.05})

func scroll() -> void:
	var cam := float(game.cam_x)
	for layer in _parallax:
		var node: Node2D = layer["node"]
		if not is_instance_valid(node):
			continue
		var base: Vector2 = layer["base"]
		var factor := float(layer["factor"])
		node.position = Vector2(base.x + cam * (1.0 - factor), base.y)

func chapter() -> Dictionary:
	# The chapter list is the source of truth, so a newly shipped chapter is not clamped away.
	var chapters: Array = PatchManager.act3_content["chapters"]
	return chapters[clampi(game.act3_chapter, 0, chapters.size() - 1)]


func _ensure_signal_yard() -> void:
	if PatchManager.act3_content.is_empty():
		PatchManager.act3_content = {"actors": {}, "chapters": []}
	var chapters: Array = PatchManager.act3_content["chapters"]
	for entry in chapters:
		if str(entry.get("name", "")) == "THE SIGNAL YARD":
			return
	if not FileAccess.file_exists("res://data/signal_yard.json"):
		return
	var extra = JSON.parse_string(FileAccess.get_file_as_string("res://data/signal_yard.json"))
	if not extra is Dictionary:
		return
	var actors: Dictionary = PatchManager.act3_content.get("actors", {})
	for id in extra.get("actors", {}).keys():
		actors[id] = extra["actors"][id]
	PatchManager.act3_content["actors"] = actors
	chapters.append(extra["chapter"])
	PatchManager.act3_content["chapters"] = chapters


func _ensure_sold_gate() -> void:
	# The web export excludes dlc/, so the gate has to be appended from the base game
	# even when an earlier chapter, such as the signal yard, is already present.
	if PatchManager.act3_content.is_empty():
		PatchManager.act3_content = {"actors": {}, "chapters": []}
	var chapters: Array = PatchManager.act3_content["chapters"]
	for entry in chapters:
		if str(entry.get("name", "")) == "THE SOLD GATE":
			return
	if not FileAccess.file_exists("res://data/sold_gate.json"):
		return
	var extra = JSON.parse_string(FileAccess.get_file_as_string("res://data/sold_gate.json"))
	if not extra is Dictionary:
		return
	var actors: Dictionary = PatchManager.act3_content.get("actors", {})
	for id in extra.get("actors", {}).keys():
		actors[id] = extra["actors"][id]
	PatchManager.act3_content["actors"] = actors
	chapters.append(extra["chapter"])
	PatchManager.act3_content["chapters"] = chapters


func _ensure_wall_watch() -> void:
	# Append even when the sold gate is already present. The web export excludes dlc/.
	if PatchManager.act3_content.is_empty():
		PatchManager.act3_content = {"actors": {}, "chapters": []}
	var chapters: Array = PatchManager.act3_content["chapters"]
	for entry in chapters:
		if str(entry.get("name", "")) == "THE WALL OF THE WATCH":
			return
	if not FileAccess.file_exists("res://data/wall_watch.json"):
		return
	var extra = JSON.parse_string(FileAccess.get_file_as_string("res://data/wall_watch.json"))
	if not extra is Dictionary:
		return
	var actors: Dictionary = PatchManager.act3_content.get("actors", {})
	for id in extra.get("actors", {}).keys():
		actors[id] = extra["actors"][id]
	PatchManager.act3_content["actors"] = actors
	chapters.append(extra["chapter"])
	PatchManager.act3_content["chapters"] = chapters


func _ensure_seal_forge() -> void:
	# Append even when the wall is already present. The web export excludes dlc/.
	if PatchManager.act3_content.is_empty():
		PatchManager.act3_content = {"actors": {}, "chapters": []}
	var chapters: Array = PatchManager.act3_content["chapters"]
	for entry in chapters:
		if str(entry.get("name", "")) == "THE SEAL-FORGE":
			return
	if not FileAccess.file_exists("res://data/seal_forge.json"):
		return
	var extra = JSON.parse_string(FileAccess.get_file_as_string("res://data/seal_forge.json"))
	if not extra is Dictionary:
		return
	var actors: Dictionary = PatchManager.act3_content.get("actors", {})
	for id in extra.get("actors", {}).keys():
		actors[id] = extra["actors"][id]
	PatchManager.act3_content["actors"] = actors
	chapters.append(extra["chapter"])
	PatchManager.act3_content["chapters"] = chapters


func chapter_index(chapter_name: String) -> int:
	_ensure_signal_yard()
	_ensure_sold_gate()
	_ensure_wall_watch()
	_ensure_seal_forge()
	var chapters: Array = PatchManager.act3_content.get("chapters", [])
	for i in chapters.size():
		if str(chapters[i].get("name", "")) == chapter_name:
			return i
	return maxi(chapters.size() - 1, 0)


func _spawn_seal_forge(max_x: float, _horizon_y: float) -> void:
	# Second hearth: black iron, white heat, and cooling door-slabs.
	# Drawn here so the web export still reads as the forge when the pack is not mounted.
	var x := 220.0
	while x < float(game.stage_limit) - 80.0:
		var base := Vector2(x, float(game.depth_to_y(0.18)))
		var holder := Node2D.new()
		holder.position = base
		holder.z_index = -2
		var hearth := Polygon2D.new()
		hearth.polygon = PackedVector2Array([Vector2(-70, -150), Vector2(70, -150), Vector2(78, 16), Vector2(-78, 16)])
		hearth.color = Color(0.12, 0.11, 0.12)
		holder.add_child(hearth)
		var mouth := Polygon2D.new()
		mouth.polygon = PackedVector2Array([Vector2(-36, -118), Vector2(36, -118), Vector2(30, -28), Vector2(-30, -28)])
		mouth.color = Color(0.96, 0.86, 0.62, 0.92)
		holder.add_child(mouth)
		var core := Polygon2D.new()
		core.polygon = PackedVector2Array([Vector2(-18, -96), Vector2(18, -96), Vector2(14, -46), Vector2(-14, -46)])
		core.color = Color(1.0, 0.96, 0.82, 0.95)
		holder.add_child(core)
		var stack := Polygon2D.new()
		stack.polygon = PackedVector2Array([Vector2(-16, -214), Vector2(16, -214), Vector2(20, -150), Vector2(-20, -150)])
		stack.color = Color(0.18, 0.16, 0.16)
		holder.add_child(stack)
		var anvil := Polygon2D.new()
		anvil.polygon = PackedVector2Array([Vector2(86, -36), Vector2(128, -36), Vector2(122, -8), Vector2(92, -8)])
		anvil.color = Color(0.22, 0.22, 0.24)
		holder.add_child(anvil)
		game.world.add_child(holder)
		_scenery_nodes.append(holder)
		_parallax.append({"node": holder, "base": base, "factor": 0.72})
		x += 640.0
	var slag := Polygon2D.new()
	slag.polygon = PackedVector2Array([
		Vector2(-40, float(game.play_bottom) + 24.0),
		Vector2(float(game.stage_limit) + 80.0, float(game.play_bottom) + 16.0),
		Vector2(float(game.stage_limit) + 80.0, float(game.play_bottom) + 64.0),
		Vector2(-40, float(game.play_bottom) + 72.0),
	])
	slag.color = Color(0.28, 0.16, 0.10, 0.7)
	slag.z_index = 2
	game.fg_layer.add_child(slag)
	_scenery_nodes.append(slag)
	_parallax.append({"node": slag, "base": Vector2.ZERO, "factor": 1.04})


func _spawn_wall_watch(max_x: float, _horizon_y: float) -> void:
	# Outer wall: cold stone, merlons, and unlit beacon bowls. Drawn here so the
	# web export still reads as the wall when the Act III pack is not mounted.
	var x := 240.0
	while x < float(game.stage_limit) - 80.0:
		var base := Vector2(x, float(game.depth_to_y(0.16)))
		var holder := Node2D.new()
		holder.position = base
		holder.z_index = -2
		var wall := Polygon2D.new()
		wall.polygon = PackedVector2Array([Vector2(-150, -168), Vector2(150, -168), Vector2(158, 22), Vector2(-158, 22)])
		wall.color = Color(0.20, 0.24, 0.30)
		holder.add_child(wall)
		var course_y := -150.0
		while course_y < 10.0:
			var course := Polygon2D.new()
			course.polygon = PackedVector2Array([Vector2(-152, course_y), Vector2(152, course_y), Vector2(152, course_y + 3.0), Vector2(-152, course_y + 3.0)])
			course.color = Color(0.12, 0.14, 0.18, 0.85)
			holder.add_child(course)
			course_y += 28.0
		var walk := Polygon2D.new()
		walk.polygon = PackedVector2Array([Vector2(-158, -188), Vector2(158, -188), Vector2(150, -164), Vector2(-150, -164)])
		walk.color = Color(0.36, 0.40, 0.46)
		holder.add_child(walk)
		var mx := -140.0
		while mx < 140.0:
			var merlon := Polygon2D.new()
			merlon.polygon = PackedVector2Array([Vector2(mx, -228), Vector2(mx + 28.0, -228), Vector2(mx + 28.0, -188), Vector2(mx, -188)])
			merlon.color = Color(0.30, 0.34, 0.40)
			holder.add_child(merlon)
			var slit := Polygon2D.new()
			slit.polygon = PackedVector2Array([Vector2(mx + 11.0, -220), Vector2(mx + 17.0, -220), Vector2(mx + 17.0, -198), Vector2(mx + 11.0, -198)])
			slit.color = Color(0.08, 0.09, 0.12)
			holder.add_child(slit)
			mx += 52.0
		var post := Polygon2D.new()
		post.polygon = PackedVector2Array([Vector2(-4, -292), Vector2(4, -292), Vector2(5, -246), Vector2(-5, -246)])
		post.color = Color(0.14, 0.15, 0.18)
		holder.add_child(post)
		var bowl := Polygon2D.new()
		bowl.polygon = PackedVector2Array([Vector2(-18, -304), Vector2(18, -304), Vector2(14, -286), Vector2(-14, -286)])
		bowl.color = Color(0.18, 0.20, 0.24)
		holder.add_child(bowl)
		var cold := Polygon2D.new()
		cold.polygon = PackedVector2Array([Vector2(-8, -300), Vector2(8, -300), Vector2(6, -290), Vector2(-6, -290)])
		cold.color = Color(0.46, 0.64, 0.86, 0.7)
		holder.add_child(cold)
		game.world.add_child(holder)
		_scenery_nodes.append(holder)
		_parallax.append({"node": holder, "base": base, "factor": 0.70})
		x += 720.0
	var lip := Polygon2D.new()
	lip.polygon = PackedVector2Array([
		Vector2(-40, float(game.play_bottom) + 28.0),
		Vector2(float(game.stage_limit) + 80.0, float(game.play_bottom) + 18.0),
		Vector2(float(game.stage_limit) + 80.0, float(game.play_bottom) + 70.0),
		Vector2(-40, float(game.play_bottom) + 78.0),
	])
	lip.color = Color(0.10, 0.12, 0.16, 0.82)
	lip.z_index = 2
	game.fg_layer.add_child(lip)
	_scenery_nodes.append(lip)
	_parallax.append({"node": lip, "base": Vector2.ZERO, "factor": 1.04})


func _spawn_sold_gate(max_x: float, _horizon_y: float) -> void:
	# A warm ash gatehouse: stone arches, a blue banner and a red banner, no siege castle row.
	var x := 280.0
	while x < float(game.stage_limit) - 120.0:
		var depth := 0.22
		var base := Vector2(x, float(game.depth_to_y(depth)))
		var holder := Node2D.new()
		holder.position = base
		holder.z_index = -2
		var left := Polygon2D.new()
		left.polygon = PackedVector2Array([Vector2(-78, -210), Vector2(-58, -210), Vector2(-52, 18), Vector2(-84, 18)])
		left.color = Color(0.32, 0.24, 0.22)
		holder.add_child(left)
		var right := Polygon2D.new()
		right.polygon = PackedVector2Array([Vector2(58, -210), Vector2(78, -210), Vector2(84, 18), Vector2(52, 18)])
		right.color = Color(0.32, 0.24, 0.22)
		holder.add_child(right)
		var lintel := Polygon2D.new()
		lintel.polygon = PackedVector2Array([Vector2(-92, -228), Vector2(92, -228), Vector2(86, -196), Vector2(-86, -196)])
		lintel.color = Color(0.42, 0.30, 0.26)
		holder.add_child(lintel)
		var tx := -70.0
		while tx < 70.0:
			var tooth := Polygon2D.new()
			tooth.polygon = PackedVector2Array([Vector2(tx, -196), Vector2(tx + 8.0, -196), Vector2(tx + 4.0, -158)])
			tooth.color = Color(0.16, 0.12, 0.11, 0.92)
			holder.add_child(tooth)
			tx += 18.0
		var blue := Polygon2D.new()
		blue.polygon = PackedVector2Array([Vector2(-108, -200), Vector2(-90, -200), Vector2(-86, -110), Vector2(-112, -124)])
		blue.color = Color(0.22, 0.38, 0.72, 0.95)
		holder.add_child(blue)
		var red := Polygon2D.new()
		red.polygon = PackedVector2Array([Vector2(90, -200), Vector2(108, -200), Vector2(112, -124), Vector2(86, -110)])
		red.color = Color(0.62, 0.14, 0.12, 0.95)
		holder.add_child(red)
		var ash := Polygon2D.new()
		ash.polygon = PackedVector2Array([Vector2(-40, 8), Vector2(40, 6), Vector2(54, 22), Vector2(-48, 24)])
		ash.color = Color(0.95, 0.46, 0.16, 0.55)
		holder.add_child(ash)
		game.world.add_child(holder)
		_scenery_nodes.append(holder)
		_parallax.append({"node": holder, "base": base, "factor": 0.78})
		x += 980.0


func apply_look() -> void:
	var chap_tint := Color(str(chapter().get("tint", "ffffff")))
	if game.bg:
		game.bg.modulate = chap_tint
	var soft := Color.WHITE.lerp(chap_tint, 0.45)
	for entry in _tint_entries:
		var spr: Sprite2D = entry["spr"]
		if is_instance_valid(spr):
			var base: Color = entry["base"]
			spr.modulate = Color(base.r * soft.r, base.g * soft.g, base.b * soft.b, base.a)

func clean_enemies() -> void:
	for f in game.fighters.duplicate():
		if is_instance_valid(f) and f.team != 0:
			game.fighters.erase(f)
			f.queue_free()
	game.boss = null
	game.boss_warn = null

func place_party() -> void:
	var i := 0
	for f in game.fighters:
		if f.team == 0:
			f.pos_x = 680.0 - (i % 7) * 50.0
			f.depth = 0.35 + (i % 4) * 0.12
			f.facing = 1.0
			i += 1
	game.cam_x = 720.0
	game._update_bounds()
	game._sync_camera(Vector2.ZERO)

func cutscene(which: String) -> void:
	game.banner("")
	game.in_cutscene = true
	game._cut_id = "act3_" + which
	game._cut_cam_x = game.cam_x
	game._cut_steps.clear()
	var lines: Array = chapter()[which]
	for i in lines.size():
		game._cut_steps.append({"chapter": "ACT III - " + str(chapter()["name"]), "speaker": "THE COMPANY", "cid": "hero%d" % (i % 4 + 1), "party_line": true, "text": str(lines[i]), "color": Color(0.92, 0.55, 0.42)})
	game._cut_step = -1
	game._advance_to_next_cut_step()

func finish_cutscene(which: String) -> void:
	if which == "act3_intro":
		begin_wave()
	elif which == "act3_boss":
		spawn_boss()
	elif which == "act3_outro":
		if game.act3_chapter >= PatchManager.act3_content["chapters"].size() - 1:
			begin_ashfen()
		else:
			game.act3_chapter += 1
			game.stage = 14 + game.act3_chapter
			game.wave = 0
			game.boss_started = false
			clean_enemies()
			place_party()
			apply_look()
			scroll()
			game.flow = "a3_ready"
			game.save_checkpoint()
			cutscene("intro")
	elif which == "act3_ashfen":
		begin_malrec()
	elif which == "act3_malrec":
		begin_doom()
	# The base finisher returns before its HUD refresh, so Act III has to show
	# the party row and the mobile stick again once the cutscene is actually over.
	if game.hud:
		game.hud.apply_settings()

func begin_wave(from_camp := false) -> void:
	if game.wave == 2 and not from_camp:
		game._prepare_war_camp()
		return
	game.wave += 1
	game.pending = game.campaign.enemy_strength(10 + game.act3_chapter * 2)
	game.spawn_timer = 0.4
	game.flow = "a3_wave"
	game.banner("ACT III - %s - WAVE %d/3" % [chapter()["name"], game.wave])
	game.save_checkpoint()

func tick(delta: float) -> void:
	scroll()
	match game.flow:
		"approach_camp":
			game._tick_camp_approach()
		"a3_wave":
			game.spawn_timer -= delta
			if game.pending > 0 and game.spawn_timer <= 0.0:
				var enemies: Array = chapter()["enemies"]
				var cid: String = str(enemies[randi() % enemies.size()])
				var side := -1.0 if randf() < 0.2 else 1.0
				var x := clampf(game.cam_x + side * 590.0, 40.0, game.stage_limit - 40.0)
				game._make_enemy(x, randf_range(0.18, 0.85), -side, true, cid)
				game.pending -= 1
				game.spawn_timer = 0.38
			if game.pending == 0 and game.enemy_count() == 0:
				if game.wave == 3:
					cutscene("boss")
				else:
					begin_wave()

func spawn_boss() -> void:
	game.flow = "a3_boss"
	game.boss_started = true
	var cid: String = chapter()["boss_id"]
	var b = game._make_enemy(clampf(game.cam_x + 430.0, 400.0, game.stage_limit - 80.0), 0.54, -1.0, true, cid)
	b.is_boss = true
	var strength: int = game.fighters.filter(func(f): return is_instance_valid(f) and f.team == 0 and not f.dead).size()
	b.max_hp *= (1.0 + minf(strength, 34) * 0.045) * [0.85, 1.0, 1.15][game.difficulty]
	b.hp = b.max_hp
	b.dmg *= [0.8, 1.0, 1.15][game.difficulty]
	game.boss = b
	game.banner(str(b.display_name).to_upper() + " - WATCH THE ATTACK WARNING")
	game.save_checkpoint()

func boss_dead() -> void:
	game.flow = "a3_after"
	game.boss_warn = null
	game.gold += 220 + game.act3_chapter * 70
	game.save_checkpoint()
	cutscene("outro")

func tick_arrival(delta: float) -> void:
	if game.flow != "a3_malrec" or red_king == null or not is_instance_valid(red_king):
		return
	red_king.march(delta)
	var span := red_king.start_x - red_king.target_x
	var along := 0.0
	if span > 1.0:
		along = clampf((red_king.start_x - red_king.pos_x) / span, 0.0, 1.0)
	game._cut_cam_x = lerpf(35680.0, 36340.0, along)


func finish() -> void:
	if str(game.phase) == "epilogue":
		return
	game.act3_complete = true
	game.flow = "a3_complete"
	game.phase = "epilogue"
	game.in_cutscene = false
	game.doom_camera = false
	game.save_checkpoint()
	var ending := preload("res://scripts/act_ending.gd").new()
	ending.game = game
	ending.subtitle_text = "ASHFEN"
	game.add_child(ending)


var red_king: LaneKing
var doom_fade: DoomFade
var doom_playing := false


func begin_ashfen() -> void:
	game.scripted_doom = false
	game.doom_camera = false
	game.war_camp_open = false
	game.paused = false
	game.stage = 9
	game.stage_limit = game.VILLAGE_RIGHT
	game.boss = null
	game.boss_started = false
	if game.cam:
		game.cam.zoom = Vector2.ONE
	_restore_ashfen_look()
	clean_enemies()
	game._spawn_villagers()
	for npc in game.villagers:
		if is_instance_valid(npc):
			npc.visible = true
			npc.dead = false
			npc.hp = 28.0
			if npc._sprite:
				npc._sprite.rotation = 0.0
				npc._sprite.modulate = Color.WHITE
				npc._sprite.position = Vector2.ZERO
	var slot := 0
	for hero in game.heroes:
		if not is_instance_valid(hero) or hero.dead:
			continue
		hero.pos_x = 35040.0 + float(slot) * 42.0
		hero.depth = 0.52
		hero.facing = 1.0
		hero._sync(1.0)
		slot += 1
	game.cam_x = 35680.0
	game._update_bounds()
	game._set_arena_look()
	game._sync_camera(Vector2.ZERO)
	game.flow = "a3_ashfen"
	game.in_cutscene = false
	game.save_checkpoint()
	var lines: Array[Dictionary] = [
		{"chapter": "ASHFEN - THE ROAD HOME", "speaker": "THE COMPANY", "cid": "hero1", "party_line": true, "text": "The inner gate is shut. Makkar is on the far side of the iron. We came back the way we left.", "color": Color(0.48, 0.82, 1.0)},
		{"chapter": "ASHFEN - THE ELDER", "speaker": "NESSA - ELDER", "cid": "villager_nessa", "text": "Then the castle stayed closed. The children are in the houses. Sit, and tell me the red host did not follow the road.", "color": Color(0.86, 0.72, 0.48)},
		{"chapter": "ASHFEN - THE ELDER", "speaker": "KAEL - OATHBLADE", "cid": "hero1", "text": "We did not take the stones, and we did not spend the crypt. The bells under that castle stopped.", "color": Color(0.48, 0.82, 1.0)},
		{"chapter": "ASHFEN - THE LANE", "speaker": "BRAM", "cid": "villager_bram", "text": "Then the rake goes back on the peg. I kept the yard clear while you were gone.", "color": Color(0.82, 0.72, 0.5)},
		{"chapter": "ASHFEN - THE LANE", "speaker": "MERA", "cid": "villager_mera", "text": "The hearths are lit. I swept this lane for your boots, not for armor.", "color": Color(0.7, 0.78, 0.62)},
		{"chapter": "ASHFEN - THE LANE", "speaker": "TORV", "cid": "villager_torv", "text": "The well is quiet. I thought those bells would follow you home. They did not.", "color": Color(0.7, 0.78, 0.62)},
		{"chapter": "ASHFEN - THE LANE", "speaker": "LIRA", "cid": "villager_lira", "text": "The rows are still standing. I will put the hoe down and walk you to the fire.", "color": Color(0.7, 0.78, 0.62)},
		{"chapter": "ASHFEN - THE LANE", "speaker": "EDRICK", "cid": "villager_edrick", "text": "The east gate is barred. If anything red comes up the road, we will see the dust before the man.", "color": Color(0.82, 0.72, 0.5)},
		{"chapter": "ASHFEN - THE ELDER", "speaker": "NESSA - ELDER", "cid": "villager_nessa", "text": "Then tonight Ashfen sleeps. You kept the promise you made on this lane.", "color": Color(0.86, 0.72, 0.48)},
	]
	play_lines("act3_ashfen", lines)


func begin_malrec() -> void:
	var frames := _king_frames()
	if red_king == null or not is_instance_valid(red_king):
		red_king = LaneKing.new()
		red_king.game = game
		game.world.add_child(red_king)
	red_king.idle_tex = frames["idle"]
	red_king.attack_tex = frames["attack"]
	red_king.walk_frames = frames["walk"]
	red_king.pos_x = 37440.0
	red_king.start_x = 37440.0
	red_king.target_x = 36140.0
	red_king.depth = 0.46
	red_king.attacking = false
	red_king.march(0.0)
	if frames["idle"] and not game._portraits.has("malrec_king"):
		var portrait := AtlasTexture.new()
		portrait.atlas = frames["idle"]
		var size: Vector2 = frames["idle"].get_size()
		portrait.region = Rect2(size.x * 0.34, size.y * 0.02, size.x * 0.36, size.y * 0.28)
		game._portraits["malrec_king"] = portrait
	game.flow = "a3_malrec"
	var lines: Array[Dictionary] = [
		{"chapter": "ASHFEN - THE EAST ROAD", "speaker": "THE COMPANY", "cid": "hero4", "party_line": true, "text": "The dust is already here. White hair. Gold and red plate. A glaive.", "color": Color(0.92, 0.45, 0.32)},
		{"chapter": "ASHFEN - THE RED KING", "speaker": "MALREC - RED KING", "cid": "malrec_king", "flip": true, "text": "You shut my gate. I walked the long road home behind you.", "color": Color(0.95, 0.32, 0.18)},
		{"chapter": "ASHFEN - THE RED KING", "speaker": "NESSA - ELDER", "cid": "villager_nessa", "text": "Malrec. The children are in the houses. This lane is not your castle.", "color": Color(0.86, 0.72, 0.48)},
		{"chapter": "ASHFEN - THE RED KING", "speaker": "MALREC - RED KING", "cid": "malrec_king", "flip": true, "text": "There is no battle on this road. The glaive is already moving.", "color": Color(0.95, 0.32, 0.18)},
		{"chapter": "ASHFEN - THE RED KING", "speaker": "KAEL - OATHBLADE", "cid": "hero1", "text": "Get them behind the houses. We cannot stop him.", "color": Color(0.48, 0.82, 1.0)},
		{"chapter": "ASHFEN - THE RED KING", "speaker": "MALREC - RED KING", "cid": "malrec_king", "flip": true, "text": "Too late.", "color": Color(0.95, 0.32, 0.18)},
	]
	play_lines("act3_malrec", lines)
	game._cut_cam_x = 35840.0


func begin_doom() -> void:
	# Scripted loss. Malrec is not a fighter, so the lane cannot be cleared.
	game.scripted_doom = true
	game.doom_camera = true
	game.flow = "a3_doom"
	game.in_cutscene = true
	game.banner("")
	if game.hud:
		game.hud.show_cutscene_line("", "", "", null, Color.WHITE)
	if red_king and is_instance_valid(red_king):
		red_king.attacking = true
		red_king.pos_x = red_king.target_x
		red_king.march(0.0)
		game.fx.slash(red_king.position, -1.0, Color(0.86, 0.16, 0.1), 280.0, 0.46, -0.4, 1.35)
		game.sfx.play("boom")
		game.add_shake(11.0)
	for npc in game.villagers:
		if is_instance_valid(npc) and npc.has_method("slay"):
			npc.slay()
	for hero in game.fighters.duplicate():
		if not is_instance_valid(hero) or hero.dead or hero.team != 0:
			continue
		if str(hero.char_id) == "hero1":
			continue
		hero.die(true)
	var kael := _find_kael()
	var focus := Vector2(game.cam_x, game.depth_to_y(0.52))
	if kael:
		if not kael.dead:
			kael.die(false)
		kael.gibbed = false
		kael._sprite.visible = true
		kael._anim_t = 0.85
		kael._animate(0.0)
		kael._sync(1.0)
		focus = kael.position + Vector2(0, -28)
	if game.cam:
		game.cam.zoom = Vector2(1.12, 1.12)
	doom_playing = true
	if doom_fade == null or not is_instance_valid(doom_fade):
		doom_fade = DoomFade.new()
		doom_fade.game = game
		game.add_child(doom_fade)
	doom_fade.focus = focus
	doom_fade.elapsed = 0.0
	doom_fade.done = false
	doom_fade.set_process(true)


func _find_kael() -> Node:
	for hero in game.heroes:
		if is_instance_valid(hero) and str(hero.char_id) == "hero1":
			return hero
	return null


func _restore_ashfen_look() -> void:
	if game.bg_mat:
		game.bg_mat.set_shader_parameter("sky_tex", game.SkyTileTex)
		game.bg_mat.set_shader_parameter("moon_tex", game.MoonTex)
		game.bg_mat.set_shader_parameter("dirt_tex", game.DirtTileTex)
		game.bg_mat.set_shader_parameter("cloister", 0.0)
		game.bg_mat.set_shader_parameter("foundry", 0.0)
		game.bg_mat.set_shader_parameter("spire", 0.0)
		game.bg_mat.set_shader_parameter("mint", 0.0)
		game.bg_mat.set_shader_parameter("village", 1.0)
	if game.bg:
		game.bg.modulate = Color.WHITE
	for node in _scenery_nodes:
		if is_instance_valid(node):
			node.hide()
	for child in game.world.get_children():
		if child is Node2D and child.get_script() == null:
			var x: float = child.position.x
			child.visible = x >= game.VILLAGE_LEFT - 80.0 and x <= game.VILLAGE_RIGHT + 400.0


func _king_frames() -> Dictionary:
	var folder := "res://art/sprites/malrec_king/"
	var idle := _load_env_tex(folder + "idle.png")
	var custom := idle != null
	if idle == null:
		idle = _load_env_tex("res://art/sprites/boss1/boss1_idle_1.png")
	var walk: Array = []
	if custom:
		var keyed: Array = []
		for name in ["walk_a.png", "walk_b.png"]:
			var frame := _load_env_tex(folder + name)
			if frame:
				keyed.append(frame)
		if keyed.size() == 2:
			walk = [keyed[0], keyed[1], keyed[0], keyed[1]]
		else:
			walk = keyed
	if walk.is_empty():
		for n in range(1, 5):
			var frame := _load_env_tex("res://art/sprites/boss1/boss1_walk_%d.png" % n)
			if frame:
				walk.append(frame)
	if walk.is_empty() and idle:
		walk = [idle]
	var attack: Texture2D = _load_env_tex(folder + "attack.png") if custom else null
	if attack == null:
		attack = _load_env_tex("res://art/sprites/boss1/boss1_attack_2.png")
	if attack == null:
		attack = idle
	return {"idle": idle, "walk": walk, "attack": attack, "custom": custom}


func play_lines(id: String, lines: Array[Dictionary]) -> void:
	game.banner("")
	game.in_cutscene = true
	game._cut_id = id
	game._cut_cam_x = game.cam_x
	game._cut_steps = lines
	game._cut_step = -1
	game._advance_to_next_cut_step()


class LaneKing extends Node2D:
	var game: Node
	var pos_x := 0.0
	var depth := 0.46
	var start_x := 0.0
	var target_x := 0.0
	var attacking := false
	var idle_tex: Texture2D
	var attack_tex: Texture2D
	var walk_frames: Array = []
	var spr: Sprite2D
	var _t := 0.0

	func _ready() -> void:
		z_as_relative = false
		z_index = 11
		spr = Sprite2D.new()
		spr.centered = true
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		add_child(spr)

	func march(delta: float) -> void:
		if spr == null:
			return
		if not attacking:
			var dx := target_x - pos_x
			if absf(dx) <= 6.0:
				pos_x = target_x
			else:
				pos_x += signf(dx) * 240.0 * delta
			_t += delta
			var seq: Array = walk_frames if not walk_frames.is_empty() else [idle_tex]
			spr.texture = seq[int(_t * 6.0) % seq.size()]
		else:
			spr.texture = attack_tex if attack_tex else idle_tex
		if spr.texture == null:
			return
		var tex := spr.texture
		var sc := 300.0 / maxf(float(tex.get_height()), 1.0)
		# Source art already faces left, toward the lane.
		spr.scale = Vector2(sc, sc)
		var foot := float(tex.get_height()) - 6.0
		spr.offset = Vector2(0, tex.get_height() * 0.5 - foot)
		position = Vector2(pos_x, game.depth_to_y(depth))


class DoomFade extends Node:
	var game: Node
	var focus := Vector2.ZERO
	var elapsed := 0.0
	var done := false
	var veil: ColorRect
	const ZOOM_FROM := 1.12
	const ZOOM_TO := 2.6
	const ZOOM_SEC := 1.7
	const FADE_AT := 1.05
	const FADE_SEC := 1.15

	func _ready() -> void:
		var layer := CanvasLayer.new()
		layer.layer = 24
		add_child(layer)
		veil = ColorRect.new()
		veil.set_anchors_preset(Control.PRESET_FULL_RECT)
		veil.color = Color(0, 0, 0, 0)
		veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(veil)

	func _process(delta: float) -> void:
		if done or game == null or game.cam == null:
			return
		elapsed += delta
		var u := clampf(elapsed / ZOOM_SEC, 0.0, 1.0)
		u = u * u * (3.0 - 2.0 * u)
		var z := lerpf(ZOOM_FROM, ZOOM_TO, u)
		game.cam.zoom = Vector2(z, z)
		game.cam.position = game.cam.position.lerp(focus, 1.0 - exp(-delta * 2.6))
		var fade_u := clampf((elapsed - FADE_AT) / FADE_SEC, 0.0, 1.0)
		veil.color = Color(0, 0, 0, fade_u * fade_u)
		var skip := Input.is_action_just_pressed("attack") or Input.is_action_just_pressed("cut_next") or Input.is_action_just_pressed("ui_accept")
		if skip or elapsed >= FADE_AT + FADE_SEC:
			done = true
			set_process(false)
			veil.color = Color(0, 0, 0, 1)
			game.cam.zoom = Vector2(ZOOM_TO, ZOOM_TO)
			game.cam.position = focus
			game.act_three.finish()
