extends Node
## Party, encounter and world services shared by the campaign.
var game: Node
var obstacles: Array[Rect2] = []
var potions: Array[Node] = []
var _crowds := {}
var _crowd_frame := -1
var _maintenance := 0.0
var _notice: Label
var _notice_direction: TextureRect
var _selection: Label
var _party_box: VBoxContainer
var _slot_choice: OptionButton
var _reserve_choice: OptionButton
var _reserves: Array = []
var _death_actor: Node
var _death_end := 0
var _death_commit := false
var _old_zoom := Vector2.ONE
var _old_time_scale := 1.0
var _trigger_down := [false, false]
var _music_context := ""

func _ready() -> void:
	process_priority = -30
	for action in ["relic_shield", "relic_slash"]:
		for ev in InputMap.action_get_events(action):
			if ev is InputEventJoypadMotion:
				InputMap.action_erase_event(action, ev)
	call_deferred("_build_ui")

func _build_ui() -> void:
	_notice = Label.new()
	_notice.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_notice.position = Vector2(-460, 145)
	_notice.size = Vector2(440, 70)
	_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_notice.add_theme_color_override("font_color", Color(1, 0.4, 0.32))
	_notice.add_theme_font_size_override("font_size", 19)
	_notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game.hud.add_child(_notice)
	_notice_direction = game.hud._add_direction_icon(_notice)
	_notice_direction.position.y = 2
	_notice_direction.hide()
	_selection = Label.new()
	_selection.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_selection.position = Vector2(-490, -150)
	_selection.size = Vector2(470, 30)
	_selection.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_selection.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game.hud.add_child(_selection)

func _unhandled_input(event: InputEvent) -> void:
	if not is_instance_valid(game.player) or game.phase != "play":
		return
	if event is InputEventMouseButton and event.pressed and not game.paused:
		if event.button_index == MOUSE_BUTTON_LEFT:
			game.attack_queued = true
			get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_RIGHT and not game.in_cutscene:
			game.switch_hero()
			get_viewport().set_input_as_handled()
	if event is InputEventJoypadMotion and not game.paused and not game.in_cutscene:
		var idx := 0 if event.axis == JOY_AXIS_TRIGGER_LEFT else (1 if event.axis == JOY_AXIS_TRIGGER_RIGHT else -1)
		if idx >= 0:
			var down: bool = event.axis_value > 0.55
			if down and not _trigger_down[idx]:
				cycle_heal_target(-1 if idx == 0 else 1)
			_trigger_down[idx] = down
			get_viewport().set_input_as_handled()

func cycle_heal_target(direction: int) -> void:
	var alive: Array = game.living_heroes()
	if alive.is_empty():
		return
	var current: int = alive.find(game.heal_target if is_instance_valid(game.heal_target) else game.player)
	game.heal_target = alive[posmod(current + direction, alive.size())]
	game.sfx.play("ui")

func _process(delta: float) -> void:
	_update_music()
	if not game.paused and not game.in_cutscene and game.phase == "play" and not cinematic_active():
		_tick_revive_timers(delta)
	if cinematic_active():
		var remaining := (_death_end - Time.get_ticks_msec()) / 1000.0
		if is_instance_valid(_death_actor):
			game.cam.position = _death_actor.position + Vector2(0, -50)
			game.cam.zoom = _old_zoom * 1.5
		if remaining < 0.65 and not _death_commit:
			_death_commit = true
			if is_instance_valid(_death_actor):
				_death_actor.pending_death = false
				_death_actor.die(true)
		if remaining <= 0:
			Engine.time_scale = _old_time_scale
			game.cam.zoom = _old_zoom
			_death_commit = false
			_death_end = 0
			_death_actor = null
		return
	if _notice == null:
		return
	var warnings: PackedStringArray = []
	for h in game.heroes:
		if is_instance_valid(h) and not h.dead and h.hp / h.max_hp <= 0.30:
			warnings.append("%s: I'M IN TROUBLE! HEAL ME!" % str(h.display_name).to_upper())
	_notice.text = "\n".join(warnings)
	_notice.visible = not game.in_cutscene and not game.paused
	var selected: Node = game.heal_target if is_instance_valid(game.heal_target) and not game.heal_target.dead else game.player
	_selection.visible = not game.paused and not game.in_cutscene and not Input.get_connected_joypads().is_empty()
	if is_instance_valid(selected):
		_selection.text = "L2 / R2: HEAL %s   |   L3: +25%% HP (25G)" % str(selected.display_name).to_upper()
	_notice_direction.visible = game.flow in ["village", "village_return"] and warnings.is_empty()
	if _notice_direction.visible:
		_notice.text = "TALK TO NESSA [E / Y]        " if game.flow == "village_return" else ("EAST GATE        " if game.village_quest else "FIND NESSA, THE ELDER        ")
	if game.paused:
		return
	_maintenance += delta
	if _maintenance > 1.0:
		_maintenance = 0
		for f in game.fighters.duplicate():
			if not is_instance_valid(f):
				game.fighters.erase(f)
			elif f.dead and f.hero_index < 0 and absf(f.pos_x-game.cam_x) > 1800:
				game.fighters.erase(f)
				f.queue_free()
		for npc in game.villagers:
			if is_instance_valid(npc):
				npc.visible = absf(npc.pos_x-game.cam_x) < 1500
				npc.set_process(npc.visible)

func cinematic_active() -> bool:
	return _death_end > 0

func begin_permanent_death(actor: Node) -> bool:
	if _death_commit or cinematic_active():
		return false
	_death_actor = actor
	_death_end = Time.get_ticks_msec() + 1500
	_old_zoom = game.cam.zoom
	_old_time_scale = Engine.time_scale
	Engine.time_scale = 0.20
	actor.pending_death = true
	return true

func _exit_tree() -> void:
	if cinematic_active():
		Engine.time_scale = _old_time_scale

func add_obstacle(pos: Vector2, half_size: Vector2) -> void:
	obstacles.append(Rect2(pos-half_size, half_size*2))

func resolve_obstacles(actor: Node) -> void:
	var point := Vector2(actor.pos_x, game.depth_to_y(actor.depth))
	for rect in obstacles:
		if absf(rect.get_center().x-point.x) > 240 or not rect.has_point(point):
			continue
		var center := rect.get_center()
		var offset := point-center
		var remaining := rect.size*0.5-offset.abs()
		if remaining.x < remaining.y:
			point.x = center.x + (rect.size.x*0.5+1)*(1 if offset.x >= 0 else -1)
		else:
			point.y = center.y + (rect.size.y*0.5+1)*(1 if offset.y >= 0 else -1)
	actor.pos_x = point.x
	actor.depth = clampf((point.y-game.play_top)/(game.play_bottom-game.play_top), 0.06, 0.94)

func allied_strength() -> int:
	var count := 0
	for f in game.fighters:
		if is_instance_valid(f) and not f.dead and f.team == 0:
			count += 1
	return maxi(count, 1)

func enemy_strength(_minimum: int = 0) -> int:
	var count := allied_strength()
	if game.war_camp_open:
		count = game.living_heroes().size() + game.recruited_army.size()
	# Existing encounters remain challenging; large armies meet a matching host.
	return count + clampi(roundi(count*0.10), 1, 4)

func target_crowd(target: Node, team: int) -> int:
	var frame := Engine.get_process_frames()
	if frame != _crowd_frame:
		_crowd_frame = frame
		_crowds.clear()
		for f in game.fighters:
			if is_instance_valid(f) and not f.dead and f.has_method("get_target"):
				var foe = f.get_target()
				if is_instance_valid(foe):
					var key := str(foe.get_instance_id())+":"+str(f.team)
					_crowds[key] = int(_crowds.get(key,0))+1
	return int(_crowds.get(str(target.get_instance_id())+":"+str(team),0))

func resolve_dialogue(source: Dictionary) -> Dictionary:
	var step := source.duplicate()
	var cid := str(step.get("cid", ""))
	if cid.begins_with("villager_"):
		var who := cid.trim_prefix("villager_")
		if not game._portraits.has(cid):
			var portrait := AtlasTexture.new()
			portrait.atlas = load("res://art/sprites/villager_%s/%s_idle_1.png" % [who,who])
			portrait.region = Rect2(65,20,150,165)
			game._portraits[cid] = portrait
		return step
	if cid in ["hero1","hero2","hero3","hero4"] and game._cut_id != "succession":
		var slot := int(cid.trim_prefix("hero"))-1
		var actor: Node = game.heroes[slot] if slot < game.heroes.size() else null
		if not is_instance_valid(actor) or actor.dead:
			var alive: Array = game.living_heroes()
			actor = alive[slot % alive.size()] if not alive.is_empty() else null
		if is_instance_valid(actor):
			if (actor.char_id != cid or actor.is_promoted) and not bool(step.get("party_line", false)):
				step["text"] = _successor_line(str(step.get("chapter","")))
			step["speaker"] = "%s  -  %s" % [actor.display_name.to_upper(), actor.title]
			step["cid"] = actor.char_id
			step["color"] = actor.aura_color
			if not game._portraits.has(actor.char_id):
				game._portraits[actor.char_id] = game.FighterScript.make_half_portrait(actor.char_id)
	return step

func spawn_potion(x: float, depth: float) -> Node:
	var drop = preload("res://scripts/potion_drop.gd").new()
	drop.game = game
	drop.pos_x = x
	drop.depth = depth
	game.world.add_child(drop)
	potions.append(drop)
	return drop

func nearest_potion(actor: Node) -> Node:
	var best: Node = null
	var distance := 280.0
	for p in potions:
		if not is_instance_valid(p) or p.is_queued_for_deletion():
			continue
		var d: float = absf(p.pos_x-actor.pos_x)+absf(p.depth-actor.depth)*300
		if d < distance:
			distance = d
			best = p
	return best

func mount_party_controls(parent: VBoxContainer) -> void:
	_party_box = VBoxContainer.new()
	parent.add_child(_party_box)
	var row := HBoxContainer.new()
	_party_box.add_child(row)
	_slot_choice = OptionButton.new()
	_slot_choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_slot_choice)
	var reorder := Button.new()
	reorder.text = "MOVE SLOT RIGHT"
	reorder.pressed.connect(reorder_party)
	row.add_child(reorder)
	var formations := OptionButton.new()
	for name in ["spread", "line", "wedge"]:
		formations.add_item(name.to_upper())
	formations.item_selected.connect(func(index): game.formation = ["spread","line","wedge"][index]; game.save_checkpoint())
	row.add_child(formations)
	var reserves := HBoxContainer.new()
	_party_box.add_child(reserves)
	_reserve_choice = OptionButton.new()
	_reserve_choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reserves.add_child(_reserve_choice)
	var swap := Button.new()
	swap.text = "SWAP INTO PARTY"
	swap.pressed.connect(swap_reserve)
	reserves.add_child(swap)

func refresh_party_controls() -> void:
	if _slot_choice == null:
		return
	var selected := maxi(_slot_choice.selected,0)
	_slot_choice.clear()
	for h in game.heroes:
		_slot_choice.add_item("%d: %s%s" % [h.hero_index+1, h.display_name, " (FALLEN)" if h.dead else ""])
	if selected < _slot_choice.item_count:
		_slot_choice.select(selected)
	_reserves.clear()
	_reserve_choice.clear()
	for f in game.fighters:
		if is_instance_valid(f) and f.team == 0 and not f.dead and f.hero_index < 0:
			_reserves.append(f)
			_reserve_choice.add_item(f.display_name)
	for rank in game.recruited_army:
		_reserves.append(rank)
		_reserve_choice.add_item("Army Lv.%d - %s" % [rank, game.BLUE_SOLDIER_TIERS[rank-1]["name"]])
	if _reserves.is_empty():
		_reserve_choice.add_item("No reserve heroes or soldiers")

func reorder_party() -> void:
	if not game.war_camp_open or game.heroes.size() < 2:
		return
	var a := _slot_choice.selected
	var b: int = (a+1)%game.heroes.size()
	var actor = game.heroes[a]
	game.heroes[a] = game.heroes[b]
	game.heroes[b] = actor
	for i in game.heroes.size():
		game.heroes[i].hero_index = i
	game.main_hero_index = game.player.hero_index
	game.hud.bind_heroes()
	refresh_party_controls()
	game.save_checkpoint()

func swap_reserve() -> void:
	if not game.war_camp_open or _reserves.is_empty() or _slot_choice.selected < 0:
		return
	var index := _slot_choice.selected
	var old = game.heroes[index]
	var replacement = _reserves[_reserve_choice.selected]
	if replacement is int:
		var rank: int = replacement
		game.recruited_army.erase(rank)
		replacement = game._make_enemy(old.pos_x,old.depth,1.0,true,game.blue_soldier_char_id(rank))
		replacement.configure_blue_soldier(rank)
	old.hero_index = -1
	old.is_player = false
	old.is_recruit = true
	if replacement.is_promoted or replacement.char_id.begins_with("hero"):
		replacement.hero_index = index
		replacement.is_recruit = false
	else:
		replacement.promote_to_hero(index, replacement.display_name, replacement.title)
	game.heroes[index] = replacement
	if old == game.player:
		game._set_player(replacement)
	game.hud.bind_heroes()
	refresh_party_controls()
	game.save_checkpoint()

func _successor_line(chapter: String) -> String:
	if chapter.contains("AFTER"):
		return "The enemy has fallen. Gather the survivors; we carry their oath onward."
	if chapter.contains("ASHFEN") or chapter.contains("EAST GATE"):
		return "These people need our help. We will hold the east gate together."
	if chapter.contains("SPIRE"):
		return "The spire waits ahead. Stay together; we will answer for those who cannot stand here."
	if chapter.contains("MINT") or chapter.contains("FOUNDRY"):
		return "This place supplied the enemy. We must stop it before more lives are lost."
	return "Our company still stands. Ready your weapons; we carry the oath onward."


func _tick_revive_timers(delta: float) -> void:
	for hero in game.heroes.duplicate():
		if not is_instance_valid(hero) or not hero.can_revive():
			continue
		hero.revive_remaining = maxf(0.0, hero.revive_remaining - delta)
		hero.queue_redraw()
		if hero.revive_remaining <= 0.0:
			if hero.char_id == "hero1":
				game.banner("Kael's revival window has closed. Choose CARRY ON HIS WILL.")
			else:
				hero.oath_abandoned = true
				game.banner("%s could not be saved." % hero.display_name)
				game._promote_ally_into_slot(hero.hero_index)
			game.save_checkpoint()

func _update_music() -> void:
	if not is_instance_valid(game.sfx):
		return
	var quiet: bool = game.war_camp_open or game.flow in ["approach_camp", "village", "village_talk", "village_return", "village_epilogue", "s10_post", "ending", "done", "a3_ashfen"]
	var boss_fight: bool = game.flow in ["boss", "boss_dragon", "giant", "prologue_duel", "a2_boss", "a3_boss", "a3_malrec", "a3_doom", "a4_boss"]
	var context := "quiet" if quiet else ("boss" if boss_fight else "stage%d" % game.stage)
	if context != _music_context:
		_music_context = context
		if quiet:
			game.sfx.play_bgm("title")
		elif boss_fight:
			game.sfx.play_boss_bgm()
		else:
			game.sfx.play_stage_bgm(game.stage)
	game.sfx.set_music_duck(0.45 if game.paused else (0.58 if game.in_cutscene else (0.72 if quiet else 1.0)))
