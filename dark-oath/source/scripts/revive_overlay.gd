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
