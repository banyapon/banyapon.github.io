extends Control
## Draw above the world pixel pass, at native UI resolution.
var game: Node

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	if not is_instance_valid(game) or game.paused or game.in_cutscene:
		return
	var font := ThemeDB.fallback_font
	_draw_combat_text(font)
	_draw_unit_levels(font)
	for hero in game.heroes:
		if not is_instance_valid(hero) or not hero.can_revive():
			continue
		var foot: Vector2 = hero.get_global_transform_with_canvas().origin
		var pulse: float = 0.5 + 0.5 * sin(hero.life_t * 5.0)
		var ring := PackedVector2Array()
		for i in 65:
			var angle := TAU * i / 64.0
			ring.append(foot + Vector2(cos(angle) * 56.0, 4.0 + sin(angle) * 18.0))
		draw_polyline(ring, Color(1.0, 0.88, 0.42, 0.45 + 0.4 * pulse), 2.2, true)
		var arrow := foot + Vector2(0, -30 + sin(hero.life_t * 5.0) * 5.0)
		draw_colored_polygon(PackedVector2Array([arrow + Vector2(-9,-12), arrow + Vector2(9,-12), arrow]), Color(1.0,0.86,0.15))
		var seconds := ceili(hero.revive_remaining)
		var clock_text := "%02d:%02d" % [seconds / 60, seconds % 60]
		draw_rect(Rect2(foot + Vector2(-46,-103), Vector2(92,60)), Color(0.04,0.03,0.01,0.88))
		var width := font.get_string_size(clock_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
		draw_string(font, foot + Vector2(-width * 0.5,-76), clock_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(1.0,0.92,0.35))
		var hint := "[Y / E] REVIVE"
		width = font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		draw_string(font, foot + Vector2(-width * 0.5,-52), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(1.0,0.92,0.52))


func _draw_combat_text(font: Font) -> void:
	if not is_instance_valid(game.fx):
		return
	var world_to_screen: Transform2D = game.fx.get_global_transform_with_canvas()
	for item in game.fx._mix_items:
		if item["k"] != "text":
			continue
		var screen_pos: Vector2 = (world_to_screen * Vector2(item["p"])).round()
		var opacity := clampf(float(item["life"]) / float(item["max"]), 0.0, 1.0)
		var color: Color = item["c"]
		color.a = opacity
		var message: String = item["t"]
		draw_string_outline(font, screen_pos, message, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 3, Color(0,0,0,opacity))
		draw_string(font, screen_pos, message, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, color)

func _draw_unit_levels(font: Font) -> void:
	for actor in game.fighters:
		if not is_instance_valid(actor) or actor.dead or not actor.is_conscript:
			continue
		var label_pos: Vector2 = (actor.get_global_transform_with_canvas() * Vector2(-14, -actor.base_scale * 318.0 - 5.0)).round()
		var message := "Lv.%d" % actor.unit_level
		draw_string_outline(font, label_pos, message, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 2, Color(0,0,0,0.9))
		draw_string(font, label_pos, message, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.70,0.92,1.0))
