extends Node2D

const TowerScript = preload("res://scripts/game/tower.gd")
const ObstacleScript = preload("res://scripts/game/obstacle.gd")
const VisualAssets = preload("res://scripts/game/visual_assets.gd")

const THEME_PALETTES: Dictionary = {
	"mud": {
		"ground_a": Color(0.11, 0.14, 0.14),
		"ground_b": Color(0.09, 0.12, 0.12),
		"grid_col": Color(0.18, 0.42, 0.46, 0.24),
		"road": Color(0.22, 0.25, 0.27),
		"road_edge": Color(0.08, 0.11, 0.13),
		"road_rut": Color(0.16, 0.19, 0.21),
		"road_trim": Color(0.22, 0.80, 0.88, 0.42),
	},
	"concrete": {
		"ground_a": Color(0.13, 0.16, 0.19),
		"ground_b": Color(0.11, 0.14, 0.17),
		"grid_col": Color(0.24, 0.56, 0.68, 0.26),
		"road": Color(0.25, 0.29, 0.33),
		"road_edge": Color(0.09, 0.12, 0.15),
		"road_rut": Color(0.19, 0.23, 0.27),
		"road_trim": Color(0.28, 0.88, 0.96, 0.46),
	},
	"winter": {
		"ground_a": Color(0.15, 0.21, 0.25),
		"ground_b": Color(0.13, 0.18, 0.22),
		"grid_col": Color(0.36, 0.78, 0.92, 0.26),
		"road": Color(0.22, 0.27, 0.32),
		"road_edge": Color(0.08, 0.12, 0.16),
		"road_rut": Color(0.16, 0.21, 0.26),
		"road_trim": Color(0.40, 0.92, 1.00, 0.48),
	},
	"industrial": {
		"ground_a": Color(0.12, 0.13, 0.15),
		"ground_b": Color(0.10, 0.11, 0.13),
		"grid_col": Color(0.68, 0.50, 0.18, 0.22),
		"road": Color(0.24, 0.23, 0.22),
		"road_edge": Color(0.09, 0.09, 0.10),
		"road_rut": Color(0.18, 0.17, 0.16),
		"road_trim": Color(0.94, 0.68, 0.20, 0.45),
	},
	"ruins": {
		"ground_a": Color(0.13, 0.12, 0.14),
		"ground_b": Color(0.11, 0.10, 0.12),
		"grid_col": Color(0.62, 0.34, 0.24, 0.22),
		"road": Color(0.25, 0.23, 0.24),
		"road_edge": Color(0.09, 0.08, 0.10),
		"road_rut": Color(0.19, 0.17, 0.18),
		"road_trim": Color(0.92, 0.46, 0.24, 0.44),
	},
}

const SPAWN_BADGE_RADIUS: float = 22.0

var level_data: Dictionary = {}
var road_tiles: Dictionary = {}
var spawn_tiles: Array = []   # [{pos: Vector2i, dir: Vector2, path_idx: int, badge_pos: Vector2}]
var bunker_tiles: Array = []  # Array of unique Vector2i
var bunker_hp: int = 20
var bunker_max_hp: int = 20
var _bunker_flash: float = 0.0
var _anim_time: float = 0.0
var _font: Font

# Overlay state updated by GameScene
var hover_grid: Vector2i = Vector2i(-1, -1)
var hover_world: Vector2 = Vector2(-999, -999)
var build_tower_id: String = ""
var build_can_place: bool = false
var active_ability_id: String = ""
var ability_can_use: bool = false
var selected_tower: TowerScript = null
var hovered_obstacle: ObstacleScript = null
var targeted_obstacle: ObstacleScript = null
var firing_obstacle_towers: Array = [] # Array of Vector2 tower positions currently in range of targeted_obstacle
var radar_links: Array = []            # Array of [from: Vector2, to: Vector2] green buff links
var radial_range_preview: Dictionary = {} # {pos, radius, color}

# Spawn wave indicator state
var wave_can_call: bool = false
var wave_is_ready: bool = true
var wave_countdown_ratio: float = 0.0
var wave_active_paths: Array = []

var _ground_specks: Array = []
var _road_details: Array = []


func _ready() -> void:
	VisualAssets.ensure_loaded()
	_font = ThemeDB.fallback_font


func setup(lvl: Dictionary, max_bunker_hp: int) -> void:
	level_data = lvl
	bunker_max_hp = max_bunker_hp
	bunker_hp = max_bunker_hp
	road_tiles = LevelData.get_road_tile_set(lvl)

	spawn_tiles.clear()
	bunker_tiles.clear()
	var seen_bunker: Dictionary = {}
	var paths_arr: Array = lvl["paths"]
	for p_idx in range(paths_arr.size()):
		var path: Array = paths_arr[p_idx]
		if path.size() >= 2:
			var s_tile: Vector2i = path[0]
			var next_tile: Vector2i = path[1]
			var dir := Vector2(signi(next_tile.x - s_tile.x), signi(next_tile.y - s_tile.y)).normalized()
			var s_world := GameData.grid_to_world(s_tile)
			var badge_pos := Vector2(
				clampf(s_world.x + dir.x * 10.0, 28.0, 996.0),
				clampf(s_world.y + dir.y * 10.0, 28.0, 612.0)
			)
			spawn_tiles.append({"pos": s_tile, "dir": dir, "path_idx": p_idx, "badge_pos": badge_pos})
			var end_tile: Vector2i = path[-1]
			if not seen_bunker.has(end_tile):
				seen_bunker[end_tile] = true
				bunker_tiles.append(end_tile)

	_ground_specks.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(lvl["id"]) * 9173 + 41
	for i in range(230):
		_ground_specks.append({
			"pos": Vector2(rng.randf_range(4.0, 1020.0), rng.randf_range(4.0, 636.0)),
			"r": rng.randf_range(1.2, 4.2),
			"dark": rng.randf() < 0.65,
		})

	_road_details.clear()
	for tile_val in road_tiles.keys():
		var tile: Vector2i = tile_val
		var tile_origin := Vector2(tile.x * GameData.TILE_SIZE, tile.y * GameData.TILE_SIZE)
		var detail_count: int = rng.randi_range(3, 6)
		for i in range(detail_count):
			_road_details.append({
				"pos": tile_origin + Vector2(rng.randf_range(9.0, 55.0), rng.randf_range(9.0, 55.0)),
				"size": rng.randf_range(2.0, 6.5),
				"shade": rng.randi_range(0, 4),
				"angle": rng.randf_range(-2.4, 2.4),
				"kind": rng.randi_range(0, 2),
			})
	queue_redraw()


func trigger_bunker_hit(new_hp: int) -> void:
	bunker_hp = new_hp
	_bunker_flash = 0.30
	queue_redraw()


func step_visuals(delta: float) -> void:
	_anim_time += delta
	if _bunker_flash > 0.0:
		_bunker_flash = maxf(0.0, _bunker_flash - delta)
	queue_redraw()


func hit_test_spawn_badge(local_mouse: Vector2) -> bool:
	if not wave_can_call:
		return false
	for sp_val in spawn_tiles:
		var sp: Dictionary = sp_val
		var p_idx: int = int(sp["path_idx"])
		if not wave_active_paths.has(p_idx):
			continue
		var bp: Vector2 = sp["badge_pos"]
		if local_mouse.distance_to(bp) <= SPAWN_BADGE_RADIUS + 4.0:
			return true
	return false


func _draw() -> void:
	if level_data.is_empty():
		return

	var theme_key: String = str(level_data.get("theme", "mud"))
	var pal: Dictionary = THEME_PALETTES.get(theme_key, THEME_PALETTES["mud"])
	var ts := float(GameData.TILE_SIZE)

	# 1. Armored planetary/orbital deck checkerboard + subtle holographic tactical grid
	var grid_col: Color = pal["grid_col"]
	for y in range(GameData.GRID_ROWS):
		for x in range(GameData.GRID_COLS):
			var rect := Rect2(x * ts, y * ts, ts, ts)
			var col: Color = pal["ground_a"] if ((x + y) % 2 == 0) else pal["ground_b"]
			draw_rect(rect, col)
			draw_rect(rect, grid_col, false, 1.0)

	# Tactical intersection crosshairs (+) on buildable deck grid
	var tick_col := Color(grid_col.r, grid_col.g, grid_col.b, 0.42)
	for gy_i in range(1, GameData.GRID_ROWS):
		for gx_i in range(1, GameData.GRID_COLS):
			var ix := float(gx_i) * ts
			var iy := float(gy_i) * ts
			draw_line(Vector2(ix - 3.0, iy), Vector2(ix + 3.0, iy), tick_col, 1.0)
			draw_line(Vector2(ix, iy - 3.0), Vector2(ix, iy + 3.0), tick_col, 1.0)

	# Subtle planetary surface speckles
	for sp_val in _ground_specks:
		var sp: Dictionary = sp_val
		var sp_pos: Vector2 = sp["pos"]
		var sp_r: float = float(sp["r"])
		var c: Color = Color(0.05, 0.07, 0.08, 0.34) if bool(sp["dark"]) else Color(0.32, 0.46, 0.50, 0.14)
		draw_circle(sp_pos, sp_r, c)

	# 2. Armored sci-fi transit corridor network with glowing edge rails & track channels
	for tile_val in road_tiles.keys():
		var tile: Vector2i = tile_val
		var r := Rect2(tile.x * ts, tile.y * ts, ts, ts)
		draw_rect(r, pal["road_edge"])

	var trim_col: Color = pal["road_trim"]
	for tile_val in road_tiles.keys():
		var tile: Vector2i = tile_val
		var cx: float = float(tile.x) * ts
		var cy: float = float(tile.y) * ts
		var pad: float = 5.5
		var has_l := road_tiles.has(tile + Vector2i(-1, 0))
		var has_r := road_tiles.has(tile + Vector2i(1, 0))
		var has_u := road_tiles.has(tile + Vector2i(0, -1))
		var has_d := road_tiles.has(tile + Vector2i(0, 1))
		var left: float = cx + (0.0 if has_l else pad)
		var right: float = cx + ts - (0.0 if has_r else pad)
		var top: float = cy + (0.0 if has_u else pad)
		var bottom: float = cy + ts - (0.0 if has_d else pad)
		draw_rect(Rect2(left, top, right - left, bottom - top), pal["road"])

		# Subtle illuminated transit rail trim along outer road edges
		if not has_l:
			draw_line(Vector2(left + 1.0, top + 2.0), Vector2(left + 1.0, bottom - 2.0), trim_col, 1.6)
		if not has_r:
			draw_line(Vector2(right - 1.0, top + 2.0), Vector2(right - 1.0, bottom - 2.0), trim_col, 1.6)
		if not has_u:
			draw_line(Vector2(left + 2.0, top + 1.0), Vector2(right - 2.0, top + 1.0), trim_col, 1.6)
		if not has_d:
			draw_line(Vector2(left + 2.0, bottom - 1.0), Vector2(right - 2.0, bottom - 1.0), trim_col, 1.6)

		# Armored track channels & center guide dash
		var center: Vector2 = GameData.grid_to_world(tile)
		if has_r or has_l:
			draw_line(Vector2(left + 3, center.y - 11), Vector2(right - 3, center.y - 11), pal["road_rut"], 2.6)
			draw_line(Vector2(left + 3, center.y + 11), Vector2(right - 3, center.y + 11), pal["road_rut"], 2.6)
			draw_line(Vector2(center.x - 8, center.y), Vector2(center.x + 8, center.y), Color(trim_col.r, trim_col.g, trim_col.b, 0.24), 1.6)
		if has_d or has_u:
			draw_line(Vector2(center.x - 11, top + 3), Vector2(center.x - 11, bottom - 3), pal["road_rut"], 2.6)
			draw_line(Vector2(center.x + 11, top + 3), Vector2(center.x + 11, bottom - 3), pal["road_rut"], 2.6)
			draw_line(Vector2(center.x, center.y - 8), Vector2(center.x, center.y + 8), Color(trim_col.r, trim_col.g, trim_col.b, 0.24), 1.6)

	# Metallic armor plates, bolts and basalt stones along the transit road
	var stone_shades: Array[Color] = [
		Color(0.28, 0.32, 0.35),
		Color(0.34, 0.38, 0.42),
		Color(0.20, 0.24, 0.27),
		Color(0.18, 0.21, 0.23),
		Color(0.30, 0.34, 0.36),
	]
	for detail_val in _road_details:
		var detail: Dictionary = detail_val
		var pos: Vector2 = detail["pos"]
		if not road_tiles.has(Vector2i(floori(pos.x / ts), floori(pos.y / ts))):
			continue
		var d_size: float = float(detail["size"])
		var shade: int = int(detail["shade"])
		var angle: float = float(detail["angle"])
		var kind: int = int(detail["kind"])
		draw_set_transform(pos, angle, Vector2.ONE)
		if kind == 0:
			draw_circle(Vector2(1.0, 1.5), d_size * 0.72, Color(0.05, 0.08, 0.10, 0.34))
			draw_colored_polygon(PackedVector2Array([
				Vector2(-d_size, d_size * 0.25), Vector2(-d_size * 0.55, -d_size * 0.72),
				Vector2(d_size * 0.48, -d_size * 0.82), Vector2(d_size, d_size * 0.10),
				Vector2(d_size * 0.38, d_size * 0.68),
			]), stone_shades[shade])
			draw_line(Vector2(-d_size * 0.55, -d_size * 0.72), Vector2(d_size * 0.48, -d_size * 0.82), stone_shades[4].lightened(0.16), 0.8)
		elif kind == 1:
			draw_rect(Rect2(-d_size * 0.85, -d_size * 0.42, d_size * 1.7, d_size * 0.84), stone_shades[3 + (shade % 2)])
			draw_rect(Rect2(-d_size * 0.45, -d_size * 0.32, d_size * 0.62, d_size * 0.18), stone_shades[shade].lightened(0.12))
		else:
			draw_circle(Vector2.ZERO, d_size * 0.58, stone_shades[shade])
			draw_circle(Vector2(-d_size * 0.18, -d_size * 0.20), d_size * 0.28, stone_shades[shade].lightened(0.18))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Seamless procedural surface grain
	if VisualAssets.ground_grain != null:
		for gy in range(5):
			for gx in range(8):
				draw_texture(VisualAssets.ground_grain, Vector2(gx * 128.0, gy * 128.0))

	# 3. Armored Enemy Warp / Drop-Zone Portals & Pulsing Tactical Chevrons
	var pulse: float = 0.5 + 0.5 * sin(_anim_time * 4.5)
	for sp_info_val in spawn_tiles:
		var sp_info: Dictionary = sp_info_val
		var s_tile: Vector2i = sp_info["pos"]
		var s_pos: Vector2 = GameData.grid_to_world(s_tile)
		var dir: Vector2 = sp_info["dir"]
		var angle: float = dir.angle()
		draw_set_transform(s_pos, angle, Vector2.ONE)
		# Armored gate emitter pylons
		draw_rect(Rect2(-28, -25, 16, 50), Color(0.12, 0.15, 0.18))
		draw_rect(Rect2(-28, -25, 16, 50), Color(0.95, 0.30, 0.22), false, 2.0)
		# Glowing plasma portal line
		draw_line(Vector2(-12, -22), Vector2(-12, 22), Color(1.0, 0.28, 0.20, 0.35 + pulse * 0.45), 6.0)
		draw_line(Vector2(-12, -22), Vector2(-12, 22), Color(1.0, 0.72, 0.45, 0.85), 2.0)
		var arrow_col := Color(1.0, 0.38, 0.24, 0.52 + pulse * 0.45)
		for offset_x: float in [-3.0, 10.0]:
			draw_polyline(PackedVector2Array([
				Vector2(offset_x - 6, -11),
				Vector2(offset_x + 5, 0),
				Vector2(offset_x - 6, 11),
			]), arrow_col, 3.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 4. Orbital Defense Command Core(s)
	for b_tile_val in bunker_tiles:
		var b_tile: Vector2i = b_tile_val
		_draw_bunker(GameData.grid_to_world(b_tile))


func draw_overlays(overlay_canvas: CanvasItem) -> void:
	var ts := float(GameData.TILE_SIZE)

	# Subtle gritty battlefield edge vignette
	if VisualAssets.vignette_tex != null:
		overlay_canvas.draw_texture_rect(VisualAssets.vignette_tex, Rect2(0, 0, 1024, 640), false)

	# Green tactical radar link lines from Radar towers to buffed friendly towers
	for link_val in radar_links:
		var link: Array = link_val
		var a: Vector2 = link[0]
		var b: Vector2 = link[1]
		overlay_canvas.draw_line(a, b, Color(0.46, 0.90, 0.38, 0.28), 1.8)

	# Dashed orange line-of-fire rays from towers currently targeting a marked obstacle
	if is_instance_valid(targeted_obstacle) and targeted_obstacle.hp > 0.0:
		for t_pos_val in firing_obstacle_towers:
			var t_pos: Vector2 = t_pos_val
			overlay_canvas.draw_line(t_pos, targeted_obstacle.position, Color(0.96, 0.45, 0.22, 0.32), 1.6)

	# Selected tower range circle
	if is_instance_valid(selected_tower):
		var rng: float = selected_tower.get_range()
		overlay_canvas.draw_circle(selected_tower.position, rng, Color(0.85, 0.88, 0.80, 0.07))
		overlay_canvas.draw_arc(selected_tower.position, rng, 0.0, TAU, 56, Color(0.92, 0.82, 0.42, 0.68), 1.8)

	# Radial menu hovered range preview (build or upgrade next-tier!)
	if not radial_range_preview.is_empty():
		var p_pos: Vector2 = radial_range_preview["pos"]
		var p_rng: float = float(radial_range_preview["radius"])
		var p_col: Color = radial_range_preview["color"]
		overlay_canvas.draw_circle(p_pos, p_rng, Color(p_col.r, p_col.g, p_col.b, 0.10))
		overlay_canvas.draw_arc(p_pos, p_rng, 0.0, TAU, 56, Color(p_col.r, p_col.g, p_col.b, 0.85), 2.2)

	# Hotkey Tower placement ghost preview
	if build_tower_id != "" and GameData.TOWERS.has(build_tower_id) and GameData.is_in_grid(hover_grid):
		var center := GameData.grid_to_world(hover_grid)
		var eff_lv1: Dictionary = GameData.get_effective_tower_stats(build_tower_id, 1)
		var rng := float(eff_lv1["range"])
		var tint := Color(0.38, 0.84, 0.44) if build_can_place else Color(0.92, 0.28, 0.24)
		overlay_canvas.draw_circle(center, rng, Color(tint.r, tint.g, tint.b, 0.11))
		overlay_canvas.draw_arc(center, rng, 0.0, TAU, 48, Color(tint.r, tint.g, tint.b, 0.82), 2.0)
		var rect := Rect2(hover_grid.x * ts + 3, hover_grid.y * ts + 3, ts - 6, ts - 6)
		overlay_canvas.draw_rect(rect, Color(tint.r, tint.g, tint.b, 0.25))
		overlay_canvas.draw_rect(rect, Color(tint.r, tint.g, tint.b, 0.92), false, 2.2)

	# Special ability targeting reticle
	elif active_ability_id != "" and GameData.ABILITIES.has(active_ability_id) and GameData.is_in_grid(hover_grid):
		var ab_cfg: Dictionary = GameData.get_effective_ability_stats(active_ability_id)
		var radius := float(ab_cfg["radius"])
		var target_center := GameData.grid_to_world(hover_grid) if active_ability_id == "mine" else hover_world
		var tint: Color = ab_cfg["accent"] if ability_can_use else Color(0.92, 0.26, 0.22)
		overlay_canvas.draw_circle(target_center, radius, Color(tint.r, tint.g, tint.b, 0.16))
		overlay_canvas.draw_arc(target_center, radius, 0.0, TAU, 48, Color(tint.r, tint.g, tint.b, 0.94), 2.4)
		overlay_canvas.draw_line(target_center + Vector2(-14, 0), target_center + Vector2(14, 0), tint, 2.0)
		overlay_canvas.draw_line(target_center + Vector2(0, -14), target_center + Vector2(0, 14), tint, 2.0)

	# Subtle holographic cyan corner brackets on tile hover
	elif GameData.is_in_grid(hover_grid) and radial_range_preview.is_empty():
		var rect := Rect2(hover_grid.x * ts + 2, hover_grid.y * ts + 2, ts - 4, ts - 4)
		var hc := Color(0.26, 0.88, 0.98, 0.52)
		var arm := 11.0
		var tl := rect.position
		var tr := Vector2(rect.end.x, rect.position.y)
		var bl := Vector2(rect.position.x, rect.end.y)
		var br := rect.end
		overlay_canvas.draw_polyline(PackedVector2Array([tl + Vector2(0, arm), tl, tl + Vector2(arm, 0)]), hc, 1.8)
		overlay_canvas.draw_polyline(PackedVector2Array([tr + Vector2(-arm, 0), tr, tr + Vector2(0, arm)]), hc, 1.8)
		overlay_canvas.draw_polyline(PackedVector2Array([bl + Vector2(0, -arm), bl, bl + Vector2(arm, 0)]), hc, 1.8)
		overlay_canvas.draw_polyline(PackedVector2Array([br + Vector2(-arm, 0), br, br + Vector2(0, -arm)]), hc, 1.8)

	# On-map clickable Spawn Wave Badges (START / NEXT WAVE countdown ring!)
	if wave_can_call:
		var pulse := 0.5 + 0.5 * sin(_anim_time * 5.0)
		for sp_val in spawn_tiles:
			var sp: Dictionary = sp_val
			var p_idx: int = int(sp["path_idx"])
			if not wave_active_paths.has(p_idx):
				continue
			var bp: Vector2 = sp["badge_pos"]
			var hovered: bool = hover_world.distance_to(bp) <= SPAWN_BADGE_RADIUS + 4.0
			var r := SPAWN_BADGE_RADIUS * (1.10 if hovered else (0.98 + pulse * 0.06))
			var col := Color(0.42, 0.88, 0.44) if wave_is_ready else Color(0.94, 0.68, 0.24)
			if VisualAssets.soft_glow != null:
				overlay_canvas.draw_texture_rect(VisualAssets.soft_glow, Rect2(bp - Vector2(r * 1.6, r * 1.6), Vector2(r * 3.2, r * 3.2)), false, Color(col.r, col.g, col.b, 0.35 + pulse * 0.2))
			overlay_canvas.draw_circle(bp, r, Color(0.11, 0.13, 0.11, 0.94))
			overlay_canvas.draw_arc(bp, r, 0.0, TAU, 28, col.darkened(0.35), 2.5)
			if not wave_is_ready and wave_countdown_ratio > 0.0:
				overlay_canvas.draw_arc(bp, r, -PI * 0.5, -PI * 0.5 + TAU * wave_countdown_ratio, 28, col, 3.4)
			else:
				overlay_canvas.draw_arc(bp, r, 0.0, TAU, 28, col, 2.8)
			# Play triangle or skull/wave arrow icon
			overlay_canvas.draw_colored_polygon(PackedVector2Array([
				bp + Vector2(-5, -7), bp + Vector2(8, 0), bp + Vector2(-5, 7)
			]), col)
			if _font != null and hovered:
				var tip: String = Loc.pick("ANGRIFF STARTEN [N]", "START ASSAULT [N]") if wave_is_ready else Loc.pick("NÄCHSTE WELLE [N]", "NEXT WAVE [N]")
				var tw := float(tip.length()) * 6.8 + 14.0
				var tx := clampf(bp.x - tw * 0.5, 6.0, 1018.0 - tw)
				var ty := bp.y - r - 24.0 if bp.y > 60.0 else bp.y + r + 8.0
				overlay_canvas.draw_rect(Rect2(tx, ty, tw, 18.0), Color(0.08, 0.09, 0.08, 0.94))
				overlay_canvas.draw_rect(Rect2(tx, ty, tw, 18.0), col, false, 1.4)
				overlay_canvas.draw_string(_font, Vector2(tx + 7.0, ty + 13.0), tip, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.97, 0.88))

	# Clean obstacle hover info pill
	if is_instance_valid(hovered_obstacle) and hovered_obstacle.hp > 0.0 and _font != null and radial_range_preview.is_empty():
		var hp_i := int(ceil(hovered_obstacle.hp))
		var o_name := Loc.obstacle_name(hovered_obstacle.obstacle_type)
		var tip: String = Loc.pick("%s • %d HP • +$%d (Klick: Ziel)", "%s • %d HP • +$%d (Click: Lock)") % [o_name, hp_i, hovered_obstacle.reward]
		var tw := float(tip.length()) * 6.3 + 14.0
		var tx := clampf(hovered_obstacle.position.x - tw * 0.5, 6.0, 1018.0 - tw)
		var ty := hovered_obstacle.position.y - 48.0 if hovered_obstacle.position.y > 64.0 else hovered_obstacle.position.y + 32.0
		overlay_canvas.draw_rect(Rect2(tx, ty, tw, 18.0), Color(0.08, 0.09, 0.08, 0.92))
		overlay_canvas.draw_rect(Rect2(tx, ty, tw, 18.0), Color(0.88, 0.72, 0.30), false, 1.2)
		overlay_canvas.draw_string(_font, Vector2(tx + 7.0, ty + 13.0), tip, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.96, 0.94, 0.86))


func _draw_bunker(pos: Vector2) -> void:
	var flash := _bunker_flash > 0.0
	var hp_ratio := clampf(float(bunker_hp) / float(maxi(1, bunker_max_hp)), 0.0, 1.0)
	var ti_hull := Color(0.24, 0.30, 0.34) if not flash else Color(0.92, 0.36, 0.28)
	var ti_roof := Color(0.15, 0.20, 0.24) if not flash else Color(0.82, 0.28, 0.22)
	var dark := Color(0.07, 0.10, 0.12)
	var core_col := Color(0.22, 0.90, 0.98)
	if hp_ratio <= 0.35:
		core_col = Color(1.0, 0.28, 0.22)
	elif hp_ratio <= 0.65:
		core_col = Color(0.96, 0.72, 0.22)

	# Perimeter energy-shield emitter pylons + faint holographic force-ring
	var shield_pts := PackedVector2Array()
	for i in range(6):
		var a := float(i) * TAU / 6.0 + PI / 6.0
		var sp := pos + Vector2(cos(a), sin(a)) * 31.0
		shield_pts.append(sp)
	if hp_ratio > 0.35:
		var s_loop: PackedVector2Array = shield_pts.duplicate()
		s_loop.append(shield_pts[0])
		draw_polyline(s_loop, Color(core_col.r, core_col.g, core_col.b, 0.28), 3.6)
		draw_polyline(s_loop, Color(core_col.r, core_col.g, core_col.b, 0.68), 1.3)
	for sp_v: Vector2 in shield_pts:
		draw_circle(sp_v, 4.4, Color(0.18, 0.24, 0.28))
		draw_arc(sp_v, 4.4, 0.0, TAU, 8, dark, 1.2)
		draw_circle(sp_v, 2.0, core_col)

	# Heavy octagonal Orbital Command Core chassis
	var outer_oct := _bunker_oct(pos + Vector2(2.0, 3.0), 28.0)
	draw_colored_polygon(outer_oct, Color(0.02, 0.03, 0.04, 0.52))
	var hull_oct := _bunker_oct(pos, 27.5)
	draw_colored_polygon(hull_oct, ti_hull)
	var hull_o: PackedVector2Array = hull_oct.duplicate()
	hull_o.append(hull_oct[0])
	draw_polyline(hull_o, dark, 2.4)

	# Upper armored citadel deck
	var inner_oct := _bunker_oct(pos, 19.5)
	draw_colored_polygon(inner_oct, ti_roof)
	var inner_o: PackedVector2Array = inner_oct.duplicate()
	inner_o.append(inner_oct[0])
	draw_polyline(inner_o, Color(core_col.r, core_col.g, core_col.b, 0.55), 1.6)

	# Glowing tactical command vents
	draw_rect(Rect2(pos.x - 12, pos.y - 22, 24, 3.5), Color(0.05, 0.08, 0.10))
	draw_rect(Rect2(pos.x - 10, pos.y - 21.2, 20, 1.8), core_col)
	draw_rect(Rect2(pos.x - 12, pos.y + 18.5, 24, 3.5), Color(0.05, 0.08, 0.10))
	draw_rect(Rect2(pos.x - 10, pos.y + 19.3, 20, 1.8), core_col)

	# Glowing central plasma reactor core + rotating orbital radar scanner
	var ra := _anim_time * 1.9
	if VisualAssets.soft_glow != null:
		var glow_a := 0.32 + 0.14 * sin(_anim_time * 4.5)
		draw_texture_rect(VisualAssets.soft_glow, Rect2(pos - Vector2(24, 24), Vector2(48, 48)), false, Color(core_col.r, core_col.g, core_col.b, glow_a))
	draw_circle(pos, 11.5, Color(0.08, 0.13, 0.16))
	draw_arc(pos, 11.5, 0.0, TAU, 20, core_col, 1.8)
	draw_arc(pos, 15.0, ra, ra + 1.4, 12, Color(core_col.r, core_col.g, core_col.b, 0.78), 2.0)
	draw_arc(pos, 15.0, ra + PI, ra + PI + 1.4, 12, Color(core_col.r, core_col.g, core_col.b, 0.78), 2.0)
	draw_line(pos, pos + Vector2(cos(ra), sin(ra)) * 10.5, core_col, 2.0)
	draw_circle(pos, 5.2, core_col)
	draw_circle(pos, 2.4, Color(0.92, 1.0, 1.0))

	# Progressive hull cracks when damaged
	if hp_ratio < 0.65:
		draw_line(pos + Vector2(-17, -11), pos + Vector2(-4, -3), dark, 1.8)
		draw_line(pos + Vector2(15, 13), pos + Vector2(5, 4), dark, 1.8)
	# Emergency red beacon glow when critical
	if hp_ratio <= 0.35 and VisualAssets.soft_glow != null:
		var alarm := 0.38 + 0.45 * absf(sin(_anim_time * 7.0))
		draw_texture_rect(VisualAssets.soft_glow, Rect2(pos - Vector2(38, 38), Vector2(76, 76)), false, Color(1.0, 0.18, 0.12, alarm))

	# Bunker HP bar
	var w := 48.0
	var h := 6.0
	var bx := pos.x - w * 0.5
	var by := pos.y - 38.0
	if by < 4.0:
		by = pos.y + 32.0
	draw_rect(Rect2(bx - 1, by - 1, w + 2, h + 2), Color(0.04, 0.07, 0.09, 0.94))
	draw_rect(Rect2(bx, by, w * hp_ratio, h), core_col)


func _bunker_oct(center: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(8):
		var a := float(i) * TAU / 8.0 + PI / 8.0
		pts.append(center + Vector2(cos(a), sin(a)) * r)
	return pts
