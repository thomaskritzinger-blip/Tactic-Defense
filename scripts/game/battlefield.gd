extends Node2D

const TowerScript = preload("res://scripts/game/tower.gd")
const ObstacleScript = preload("res://scripts/game/obstacle.gd")
const VisualAssets = preload("res://scripts/game/visual_assets.gd")

const THEME_PALETTES: Dictionary = {
	"mud": {
		"ground_a": Color(0.26, 0.27, 0.24),
		"ground_b": Color(0.24, 0.25, 0.22),
		"road": Color(0.50, 0.38, 0.27),
		"road_edge": Color(0.26, 0.19, 0.14),
		"road_rut": Color(0.34, 0.24, 0.17),
	},
	"concrete": {
		"ground_a": Color(0.27, 0.28, 0.28),
		"ground_b": Color(0.25, 0.26, 0.26),
		"road": Color(0.38, 0.39, 0.38),
		"road_edge": Color(0.18, 0.19, 0.19),
		"road_rut": Color(0.31, 0.32, 0.31),
	},
	"winter": {
		"ground_a": Color(0.35, 0.37, 0.38),
		"ground_b": Color(0.32, 0.34, 0.35),
		"road": Color(0.27, 0.28, 0.27),
		"road_edge": Color(0.17, 0.18, 0.18),
		"road_rut": Color(0.22, 0.23, 0.22),
	},
	"industrial": {
		"ground_a": Color(0.23, 0.24, 0.24),
		"ground_b": Color(0.21, 0.22, 0.22),
		"road": Color(0.33, 0.32, 0.30),
		"road_edge": Color(0.15, 0.15, 0.14),
		"road_rut": Color(0.26, 0.25, 0.23),
	},
	"ruins": {
		"ground_a": Color(0.25, 0.24, 0.23),
		"ground_b": Color(0.23, 0.22, 0.21),
		"road": Color(0.35, 0.33, 0.30),
		"road_edge": Color(0.17, 0.16, 0.15),
		"road_rut": Color(0.28, 0.26, 0.24),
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

	# 1. Base terrain checkerboard + subtle tactical grid
	for y in range(GameData.GRID_ROWS):
		for x in range(GameData.GRID_COLS):
			var rect := Rect2(x * ts, y * ts, ts, ts)
			var col: Color = pal["ground_a"] if ((x + y) % 2 == 0) else pal["ground_b"]
			draw_rect(rect, col)
			draw_rect(rect, Color(0.13, 0.14, 0.13, 0.34), false, 1.0)

	# Gritty terrain speckles
	for sp_val in _ground_specks:
		var sp: Dictionary = sp_val
		var sp_pos: Vector2 = sp["pos"]
		var sp_r: float = float(sp["r"])
		var c: Color = Color(0.11, 0.11, 0.10, 0.28) if bool(sp["dark"]) else Color(0.48, 0.48, 0.45, 0.18)
		draw_circle(sp_pos, sp_r, c)

	# 2. Road network with beveled shoulders & tire/tank ruts
	for tile_val in road_tiles.keys():
		var tile: Vector2i = tile_val
		var r := Rect2(tile.x * ts, tile.y * ts, ts, ts)
		draw_rect(r, pal["road_edge"])

	for tile_val in road_tiles.keys():
		var tile: Vector2i = tile_val
		var cx: float = float(tile.x) * ts
		var cy: float = float(tile.y) * ts
		var pad: float = 5.5
		var left: float = cx + (0.0 if road_tiles.has(tile + Vector2i(-1, 0)) else pad)
		var right: float = cx + ts - (0.0 if road_tiles.has(tile + Vector2i(1, 0)) else pad)
		var top: float = cy + (0.0 if road_tiles.has(tile + Vector2i(0, -1)) else pad)
		var bottom: float = cy + ts - (0.0 if road_tiles.has(tile + Vector2i(0, 1)) else pad)
		draw_rect(Rect2(left, top, right - left, bottom - top), pal["road"])

		# Subtle road center dust & tank track ruts
		var center: Vector2 = GameData.grid_to_world(tile)
		if road_tiles.has(tile + Vector2i(1, 0)) or road_tiles.has(tile + Vector2i(-1, 0)):
			draw_line(Vector2(left + 3, center.y - 11), Vector2(right - 3, center.y - 11), pal["road_rut"], 2.6)
			draw_line(Vector2(left + 3, center.y + 11), Vector2(right - 3, center.y + 11), pal["road_rut"], 2.6)
		if road_tiles.has(tile + Vector2i(0, 1)) or road_tiles.has(tile + Vector2i(0, -1)):
			draw_line(Vector2(center.x - 11, top + 3), Vector2(center.x - 11, bottom - 3), pal["road_rut"], 2.6)
			draw_line(Vector2(center.x + 11, top + 3), Vector2(center.x + 11, bottom - 3), pal["road_rut"], 2.6)

	# Irregular soil patches, gravel and small flat stones along the road.
	var stone_shades: Array[Color] = [
		Color(0.48, 0.44, 0.38),
		Color(0.61, 0.56, 0.47),
		Color(0.74, 0.68, 0.56),
		Color(0.38, 0.30, 0.23),
		Color(0.58, 0.41, 0.29),
	]
	for detail_val in _road_details:
		var detail: Dictionary = detail_val
		var pos: Vector2 = detail["pos"]
		if not road_tiles.has(Vector2i(floori(pos.x / ts), floori(pos.y / ts))):
			continue
		var size: float = float(detail["size"])
		var shade: int = int(detail["shade"])
		var angle: float = float(detail["angle"])
		var kind: int = int(detail["kind"])
		draw_set_transform(pos, angle, Vector2.ONE)
		if kind == 0:
			draw_circle(Vector2(1.0, 1.5), size * 0.72, Color(0.20, 0.14, 0.10, 0.32))
			draw_colored_polygon(PackedVector2Array([
				Vector2(-size, size * 0.25), Vector2(-size * 0.55, -size * 0.72),
				Vector2(size * 0.48, -size * 0.82), Vector2(size, size * 0.10),
				Vector2(size * 0.38, size * 0.68),
			]), stone_shades[shade])
			draw_line(Vector2(-size * 0.55, -size * 0.72), Vector2(size * 0.48, -size * 0.82), stone_shades[4].lightened(0.12), 0.8)
		elif kind == 1:
			draw_rect(Rect2(-size * 0.85, -size * 0.42, size * 1.7, size * 0.84), stone_shades[3 + (shade % 2)])
			draw_rect(Rect2(-size * 0.45, -size * 0.32, size * 0.62, size * 0.18), stone_shades[shade].lightened(0.10))
		else:
			draw_circle(Vector2.ZERO, size * 0.58, stone_shades[shade])
			draw_circle(Vector2(-size * 0.18, -size * 0.20), size * 0.28, stone_shades[shade].lightened(0.16))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Seamless procedural WWII surface grain over ground & roads
	if VisualAssets.ground_grain != null:
		for gy in range(5):
			for gx in range(8):
				draw_texture(VisualAssets.ground_grain, Vector2(gx * 128.0, gy * 128.0))

	# 3. Enemy Spawn Gate Barricades & Directional Chevrons
	var pulse: float = 0.5 + 0.5 * sin(_anim_time * 4.5)
	for sp_info_val in spawn_tiles:
		var sp_info: Dictionary = sp_info_val
		var s_tile: Vector2i = sp_info["pos"]
		var s_pos: Vector2 = GameData.grid_to_world(s_tile)
		var dir: Vector2 = sp_info["dir"]
		var angle: float = dir.angle()
		draw_set_transform(s_pos, angle, Vector2.ONE)
		draw_rect(Rect2(-26, -24, 16, 48), Color(0.22, 0.21, 0.19))
		draw_rect(Rect2(-26, -24, 16, 48), Color(0.75, 0.26, 0.18), false, 2.0)
		var arrow_col := Color(0.95, 0.36, 0.24, 0.50 + pulse * 0.45)
		for offset_x: float in [-4.0, 9.0]:
			draw_polyline(PackedVector2Array([
				Vector2(offset_x - 6, -11),
				Vector2(offset_x + 5, 0),
				Vector2(offset_x - 6, 11),
			]), arrow_col, 3.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 4. Fortified Command Bunker(s)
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

	# Subtle tile hover outline
	elif GameData.is_in_grid(hover_grid) and radial_range_preview.is_empty():
		var rect := Rect2(hover_grid.x * ts + 2, hover_grid.y * ts + 2, ts - 4, ts - 4)
		overlay_canvas.draw_rect(rect, Color(0.90, 0.86, 0.72, 0.28), false, 1.5)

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
				var tip: String = "ANGRIFF STARTEN [N]" if wave_is_ready else "NÄCHSTE WELLE [N]"
				var tw := float(tip.length()) * 6.8 + 14.0
				var tx := clampf(bp.x - tw * 0.5, 6.0, 1018.0 - tw)
				var ty := bp.y - r - 24.0 if bp.y > 60.0 else bp.y + r + 8.0
				overlay_canvas.draw_rect(Rect2(tx, ty, tw, 18.0), Color(0.08, 0.09, 0.08, 0.94))
				overlay_canvas.draw_rect(Rect2(tx, ty, tw, 18.0), col, false, 1.4)
				overlay_canvas.draw_string(_font, Vector2(tx + 7.0, ty + 13.0), tip, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.97, 0.88))

	# Clean obstacle hover info pill
	if is_instance_valid(hovered_obstacle) and hovered_obstacle.hp > 0.0 and _font != null and radial_range_preview.is_empty():
		var hp_i := int(ceil(hovered_obstacle.hp))
		var tip: String = "%s • %d HP • +$%d (Klick: Ziel)" % [hovered_obstacle.display_name, hp_i, hovered_obstacle.reward]
		var tw := float(tip.length()) * 6.3 + 14.0
		var tx := clampf(hovered_obstacle.position.x - tw * 0.5, 6.0, 1018.0 - tw)
		var ty := hovered_obstacle.position.y - 48.0 if hovered_obstacle.position.y > 64.0 else hovered_obstacle.position.y + 32.0
		overlay_canvas.draw_rect(Rect2(tx, ty, tw, 18.0), Color(0.08, 0.09, 0.08, 0.92))
		overlay_canvas.draw_rect(Rect2(tx, ty, tw, 18.0), Color(0.88, 0.72, 0.30), false, 1.2)
		overlay_canvas.draw_string(_font, Vector2(tx + 7.0, ty + 13.0), tip, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.96, 0.94, 0.86))


func _draw_bunker(pos: Vector2) -> void:
	var flash := _bunker_flash > 0.0
	var hp_ratio := clampf(float(bunker_hp) / float(maxi(1, bunker_max_hp)), 0.0, 1.0)
	var concrete := Color(0.46, 0.48, 0.45) if not flash else Color(0.92, 0.40, 0.32)
	var roof := Color(0.32, 0.35, 0.32) if not flash else Color(0.82, 0.32, 0.25)
	var dark := Color(0.13, 0.14, 0.13)

	# Sandbag perimeter collar
	for i in range(12):
		var a := float(i) * TAU / 12.0
		var sp := pos + Vector2(cos(a), sin(a)) * 30.5
		draw_circle(sp, 5.2, Color(0.50, 0.46, 0.36))
		draw_arc(sp, 5.2, 0.0, TAU, 8, Color(0.24, 0.22, 0.18), 1.0)

	# Heavy bunker shadow & concrete fortress body
	draw_rect(Rect2(pos.x - 26, pos.y - 24, 56, 54), Color(0, 0, 0, 0.48))
	draw_rect(Rect2(pos.x - 27, pos.y - 27, 54, 54), concrete)
	draw_rect(Rect2(pos.x - 27, pos.y - 27, 54, 54), dark, false, 2.6)
	for off: Vector2 in [Vector2(-21, -21), Vector2(21, -21), Vector2(-21, 21), Vector2(21, 21)]:
		draw_circle(pos + off, 3.0, dark)

	# Armored upper command dome
	draw_rect(Rect2(pos.x - 18, pos.y - 18, 36, 36), roof)
	draw_rect(Rect2(pos.x - 18, pos.y - 18, 36, 36), dark, false, 2.0)

	# Warm command bunker firing slits
	var slit_col := Color(0.95, 0.72, 0.28, 0.75) if hp_ratio > 0.35 else Color(0.95, 0.25, 0.20, 0.85)
	draw_rect(Rect2(pos.x - 13, pos.y - 22, 26, 4), Color(0.07, 0.08, 0.07))
	draw_rect(Rect2(pos.x - 11, pos.y - 21, 22, 2), slit_col)
	draw_rect(Rect2(pos.x - 13, pos.y + 18, 26, 4), Color(0.07, 0.08, 0.07))
	draw_rect(Rect2(pos.x - 11, pos.y + 19, 22, 2), slit_col)

	# Rotating mini command radar antenna on bunker roof
	var ra := _anim_time * 1.6
	draw_circle(pos, 10.0, Color(0.22, 0.25, 0.22))
	draw_arc(pos, 10.0, 0.0, TAU, 16, dark, 1.5)
	draw_line(pos, pos + Vector2(cos(ra), sin(ra)) * 11.0, Color(0.88, 0.74, 0.32), 2.2)
	draw_circle(pos, 4.2, Color(0.88, 0.72, 0.30))

	# Progressive cracks when damaged
	if hp_ratio < 0.65:
		draw_line(pos + Vector2(-18, -12), pos + Vector2(-4, -3), dark, 1.8)
		draw_line(pos + Vector2(16, 14), pos + Vector2(5, 4), dark, 1.8)
	# Emergency red beacon glow when critical
	if hp_ratio <= 0.35 and VisualAssets.soft_glow != null:
		var alarm := 0.35 + 0.45 * absf(sin(_anim_time * 7.0))
		draw_texture_rect(VisualAssets.soft_glow, Rect2(pos - Vector2(36, 36), Vector2(72, 72)), false, Color(1.0, 0.18, 0.12, alarm))

	# Bunker HP bar
	var w := 48.0
	var h := 6.0
	var bx := pos.x - w * 0.5
	var by := pos.y - 36.0
	if by < 4.0:
		by = pos.y + 30.0
	draw_rect(Rect2(bx - 1, by - 1, w + 2, h + 2), Color(0.05, 0.06, 0.05, 0.94))
	var bar_col := Color(0.40, 0.82, 0.38)
	if hp_ratio <= 0.35:
		bar_col = Color(0.94, 0.26, 0.20)
	elif hp_ratio <= 0.65:
		bar_col = Color(0.92, 0.72, 0.24)
	draw_rect(Rect2(bx, by, w * hp_ratio, h), bar_col)
