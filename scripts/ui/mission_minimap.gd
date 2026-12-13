extends Control

var _level: Dictionary = {}
var _road_tiles: Dictionary = {}
var _bunkers: Array = []


func set_level(lvl: Dictionary) -> void:
	_level = lvl
	_road_tiles = LevelData.get_road_tile_set(lvl)
	_bunkers.clear()
	var seen: Dictionary = {}
	for path_val in lvl["paths"]:
		var path: Array = path_val
		if not path.is_empty():
			var end_tile: Vector2i = path[-1]
			if not seen.has(end_tile):
				seen[end_tile] = true
				_bunkers.append(end_tile)
	queue_redraw()


func _draw() -> void:
	if _level.is_empty():
		return

	# Rocky cliff frame matching the original Mission Preview screenshot
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.28, 0.30, 0.28))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.10, 0.11, 0.10), false, 3.0)

	var pad := 6.0
	var inner_w := size.x - pad * 2.0
	var inner_h := size.y - pad * 2.0
	var tw := inner_w / float(GameData.GRID_COLS)
	var th := inner_h / float(GameData.GRID_ROWS)

	# Olive battlefield ground
	draw_rect(Rect2(pad, pad, inner_w, inner_h), Color(0.45, 0.49, 0.35))

	# Sandy-tan military road with crisp dark borders
	for tile_val in _road_tiles.keys():
		var tile: Vector2i = tile_val
		var r := Rect2(pad + float(tile.x) * tw, pad + float(tile.y) * th, tw, th)
		draw_rect(r, Color(0.55, 0.42, 0.34))
		draw_rect(Rect2(r.position + Vector2(1.5, 1.5), r.size - Vector2(3.0, 3.0)), Color(0.84, 0.67, 0.56))

	# Dense green trees, white-grey rocks, crates, ruins
	var obs_arr: Array = _level["obstacles"]
	for obs_val in obs_arr:
		var obs: Dictionary = obs_val
		var pos: Vector2i = obs["pos"]
		var otype: String = str(obs["type"])
		var c := Vector2(pad + (float(pos.x) + 0.5) * tw, pad + (float(pos.y) + 0.5) * th)
		var rad := minf(tw, th) * 0.40
		match otype:
			"trees":
				draw_circle(c + Vector2(1.2, 1.4), rad, Color(0.14, 0.18, 0.10, 0.45))
				draw_circle(c, rad, Color(0.42, 0.56, 0.20))
				draw_circle(c + Vector2(-1.5, -1.5), rad * 0.55, Color(0.56, 0.70, 0.28))
				draw_arc(c, rad, 0.0, TAU, 10, Color(0.20, 0.28, 0.12), 1.0)
			"rock":
				draw_circle(c + Vector2(-2, 1), rad * 0.55, Color(0.82, 0.83, 0.80))
				draw_circle(c + Vector2(2.5, -1.5), rad * 0.45, Color(0.74, 0.75, 0.72))
				draw_arc(c + Vector2(-2, 1), rad * 0.55, 0.0, TAU, 8, Color(0.28, 0.29, 0.27), 1.0)
			"crates":
				draw_rect(Rect2(c.x - rad * 0.7, c.y - rad * 0.7, rad * 1.4, rad * 1.4), Color(0.68, 0.54, 0.30))
				draw_rect(Rect2(c.x - rad * 0.7, c.y - rad * 0.7, rad * 1.4, rad * 1.4), Color(0.26, 0.20, 0.12), false, 1.0)
			"house":
				draw_rect(Rect2(c.x - rad * 0.85, c.y - rad * 0.75, rad * 1.7, rad * 1.5), Color(0.48, 0.46, 0.43))
				draw_rect(Rect2(c.x - rad * 0.85, c.y - rad * 0.75, rad * 1.7, rad * 1.5), Color(0.18, 0.18, 0.17), false, 1.2)
			_:
				draw_circle(c, rad * 0.65, Color(0.62, 0.58, 0.44))

	# Iconic concrete WWII bunker(s)
	for b_val in _bunkers:
		var bt: Vector2i = b_val
		var bc := Vector2(pad + (float(bt.x) + 0.5) * tw, pad + (float(bt.y) + 0.5) * th)
		var bs := minf(tw, th) * 0.62
		draw_rect(Rect2(bc.x - bs, bc.y - bs, bs * 2.0, bs * 2.0), Color(0.54, 0.56, 0.55))
		draw_rect(Rect2(bc.x - bs, bc.y - bs, bs * 2.0, bs * 2.0), Color(0.14, 0.15, 0.14), false, 2.0)
		draw_rect(Rect2(bc.x - bs * 0.58, bc.y - bs * 0.58, bs * 1.16, bs * 1.16), Color(0.76, 0.78, 0.76))
		draw_rect(Rect2(bc.x - bs * 0.58, bc.y - bs * 0.58, bs * 1.16, bs * 1.16), Color(0.18, 0.19, 0.18), false, 1.2)
