extends Node2D

const EnemyScript = preload("res://scripts/game/enemy.gd")
const ObstacleScript = preload("res://scripts/game/obstacle.gd")
const VisualAssets = preload("res://scripts/game/visual_assets.gd")

signal fired_projectile(tower: Node2D, start_pos: Vector2, kind: String, damage: float, damage_type: String, splash: float, target: Node2D)
signal fired_sniper(tower: Node2D, muzzle_pos: Vector2, target: Node2D, damage: float)
signal fired_slow_pulse(tower: Node2D, damage: float, slow_factor: float, slow_dur: float, vuln: float, radius: float)

var tower_id: String = "mg"
var grid_pos: Vector2i = Vector2i.ZERO
var level: int = 1 # 1..3 (matching original 3-Tier Hangar!)
var total_invested: int = 0
var target_priority: int = GameData.TargetPriority.FIRST
var kills: int = 0

# Dynamic Tactical Radar buff received from nearby Radar towers
var radar_dmg_bonus: float = 0.0
var radar_rng_bonus: float = 0.0

var turret_angle: float = -PI * 0.5
var _cooldown: float = 0.0
var _recoil: float = 0.0
var _muzzle_flash: float = 0.0
var _barrel_toggle: int = 0
var _radar_angle: float = 0.0
var is_selected: bool = false

var active_target_world: Vector2 = Vector2.ZERO
var has_active_target: bool = false
var is_targeting_obstacle: bool = false


func _ready() -> void:
	VisualAssets.ensure_loaded()


func setup(t_id: String, g_pos: Vector2i) -> void:
	tower_id = t_id
	grid_pos = g_pos
	level = 1
	position = GameData.grid_to_world(g_pos)
	total_invested = int(get_level_stats(1)["cost"])
	queue_redraw()


func get_config() -> Dictionary:
	return GameData.TOWERS.get(tower_id, GameData.TOWERS["mg"])


func get_level_stats(lvl: int = -1) -> Dictionary:
	var use_lvl := level if lvl < 1 else lvl
	var st: Dictionary = GameData.get_effective_tower_stats(tower_id, use_lvl)
	# Apply passive Tactical Radar buff on non-radar towers!
	if tower_id != "radar":
		st["damage"] = float(st["damage"]) * (1.0 + radar_dmg_bonus)
		st["range"] = float(st["range"]) * (1.0 + radar_rng_bonus)
		if tower_id == "slow":
			st["splash"] = float(st["range"])
	return st


func get_max_hangar_level() -> int:
	return maxi(1, SaveManager.get_max_unlocked_tower_tier(tower_id))


func can_upgrade() -> bool:
	var levels_arr: Array = get_config()["levels"]
	return level < levels_arr.size() and level < get_max_hangar_level()


func is_next_tier_locked_in_hangar() -> bool:
	var levels_arr: Array = get_config()["levels"]
	return level < levels_arr.size() and level >= get_max_hangar_level()


func get_upgrade_cost() -> int:
	var levels_arr: Array = get_config()["levels"]
	if level >= levels_arr.size():
		return 0
	return int(get_level_stats(level + 1)["cost"])


func upgrade() -> void:
	if not can_upgrade():
		return
	var cost := get_upgrade_cost()
	level += 1
	total_invested += cost
	queue_redraw()


func get_sell_value() -> int:
	return int(round(float(total_invested) * GameData.SELL_REFUND_RATE))


func cycle_target_priority() -> void:
	target_priority = (target_priority + 1) % 3
	queue_redraw()


func get_range() -> float:
	return float(get_level_stats()["range"])


func set_selected(sel: bool) -> void:
	is_selected = sel
	queue_redraw()


func set_radar_buff(dmg_b: float, rng_b: float) -> void:
	if not is_equal_approx(radar_dmg_bonus, dmg_b) or not is_equal_approx(radar_rng_bonus, rng_b):
		radar_dmg_bonus = dmg_b
		radar_rng_bonus = rng_b
		queue_redraw()


func step(sim_delta: float, enemies: Array, targeted_obstacle: ObstacleScript) -> void:
	var dirty := false
	has_active_target = false
	is_targeting_obstacle = false

	if _recoil > 0.0:
		_recoil = maxf(0.0, _recoil - sim_delta * 26.0)
		dirty = true
	if _muzzle_flash > 0.0:
		_muzzle_flash = maxf(0.0, _muzzle_flash - sim_delta)
		dirty = true
	if tower_id == "slow" or tower_id == "radar":
		_radar_angle = fmod(_radar_angle + sim_delta * (1.7 + level * 0.45), TAU)
		dirty = true

	# Passive Tactical Radar tower never shoots – it permanently buffs friendly towers in range!
	if tower_id == "radar":
		if dirty:
			queue_redraw()
		return

	if _cooldown > 0.0:
		_cooldown = maxf(0.0, _cooldown - sim_delta)

	var stats := get_level_stats()
	var rng := float(stats["range"])

	if tower_id == "slow":
		if _cooldown <= 0.0:
			var has_target := false
			for e_val in enemies:
				if not is_instance_valid(e_val):
					continue
				var e: EnemyScript = e_val as EnemyScript
				if e != null and not e.is_dead and position.distance_to(e.position) <= rng + e.hit_radius:
					has_target = true
					break
			if not has_target and is_instance_valid(targeted_obstacle) and targeted_obstacle.hp > 0.0:
				if position.distance_to(targeted_obstacle.position) <= rng + 24.0:
					has_target = true
			if has_target:
				_cooldown = 1.0 / float(stats["fire_rate"])
				_muzzle_flash = 0.22
				fired_slow_pulse.emit(self, float(stats["damage"]), float(stats["slow_factor"]), float(stats["slow_dur"]), float(stats.get("vuln", 0.15)), rng)
				dirty = true
		if dirty:
			queue_redraw()
		return

	# Prioritize player-marked obstacle if in range!
	var chosen_target: Node2D = null
	if is_instance_valid(targeted_obstacle) and targeted_obstacle.hp > 0.0:
		if position.distance_to(targeted_obstacle.position) <= rng + 24.0:
			chosen_target = targeted_obstacle
			is_targeting_obstacle = true

	if chosen_target == null:
		chosen_target = _pick_enemy(enemies, rng)

	if chosen_target != null:
		has_active_target = true
		active_target_world = chosen_target.position
		var desired := (chosen_target.position - position).angle()
		turret_angle = lerp_angle(turret_angle, desired, clampf(sim_delta * 23.0, 0.0, 1.0))
		dirty = true

		var angle_diff := absf(wrapf(desired - turret_angle, -PI, PI))
		if _cooldown <= 0.0 and angle_diff < 0.38:
			_fire_at(chosen_target, stats)
			dirty = true

	if dirty:
		queue_redraw()


func _pick_enemy(enemies: Array, rng: float) -> EnemyScript:
	var best: EnemyScript = null
	var best_score: float = -INF
	for e_val in enemies:
		if not is_instance_valid(e_val):
			continue
		var e: EnemyScript = e_val as EnemyScript
		if e == null or e.is_dead:
			continue
		var dist := position.distance_to(e.position)
		if dist > rng + e.hit_radius:
			continue
		var score := 0.0
		match target_priority:
			GameData.TargetPriority.FIRST:
				score = e.get_path_progress()
			GameData.TargetPriority.STRONGEST:
				score = e.hp + e.get_path_progress() * 0.1
			GameData.TargetPriority.CLOSEST:
				score = -dist
		if score > best_score:
			best_score = score
			best = e
	return best


func _fire_at(target: Node2D, stats: Dictionary) -> void:
	_cooldown = 1.0 / float(stats["fire_rate"])
	_recoil = 6.0 if tower_id != "mg" else 2.8
	_muzzle_flash = 0.09
	_barrel_toggle = 1 - _barrel_toggle

	var forward := Vector2(cos(turret_angle), sin(turret_angle))
	var perp := Vector2(-forward.y, forward.x)
	var barrel_len := 23.0 if tower_id == "mg" else (25.0 if tower_id == "cannon" else 31.0)
	if tower_id == "cannon" and level >= 3:
		barrel_len = 29.0
	var lateral := 0.0
	if (tower_id == "mg" or tower_id == "cannon") and level == 2:
		lateral = -4.2 if _barrel_toggle == 0 else 4.2
	var muzzle_pos := position + forward * barrel_len + perp * lateral

	var dmg := float(stats["damage"])
	var dmg_type: String = str(get_config()["damage_type"])
	if tower_id == "sniper":
		fired_sniper.emit(self, muzzle_pos, target, dmg)
	elif tower_id == "cannon":
		fired_projectile.emit(self, muzzle_pos, "shell", dmg, dmg_type, float(stats["splash"]), target)
	else:
		fired_projectile.emit(self, muzzle_pos, "bullet", dmg, dmg_type, 0.0, target)


func _draw() -> void:
	var cfg := get_config()
	var accent: Color = cfg["accent"]

	# Faint laser targeting line for Sniper/PaK
	if tower_id == "sniper" and has_active_target:
		var local_t := active_target_world - position
		draw_line(Vector2.ZERO, local_t, Color(0.95, 0.25, 0.20, 0.28), 1.2)

	# 1. Ground shadow & Octagonal WWII bunker platform
	draw_circle(Vector2(3.0, 3.5), 25.5, Color(0.03, 0.04, 0.03, 0.48))

	var base_pts: PackedVector2Array = _octagon(24.5 if level >= 2 else 22.5)
	var base_col := Color(0.34, 0.36, 0.33)
	var inner_col := Color(0.43, 0.45, 0.42)
	if level == 2:
		base_col = Color(0.29, 0.32, 0.30)
	elif level >= 3:
		base_col = Color(0.23, 0.27, 0.25)
	if tower_id == "mg":
		match level:
			1:
				base_col = Color(0.29, 0.33, 0.24)
				inner_col = Color(0.42, 0.46, 0.30)
			2:
				base_col = Color(0.26, 0.31, 0.23)
				inner_col = Color(0.38, 0.43, 0.28)
			_:
				base_col = Color(0.23, 0.28, 0.21)
				inner_col = Color(0.34, 0.39, 0.26)
	elif tower_id == "cannon":
		match level:
			1:
				base_col = Color(0.32, 0.33, 0.34)
				inner_col = Color(0.48, 0.49, 0.49)
			2:
				base_col = Color(0.28, 0.30, 0.32)
				inner_col = Color(0.43, 0.45, 0.47)
			_:
				base_col = Color(0.24, 0.26, 0.28)
				inner_col = Color(0.38, 0.40, 0.42)
	draw_colored_polygon(base_pts, base_col)
	var base_outline: PackedVector2Array = base_pts.duplicate()
	base_outline.append(base_pts[0])
	draw_polyline(base_outline, Color(0.14, 0.15, 0.14), 2.2)

	var inner_pts: PackedVector2Array = _octagon(18.0)
	draw_colored_polygon(inner_pts, inner_col)
	var inner_outline: PackedVector2Array = inner_pts.duplicate()
	inner_outline.append(inner_pts[0])
	draw_polyline(inner_outline, Color(0.20, 0.22, 0.20), 1.4)
	if tower_id == "mg":
		_draw_mg_hull_details()
	elif tower_id == "cannon":
		_draw_cannon_hull_details()

	# Corner rivets / Tier 3 reinforced armor plates
	for i in range(4):
		var a := float(i) * PI * 0.5 + PI * 0.25
		var p := Vector2(cos(a), sin(a)) * 20.0
		if level >= 3:
			var plate_color := Color(0.90, 0.74, 0.30)
			if tower_id == "cannon":
				plate_color = Color(0.65, 0.69, 0.72)
			draw_circle(p, 3.8, plate_color)
			draw_arc(p, 3.8, 0.0, TAU, 8, Color(0.16, 0.16, 0.15), 1.2)
		elif level >= 2:
			draw_circle(p, 2.4, Color(0.20, 0.22, 0.20))

	if is_selected:
		draw_arc(Vector2.ZERO, 28.5, 0.0, TAU, 32, Color(0.96, 0.82, 0.34, 0.92), 2.4)

	# 2. Rotating Turret / Radar Dish
	if tower_id == "slow":
		_draw_slow_turret(accent)
	elif tower_id == "radar":
		_draw_radar_turret(accent)
	else:
		draw_set_transform(Vector2.ZERO, turret_angle, Vector2.ONE)
		match tower_id:
			"mg":
				_draw_mg_turret(accent)
			"cannon":
				_draw_cannon_turret(accent)
			"sniper":
				_draw_sniper_turret(accent)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 3. Tier pips along bottom edge (1..3)
	var pip_count := level
	var total_w := float(pip_count - 1) * 8.0
	for i in range(pip_count):
		var px := -total_w * 0.5 + float(i) * 8.0
		var py := 21.5
		draw_circle(Vector2(px, py), 3.1, Color(0.10, 0.11, 0.10))
		var pip_color: Color = accent
		if tower_id == "cannon":
			pip_color = Color(0.78, 0.82, 0.84) if level == 3 else Color(0.57, 0.61, 0.64)
		elif level == 3:
			pip_color = Color(0.96, 0.78, 0.28)
		draw_circle(Vector2(px, py), 2.1, pip_color)

	# 4. Green tactical chevron badge when buffed by a nearby Radar tower!
	if radar_dmg_bonus > 0.001:
		draw_circle(Vector2(18, -18), 6.0, Color(0.12, 0.22, 0.10, 0.92))
		draw_arc(Vector2(18, -18), 6.0, 0.0, TAU, 12, Color(0.52, 0.92, 0.40), 1.4)
		draw_polyline(PackedVector2Array([Vector2(15, -17), Vector2(18, -21), Vector2(21, -17)]), Color(0.62, 0.98, 0.48), 1.8)


func _draw_mg_turret(accent: Color) -> void:
	var rec := -_recoil
	var dark := Color(0.12, 0.14, 0.12)
	var steel := Color(0.31, 0.35, 0.30)
	var barrel_ys: Array[float] = [0.0]
	if level == 2:
		barrel_ys = [-4.2, 4.2]
	elif level >= 3:
		barrel_ys = [-5.2, -3.1, -1.0, 1.0, 3.1, 5.2]

	if level >= 3:
		for i in range(barrel_ys.size()):
			var by: float = barrel_ys[i]
			draw_rect(Rect2(5 + rec, by - 0.9, 20, 1.8), dark)
			draw_line(Vector2(7 + rec, by - 0.35), Vector2(22 + rec, by - 0.35), Color(0.48, 0.52, 0.43), 0.7)
		# Armored muzzle plate with six visible barrel openings.
		draw_rect(Rect2(22.5 + rec, -7.0, 4.0, 14.0), Color(0.40, 0.43, 0.37))
		draw_rect(Rect2(23.5 + rec, -5.9, 2.4, 11.8), dark)
		for by in barrel_ys:
			draw_circle(Vector2(24.7 + rec, by), 0.72, Color(0.07, 0.08, 0.07))
	elif level == 2:
		for by in barrel_ys:
			draw_rect(Rect2(4 + rec, by - 1.8, 21, 3.6), dark)
			draw_rect(Rect2(9 + rec, by - 1.0, 12, 1.2), Color(0.46, 0.50, 0.42))
			draw_rect(Rect2(20 + rec, by - 2.2, 3.0, 4.4), Color(0.43, 0.46, 0.40))
	else:
		draw_rect(Rect2(4 + rec, -2.5, 21, 5.0), dark)
		draw_rect(Rect2(8 + rec, -1.35, 14, 1.0), Color(0.48, 0.52, 0.44))
		draw_rect(Rect2(20 + rec, -3.1, 3.6, 6.2), Color(0.43, 0.46, 0.40))
		draw_circle(Vector2(24.2 + rec, 0), 1.5, dark)

	# Compact armored receiver and raised top plate.
	draw_colored_polygon(PackedVector2Array([
		Vector2(-10 + rec * 0.4, -6.0), Vector2(-6 + rec * 0.4, -9.0),
		Vector2(5 + rec * 0.4, -8.0), Vector2(11 + rec * 0.4, -4.5),
		Vector2(11 + rec * 0.4, 4.5), Vector2(5 + rec * 0.4, 8.0),
		Vector2(-6 + rec * 0.4, 9.0), Vector2(-10 + rec * 0.4, 6.0)
	]), steel)
	draw_arc(Vector2(rec * 0.4, 0), 11.8, 0.0, TAU, 20, dark, 1.8)
	draw_line(Vector2(-7 + rec * 0.4, -7), Vector2(4 + rec * 0.4, -7), Color(0.58, 0.61, 0.52), 1.0)
	draw_rect(Rect2(-8 + rec * 0.4, -5.0, 4.0, 10.0), accent.darkened(0.28))
	draw_rect(Rect2(-7 + rec * 0.4, -3.5, 2.0, 7.0), Color(0.48, 0.51, 0.39))
	draw_circle(Vector2(1 + rec * 0.4, 0), 4.4, Color(0.22, 0.26, 0.20))
	draw_circle(Vector2(1 + rec * 0.4, 0), 2.8, accent)
	draw_arc(Vector2(1 + rec * 0.4, 0), 4.4, 0.0, TAU, 16, Color(0.12, 0.14, 0.12), 1.1)

	if _muzzle_flash > 0.0:
		var ly := 0.0
		if level == 2:
			ly = -4.9 if _barrel_toggle == 0 else 4.9
		if VisualAssets.soft_glow != null:
			draw_texture_rect(VisualAssets.soft_glow, Rect2(20 + rec, ly - 10, 20, 20), false, Color(1.0, 0.82, 0.30, 0.92))
		draw_circle(Vector2(26 + rec, ly), 3.0, Color(1.0, 0.98, 0.88))


func _draw_mg_hull_details() -> void:
	var plate := Color(0.35, 0.40, 0.26)
	var shade := Color(0.17, 0.21, 0.16)
	var highlight := Color(0.54, 0.58, 0.38)
	var left_panel := PackedVector2Array([
		Vector2(-17, -6), Vector2(-12, -14), Vector2(-7, -12),
		Vector2(-7, -5), Vector2(-12, -3)
	])
	var right_panel := PackedVector2Array([
		Vector2(17, -6), Vector2(12, -14), Vector2(7, -12),
		Vector2(7, -5), Vector2(12, -3)
	])
	draw_colored_polygon(left_panel, plate)
	draw_colored_polygon(right_panel, plate)
	for panel in [left_panel, right_panel]:
		var outline: PackedVector2Array = panel.duplicate()
		outline.append(panel[0])
		draw_polyline(outline, shade, 1.2)
	draw_line(Vector2(-14, -7), Vector2(-10, -12), highlight, 0.8)
	draw_line(Vector2(14, -7), Vector2(10, -12), highlight, 0.8)

	var lower_panel := PackedVector2Array([
		Vector2(-12, 12), Vector2(-8, 8), Vector2(8, 8),
		Vector2(12, 12), Vector2(9, 16), Vector2(-9, 16)
	])
	draw_colored_polygon(lower_panel, plate.darkened(0.08))
	var lower_outline: PackedVector2Array = lower_panel.duplicate()
	lower_outline.append(lower_panel[0])
	draw_polyline(lower_outline, shade, 1.2)
	draw_line(Vector2(-7, 14), Vector2(7, 14), highlight.darkened(0.15), 0.8)
	draw_rect(Rect2(-3.5, 15.0, 7.0, 1.4), Color(0.96, 0.68, 0.16))

	for side in [-1.0, 1.0]:
		draw_rect(Rect2(side * 13.0 - 1.1, -1.0, 2.2, 6.0), shade)
		draw_line(Vector2(side * 13.0 - 0.4, 0.0), Vector2(side * 13.0 - 0.4, 3.0), highlight, 0.7)
		draw_circle(Vector2(side * 11.5, -8.0), 1.35, Color(0.16, 0.18, 0.14))
		draw_circle(Vector2(side * 11.5, -8.0), 0.55, Color(0.69, 0.70, 0.51))
		draw_circle(Vector2(side * 11.5, 9.5), 1.35, Color(0.16, 0.18, 0.14))
		draw_circle(Vector2(side * 11.5, 9.5), 0.55, Color(0.69, 0.70, 0.51))
		draw_circle(Vector2(side * 16.0, 1.0), 1.5, Color(0.96, 0.70, 0.12))
		draw_circle(Vector2(side * 16.0, 1.0), 0.6, Color(1.0, 0.94, 0.54))


func _draw_cannon_hull_details() -> void:
	var plate := Color(0.50, 0.52, 0.54)
	var shade := Color(0.20, 0.22, 0.24)
	var highlight := Color(0.70, 0.72, 0.74)
	for side in [-1.0, 1.0]:
		var panel := PackedVector2Array([
			Vector2(side * 17.0, -6.0), Vector2(side * 13.0, -13.0),
			Vector2(side * 8.0, -11.0), Vector2(side * 8.0, -5.0),
			Vector2(side * 12.0, -3.0)
		])
		draw_colored_polygon(panel, plate)
		var outline: PackedVector2Array = panel.duplicate()
		outline.append(panel[0])
		draw_polyline(outline, shade, 1.2)
		draw_line(Vector2(side * 14.0, -7.0), Vector2(side * 10.0, -11.0), highlight, 0.8)
		draw_rect(Rect2(side * 13.0 - 1.0, 0.0, 2.0, 5.0), shade)
		draw_circle(Vector2(side * 11.5, 9.0), 1.5, shade)
		draw_circle(Vector2(side * 11.5, 9.0), 0.6, highlight)

	var front_plate := PackedVector2Array([
		Vector2(-12, 12), Vector2(-8, 8), Vector2(8, 8),
		Vector2(12, 12), Vector2(9, 16), Vector2(-9, 16)
	])
	draw_colored_polygon(front_plate, Color(0.41, 0.43, 0.45))
	var front_outline: PackedVector2Array = front_plate.duplicate()
	front_outline.append(front_plate[0])
	draw_polyline(front_outline, shade, 1.2)
	draw_line(Vector2(-6, 14), Vector2(6, 14), highlight, 0.8)
	draw_rect(Rect2(-4.0, 15.0, 8.0, 1.2), shade)


func _draw_cannon_turret(accent: Color) -> void:
	var rec := -_recoil
	var dark := Color(0.13, 0.14, 0.15)
	var steel := Color(0.42, 0.44, 0.46)
	var barrel_ys: Array[float] = [0.0]
	if level == 2:
		barrel_ys = [-4.2, 4.2]

	if level >= 3:
		draw_rect(Rect2(3 + rec, -5.2, 27, 10.4), dark)
		draw_rect(Rect2(5 + rec, -3.8, 22, 7.6), Color(0.38, 0.40, 0.42))
		draw_line(Vector2(7 + rec, -2.9), Vector2(24 + rec, -2.9), Color(0.69, 0.71, 0.73), 1.0)
		draw_rect(Rect2(24 + rec, -6.5, 5.0, 13.0), Color(0.55, 0.57, 0.59))
		draw_rect(Rect2(27 + rec, -4.4, 2.2, 8.8), dark)
		draw_line(Vector2(25 + rec, -5.4), Vector2(25 + rec, 5.4), Color(0.75, 0.77, 0.78), 0.8)
	elif level == 2:
		for by in barrel_ys:
			draw_rect(Rect2(4 + rec, by - 2.0, 23, 4.0), dark)
			draw_rect(Rect2(6 + rec, by - 1.25, 18, 2.5), Color(0.43, 0.45, 0.47))
			draw_line(Vector2(8 + rec, by - 0.75), Vector2(23 + rec, by - 0.75), Color(0.70, 0.72, 0.74), 0.8)
			draw_rect(Rect2(23 + rec, by - 2.6, 3.5, 5.2), Color(0.56, 0.58, 0.60))
			draw_rect(Rect2(25 + rec, by - 1.35, 1.6, 2.7), dark)
	else:
		draw_rect(Rect2(5 + rec, -3.5, 22, 7.0), dark)
		draw_rect(Rect2(7 + rec, -2.4, 17, 4.8), Color(0.43, 0.45, 0.47))
		draw_line(Vector2(9 + rec, -1.7), Vector2(23 + rec, -1.7), Color(0.70, 0.72, 0.74), 0.9)
		draw_rect(Rect2(23 + rec, -4.5, 4.0, 9.0), Color(0.56, 0.58, 0.60))
		draw_rect(Rect2(25 + rec, -2.3, 1.8, 4.6), dark)

	var ring_radius := 13.0 if level >= 3 else 11.5
	draw_circle(Vector2(rec * 0.45, 0), ring_radius, Color(0.31, 0.33, 0.35))
	draw_arc(Vector2(rec * 0.45, 0), ring_radius, 0.0, TAU, 24, dark, 1.8)
	var body := PackedVector2Array([
		Vector2(-13 + rec * 0.45, -7.5), Vector2(-9 + rec * 0.45, -11.0),
		Vector2(5 + rec * 0.45, -10.0), Vector2(12 + rec * 0.45, -5.5),
		Vector2(12 + rec * 0.45, 5.5), Vector2(5 + rec * 0.45, 10.0),
		Vector2(-9 + rec * 0.45, 11.0), Vector2(-13 + rec * 0.45, 7.5)
	])
	draw_colored_polygon(body, steel)
	var body_outline: PackedVector2Array = body.duplicate()
	body_outline.append(body[0])
	draw_polyline(body_outline, dark, 1.6)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-8 + rec * 0.45, -8.0), Vector2(3 + rec * 0.45, -8.0),
		Vector2(8 + rec * 0.45, -5.0), Vector2(4 + rec * 0.45, -3.0),
		Vector2(-8 + rec * 0.45, -4.0)
	]), Color(0.62, 0.64, 0.66))
	draw_line(Vector2(-7 + rec * 0.45, 7.0), Vector2(5 + rec * 0.45, 7.0), Color(0.28, 0.30, 0.32), 1.0)
	var bolts: Array[Vector2] = [Vector2(-8, -7), Vector2(-8, 7), Vector2(8, -6), Vector2(8, 6)]
	for bolt in bolts:
		var bolt_pos: Vector2 = bolt + Vector2(rec * 0.45, 0)
		draw_circle(bolt_pos, 1.25, dark)
		draw_circle(bolt_pos, 0.55, Color(0.76, 0.78, 0.79))
	for slot in range(3):
		var sx := -3.0 + float(slot) * 2.4 + rec * 0.45
		draw_line(Vector2(sx, -1.7), Vector2(sx, 1.7), Color(0.24, 0.26, 0.28), 1.0)

	if _muzzle_flash > 0.0:
		var ly := -4.2 if level == 2 and _barrel_toggle == 0 else (4.2 if level == 2 else 0.0)
		if VisualAssets.soft_glow != null:
			var flash_size := 38.0 if level >= 3 else 30.0
			var flash_x := 30.0 if level >= 3 else 27.0
			draw_texture_rect(VisualAssets.soft_glow, Rect2(flash_x + rec - flash_size * 0.5, ly - flash_size * 0.5, flash_size, flash_size), false, Color(1.0, 0.62, 0.28, 0.95))
		draw_circle(Vector2((30.0 if level >= 3 else 27.0) + rec, ly), 4.2 if level >= 3 else 3.6, Color(1.0, 0.94, 0.72))


func _draw_sniper_turret(accent: Color) -> void:
	var rec := -_recoil
	var dark := Color(0.13, 0.14, 0.15)
	var steel := Color(0.30, 0.34, 0.36)

	var blen := 28.0 + level * 2.2
	draw_rect(Rect2(4 + rec, -2.3, blen, 4.6), dark)
	draw_rect(Rect2(4 + blen - 3.8 + rec, -4.5, 5.5, 9.0), Color(0.46, 0.49, 0.52))
	if level >= 2:
		draw_line(Vector2(6 + rec, -5.2), Vector2(20 + rec, -5.2), accent, 2.0)
		draw_circle(Vector2(20 + rec, -5.2), 1.8, Color(0.98, 0.25, 0.22))
	draw_colored_polygon(PackedVector2Array([
		Vector2(6 + rec * 0.4, -12.5), Vector2(10.5 + rec * 0.4, -9.5),
		Vector2(10.5 + rec * 0.4, 9.5), Vector2(6 + rec * 0.4, 12.5),
		Vector2(2 + rec * 0.4, 10.5), Vector2(2 + rec * 0.4, -10.5)
	]), steel)
	draw_circle(Vector2(-3 + rec * 0.4, 0), 10.2, steel)
	draw_arc(Vector2(-3 + rec * 0.4, 0), 10.2, 0.0, TAU, 16, dark, 1.8)
	draw_circle(Vector2(-3 + rec * 0.4, 0), 4.4, accent)

	if _muzzle_flash > 0.0:
		if VisualAssets.soft_glow != null:
			draw_texture_rect(VisualAssets.soft_glow, Rect2(blen - 4 + rec, -12, 24, 24), false, Color(0.85, 0.94, 1.0, 0.95))
		draw_circle(Vector2(4 + blen + 2 + rec, 0), 4.2, Color(1.0, 0.98, 0.92))


func _draw_slow_turret(accent: Color) -> void:
	var dark := Color(0.13, 0.18, 0.20)
	if VisualAssets.soft_glow != null:
		var glow_a := 0.55 if _muzzle_flash > 0.0 else 0.22
		draw_texture_rect(VisualAssets.soft_glow, Rect2(-22, -22, 44, 44), false, Color(accent.r, accent.g, accent.b, glow_a))
	draw_circle(Vector2.ZERO, 12.8, Color(0.26, 0.32, 0.35))
	draw_arc(Vector2.ZERO, 12.8, 0.0, TAU, 18, dark, 1.8)
	var core_a := 0.95 if _muzzle_flash > 0.0 else 0.65
	draw_circle(Vector2.ZERO, 6.4, Color(accent.r, accent.g, accent.b, core_a))

	draw_set_transform(Vector2.ZERO, _radar_angle, Vector2.ONE)
	var dish_r := 11.5 + level * 1.6
	draw_arc(Vector2(2, 0), dish_r, -1.0, 1.0, 14, accent, 3.2)
	draw_line(Vector2.ZERO, Vector2(dish_r + 2.5, 0), Color(0.84, 0.95, 1.0), 2.0)
	draw_circle(Vector2(dish_r + 2.5, 0), 2.6, Color(0.80, 0.98, 1.0))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_radar_turret(accent: Color) -> void:
	var dark := Color(0.12, 0.18, 0.12)
	if VisualAssets.soft_glow != null:
		draw_texture_rect(VisualAssets.soft_glow, Rect2(-24, -24, 48, 48), false, Color(accent.r, accent.g, accent.b, 0.26))
	# Command dish pedestal
	draw_circle(Vector2.ZERO, 13.0, Color(0.24, 0.32, 0.24))
	draw_arc(Vector2.ZERO, 13.0, 0.0, TAU, 18, dark, 1.8)
	draw_circle(Vector2.ZERO, 5.2, accent)

	# Rotating parabolic command radar dish + sweep cone
	draw_set_transform(Vector2.ZERO, _radar_angle, Vector2.ONE)
	draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2(24, -9), Vector2(24, 9)]), Color(accent.r, accent.g, accent.b, 0.18))
	var dish_r := 13.0 + level * 1.5
	draw_arc(Vector2(-3, 0), dish_r, -0.95, 0.95, 16, Color(0.84, 0.92, 0.80), 3.6)
	draw_line(Vector2.ZERO, Vector2(dish_r + 1.0, 0), accent, 2.0)
	draw_circle(Vector2(dish_r + 1.0, 0), 2.8, Color(0.75, 1.0, 0.65))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _octagon(radius: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(8):
		var a := float(i) * TAU / 8.0 + PI / 8.0
		pts.append(Vector2(cos(a), sin(a)) * radius)
	return pts
