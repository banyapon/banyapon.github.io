extends CanvasLayer
## 100% English Gothic HUD:
## - Half-body Idle Portraits + Lined-up HP & MP Party Row with strong Active-Hero Coherence
## - Interactive Skill Mode Emblem ([K] Oath Skill)
## - Cinematic Letterbox & Portrait Dialogue Box for Story Cutscenes
## - ESC Pause & Settings Menu

const IconHp25 = preload("res://art/sprites/Items/icon_45.png")
const IconHp50 = preload("res://art/sprites/Items/icon_29.png")
const IconHp75 = preload("res://art/sprites/Items/icon_47.png")
const IconMp25 = preload("res://art/sprites/Items/icon_32.png")
const IconMp50 = preload("res://art/sprites/Items/icon_51.png")
const IconMp75 = preload("res://art/sprites/Items/icon_53.png")
const IconShield = preload("res://art/sprites/Items/icon_13.png")
const IconSlash = preload("res://art/sprites/Items/icon_17.png")
const PortraitPixelShader = preload("res://shaders/portrait_pixel.gdshader")

var game: Node
var _portrait_mat: ShaderMaterial

# Bottom Action Dock (6 HP/MP Potions + Oath Skill + 2 Relic Skills with 30s Cooldown)
var _action_dock: HBoxContainer
var _potion_slots: Array[Dictionary] = []
var _shield_slot: Dictionary = {}
var _slash_slot: Dictionary = {}

# Wave 3 Conscription War Camp Overlay
var _war_camp_root: ColorRect
var _camp_gold_lbl: Label
var _camp_army_lbl: Label
var _camp_tier_btns: Array[Button] = []
var _camp_counts_lbl: Label
var _camp_upgrade_btn: Button
var _camp_witch_box: VBoxContainer
var _camp_witch_lbl: Label
var _camp_witch_row: HBoxContainer
var _succession_btn: Button

# Main Party Row (up to 4 half-body portraits with HP & MP lined up)
var _party_row: HBoxContainer
var _cards: Array[Dictionary] = []
var _select_pulse := 0.0
var _last_player: Node = null

# Skill Mode interactive emblem (bottom-center)
var _skill_panel: PanelContainer
var _skill_btn: Button
var _skill_bar: ColorRect

# Top-right subtle status + ESC button
var _top_right_col: VBoxContainer
var _corner_box: HBoxContainer
var _wave_label: Label
var _dist_label: Label
var _esc_btn: Button

# Boss bar, banner, end screen, flash
var _boss_root: Control
var _boss_fill: ColorRect
var _boss_label: Label
var _banner: Label
var _banner_direction: TextureRect
var _end_root: Control
var _end_title: Label
var _end_body: Label
var _flash: ColorRect

# Cinematic Cutscene Letterbox & Dialogue UI
var _cut_root: Control
var _cut_top_bar: ColorRect
var _cut_bot_bar: ColorRect
var _cut_chapter_lbl: Label
var _cut_skip_btn: Button
var _cut_dialog_panel: PanelContainer
var _cut_port_bg: ColorRect
var _cut_portrait: TextureRect
var _cut_speaker_lbl: Label
var _cut_text_lbl: Label
var _cut_next_lbl: Label
var _cut_full_text := ""
var _cut_shown_chars := 0.0

# ESC Pause & Settings menu
var _pause_root: ColorRect
var _pause_cards: Array[Dictionary] = []
var _pause_status_label: Label
var _btn_hud_mode: Button
var _btn_fx_alpha: Button
var _btn_range_mode: Button
var _btn_pixel_filter: Button
var _pause_resume_btn: Button
var _btn_shake: Button
var _btn_touch: Button
var _slider_sfx: HSlider
var _lbl_sfx_val: Label
var _slider_bgm: HSlider
var _lbl_bgm_val: Label

# Touch controls
var _touch_root: Control
var _joy: Control
var _joy_vec := Vector2.ZERO
var _joy_touch := -1
var _joy_mouse := false
var _ult_button: Button
var _atk_button: Button
var _touch_on := false
var _syncing_ui := false


func _ready() -> void:
	layer = 10
	game = get_parent()
	var revive_overlay := preload("res://scripts/revive_overlay.gd").new()
	revive_overlay.game = game
	add_child(revive_overlay)
	_portrait_mat = ShaderMaterial.new()
	_portrait_mat.shader = PortraitPixelShader
	_portrait_mat.set_shader_parameter("mode", Session.pixel_filter_mode)
	_build_flash()
	_build_party_row()
	_build_skill_emblem()
	_build_action_dock()
	_build_corner()
	_build_boss()
	_build_banner()
	_build_touch()
	_build_cutscene_ui()
	_build_war_camp_ui()
	_succession_btn = _action_button("CARRY ON KAEL'S WILL (GIVE UP REVIVAL)", Color(0.20, 0.06, 0.08, 0.95), Color(0.90, 0.66, 0.30))
	_succession_btn.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_succession_btn.offset_left = -230
	_succession_btn.offset_right = 230
	_succession_btn.offset_top = 110
	_succession_btn.offset_bottom = 150
	_succession_btn.visible = false
	_succession_btn.pressed.connect(func(): game.carry_on_without_kael())
	add_child(_succession_btn)
	_build_pause_menu()
	_build_end()
	apply_settings()


func _process(delta: float) -> void:
	if game == null:
		return
	_succession_btn.visible = game.fallen_kael() != null and not game.in_cutscene and not game.paused and game.phase == "play" and not game.scripted_doom
	if _portrait_mat:
		_portrait_mat.set_shader_parameter("mode", Session.pixel_filter_mode)
	if game.player != _last_player:
		_last_player = game.player
		_select_pulse = 1.0
	else:
		_select_pulse = move_toward(_select_pulse, 0.0, delta * 2.4)

	var in_cut: bool = bool(game.in_cutscene) if ("in_cutscene" in game) else false
	_cut_root.visible = in_cut and not _pause_root.visible
	if in_cut and not game.paused:
		_tick_cutscene_text(delta)

	if _party_row.visible:
		_refresh_cards(delta)
	_refresh_skill_emblem()
	_refresh_action_dock()
	_refresh_boss()
	if _war_camp_root and _war_camp_root.visible:
		_refresh_war_camp()
	_wave_label.text = game.wave_text()
	if game.has_method("progress_text"):
		_dist_label.text = game.progress_text()

	if _pause_root.visible:
		_refresh_pause_party()

	if _atk_button and _touch_on and not game.paused and not in_cut:
		game.touch_attack_held = _atk_button.button_pressed
	else:
		game.touch_attack_held = false

	if _ult_button:
		var ready := false
		if game.player and not game.player.dead:
			ready = game.player.meter >= 100.0
		_ult_button.modulate = Color(0.75, 0.9, 1.2) if ready else Color(0.75, 0.75, 0.8)

	if _banner.modulate.a > 0.0 and not game.paused:
		_banner.modulate.a = move_toward(_banner.modulate.a, 0.0, delta * 0.48)
	if _flash.color.a > 0.0:
		var c := _flash.color
		c.a = move_toward(c.a, 0.0, delta * 1.4)
		_flash.color = c
	if _touch_on:
		_joy.queue_redraw()


func show_cutscene_line(chapter: String, speaker: String, text: String, portrait: Texture2D, accent: Color, flip_portrait := false) -> void:
	_cut_chapter_lbl.text = chapter
	if speaker.is_empty() and text.is_empty():
		_cut_dialog_panel.visible = false
		_cut_full_text = ""
		_cut_shown_chars = 0.0
		return
	_cut_dialog_panel.visible = true
	_cut_speaker_lbl.text = speaker
	_cut_speaker_lbl.modulate = accent.lightened(0.28)
	_cut_dialog_panel.add_theme_stylebox_override("panel", _dialog_style(accent.lerp(Color(0.92, 0.78, 0.44), 0.45)))
	_cut_port_bg.color = Color(accent.r * 0.25, accent.g * 0.25, accent.b * 0.32, 0.65)
	_cut_portrait.texture = portrait
	_cut_portrait.flip_h = flip_portrait
	_cut_full_text = text
	_cut_shown_chars = 0.0
	_cut_text_lbl.text = ""
	_cut_next_lbl.modulate.a = 0.35


func is_cutscene_typing() -> bool:
	return _cut_dialog_panel.visible and int(_cut_shown_chars) < _cut_full_text.length()


func finish_cutscene_typing() -> void:
	_cut_shown_chars = float(_cut_full_text.length())
	_cut_text_lbl.text = _cut_full_text
	_cut_next_lbl.modulate.a = 0.95


func _tick_cutscene_text(delta: float) -> void:
	if not _cut_dialog_panel.visible:
		return
	if int(_cut_shown_chars) < _cut_full_text.length():
		_cut_shown_chars = minf(_cut_shown_chars + delta * 56.0, float(_cut_full_text.length()))
		_cut_text_lbl.text = _cut_full_text.substr(0, int(_cut_shown_chars))
	else:
		var pulse := 0.55 + 0.45 * absf(sin(Time.get_ticks_msec() / 240.0))
		_cut_next_lbl.modulate.a = pulse


func set_pause_visible(show: bool) -> void:
	_pause_root.visible = show
	if show:
		_joy_touch = -1
		_joy_mouse = false
		_joy_vec = Vector2.ZERO
		_refresh_pause_party()
		_refresh_settings_labels()
		if _pause_resume_btn and not Input.get_connected_joypads().is_empty():
			_pause_resume_btn.grab_focus()
	apply_settings()


func set_war_camp_visible(show: bool) -> void:
	if _war_camp_root:
		_war_camp_root.visible = show
		if show:
			game.campaign.refresh_party_controls()
		if show:
			_refresh_war_camp()
	apply_settings()


func apply_settings() -> void:
	if game == null:
		return
	var mode: String = game.hud_mode
	var in_cut: bool = bool(game.in_cutscene) if ("in_cutscene" in game) else false
	var in_camp: bool = _war_camp_root != null and _war_camp_root.visible
	var in_play: bool = (not _pause_root.visible) and (not in_cut) and (not in_camp)
	_party_row.visible = in_play and mode != "hidden"
	_top_right_col.visible = not _pause_root.visible and not in_cut and not in_camp
	_wave_label.visible = in_play and mode != "hidden"
	_dist_label.visible = in_play and mode != "hidden"
	_esc_btn.visible = in_play
	_esc_btn.modulate.a = 0.30 if mode == "hidden" else 0.68

	match game.touch_mode:
		"on":
			_touch_on = true
		"off":
			_touch_on = false
		_:
			_touch_on = _detect_touch()
	_touch_root.visible = _touch_on and in_play
	_refresh_skill_emblem()
	_refresh_settings_labels()


func show_banner(text: String, direction := false) -> void:
	_banner.text = text
	_banner_direction.visible = direction
	var font := _banner.get_theme_font("font")
	var width := font.get_string_size(_banner.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _banner.get_theme_font_size("font_size")).x
	_banner_direction.position.x = (_banner.size.x + width) * 0.5 + 8.0
	_banner.modulate.a = 1.0


func show_end(won: bool) -> void:
	_pause_root.visible = false
	_cut_root.visible = false
	_end_root.visible = true
	if won and game and int(game.stage) >= 9:
		_end_title.text = "ASHFEN IS HELD"
		_end_body.text = "Morv is fallen. The lane is quiet. From now on, the company protects the village."
	elif won and game and int(game.stage) >= 8:
		_end_title.text = "THE PRESS IS BROKEN"
		_end_body.text = "The Mintwyrm is dead. The coins still exist. The oath is not finished."
	elif won and game and int(game.stage) >= 7:
		_end_title.text = "THE CHOIR GOES DARK"
		_end_body.text = "Solun's book is shut. The spire is still. The oath is not finished."
	elif won and game and int(game.stage) >= 5:
		_end_title.text = "THE CRIMSON VISOR FALLS"
		_end_body.text = "Lord Veyron is unhorsed and vanquished. Vardim stands eternal."
	elif won and game and int(game.stage) >= 3:
		_end_title.text = "THE OSSUARY FALLS"
		_end_body.text = "All three skulls of the Bone Hydra are shattered. Vardim's oath is fulfilled."
	elif won and game and int(game.stage) >= 2:
		_end_title.text = "THE CLOISTER IS STILL"
		_end_body.text = "Halven is fallen. Vardim's gate and the drowned abbey are held."
	elif won:
		_end_title.text = "VARDIM RECLAIMED"
		_end_body.text = "Warlord Malrec falls. The honor of Vardim shines once more."
	else:
		_end_title.text = "OATH BROKEN"
		_end_body.text = "The sworn company has fallen on the Ash Road."


func flash(color: Color) -> void:
	_flash.color = color


func read_touch() -> Vector2:
	if not _touch_on or _pause_root.visible or (game and game.in_cutscene):
		return Vector2.ZERO
	return _joy_vec


func bind_heroes() -> void:
	var count: int = game.heroes.size()
	for i in _cards.size():
		var card := _cards[i]
		if i < count:
			var hero = game.heroes[i]
			card["hero"] = hero
			card["portrait"].texture = hero.portrait
			card["name"].text = hero.display_name
			card["accent"].color = hero.aura_color
			card["panel"].visible = true
		else:
			card["hero"] = null
			card["panel"].visible = false

	for i in _pause_cards.size():
		var pcard := _pause_cards[i]
		if i < count:
			var hero = game.heroes[i]
			pcard["hero"] = hero
			pcard["portrait"].texture = hero.portrait
			pcard["name"].text = hero.display_name + " - " + hero.title
			pcard["range"].text = hero.range_tag
			pcard["panel"].visible = true
		else:
			pcard["hero"] = null
			pcard["panel"].visible = false


func _refresh_skill_emblem() -> void:
	if _skill_panel == null or game == null:
		return
	var in_cut: bool = bool(game.in_cutscene) if ("in_cutscene" in game) else false
	var unlocked: bool = bool(game.skill_mode_unlocked) if ("skill_mode_unlocked" in game) else false
	var show: bool = unlocked and not in_cut and not _pause_root.visible and game.hud_mode != "hidden" and not _touch_on
	_skill_panel.visible = show
	if not show:
		return
	var hero = game.player
	if hero == null or not is_instance_valid(hero) or hero.dead:
		_skill_panel.visible = false
		return
	var mp := clampf(float(hero.meter) / 100.0, 0.0, 1.0)
	_skill_bar.anchor_right = mp
	var aura: Color = hero.aura_color
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 150.0)
	if mp >= 1.0:
		var glow_border := aura.lerp(Color(1.0, 0.90, 0.52), 0.35 + 0.25 * pulse)
		_skill_panel.add_theme_stylebox_override("panel", _card_style(glow_border, Color(0.08, 0.07, 0.13, 0.94), 2))
		_skill_btn.text = "[K]  %s'S OATH SKILL  -  READY!" % hero.display_name.to_upper()
		_skill_btn.modulate = Color(1.05, 1.04, 1.0, 1.0)
		_skill_bar.color = Color(aura.r * 0.32, aura.g * 0.36, aura.b * 0.48, 0.85)
	else:
		_skill_panel.add_theme_stylebox_override("panel", _card_style(Color(1, 1, 1, 0.16), Color(0.04, 0.038, 0.065, 0.76), 1))
		_skill_btn.text = "[K]  OATH SKILL  -  %d%%" % int(round(mp * 100.0))
		_skill_btn.modulate = Color(0.75, 0.78, 0.85, 0.88)
		_skill_bar.color = Color(0.26, 0.58, 0.92, 0.65)


func _refresh_cards(_delta: float) -> void:
	var compact: bool = game.hud_mode == "minimal"
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 180.0)
	for card in _cards:
		var hero = card["hero"]
		if hero == null:
			continue
		var active: bool = hero == game.player and not hero.dead
		var hp_ratio := 0.0 if hero.max_hp <= 0.0 else clampf(hero.hp / hero.max_hp, 0.0, 1.0)
		var mp_ratio := clampf(hero.meter / 100.0, 0.0, 1.0)

		card["hp"].anchor_right = hp_ratio
		card["mp"].anchor_right = mp_ratio
		card["hp_lbl"].text = "%d/%d" % [int(ceil(hero.hp)), int(round(hero.max_hp))]
		card["mp_lbl"].text = "SKILL!" if hero.meter >= 100.0 else ("%d%%" % int(round(hero.meter)))
		card["mp"].color = Color(0.56, 0.92, 1.0) if hero.meter >= 100.0 else Color(0.28, 0.62, 0.98)

		var aura: Color = hero.aura_color
		var panel: PanelContainer = card["panel"]
		var port_bg: ColorRect = card["portrait_bg"]
		var accent: ColorRect = card["accent"]
		var badge: Label = card["badge"]

		if hero.dead:
			panel.custom_minimum_size = Vector2(174 if compact else 188, 72)
			if hero.gibbed or hero.oath_abandoned:
				panel.modulate = Color(0.45, 0.36, 0.38, 0.68)
				panel.add_theme_stylebox_override("panel", _card_style(Color(0.55, 0.16, 0.18, 0.55), Color(0.05, 0.02, 0.03, 0.72), 1))
				badge.text = "OATH REMEMBERED" if hero.oath_abandoned else "SHATTERED"
				badge.modulate = Color(0.95, 0.36, 0.34)
			else:
				panel.modulate = Color(0.68, 0.64, 0.56, 0.85)
				panel.add_theme_stylebox_override("panel", _card_style(Color(0.95, 0.82, 0.42, 0.55 + 0.35 * pulse), Color(0.05, 0.04, 0.06, 0.76), 1))
				badge.text = "TIME EXPIRED" if hero.revive_remaining <= 0.0 else "%02d:%02d REVIVE" % [ceili(hero.revive_remaining) / 60, ceili(hero.revive_remaining) % 60]
				badge.modulate = Color(1.0, 0.90, 0.48)
			port_bg.color = Color(0.06, 0.05, 0.07, 0.6)
			accent.visible = false
			card["portrait"].modulate = Color(0.35, 0.35, 0.4)
		elif active:
			var boost := _select_pulse * 0.25
			var border_col := aura.lerp(Color(1.0, 0.88, 0.52), 0.42 + 0.18 * pulse).lightened(boost)
			border_col.a = 0.98
			var bg_col := Color(0.07, 0.06, 0.10, 0.93).lerp(Color(aura.r * 0.22, aura.g * 0.22, aura.b * 0.26, 0.95), 0.45)
			panel.custom_minimum_size = Vector2(226 if not compact else 212, 88)
			panel.modulate = Color(1.05 + boost * 0.3, 1.05 + boost * 0.3, 1.05 + boost * 0.3, 1.0)
			panel.add_theme_stylebox_override("panel", _card_style(border_col, bg_col, 2))
			port_bg.color = Color(aura.r * 0.35, aura.g * 0.35, aura.b * 0.42, 0.52 + 0.14 * pulse)
			accent.visible = true
			accent.color = border_col
			badge.text = " LEAD"
			badge.modulate = Color(1.0, 0.90, 0.55)
			card["name"].modulate = Color(1.0, 0.97, 0.90)
			card["portrait"].modulate = Color.WHITE
		else:
			panel.custom_minimum_size = Vector2(176 if compact else 192, 76)
			panel.modulate = Color(0.74, 0.75, 0.80, 0.82 if not compact else 0.70)
			panel.add_theme_stylebox_override("panel", _card_style(Color(1.0, 1.0, 1.0, 0.14), Color(0.035, 0.032, 0.052, 0.72), 1))
			port_bg.color = Color(0.07, 0.065, 0.10, 0.55)
			accent.visible = false
			badge.text = "[F%d]" % (int(card["index"]) + 1)
			badge.modulate = Color(0.68, 0.70, 0.76, 0.75)
			card["name"].modulate = Color(0.88, 0.87, 0.84)
			card["portrait"].modulate = Color(0.9, 0.9, 0.94)


func _refresh_boss() -> void:
	var in_cut: bool = bool(game.in_cutscene) if ("in_cutscene" in game) else false
	var dragon = game.bone_dragon if ("bone_dragon" in game) else null
	if dragon != null and is_instance_valid(dragon) and game.boss_started and not _pause_root.visible and not in_cut and game.hud_mode != "hidden":
		_boss_root.visible = true
		var ratio := clampf(float(dragon.total_hp()) / float(dragon.total_max_hp()), 0.0, 1.0)
		_boss_fill.anchor_right = ratio
		_boss_label.text = "THREE-HEADED BONE HYDRA  -  %d/3 SKULLS REMAINING" % int(dragon.living_head_count())
		return
	if int(game.stage) == 4 and game.boss_started and not _pause_root.visible and not in_cut and game.hud_mode != "hidden":
		var cur_hp := 0.0
		var max_h := 0.0
		var alive_b := 0
		for f in game.fighters:
			if is_instance_valid(f) and f.is_boss:
				max_h += float(f.max_hp)
				if not f.dead:
					cur_hp += float(f.hp)
					alive_b += 1
		if max_h > 0.0:
			_boss_root.visible = true
			_boss_fill.anchor_right = clampf(cur_hp / max_h, 0.0, 1.0)
			_boss_label.text = "TWIN WARLORDS  -  %d/2 COMMANDERS REMAINING" % alive_b
			return
	var boss = game.boss
	var show: bool = boss != null and game.boss_started and not _pause_root.visible and not in_cut and game.hud_mode != "hidden"
	_boss_root.visible = show
	if not show:
		return
	var ratio := 0.0 if boss.max_hp <= 0.0 else clampf(boss.hp / boss.max_hp, 0.0, 1.0)
	_boss_fill.anchor_right = ratio
	var boss_name := str(boss.display_name).to_upper()
	var boss_title := str(boss.title).to_upper()
	_boss_label.text = "%s  -  %s" % [boss_name, boss_title]


func _refresh_pause_party() -> void:
	_pause_status_label.text = "%s   -   Allies %d / 3" % [game.wave_text(), game.recruit_count()]
	for pcard in _pause_cards:
		var hero = pcard["hero"]
		if hero == null:
			continue
		var ratio := 0.0 if hero.max_hp <= 0.0 else clampf(hero.hp / hero.max_hp, 0.0, 1.0)
		pcard["hp"].anchor_right = ratio
		pcard["sp"].anchor_right = clampf(hero.meter / 100.0, 0.0, 1.0)
		var active: bool = hero == game.player and not hero.dead
		var border: Color = Color(hero.aura_color).lerp(Color(0.96, 0.82, 0.42), 0.45) if active else Color(1, 1, 1, 0.16)
		pcard["panel"].add_theme_stylebox_override("panel", _panel_style(border, 0.90))
		var status_suffix := "  [FALLEN]" if hero.dead else ("  [ACTIVE]" if active else "")
		pcard["name"].text = hero.display_name + " - " + hero.title + status_suffix
		pcard["portrait"].modulate = Color(0.35, 0.35, 0.4) if hero.dead else Color.WHITE
		pcard["range"].modulate = hero.aura_color.lightened(0.25)


func _refresh_settings_labels() -> void:
	if game == null or _btn_hud_mode == null:
		return
	_syncing_ui = true
	var hud_names := {"party": "Party Row", "minimal": "Compact Row", "hidden": "Hidden (ESC)"}
	_btn_hud_mode.text = str(hud_names.get(game.hud_mode, "Party Row"))

	var fx_names := {"low": "Low", "normal": "Normal", "high": "High"}
	_btn_fx_alpha.text = str(fx_names.get(game.fx_alpha_level, "High"))

	var range_names := {"player": "Active Hero", "all": "All Heroes", "off": "Off"}
	_btn_range_mode.text = str(range_names.get(game.range_indicator_mode, "Active Hero"))

	if _btn_pixel_filter:
		if Session.pixel_filter_mode == 0:
			_btn_pixel_filter.text = "Hi-Res (No Filter)"
		elif Session.pixel_filter_mode == 2:
			_btn_pixel_filter.text = "Retro Pixels"
		else:
			_btn_pixel_filter.text = "Fine Pixels"

	if game.shake_scale <= 0.05:
		_btn_shake.text = "Off"
	elif game.shake_scale < 0.75:
		_btn_shake.text = "50%"
	else:
		_btn_shake.text = "100%"

	var touch_names := {"auto": "Auto", "off": "Off", "on": "On"}
	_btn_touch.text = str(touch_names.get(game.touch_mode, "Auto"))

	_slider_sfx.value = round(game.sfx_vol * 100.0)
	_lbl_sfx_val.text = "%d%%" % int(round(game.sfx_vol * 100.0))
	_slider_bgm.value = round(game.bgm_vol * 100.0)
	_lbl_bgm_val.text = "%d%%" % int(round(game.bgm_vol * 100.0))
	_syncing_ui = false


func _build_flash() -> void:
	_flash = ColorRect.new()
	_flash.color = Color(1, 1, 1, 0)
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)


func _build_party_row() -> void:
	_party_row = HBoxContainer.new()
	_party_row.offset_left = 14
	_party_row.offset_top = 10
	_party_row.offset_right = 920
	_party_row.offset_bottom = 102
	_party_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	_party_row.add_theme_constant_override("separation", 8)
	_party_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_party_row)
	for i in 4:
		_party_row.add_child(_make_party_card(i))


func _make_party_card(index: int) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(196, 80)
	panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	panel.add_theme_stylebox_override("panel", _card_style(Color(1, 1, 1, 0.16), Color(0.04, 0.035, 0.06, 0.78), 1))
	panel.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			if game and not game.in_cutscene and index < game.heroes.size():
				var h = game.heroes[index]
				if h and not h.dead:
					game.select_hero(h)
					game.sfx.play("ui")
	)

	var outer_v := VBoxContainer.new()
	outer_v.add_theme_constant_override("separation", 4)
	outer_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(outer_v)

	var accent := ColorRect.new()
	accent.custom_minimum_size = Vector2(0, 3)
	accent.color = Color(0.95, 0.82, 0.42)
	accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer_v.add_child(accent)

	var box := HBoxContainer.new()
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 8)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer_v.add_child(box)

	var port_wrap := Control.new()
	port_wrap.custom_minimum_size = Vector2(60, 68)
	port_wrap.clip_contents = true
	port_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(port_wrap)

	var port_bg := ColorRect.new()
	port_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	port_bg.color = Color(0.08, 0.07, 0.12, 0.6)
	port_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	port_wrap.add_child(port_bg)

	var portrait := TextureRect.new()
	portrait.set_anchors_preset(Control.PRESET_FULL_RECT)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	portrait.material = _portrait_mat
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	port_wrap.add_child(portrait)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 5)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(col)

	var head_row := HBoxContainer.new()
	head_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(head_row)

	var name_label := Label.new()
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.add_theme_font_size_override("font_size", 15)
	name_label.add_theme_color_override("font_color", Color(0.96, 0.94, 0.88))
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head_row.add_child(name_label)

	var badge := Label.new()
	badge.add_theme_font_size_override("font_size", 11)
	badge.add_theme_color_override("font_color", Color(0.98, 0.86, 0.48))
	badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head_row.add_child(badge)

	var hp := _labeled_bar("HP", Color(0.86, 0.19, 0.24), Color(0.24, 0.08, 0.10), 11.0)
	col.add_child(hp["row"])

	var mp := _labeled_bar("MP", Color(0.28, 0.62, 0.98), Color(0.12, 0.16, 0.28), 10.0)
	col.add_child(mp["row"])

	_cards.append({
		"index": index,
		"panel": panel,
		"accent": accent,
		"portrait_bg": port_bg,
		"portrait": portrait,
		"name": name_label,
		"badge": badge,
		"hp": hp["fill"],
		"hp_lbl": hp["val"],
		"mp": mp["fill"],
		"mp_lbl": mp["val"],
		"hero": null,
	})
	return panel


func _build_skill_emblem() -> void:
	_skill_panel = PanelContainer.new()
	_skill_panel.custom_minimum_size = Vector2(238, 44)
	_skill_panel.size_flags_vertical = Control.SIZE_SHRINK_END
	_skill_panel.visible = false
	_skill_panel.add_theme_stylebox_override("panel", _card_style(Color(1, 1, 1, 0.2), Color(0.05, 0.04, 0.08, 0.82), 1))

	var wrap := Control.new()
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_skill_panel.add_child(wrap)

	_skill_bar = ColorRect.new()
	_skill_bar.color = Color(0.32, 0.68, 1.0, 0.35)
	_skill_bar.anchor_right = 0.0
	_skill_bar.anchor_bottom = 1.0
	_skill_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(_skill_bar)

	_skill_btn = Button.new()
	_skill_btn.flat = true
	_skill_btn.focus_mode = Control.FOCUS_NONE
	_skill_btn.set_anchors_preset(Control.PRESET_FULL_RECT)
	_skill_btn.add_theme_font_size_override("font_size", 13)
	_skill_btn.add_theme_color_override("font_color", Color(1.0, 0.96, 0.84))
	_skill_btn.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	_skill_btn.add_theme_constant_override("shadow_offset_x", 1)
	_skill_btn.add_theme_constant_override("shadow_offset_y", 1)
	_skill_btn.pressed.connect(func():
		if game and not game.paused and not game.in_cutscene:
			game.special_queued = true
	)
	wrap.add_child(_skill_btn)


func _build_action_dock() -> void:
	_action_dock = HBoxContainer.new()
	_action_dock.anchor_left = 0.5
	_action_dock.anchor_right = 0.5
	_action_dock.anchor_top = 1.0
	_action_dock.anchor_bottom = 1.0
	_action_dock.offset_left = -410
	_action_dock.offset_right = 410
	_action_dock.offset_top = -58
	_action_dock.offset_bottom = -8
	_action_dock.alignment = BoxContainer.ALIGNMENT_CENTER
	_action_dock.add_theme_constant_override("separation", 6)
	_action_dock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_action_dock)

	var potions := [
		{"tex": IconHp25, "kind": "hp", "pct": 0.25, "cost": 25, "tag": "+25%", "col": Color(0.92, 0.30, 0.34)},
		{"tex": IconHp50, "kind": "hp", "pct": 0.50, "cost": 50, "tag": "+50%", "col": Color(0.96, 0.26, 0.30)},
		{"tex": IconHp75, "kind": "hp", "pct": 0.75, "cost": 75, "tag": "+75%", "col": Color(1.0, 0.22, 0.28)},
		{"tex": IconMp25, "kind": "mp", "pct": 0.25, "cost": 25, "tag": "+25%", "col": Color(0.32, 0.68, 1.0)},
		{"tex": IconMp50, "kind": "mp", "pct": 0.50, "cost": 50, "tag": "+50%", "col": Color(0.28, 0.76, 1.0)},
		{"tex": IconMp75, "kind": "mp", "pct": 0.75, "cost": 75, "tag": "+75%", "col": Color(0.26, 0.84, 1.0)},
	]
	for p in potions:
		_action_dock.add_child(_make_potion_slot(p))

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(8, 0)
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_action_dock.add_child(spacer)

	_action_dock.add_child(_skill_panel)

	var spacer2 := Control.new()
	spacer2.custom_minimum_size = Vector2(8, 0)
	spacer2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_action_dock.add_child(spacer2)

	_shield_slot = _make_relic_slot(IconShield, "7/Z", "SHIELD", Color(0.42, 0.88, 1.0), func():
		if game:
			game.trigger_shield_skill()
	)
	_action_dock.add_child(_shield_slot["panel"])

	_slash_slot = _make_relic_slot(IconSlash, "8/X", "WAVE", Color(0.98, 0.44, 0.58), func():
		if game:
			game.trigger_ranged_slash_skill()
	)
	_action_dock.add_child(_slash_slot["panel"])


func _make_potion_slot(spec: Dictionary) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(44, 44)
	panel.size_flags_vertical = Control.SIZE_SHRINK_END
	var col: Color = spec["col"]
	panel.add_theme_stylebox_override("panel", _slot_style(col.darkened(0.25), Color(0.05, 0.045, 0.08, 0.86)))

	var wrap := Control.new()
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(wrap)

	var icon := TextureRect.new()
	icon.texture = spec["tex"]
	icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	icon.offset_left = 4
	icon.offset_top = 4
	icon.offset_right = -4
	icon.offset_bottom = -4
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(icon)

	var key_idx := _potion_slots.size() + 1
	var tag_lbl := Label.new()
	tag_lbl.text = "[%d] %s" % [key_idx, str(spec["tag"])]
	tag_lbl.offset_left = 1
	tag_lbl.offset_top = -2
	tag_lbl.add_theme_font_size_override("font_size", 9)
	tag_lbl.add_theme_color_override("font_color", col.lightened(0.35))
	tag_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
	tag_lbl.add_theme_constant_override("shadow_offset_x", 1)
	tag_lbl.add_theme_constant_override("shadow_offset_y", 1)
	tag_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(tag_lbl)

	var cost_lbl := Label.new()
	cost_lbl.text = "%dG" % int(spec["cost"])
	cost_lbl.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	cost_lbl.offset_left = -36
	cost_lbl.offset_top = -13
	cost_lbl.offset_right = 0
	cost_lbl.offset_bottom = 1
	cost_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cost_lbl.add_theme_font_size_override("font_size", 9)
	cost_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42))
	cost_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
	cost_lbl.add_theme_constant_override("shadow_offset_x", 1)
	cost_lbl.add_theme_constant_override("shadow_offset_y", 1)
	cost_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(cost_lbl)

	var btn := Button.new()
	btn.flat = true
	btn.focus_mode = Control.FOCUS_NONE
	btn.set_anchors_preset(Control.PRESET_FULL_RECT)
	btn.tooltip_text = "%s %s (%d Gold)" % [str(spec["tag"]), str(spec["kind"]).to_upper(), int(spec["cost"])]
	var k := str(spec["kind"])
	var pct := float(spec["pct"])
	var cost := int(spec["cost"])
	btn.pressed.connect(func():
		if game and not game.paused and not game.in_cutscene:
			game.use_potion(k, pct, cost)
	)
	wrap.add_child(btn)

	_potion_slots.append({"panel": panel, "cost": cost, "col": col})
	return panel


func _make_relic_slot(tex: Texture2D, key_tag: String, short_name: String, col: Color, on_press: Callable) -> Dictionary:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(48, 48)
	panel.size_flags_vertical = Control.SIZE_SHRINK_END
	panel.add_theme_stylebox_override("panel", _slot_style(col, Color(0.06, 0.05, 0.10, 0.90)))

	var wrap := Control.new()
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(wrap)

	var icon := TextureRect.new()
	icon.texture = tex
	icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	icon.offset_left = 5
	icon.offset_top = 5
	icon.offset_right = -5
	icon.offset_bottom = -5
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(icon)

	var cd_shade := ColorRect.new()
	cd_shade.color = Color(0.02, 0.02, 0.04, 0.72)
	cd_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	cd_shade.visible = false
	cd_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(cd_shade)

	var cd_lbl := Label.new()
	cd_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	cd_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cd_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cd_lbl.add_theme_font_size_override("font_size", 14)
	cd_lbl.add_theme_color_override("font_color", Color(1.0, 0.96, 0.85))
	cd_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
	cd_lbl.add_theme_constant_override("shadow_offset_x", 1)
	cd_lbl.add_theme_constant_override("shadow_offset_y", 1)
	cd_lbl.visible = false
	cd_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(cd_lbl)

	var key_lbl := Label.new()
	key_lbl.text = "[%s]" % key_tag
	key_lbl.offset_left = 1
	key_lbl.offset_top = -2
	key_lbl.add_theme_font_size_override("font_size", 9)
	key_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.56))
	key_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
	key_lbl.add_theme_constant_override("shadow_offset_x", 1)
	key_lbl.add_theme_constant_override("shadow_offset_y", 1)
	key_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(key_lbl)

	var btn := Button.new()
	btn.flat = true
	btn.focus_mode = Control.FOCUS_NONE
	btn.set_anchors_preset(Control.PRESET_FULL_RECT)
	btn.tooltip_text = "[%s] %s Skill (30s Cooldown)" % [key_tag, short_name]
	btn.pressed.connect(on_press)
	wrap.add_child(btn)

	return {"panel": panel, "shade": cd_shade, "cd": cd_lbl, "col": col}


func _refresh_action_dock() -> void:
	if _action_dock == null or game == null:
		return
	var in_cut: bool = bool(game.in_cutscene) if ("in_cutscene" in game) else false
	var in_camp: bool = _war_camp_root != null and _war_camp_root.visible
	var show: bool = not in_cut and not _pause_root.visible and not in_camp and game.hud_mode != "hidden" and not _touch_on
	_action_dock.visible = show
	if not show:
		return
	var g: int = int(game.gold) if ("gold" in game) else 0
	for slot in _potion_slots:
		var afford := g >= int(slot["cost"])
		slot["panel"].modulate = Color(1, 1, 1, 0.96) if afford else Color(0.55, 0.55, 0.60, 0.65)

	var unlocked: bool = bool(game.skill_mode_unlocked) if ("skill_mode_unlocked" in game) else false
	_update_relic_slot(_shield_slot, unlocked, float(game.shield_cd), game.player != null and float(game.player.shield_t) > 0.0)
	_update_relic_slot(_slash_slot, unlocked, float(game.ranged_slash_cd), game.player != null and float(game.player.ranged_slash_t) > 0.0)


func _update_relic_slot(slot: Dictionary, unlocked: bool, cd: float, active: bool) -> void:
	if slot.is_empty():
		return
	var panel: PanelContainer = slot["panel"]
	var shade: ColorRect = slot["shade"]
	var lbl: Label = slot["cd"]
	var col: Color = slot["col"]
	panel.visible = unlocked
	if not unlocked:
		return
	if cd > 0.05:
		shade.visible = true
		lbl.visible = true
		lbl.text = "%ds" % int(ceil(cd))
		panel.add_theme_stylebox_override("panel", _slot_style(Color(0.45, 0.45, 0.52, 0.5), Color(0.04, 0.04, 0.06, 0.85)))
	else:
		shade.visible = false
		lbl.visible = false
		var border := col.lightened(0.3) if active else col
		panel.add_theme_stylebox_override("panel", _slot_style(border, Color(col.r * 0.22, col.g * 0.22, col.b * 0.28, 0.92) if active else Color(0.06, 0.055, 0.10, 0.90)))


func _slot_style(border: Color, bg: Color) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.border_color = border
	st.set_border_width_all(2)
	st.set_corner_radius_all(6)
	st.content_margin_left = 2
	st.content_margin_right = 2
	st.content_margin_top = 2
	st.content_margin_bottom = 2
	return st


func _build_war_camp_ui() -> void:
	_war_camp_root = ColorRect.new()
	_war_camp_root.color = Color(0.015, 0.015, 0.032, 0.84)
	_war_camp_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_war_camp_root.visible = false
	add_child(_war_camp_root)

	var dialog := PanelContainer.new()
	dialog.set_anchors_preset(Control.PRESET_CENTER)
	dialog.offset_left = -420
	dialog.offset_right = 420
	dialog.offset_top = -160
	dialog.offset_bottom = 340
	dialog.add_theme_stylebox_override("panel", _dialog_style(Color(0.36, 0.78, 1.0)))
	var camp := TextureRect.new()
	camp.texture = preload("res://art/sprites/camp/war_camp.png")
	camp.material = _portrait_mat
	camp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	camp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	camp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	camp.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	camp.offset_bottom = 300
	camp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_war_camp_root.add_child(camp)
	_war_camp_root.add_child(dialog)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	dialog.add_child(col)

	var hdr := HBoxContainer.new()
	col.add_child(hdr)

	var title := Label.new()
	title.text = "WAVE 3  -  VARDIM WAR CAMP"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(0.74, 0.92, 1.0))
	hdr.add_child(title)

	_camp_gold_lbl = Label.new()
	_camp_gold_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_camp_gold_lbl.add_theme_font_size_override("font_size", 20)
	_camp_gold_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.36))
	hdr.add_child(_camp_gold_lbl)

	var sub := Label.new()
	sub.text = "Round funding buys 15-30 Levy soldiers by stage. Army limit: 30. Keep survivors and allocate your gold."
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.add_theme_font_size_override("font_size", 14)
	sub.add_theme_color_override("font_color", Color(0.88, 0.90, 0.94))
	col.add_child(sub)

	var tiers_row := HBoxContainer.new()
	tiers_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tiers_row.add_theme_constant_override("separation", 12)
	col.add_child(tiers_row)

	var tiers := [
		{"lv": 1, "name": "Lv.1 Vardim Levy", "cost": 90, "stats": "HP: 85\nATK: 11\nSkill: Basic Footman", "col": Color(0.42, 0.74, 1.0)},
		{"lv": 2, "name": "Lv.2 Silver Lancer", "cost": 160, "stats": "HP: 148\nATK: 17\nSkill: Female Spear Guard", "col": Color(0.32, 0.78, 1.0)},
		{"lv": 3, "name": "Lv.3 Royal Oathguard", "cost": 260, "stats": "HP: 235\nATK: 25\nSkill: Elite Champion", "col": Color(0.45, 0.90, 1.0)},
	]
	_camp_tier_btns.clear()
	for t in tiers:
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", _panel_style(t["col"], 0.90))
		tiers_row.add_child(card)

		var v := VBoxContainer.new()
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_theme_constant_override("separation", 8)
		card.add_child(v)

		var n := Label.new()
		n.text = str(t["name"])
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.add_theme_font_size_override("font_size", 16)
		n.add_theme_color_override("font_color", Color(t["col"]).lightened(0.28))
		v.add_child(n)

		var st := Label.new()
		st.text = str(t["stats"])
		st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		st.add_theme_font_size_override("font_size", 13)
		st.add_theme_color_override("font_color", Color(0.90, 0.92, 0.95))
		v.add_child(st)

		var lv := int(t["lv"])
		var btn := _action_button("Recruit (%dG)" % int(t["cost"]), Color(0.10, 0.18, 0.30, 0.95), t["col"])
		btn.custom_minimum_size = Vector2(180, 36)
		btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		btn.pressed.connect(func():
			if game and game.recruit_blue_soldier(lv):
				_refresh_war_camp()
		)
		v.add_child(btn)
		_camp_tier_btns.append(btn)

	_camp_counts_lbl = Label.new()
	_camp_counts_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_camp_counts_lbl.add_theme_font_size_override("font_size", 14)
	_camp_counts_lbl.add_theme_color_override("font_color", Color(0.72, 0.90, 1.0))
	col.add_child(_camp_counts_lbl)

	_camp_army_lbl = Label.new()
	_camp_army_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_camp_army_lbl.add_theme_font_size_override("font_size", 13)
	_camp_army_lbl.add_theme_color_override("font_color", Color(0.95, 0.84, 0.60))
	col.add_child(_camp_army_lbl)

	_camp_upgrade_btn = _action_button("EXPAND CAMP", Color(0.08, 0.16, 0.24, 0.95), Color(0.46, 0.82, 1.0))
	_camp_upgrade_btn.pressed.connect(func():
		game.upgrade_army_soldier()
		_refresh_war_camp()
	)
	col.add_child(_camp_upgrade_btn)
	game.campaign.mount_party_controls(col)
	_camp_witch_box = VBoxContainer.new()
	_camp_witch_box.add_theme_constant_override("separation", 6)
	_camp_witch_box.visible = false
	col.add_child(_camp_witch_box)
	_camp_witch_lbl = Label.new()
	_camp_witch_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_camp_witch_lbl.add_theme_font_size_override("font_size", 14)
	_camp_witch_lbl.add_theme_color_override("font_color", Color(0.95, 0.86, 0.48))
	_camp_witch_box.add_child(_camp_witch_lbl)
	_camp_witch_row = HBoxContainer.new()
	_camp_witch_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_camp_witch_row.add_theme_constant_override("separation", 8)
	_camp_witch_box.add_child(_camp_witch_row)
	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(foot)

	var launch := _action_button("SOUND THE HORN - BEGIN WAVE 3!", Color(0.24, 0.10, 0.12, 0.96), Color(0.96, 0.82, 0.42))
	launch.custom_minimum_size = Vector2(420, 44)
	launch.pressed.connect(func():
		if game:
			game.launch_wave3_war()
	)
	foot.add_child(launch)
	var grade := ColorRect.new()
	grade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	grade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grade.color = Color(1, 1, 1, 1)
	var grade_mat := ShaderMaterial.new()
	grade_mat.shader = preload("res://shaders/camp_grade.gdshader")
	grade.material = grade_mat
	_war_camp_root.add_child(grade)
	# Grade the battlefield behind the menu, never the UI numbers or text.
	_war_camp_root.move_child(grade, 0)


func _refresh_war_camp() -> void:
	if game == null or _camp_gold_lbl == null:
		return
	var g: int = int(game.gold)
	_camp_gold_lbl.text = "GOLD: %dG | ROUND FUND: %dG" % [g, game.camp_recruit_budget()]
	var c1 := 0
	var c2 := 0
	var c3 := 0
	for lv in game.recruited_army:
		if lv == 1:
			c1 += 1
		elif lv == 2:
			c2 += 1
		else:
			c3 += 1
	var total_blue: int = game.recruited_army.size()
	var effective_blue := total_blue
	_camp_counts_lbl.text = "Recruited Blue Army:  Lv.1 Levy x%d   -   Lv.2 Lancer x%d   -   Lv.3 Oathguard x%d   (%d / %d)" % [c1, c2, c3, total_blue, game.army_capacity()]
	var enemy_count: int = game.campaign.enemy_strength(13)
	_camp_army_lbl.text = "%d heroes + %d soldiers vs %d enemies" % [game.living_heroes().size(), effective_blue, enemy_count]
	var upgrade_index: int = game.army_upgrade_index()
	var maximum := upgrade_index < 0
	_camp_upgrade_btn.text = "ALL SOLDIERS ARE ELITE" if maximum else "UPGRADE ONE SOLDIER: LV.%d TO LV.%d (%dG)" % [game.recruited_army[upgrade_index], game.recruited_army[upgrade_index] + 1, game.army_upgrade_cost()]
	_camp_upgrade_btn.disabled = maximum or g < game.army_upgrade_cost()

	var costs := [90, 160, 260]
	for i in _camp_tier_btns.size():
		_camp_tier_btns[i].disabled = (g < costs[i]) or (total_blue >= game.army_capacity())
	if _camp_witch_box != null:
		var has_witch: bool = (int(game.act) == 4 and game.act_four != null)
		_camp_witch_box.visible = has_witch
		if has_witch:
			for child in _camp_witch_row.get_children():
				child.queue_free()
			var fallen: Array = game.act_four.fallen_heroes()
			var r_cost: int = game.act_four.revive_cost()
			if fallen.is_empty():
				_camp_witch_lbl.text = "SELENE THE WITCH IS AT CAMP  -  ALL HEROES STAND READY"
			else:
				_camp_witch_lbl.text = "SELENE'S REVIVAL ALTAR  -  REVIVE FALLEN HEROES WITH GOLD (%dG EACH)" % r_cost
				for fh in fallen:
					var h_idx: int = int(fh.hero_index)
					var rbtn := _action_button("REVIVE %s (%dG)" % [str(fh.display_name).to_upper(), r_cost], Color(0.20, 0.14, 0.28, 0.96), Color(0.96, 0.84, 0.42))
					rbtn.custom_minimum_size = Vector2(210, 34)
					rbtn.disabled = g < r_cost
					rbtn.pressed.connect(func():
						if game and game.act_four and game.act_four.revive_hero_with_gold(h_idx):
							_refresh_war_camp()
					)
					_camp_witch_row.add_child(rbtn)


func _labeled_bar(tag: String, fill_color: Color, back_color: Color, height: float) -> Dictionary:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var tag_lbl := Label.new()
	tag_lbl.text = tag
	tag_lbl.custom_minimum_size = Vector2(20, 0)
	tag_lbl.add_theme_font_size_override("font_size", 10)
	tag_lbl.add_theme_color_override("font_color", Color(0.82, 0.82, 0.86, 0.88))
	tag_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(tag_lbl)

	var root := ColorRect.new()
	root.color = back_color
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	root.custom_minimum_size = Vector2(64, height)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(root)

	var fill := ColorRect.new()
	fill.color = fill_color
	fill.anchor_right = 1.0
	fill.anchor_bottom = 1.0
	fill.offset_right = 0
	fill.offset_bottom = 0
	fill.pivot_offset = Vector2.ZERO
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fill)

	var val_lbl := Label.new()
	val_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	val_lbl.offset_right = -3
	val_lbl.add_theme_font_size_override("font_size", 9)
	val_lbl.add_theme_color_override("font_color", Color(1.0, 0.98, 0.95, 0.92))
	val_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	val_lbl.add_theme_constant_override("shadow_offset_x", 1)
	val_lbl.add_theme_constant_override("shadow_offset_y", 1)
	val_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(val_lbl)

	return {"row": row, "root": root, "fill": fill, "val": val_lbl}


func _build_corner() -> void:
	_top_right_col = VBoxContainer.new()
	_top_right_col.anchor_left = 1.0
	_top_right_col.anchor_right = 1.0
	_top_right_col.offset_left = -260
	_top_right_col.offset_right = -14
	_top_right_col.offset_top = 12
	_top_right_col.offset_bottom = 68
	_top_right_col.add_theme_constant_override("separation", 3)
	_top_right_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_top_right_col)

	_corner_box = HBoxContainer.new()
	_corner_box.alignment = BoxContainer.ALIGNMENT_END
	_corner_box.add_theme_constant_override("separation", 10)
	_corner_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_right_col.add_child(_corner_box)

	_wave_label = Label.new()
	_wave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_wave_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_wave_label.add_theme_font_size_override("font_size", 16)
	_wave_label.add_theme_color_override("font_color", Color(0.95, 0.86, 0.62, 0.88))
	_wave_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_corner_box.add_child(_wave_label)

	_esc_btn = _small_button("ESC - Pause", 96)
	_esc_btn.pressed.connect(func(): game.toggle_pause())
	_corner_box.add_child(_esc_btn)

	_dist_label = Label.new()
	_dist_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_dist_label.add_theme_font_size_override("font_size", 12)
	_dist_label.add_theme_color_override("font_color", Color(0.76, 0.80, 0.88, 0.75))
	_dist_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_right_col.add_child(_dist_label)


func _build_cutscene_ui() -> void:
	_cut_root = Control.new()
	_cut_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cut_root.visible = false
	_cut_root.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			if game and game.has_method("advance_cutscene"):
				game.advance_cutscene()
	)
	add_child(_cut_root)

	_cut_top_bar = ColorRect.new()
	_cut_top_bar.color = Color(0.015, 0.012, 0.025, 0.90)
	_cut_top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_cut_top_bar.offset_bottom = 54
	_cut_top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cut_root.add_child(_cut_top_bar)

	_cut_chapter_lbl = Label.new()
	_cut_chapter_lbl.offset_left = 24
	_cut_chapter_lbl.offset_top = 14
	_cut_chapter_lbl.offset_right = 640
	_cut_chapter_lbl.offset_bottom = 44
	_cut_chapter_lbl.add_theme_font_size_override("font_size", 15)
	_cut_chapter_lbl.add_theme_color_override("font_color", Color(0.88, 0.80, 0.58, 0.92))
	_cut_chapter_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cut_root.add_child(_cut_chapter_lbl)

	_cut_skip_btn = _small_button("Skip Cutscene", 142)
	_cut_skip_btn.icon = preload("res://art/ui/skip_forward.svg")
	_cut_skip_btn.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_cut_skip_btn.add_theme_constant_override("icon_max_width", 22)
	_cut_skip_btn.anchor_left = 1.0
	_cut_skip_btn.anchor_right = 1.0
	_cut_skip_btn.offset_left = -164
	_cut_skip_btn.offset_right = -20
	_cut_skip_btn.offset_top = 12
	_cut_skip_btn.offset_bottom = 42
	_cut_skip_btn.pressed.connect(func():
		if game and game.has_method("skip_cutscene"):
			game.skip_cutscene()
	)
	_cut_root.add_child(_cut_skip_btn)

	_cut_bot_bar = ColorRect.new()
	_cut_bot_bar.color = Color(0.015, 0.012, 0.025, 0.86)
	_cut_bot_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_cut_bot_bar.offset_top = -156
	_cut_bot_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cut_root.add_child(_cut_bot_bar)

	_cut_dialog_panel = PanelContainer.new()
	_cut_dialog_panel.anchor_left = 0.5
	_cut_dialog_panel.anchor_right = 0.5
	_cut_dialog_panel.anchor_top = 1.0
	_cut_dialog_panel.anchor_bottom = 1.0
	_cut_dialog_panel.offset_left = -430
	_cut_dialog_panel.offset_right = 430
	_cut_dialog_panel.offset_top = -142
	_cut_dialog_panel.offset_bottom = -16
	_cut_dialog_panel.add_theme_stylebox_override("panel", _dialog_style(Color(0.92, 0.78, 0.44)))
	_cut_dialog_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cut_root.add_child(_cut_dialog_panel)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 16)
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cut_dialog_panel.add_child(hbox)

	var port_wrap := Control.new()
	port_wrap.custom_minimum_size = Vector2(84, 94)
	port_wrap.clip_contents = true
	port_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(port_wrap)

	_cut_port_bg = ColorRect.new()
	_cut_port_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cut_port_bg.color = Color(0.10, 0.09, 0.16, 0.65)
	_cut_port_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	port_wrap.add_child(_cut_port_bg)

	_cut_portrait = TextureRect.new()
	_cut_portrait.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cut_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cut_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_cut_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_cut_portrait.material = _portrait_mat
	_cut_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	port_wrap.add_child(_cut_portrait)

	var text_col := VBoxContainer.new()
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_col.add_theme_constant_override("separation", 6)
	text_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(text_col)

	_cut_speaker_lbl = Label.new()
	_cut_speaker_lbl.add_theme_font_size_override("font_size", 16)
	_cut_speaker_lbl.add_theme_color_override("font_color", Color(0.98, 0.90, 0.68))
	_cut_speaker_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_col.add_child(_cut_speaker_lbl)

	_cut_text_lbl = Label.new()
	_cut_text_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_cut_text_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_cut_text_lbl.add_theme_font_size_override("font_size", 15)
	_cut_text_lbl.add_theme_color_override("font_color", Color(0.95, 0.94, 0.90))
	_cut_text_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_col.add_child(_cut_text_lbl)

	_cut_next_lbl = Label.new()
	_cut_next_lbl.text = "Space / J / Click to Continue        "
	_cut_next_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_cut_next_lbl.add_theme_font_size_override("font_size", 12)
	_cut_next_lbl.add_theme_color_override("font_color", Color(0.88, 0.80, 0.56))
	_cut_next_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_col.add_child(_cut_next_lbl)
	_add_direction_icon(_cut_next_lbl)


func _bar(fill_color: Color, back_color: Color, height := 9.0) -> Dictionary:
	var root := ColorRect.new()
	root.color = back_color
	root.custom_minimum_size = Vector2(96, height)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := ColorRect.new()
	fill.color = fill_color
	fill.anchor_right = 1.0
	fill.anchor_bottom = 1.0
	fill.offset_right = 0
	fill.offset_bottom = 0
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fill)
	fill.pivot_offset = Vector2.ZERO
	return {"root": root, "fill": fill}


func _build_boss() -> void:
	_boss_root = PanelContainer.new()
	_boss_root.anchor_left = 0.26
	_boss_root.anchor_right = 0.74
	_boss_root.offset_top = 104
	_boss_root.offset_bottom = 146
	_boss_root.add_theme_stylebox_override("panel", _panel_style(Color(0.85, 0.2, 0.16, 0.78), 0.78))
	_boss_root.visible = false
	_boss_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_boss_root)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 3)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_root.add_child(col)
	_boss_label = Label.new()
	_boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_label.add_theme_font_size_override("font_size", 14)
	_boss_label.add_theme_color_override("font_color", Color(1.0, 0.78, 0.68))
	_boss_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_boss_label)
	var bar := _bar(Color(0.86, 0.14, 0.12), Color(0.2, 0.05, 0.05), 11.0)
	bar["root"].custom_minimum_size = Vector2(0, 11)
	col.add_child(bar["root"])
	_boss_fill = bar["fill"]


func _build_banner() -> void:
	_banner = Label.new()
	_banner.anchor_left = 0.5
	_banner.anchor_right = 0.5
	_banner.anchor_top = 0.24
	_banner.offset_left = -460
	_banner.offset_right = 460
	_banner.offset_top = 0
	_banner.offset_bottom = 68
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_banner.add_theme_font_size_override("font_size", 32)
	_banner.add_theme_color_override("font_color", Color(0.96, 0.88, 0.7))
	_banner.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	_banner.add_theme_constant_override("shadow_offset_x", 2)
	_banner.add_theme_constant_override("shadow_offset_y", 2)
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_banner)
	_banner_direction = _add_direction_icon(_banner)
	_banner_direction.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_banner_direction.position.y = 20
	_banner_direction.hide()


func _build_pause_menu() -> void:
	_pause_root = ColorRect.new()
	_pause_root.color = Color(0.015, 0.012, 0.028, 0.80)
	_pause_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_root.visible = false
	add_child(_pause_root)

	var dialog := PanelContainer.new()
	dialog.set_anchors_preset(Control.PRESET_CENTER)
	dialog.offset_left = -430
	dialog.offset_right = 430
	dialog.offset_top = -255
	dialog.offset_bottom = 255
	dialog.add_theme_stylebox_override("panel", _dialog_style(Color(0.92, 0.78, 0.42)))
	_pause_root.add_child(dialog)

	var main_col := VBoxContainer.new()
	main_col.add_theme_constant_override("separation", 12)
	dialog.add_child(main_col)

	var header := HBoxContainer.new()
	main_col.add_child(header)
	var title_lbl := Label.new()
	title_lbl.text = "PAUSED  -  DARK OATH"
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.add_theme_font_size_override("font_size", 24)
	title_lbl.add_theme_color_override("font_color", Color(0.97, 0.90, 0.72))
	header.add_child(title_lbl)

	_pause_status_label = Label.new()
	_pause_status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_pause_status_label.add_theme_font_size_override("font_size", 15)
	_pause_status_label.add_theme_color_override("font_color", Color(0.75, 0.86, 1.0))
	header.add_child(_pause_status_label)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 18)
	main_col.add_child(body)

	var left_col := VBoxContainer.new()
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.add_theme_constant_override("separation", 7)
	body.add_child(left_col)

	var party_hdr := Label.new()
	party_hdr.text = "SWORN COMPANY & RANGES  (Click or press 1-4)"
	party_hdr.add_theme_font_size_override("font_size", 13)
	party_hdr.add_theme_color_override("font_color", Color(0.86, 0.78, 0.58))
	left_col.add_child(party_hdr)

	for i in 4:
		left_col.add_child(_make_pause_hero_card(i))

	var ctrl_panel := PanelContainer.new()
	ctrl_panel.add_theme_stylebox_override("panel", _panel_style(Color(1, 1, 1, 0.12), 0.55))
	left_col.add_child(ctrl_panel)
	var ctrl_lbl := Label.new()
	ctrl_lbl.text = "Controls:  WASD / Arrows Move  -  J Attack  -  K Oath Skill  -  1-4 / Q / Tab Switch\nGamepad:  Left Stick  -  A / X Attack  -  B / Y Oath Skill  -  LB / RB Switch"
	ctrl_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ctrl_lbl.add_theme_font_size_override("font_size", 12)
	ctrl_lbl.add_theme_color_override("font_color", Color(0.82, 0.82, 0.80))
	ctrl_panel.add_child(ctrl_lbl)

	var right_col := VBoxContainer.new()
	right_col.custom_minimum_size = Vector2(360, 0)
	right_col.add_theme_constant_override("separation", 9)
	body.add_child(right_col)

	var set_hdr := Label.new()
	set_hdr.text = "SETTINGS"
	set_hdr.add_theme_font_size_override("font_size", 13)
	set_hdr.add_theme_color_override("font_color", Color(0.86, 0.78, 0.58))
	right_col.add_child(set_hdr)

	_btn_hud_mode = _add_setting_toggle(right_col, "HUD Display", func():
		var order := ["party", "minimal", "hidden"]
		var idx := (order.find(game.hud_mode) + 1) % order.size()
		game.hud_mode = order[idx]
		game.apply_and_save_settings()
		game.sfx.play("ui")
	)

	_btn_fx_alpha = _add_setting_toggle(right_col, "Combat Alpha FX", func():
		var order := ["high", "normal", "low"]
		var idx := (order.find(game.fx_alpha_level) + 1) % order.size()
		game.fx_alpha_level = order[idx]
		game.apply_and_save_settings()
		game.sfx.play("ui")
	)

	_btn_range_mode = _add_setting_toggle(right_col, "Attack Range Guide", func():
		var order := ["player", "all", "off"]
		var idx := (order.find(game.range_indicator_mode) + 1) % order.size()
		game.range_indicator_mode = order[idx]
		game.apply_and_save_settings()
		game.sfx.play("ui")
	)

	_btn_pixel_filter = _add_setting_toggle(right_col, "Pixel Art Filter", func():
		var next_mode := 1
		if Session.hires_unlocked:
			next_mode = 2 if Session.pixel_filter_mode == 1 else (0 if Session.pixel_filter_mode == 2 else 1)
		else:
			next_mode = 2 if Session.pixel_filter_mode == 1 else 1
		Session.set_pixel_filter(next_mode, true)
		_refresh_settings_labels()
		game.sfx.play("ui")
	)

	_btn_shake = _add_setting_toggle(right_col, "Screen Shake", func():
		if game.shake_scale >= 0.9:
			game.shake_scale = 0.5
		elif game.shake_scale >= 0.25:
			game.shake_scale = 0.0
		else:
			game.shake_scale = 1.0
		game.apply_and_save_settings()
		game.sfx.play("ui")
	)

	_btn_touch = _add_setting_toggle(right_col, "Touch Controls", func():
		var order := ["auto", "off", "on"]
		var idx := (order.find(game.touch_mode) + 1) % order.size()
		game.touch_mode = order[idx]
		game.apply_and_save_settings()
		game.sfx.play("ui")
	)

	var sfx_row := _add_setting_slider(right_col, "SFX Volume", func(v: float):
		if _syncing_ui:
			return
		game.sfx_vol = clampf(v / 100.0, 0.0, 1.0)
		game.apply_and_save_settings()
	)
	_slider_sfx = sfx_row["slider"]
	_lbl_sfx_val = sfx_row["val"]

	var bgm_row := _add_setting_slider(right_col, "Ambient Volume", func(v: float):
		if _syncing_ui:
			return
		game.bgm_vol = clampf(v / 100.0, 0.0, 1.0)
		game.apply_and_save_settings()
	)
	_slider_bgm = bgm_row["slider"]
	_lbl_bgm_val = bgm_row["val"]
	var difficulty_row := HBoxContainer.new()
	right_col.add_child(difficulty_row)
	var difficulty_label := Label.new()
	difficulty_label.text = "Difficulty"
	difficulty_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	difficulty_row.add_child(difficulty_label)
	var difficulty_choice := OptionButton.new()
	for difficulty_name in ["Easy", "Normal", "Hard"]:
		difficulty_choice.add_item(difficulty_name)
	difficulty_choice.selected = game.difficulty
	difficulty_choice.item_selected.connect(func(index: int):
		game.difficulty = index
		game.apply_and_save_settings()
	)
	difficulty_row.add_child(difficulty_choice)

	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	footer.add_theme_constant_override("separation", 12)
	main_col.add_child(footer)
	var reset_save_btn := _action_button("Reset Save Data", Color(0.22, 0.08, 0.09, 0.92), Color(0.92, 0.34, 0.30))
	reset_save_btn.pressed.connect(func():
		Session.reset_save()
		game.sfx.play("ui")
		game.banner("SAVE DATA CLEARED")
	)
	footer.add_child(reset_save_btn)

	var title_button := _action_button("Save & Title", Color(0.16, 0.12, 0.14), Color(0.7, 0.6, 0.4))
	title_button.pressed.connect(func(): game.return_to_title())
	footer.add_child(title_button)

	var restart_btn := _action_button("Restart Stage (R)", Color(0.20, 0.10, 0.12, 0.92), Color(0.85, 0.42, 0.36))
	restart_btn.pressed.connect(func(): game.restart())
	footer.add_child(restart_btn)

	_pause_resume_btn = _action_button("Resume Game (ESC)", Color(0.16, 0.14, 0.08, 0.95), Color(0.95, 0.80, 0.42))
	_pause_resume_btn.pressed.connect(func(): game.set_paused_state(false))
	footer.add_child(_pause_resume_btn)


func _make_pause_hero_card(index: int) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _panel_style(Color(1, 1, 1, 0.16), 0.88))
	panel.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			if index < game.heroes.size():
				var h = game.heroes[index]
				if h and not h.dead:
					game.select_hero(h)
					game.sfx.play("ui")
					_refresh_pause_party()
	)

	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(box)

	var portrait := TextureRect.new()
	portrait.custom_minimum_size = Vector2(46, 52)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	portrait.material = _portrait_mat
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(portrait)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 4)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(col)

	var top_line := HBoxContainer.new()
	top_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(top_line)

	var name_lbl := Label.new()
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.add_theme_font_size_override("font_size", 14)
	name_lbl.add_theme_color_override("font_color", Color(0.96, 0.94, 0.88))
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_line.add_child(name_lbl)

	var range_lbl := Label.new()
	range_lbl.add_theme_font_size_override("font_size", 12)
	range_lbl.add_theme_color_override("font_color", Color(0.75, 0.9, 1.0))
	range_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_line.add_child(range_lbl)

	var hp := _bar(Color(0.84, 0.20, 0.24), Color(0.26, 0.09, 0.11), 7.0)
	col.add_child(hp["root"])
	var sp := _bar(Color(0.28, 0.62, 0.98), Color(0.15, 0.19, 0.30), 5.0)
	col.add_child(sp["root"])

	_pause_cards.append({
		"index": index,
		"panel": panel,
		"portrait": portrait,
		"name": name_lbl,
		"range": range_lbl,
		"hp": hp["fill"],
		"sp": sp["fill"],
		"hero": null,
	})
	return panel


func _add_setting_toggle(parent: VBoxContainer, label_text: String, on_click: Callable) -> Button:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", Color(0.92, 0.90, 0.86))
	row.add_child(lbl)

	var btn := _small_button("", 136)
	btn.pressed.connect(on_click)
	row.add_child(btn)
	return btn


func _add_setting_slider(parent: VBoxContainer, label_text: String, on_change: Callable) -> Dictionary:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	parent.add_child(col)

	var head := HBoxContainer.new()
	col.add_child(head)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", Color(0.90, 0.88, 0.84))
	head.add_child(lbl)

	var val_lbl := Label.new()
	val_lbl.add_theme_font_size_override("font_size", 13)
	val_lbl.add_theme_color_override("font_color", Color(0.95, 0.84, 0.56))
	head.add_child(val_lbl)

	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 100.0
	slider.step = 5.0
	slider.focus_mode = Control.FOCUS_NONE
	slider.value_changed.connect(on_change)
	col.add_child(slider)
	return {"slider": slider, "val": val_lbl}


func _build_end() -> void:
	_end_root = PanelContainer.new()
	_end_root.set_anchors_preset(Control.PRESET_CENTER)
	_end_root.offset_left = -280
	_end_root.offset_right = 280
	_end_root.offset_top = -130
	_end_root.offset_bottom = 130
	_end_root.visible = false
	_end_root.add_theme_stylebox_override("panel", _dialog_style(Color(0.93, 0.78, 0.42)))
	add_child(_end_root)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 10)
	_end_root.add_child(col)
	_end_title = Label.new()
	_end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_title.add_theme_font_size_override("font_size", 36)
	_end_title.add_theme_color_override("font_color", Color(0.97, 0.9, 0.72))
	col.add_child(_end_title)
	_end_body = Label.new()
	_end_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_end_body.add_theme_font_size_override("font_size", 16)
	_end_body.add_theme_color_override("font_color", Color(0.9, 0.88, 0.84))
	col.add_child(_end_body)
	var button := _action_button("Fight Again", Color(0.16, 0.14, 0.08, 0.95), Color(0.95, 0.80, 0.42))
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(func(): game.restart())
	col.add_child(button)
	var title_button := _action_button("Title Screen", Color(0.16, 0.12, 0.14), Color(0.7, 0.6, 0.4))
	title_button.pressed.connect(func(): game.return_to_title())
	col.add_child(title_button)
	var note := Label.new()
	note.text = "Attack or R also restarts"
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.add_theme_font_size_override("font_size", 13)
	note.add_theme_color_override("font_color", Color(0.75, 0.75, 0.7))
	col.add_child(note)


func _build_touch() -> void:
	_touch_root = Control.new()
	_touch_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_touch_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_touch_root)
	_joy = Control.new()
	_joy.anchor_left = 0.0
	_joy.anchor_top = 1.0
	_joy.anchor_right = 0.0
	_joy.anchor_bottom = 1.0
	_joy.offset_left = 28
	_joy.offset_top = -268
	_joy.offset_right = 248
	_joy.offset_bottom = -48
	_joy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joy.draw.connect(_draw_joy)
	_touch_root.add_child(_joy)
	var column := VBoxContainer.new()
	column.anchor_left = 1.0
	column.anchor_top = 1.0
	column.anchor_right = 1.0
	column.anchor_bottom = 1.0
	column.offset_left = -168
	column.offset_top = -430
	column.offset_right = -24
	column.offset_bottom = -36
	column.add_theme_constant_override("separation", 14)
	column.alignment = BoxContainer.ALIGNMENT_END
	_touch_root.add_child(column)
	var swap := _round_button("SWAP", 92, Color(0.16, 0.16, 0.22, 0.68), Color(0.8, 0.8, 0.88))
	swap.button_down.connect(func(): game.switch_queued = true)
	column.add_child(swap)
	_ult_button = _round_button("SKILL", 106, Color(0.12, 0.18, 0.28, 0.72), Color(0.55, 0.78, 1.0))
	_ult_button.button_down.connect(func(): game.special_queued = true)
	column.add_child(_ult_button)
	_atk_button = _round_button("ATK", 124, Color(0.28, 0.1, 0.12, 0.76), Color(1.0, 0.55, 0.45))
	_atk_button.button_down.connect(func(): game.attack_queued = true)
	column.add_child(_atk_button)


func _draw_joy() -> void:
	var center := _joy.size * 0.5
	var radius := minf(_joy.size.x, _joy.size.y) * 0.46
	_joy.draw_circle(center, radius, Color(1, 1, 1, 0.06))
	_joy.draw_arc(center, radius, 0, TAU, 40, Color(0.8, 0.86, 1.0, 0.5), 2.5, true)
	var knob := center + _joy_vec * radius * 0.52
	_joy.draw_circle(knob, radius * 0.36, Color(0.9, 0.93, 1.0, 0.38))
	_joy.draw_arc(knob, radius * 0.36, 0, TAU, 24, Color(1, 1, 1, 0.75), 2.0, true)


func _small_button(text: String, min_w: float) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = Vector2(min_w, 30)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.08, 0.075, 0.12, 0.82)
	st.border_color = Color(0.75, 0.68, 0.48, 0.55)
	st.set_border_width_all(1)
	st.set_corner_radius_all(6)
	st.content_margin_left = 10
	st.content_margin_right = 10
	var hv := st.duplicate()
	hv.bg_color = Color(0.16, 0.15, 0.22, 0.92)
	hv.border_color = Color(0.95, 0.82, 0.46, 0.9)
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", hv)
	btn.add_theme_stylebox_override("pressed", hv)
	btn.add_theme_stylebox_override("focus", st)
	btn.add_theme_font_size_override("font_size", 13)
	btn.add_theme_color_override("font_color", Color(0.95, 0.92, 0.84))
	return btn


func _action_button(text: String, fill: Color, border: Color) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = Vector2(188, 38)
	var st := StyleBoxFlat.new()
	st.bg_color = fill
	st.border_color = border
	st.set_border_width_all(2)
	st.set_corner_radius_all(7)
	st.content_margin_left = 14
	st.content_margin_right = 14
	var hv := st.duplicate()
	hv.bg_color = fill.lightened(0.14)
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", hv)
	btn.add_theme_stylebox_override("pressed", hv)
	btn.add_theme_stylebox_override("focus", st)
	btn.add_theme_font_size_override("font_size", 15)
	btn.add_theme_color_override("font_color", Color(0.97, 0.94, 0.88))
	return btn


func _round_button(text: String, diameter: float, fill: Color, border: Color) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(diameter, diameter)
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(3)
	style.set_corner_radius_all(int(diameter * 0.5))
	var pressed := style.duplicate()
	pressed.bg_color = fill.lightened(0.18)
	button.add_theme_stylebox_override("normal", style)
	button.add_theme_stylebox_override("hover", pressed)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", style)
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_color_override("font_color", Color(0.96, 0.95, 0.92))
	button.add_theme_color_override("font_pressed_color", Color(1, 0.95, 0.8))
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	return button


func _card_style(border: Color, bg: Color, bw: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(bw)
	style.set_corner_radius_all(8)
	style.content_margin_left = 7
	style.content_margin_right = 8
	style.content_margin_top = 5
	style.content_margin_bottom = 6
	return style


func _panel_style(border: Color, alpha := 0.78) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.035, 0.06, alpha)
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(7)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	return style


func _dialog_style(border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.042, 0.075, 0.95)
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 14
	style.content_margin_bottom = 14
	return style


func _detect_touch() -> bool:
	if OS.has_feature("web"):
		var value = JavaScriptBridge.eval(
			"(function(){try{var touch=(navigator.maxTouchPoints||0)>0;var coarse=!!(window.matchMedia&&(window.matchMedia('(pointer: coarse)').matches||window.matchMedia('(hover: none)').matches));var phone=window.innerHeight>0&&window.innerHeight<=520&&window.innerWidth>window.innerHeight;if(touch&&(coarse||phone))return 1;return 0;}catch(e){return 0;}})()",
			true
		)
		if value == null:
			return false
		return int(value) == 1
	return DisplayServer.is_touchscreen_available()


func _input(event: InputEvent) -> void:
	if not _touch_on or _pause_root.visible or (game and game.in_cutscene):
		return
	var rect := _joy.get_global_rect().grow(24.0)
	if event is InputEventScreenTouch:
		if event.pressed and _joy_touch < 0 and rect.has_point(event.position):
			_joy_touch = event.index
			_update_joy(event.position, rect)
		elif not event.pressed and event.index == _joy_touch:
			_joy_touch = -1
			_joy_vec = Vector2.ZERO
	elif event is InputEventScreenDrag and event.index == _joy_touch:
		_update_joy(event.position, rect)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and _joy_touch < 0:
		if event.pressed and rect.has_point(event.position):
			_joy_mouse = true
			_update_joy(event.position, rect)
		elif not event.pressed:
			_joy_mouse = false
			_joy_vec = Vector2.ZERO
	elif event is InputEventMouseMotion and _joy_mouse:
		_update_joy(event.position, rect)


func _update_joy(pos: Vector2, rect: Rect2) -> void:
	var center := rect.get_center()
	var d := pos - center
	var max_r := rect.size.x * 0.36
	if d.length() > max_r:
		d = d.normalized() * max_r
	_joy_vec = Vector2.ZERO if max_r <= 1.0 else d / max_r


func _add_direction_icon(parent: Control) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = preload("res://art/ui/arrow_right.svg")
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(icon)
	icon.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	icon.position = Vector2(parent.size.x - 20, (parent.size.y - 18) * 0.5)
	icon.size = Vector2(18, 18)
	return icon
