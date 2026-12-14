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

	# Armored holographic orbital sector scan frame
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.08, 0.10))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.20, 0.78, 0.90), false, 2.4)

	var pad := 6.0
	var inner_w := size.x - pad * 2.0
	var inner_h := size.y - pad * 2.0
	var tw := inner_w / float(GameData.GRID_COLS)
	var th := inner_h / float(GameData.GRID_ROWS)

	# Deep planetary tactical deck surface
	draw_rect(Rect2(pad, pad, inner_w, inner_h), Color(0.07, 0.11, 0.13))

	# Subtle cyan holo-grid
	for gx in range(1, GameData.GRID_COLS):
		var lx := pad + float(gx) * tw
		draw_line(Vector2(lx, pad), Vector2(lx, pad + inner_h), Color(0.18, 0.56, 0.66, 0.16), 1.0)
	for gy in range(1, GameData.GRID_ROWS):
		var ly := pad + float(gy) * th
		draw_line(Vector2(pad, ly), Vector2(pad + inner_w, ly), Color(0.18, 0.56, 0.66, 0.16), 1.0)

	# Armored sci-fi transit corridors with glowing cyan guide rails
	for tile_val in _road_tiles.keys():
		var tile: Vector2i = tile_val
		var r := Rect2(pad + float(tile.x) * tw, pad + float(tile.y) * th, tw, th)
		draw_rect(r, Color(0.14, 0.24, 0.30))
		draw_rect(Rect2(r.position + Vector2(1.5, 1.5), r.size - Vector2(3.0, 3.0)), Color(0.24, 0.33, 0.38))
		draw_rect(Rect2(r.position + Vector2(1.5, 1.5), r.size - Vector2(3.0, 3.0)), Color(0.24, 0.84, 0.96, 0.35), false, 1.0)

	# Sci-fi crystals, plasma barriers, energy cells, relay bunkers
	var obs_arr: Array = _level["obstacles"]
	for obs_val in obs_arr:
		var obs: Dictionary = obs_val
		var pos: Vector2i = obs["pos"]
		var otype: String = str(obs["type"])
		var c := Vector2(pad + (float(pos.x) + 0.5) * tw, pad + (float(pos.y) + 0.5) * th)
		var rad := minf(tw, th) * 0.40
		match otype:
			"trees":
				# Bioluminescent exo-crystal diamond/shard
				draw_circle(c, rad * 1.05, Color(0.16, 0.78, 0.72, 0.16))
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(0.0, -rad), c + Vector2(rad * 0.75, 0.0),
					c + Vector2(0.0, rad), c + Vector2(-rad * 0.75, 0.0),
				]), Color(0.16, 0.76, 0.68))
				draw_circle(c + Vector2(-1.0, -1.5), rad * 0.28, Color(0.62, 0.98, 0.92))
			"rock":
				# Plasma anti-tank barrier X-cross with glowing amber core
				var s := rad * 0.85
				draw_line(c + Vector2(-s, -s), c + Vector2(s, s), Color(0.10, 0.16, 0.20), 3.0)
				draw_line(c + Vector2(-s, s), c + Vector2(s, -s), Color(0.10, 0.16, 0.20), 3.0)
				draw_line(c + Vector2(-s, -s), c + Vector2(s, s), Color(0.42, 0.62, 0.72), 1.5)
				draw_line(c + Vector2(-s, s), c + Vector2(s, -s), Color(0.42, 0.62, 0.72), 1.5)
				draw_circle(c, rad * 0.26, Color(0.96, 0.70, 0.20))
			"crates":
				draw_rect(Rect2(c.x - rad * 0.7, c.y - rad * 0.7, rad * 1.4, rad * 1.4), Color(0.24, 0.34, 0.40))
				draw_rect(Rect2(c.x - rad * 0.45, c.y - rad * 0.25, rad * 0.9, rad * 0.5), Color(0.96, 0.72, 0.20))
			"house":
				draw_rect(Rect2(c.x - rad * 0.85, c.y - rad * 0.75, rad * 1.7, rad * 1.5), Color(0.28, 0.36, 0.42))
				draw_rect(Rect2(c.x - rad * 0.85, c.y - rad * 0.75, rad * 1.7, rad * 1.5), Color(0.24, 0.84, 0.96, 0.75), false, 1.2)
			_:
				draw_circle(c, rad * 0.60, Color(0.26, 0.76, 0.86))

	# Glowing Orbital Command Core(s)
	for b_val in _bunkers:
		var bt: Vector2i = b_val
		var bc := Vector2(pad + (float(bt.x) + 0.5) * tw, pad + (float(bt.y) + 0.5) * th)
		var bs := minf(tw, th) * 0.64
		draw_circle(bc, bs * 1.35, Color(0.20, 0.88, 0.98, 0.18))
		draw_rect(Rect2(bc.x - bs, bc.y - bs, bs * 2.0, bs * 2.0), Color(0.18, 0.28, 0.34))
		draw_rect(Rect2(bc.x - bs, bc.y - bs, bs * 2.0, bs * 2.0), Color(0.24, 0.90, 0.98), false, 2.0)
		draw_circle(bc, bs * 0.48, Color(0.26, 0.94, 1.0))
		draw_circle(bc, bs * 0.22, Color(0.92, 1.0, 1.0))
