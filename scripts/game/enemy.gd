extends Node2D

signal killed(enemy: Node2D)
signal reached_bunker(enemy: Node2D)
signal smoke_requested(pos: Vector2)

var enemy_id: String = "infantry"
var display_name: String = "Infanterie"
var armor_type: String = "unarmored"
var max_hp: float = 74.0
var hp: float = 74.0
var base_speed: float = 65.0
var reward: int = 6
var bunker_dmg: int = 1
var hit_radius: float = 14.0
var body_color: Color = Color(0.5, 0.55, 0.45)

var path_points: Array = [] # Array of Vector2 world positions
var current_waypoint: int = 1
var total_path_length: float = 1.0
var distance_traveled: float = 0.0
var facing_angle: float = 0.0
var _lane_offset: float = 0.0

var slow_factor: float = 1.0
var slow_timer: float = 0.0
var vuln_bonus: float = 0.0 # Extra incoming damage fraction from Slow Radar (+0.15..+0.30)
var stun_timer: float = 0.0
var _hit_flash: float = 0.0
var _walk_anim: float = 0.0
var _smoke_cd: float = 0.0
var is_dead: bool = false


func setup(e_id: String, world_path: Array, hp_multiplier: float) -> void:
	enemy_id = e_id
	var cfg: Dictionary = GameData.ENEMIES.get(e_id, GameData.ENEMIES["infantry"])
	display_name = str(cfg["name"])
	armor_type = str(cfg["armor"])
	max_hp = round(float(cfg["hp"]) * hp_multiplier)
	hp = max_hp
	base_speed = float(cfg["speed"])
	reward = int(cfg["reward"])
	bunker_dmg = int(cfg["bunker_dmg"])
	hit_radius = float(cfg["radius"])
	body_color = cfg["color"]

	# Subtle formation spread across road width so armies look natural instead of overlapping
	if e_id == "infantry" or e_id == "assault":
		_lane_offset = randf_range(-11.0, 11.0)
	elif e_id == "jeep" or e_id == "apc":
		_lane_offset = randf_range(-7.0, 7.0)
	elif e_id != "boss_tank":
		_lane_offset = randf_range(-4.0, 4.0)
	else:
		_lane_offset = 0.0

	path_points = _build_offset_path(world_path, _lane_offset)
	total_path_length = 0.0
	for i in range(path_points.size() - 1):
		var p_a: Vector2 = path_points[i]
		var p_b: Vector2 = path_points[i + 1]
		total_path_length += p_a.distance_to(p_b)
	total_path_length = maxf(1.0, total_path_length)

	current_waypoint = 1
	distance_traveled = 0.0
	if not path_points.is_empty():
		position = path_points[0]
	if path_points.size() > 1:
		var next_pt: Vector2 = path_points[1]
		facing_angle = (next_pt - position).angle()
	queue_redraw()


func _build_offset_path(world_path: Array, offset: float) -> Array:
	if absf(offset) < 0.5 or world_path.size() < 2:
		return world_path.duplicate()
	var out: Array = []
	for i in range(world_path.size()):
		var pt: Vector2 = world_path[i]
		if i == 0 or i == world_path.size() - 1:
			out.append(pt)
			continue
		var prev: Vector2 = world_path[i - 1]
		var next: Vector2 = world_path[i + 1]
		var d1 := (pt - prev).normalized()
		var d2 := (next - pt).normalized()
		var perp := Vector2(-(d1.y + d2.y), d1.x + d2.x)
		if perp.length() > 0.01:
			out.append(pt + perp.normalized() * offset)
		else:
			out.append(pt)
	return out


func get_path_progress() -> float:
	return distance_traveled / total_path_length


func is_vehicle() -> bool:
	return enemy_id != "infantry" and enemy_id != "assault"


func apply_slow(factor: float, duration: float, vuln: float = 0.0) -> void:
	if factor < slow_factor:
		slow_factor = factor
	vuln_bonus = maxf(vuln_bonus, vuln)
	slow_timer = maxf(slow_timer, duration)
	queue_redraw()


func teleport_to_start() -> void:
	if path_points.is_empty():
		return
	position = path_points[0]
	current_waypoint = 1
	distance_traveled = 0.0
	stun_timer = 0.45
	if path_points.size() > 1:
		var first_next: Vector2 = path_points[1]
		facing_angle = (first_next - position).angle()
	queue_redraw()


func take_damage(amount: float, damage_type: String) -> void:
	if is_dead:
		return
	var mult := GameData.get_damage_multiplier(damage_type, armor_type)
	var vuln_mult := 1.0 + (vuln_bonus if slow_timer > 0.0 else 0.0)
	hp -= amount * mult * vuln_mult
	_hit_flash = 0.09
	queue_redraw()
	if hp <= 0.0:
		hp = 0.0
		is_dead = true
		killed.emit(self)


func step(sim_delta: float) -> void:
	if is_dead:
		return

	if _hit_flash > 0.0:
		_hit_flash = maxf(0.0, _hit_flash - sim_delta)

	if slow_timer > 0.0:
		slow_timer -= sim_delta
		if slow_timer <= 0.0:
			slow_timer = 0.0
			slow_factor = 1.0
			vuln_bonus = 0.0

	# Emit burning damage smoke when heavily damaged vehicles roll down the road
	if is_vehicle() and hp < max_hp * 0.48:
		_smoke_cd -= sim_delta
		if _smoke_cd <= 0.0:
			_smoke_cd = 0.28 if enemy_id != "boss_tank" else 0.16
			smoke_requested.emit(position + Vector2(randf_range(-4, 4), randf_range(-4, 4)))

	if stun_timer > 0.0:
		stun_timer = maxf(0.0, stun_timer - sim_delta)
		queue_redraw()
		return

	var speed := base_speed * slow_factor
	var move_dist := speed * sim_delta
	_walk_anim += sim_delta * (10.5 * slow_factor)

	while move_dist > 0.0 and current_waypoint < path_points.size():
		var target: Vector2 = path_points[current_waypoint]
		var to_target := target - position
		var dist := to_target.length()
		if dist <= 0.001:
			current_waypoint += 1
			continue

		var desired_angle := to_target.angle()
		facing_angle = lerp_angle(facing_angle, desired_angle, clampf(sim_delta * 14.0, 0.0, 1.0))

		if move_dist >= dist:
			position = target
			distance_traveled += dist
			move_dist -= dist
			current_waypoint += 1
		else:
			position += to_target.normalized() * move_dist
			distance_traveled += move_dist
			move_dist = 0.0

	if current_waypoint >= path_points.size():
		is_dead = true
		reached_bunker.emit(self)
		return

	queue_redraw()


func _draw() -> void:
	var flash := _hit_flash > 0.0

	# Slow radar field + vulnerability ring under unit
	if slow_timer > 0.0:
		draw_circle(Vector2.ZERO, hit_radius + 4.5, Color(0.28, 0.74, 0.92, 0.24))
		draw_arc(Vector2.ZERO, hit_radius + 4.5, 0.0, TAU, 20, Color(0.42, 0.88, 1.0, 0.80), 1.6)

	# Draw rotated WWII unit
	draw_set_transform(Vector2.ZERO, facing_angle, Vector2.ONE)
	match enemy_id:
		"infantry":
			_draw_squad(flash, false)
		"assault":
			_draw_squad(flash, true)
		"jeep":
			_draw_jeep(flash)
		"apc":
			_draw_apc(flash)
		"light_tank":
			_draw_light_tank(flash)
		"medium_tank":
			_draw_tank(flash, 1.18, false, false)
		"heavy_tank":
			_draw_tank(flash, 1.35, true, false)
		"boss_tank":
			_draw_tank(flash, 1.58, true, true)
		_:
			_draw_jeep(flash)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Health bar (shown when damaged, or always on Heavy/Boss)
	if hp < max_hp or enemy_id == "boss_tank" or enemy_id == "heavy_tank":
		var w := 30.0 if enemy_id != "boss_tank" else 48.0
		var h := 4.5 if enemy_id != "boss_tank" else 6.5
		var y := -hit_radius - 11.0
		draw_rect(Rect2(-w * 0.5 - 1, y - 1, w + 2, h + 2), Color(0.05, 0.06, 0.05, 0.92))
		var ratio := clampf(hp / max_hp, 0.0, 1.0)
		var bar_col := Color(0.38, 0.80, 0.36)
		if ratio < 0.35:
			bar_col = Color(0.94, 0.28, 0.22)
		elif ratio < 0.65:
			bar_col = Color(0.92, 0.72, 0.24)
		draw_rect(Rect2(-w * 0.5, y, w * ratio, h), bar_col)
		# Small cyan vuln pip if radar-debuffed
		if slow_timer > 0.0 and vuln_bonus > 0.0:
			draw_circle(Vector2(w * 0.5 + 4.0, y + h * 0.5), 2.5, Color(0.42, 0.88, 1.0))


func _draw_squad(flash: bool, armored: bool) -> void:
	var stride := sin(_walk_anim) * 2.0
	var soldiers: Array[Vector2] = [
		Vector2(6, -5 + stride * 0.45),
		Vector2(5, 5 - stride * 0.45),
		Vector2(-5, -6 - stride * 0.45),
		Vector2(-5, 5 + stride * 0.45),
	]
	var helmet := Color(0.30, 0.34, 0.27) if not armored else Color(0.22, 0.25, 0.25)
	var coat: Color = body_color
	if flash:
		helmet = Color(0.96, 0.94, 0.88)
		coat = Color(0.96, 0.94, 0.88)
	for s: Vector2 in soldiers:
		draw_circle(s + Vector2(1.5, 1.8), 4.2, Color(0, 0, 0, 0.35))
		draw_circle(s, 4.0, coat)
		draw_line(s + Vector2(1.5, 2.0), s + Vector2(8.5, 2.0), Color(0.14, 0.14, 0.14), 1.8)
		draw_circle(s + Vector2(0.5, 0), 2.8, helmet)
		draw_arc(s + Vector2(0.5, 0), 2.8, 0.0, TAU, 8, Color(0.13, 0.14, 0.13), 1.0)
		if armored:
			draw_line(s + Vector2(-2, -2.5), s + Vector2(-2, 2.5), Color(0.76, 0.34, 0.24), 1.6)


func _draw_jeep(flash: bool) -> void:
	var col := Color(0.47, 0.49, 0.51) if not flash else Color(0.95, 0.95, 0.95)
	var dark := Color(0.13, 0.14, 0.16)
	var mid := Color(0.32, 0.34, 0.36)
	var highlight := Color(0.67, 0.69, 0.71)
	draw_rect(Rect2(-12, -8, 28, 17), Color(0, 0, 0, 0.38))

	# Four road wheels with recessed steel hubs.
	for wp: Vector2 in [Vector2(-9, -9.5), Vector2(6, -9.5), Vector2(-9, 6.5), Vector2(6, 6.5)]:
		draw_rect(Rect2(wp.x, wp.y, 6.5, 3.2), dark)
		draw_rect(Rect2(wp.x + 1.0, wp.y + 0.7, 4.5, 1.8), mid)
		draw_line(Vector2(wp.x + 1.4, wp.y + 1.0), Vector2(wp.x + 5.0, wp.y + 1.0), highlight, 0.6)

	# Angular utility-car hull, faceted fenders, and armored bumpers.
	var hull := PackedVector2Array([
		Vector2(-12, -6.5), Vector2(8, -6.5), Vector2(12, -5.0),
		Vector2(14, -3.2), Vector2(14, 3.2), Vector2(12, 5.0),
		Vector2(8, 6.5), Vector2(-11, 6.5), Vector2(-13, 4.5),
		Vector2(-13, -4.5)
	])
	draw_colored_polygon(hull, col)
	var hull_outline: PackedVector2Array = hull.duplicate()
	hull_outline.append(hull[0])
	draw_polyline(hull_outline, dark, 1.6)
	draw_line(Vector2(-10, -5.4), Vector2(7, -5.4), highlight.darkened(0.22), 0.8)
	draw_line(Vector2(-10, 5.4), Vector2(7, 5.4), highlight.darkened(0.22), 0.8)
	draw_rect(Rect2(11.5, -6.0, 2.2, 12.0), mid)
	draw_rect(Rect2(12.8, -5.2, 2.0, 2.0), highlight)
	draw_rect(Rect2(12.8, 3.2, 2.0, 2.0), highlight)
	draw_rect(Rect2(-13.8, -2.0, 2.8, 4.0), dark)
	draw_rect(Rect2(-13.2, -1.1, 1.2, 2.2), mid)

	# Hood, windshield, and a simple open cabin.
	draw_colored_polygon(PackedVector2Array([
		Vector2(6.5, -4.6), Vector2(10.5, -4.0), Vector2(11.2, -2.8),
		Vector2(11.2, 2.8), Vector2(10.5, 4.0), Vector2(6.5, 4.6)
	]), col.lightened(0.08))
	draw_rect(Rect2(4.5, -4.8, 1.5, 9.6), Color(0.36, 0.39, 0.41))
	draw_line(Vector2(4.9, -4.2), Vector2(4.9, 4.2), Color(0.62, 0.65, 0.67), 0.8)
	draw_rect(Rect2(-9.5, -4.8, 13.0, 9.6), col.darkened(0.22))
	draw_rect(Rect2(-8.5, -3.7, 4.8, 3.0), mid)
	draw_rect(Rect2(-8.5, 0.7, 4.8, 3.0), mid)
	draw_rect(Rect2(-8.0, -3.3, 3.8, 0.7), highlight.darkened(0.15))
	draw_rect(Rect2(-8.0, 1.1, 3.8, 0.7), highlight.darkened(0.15))
	draw_line(Vector2(-4.2, -4.7), Vector2(-4.2, 4.7), dark, 0.8)
	draw_line(Vector2(2.6, -4.7), Vector2(2.6, 4.7), dark, 0.8)
	for side in [-1.0, 1.0]:
		draw_line(Vector2(-2.8, side * 6.0), Vector2(1.2, side * 6.0), mid, 0.9)
		draw_circle(Vector2(3.4, side * 5.8), 0.75, highlight)

	# Roof-mounted machine gun and armored swivel ring.
	draw_circle(Vector2(-1.0, 0), 4.7, dark)
	draw_circle(Vector2(-1.0, 0), 3.7, Color(0.40, 0.42, 0.44))
	draw_arc(Vector2(-1.0, 0), 3.7, 0.0, TAU, 16, highlight, 0.9)
	draw_rect(Rect2(0.0, -1.35, 9.2, 2.7), dark)
	draw_rect(Rect2(1.0, -0.75, 6.4, 0.8), Color(0.60, 0.62, 0.64))
	draw_rect(Rect2(7.5, -1.8, 2.6, 3.6), mid)
	draw_rect(Rect2(9.4, -1.15, 1.2, 2.3), dark)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-3.2, -2.5), Vector2(0.5, -2.5), Vector2(2.0, -1.5),
		Vector2(2.0, 1.5), Vector2(0.5, 2.5), Vector2(-3.2, 2.5)
	]), Color(0.52, 0.54, 0.56))
	draw_line(Vector2(-2.2, -1.8), Vector2(0.8, -1.8), highlight, 0.7)
	draw_circle(Vector2(-1.0, 0), 1.0, dark)


func _draw_apc(flash: bool) -> void:
	var col := Color(0.36, 0.44, 0.28) if not flash else Color(0.95, 0.95, 0.92)
	var dark := Color(0.12, 0.15, 0.12)
	var track_col := Color(0.17, 0.20, 0.17)
	var armor := Color(0.43, 0.51, 0.33) if not flash else col
	draw_rect(Rect2(-15, -9, 33, 21), Color(0, 0, 0, 0.40))

	# Full-length tracks with individual road wheels and tread cleats.
	draw_rect(Rect2(-14.5, -12.0, 29.0, 4.4), track_col)
	draw_rect(Rect2(-14.5, 7.6, 29.0, 4.4), track_col)
	for wheel_x in [-10.0, -4.5, 1.0, 6.5, 12.0]:
		for track_y in [-9.8, 9.8]:
			draw_circle(Vector2(wheel_x, track_y), 2.0, Color(0.28, 0.32, 0.27))
			draw_circle(Vector2(wheel_x, track_y), 0.8, Color(0.12, 0.14, 0.12))
		draw_line(Vector2(wheel_x, -11.5), Vector2(wheel_x, -8.0), Color(0.39, 0.42, 0.35), 0.8)
		draw_line(Vector2(wheel_x, 8.0), Vector2(wheel_x, 11.5), Color(0.39, 0.42, 0.35), 0.8)

	# Sloped green hull and layered side armor.
	var hull := PackedVector2Array([
		Vector2(-14, -6.5), Vector2(-11, -8.0), Vector2(9, -8.0),
		Vector2(13, -6.0), Vector2(16, -3.2), Vector2(16, 3.2),
		Vector2(13, 6.0), Vector2(9, 8.0), Vector2(-11, 8.0),
		Vector2(-14, 6.5)
	])
	draw_colored_polygon(hull, col)
	var hull_outline: PackedVector2Array = hull.duplicate()
	hull_outline.append(hull[0])
	draw_polyline(hull_outline, dark, 1.7)
	draw_line(Vector2(-11, -6.8), Vector2(8, -6.8), armor, 0.8)
	draw_line(Vector2(-11, 6.8), Vector2(8, 6.8), col.darkened(0.30), 0.8)
	for side in [-1.0, 1.0]:
		var side_panel := PackedVector2Array([
			Vector2(-10, side * 6.0), Vector2(-8, side * 7.2),
			Vector2(8, side * 7.2), Vector2(12, side * 5.2),
			Vector2(8, side * 4.6), Vector2(-8, side * 4.6)
		])
		draw_colored_polygon(side_panel, col.darkened(0.12))
		draw_line(Vector2(-7, side * 5.0), Vector2(7, side * 5.0), armor.darkened(0.12), 0.7)

	# Rear engine grille, troop compartment panels, and front glacis.
	draw_rect(Rect2(-12.0, -4.6, 3.4, 9.2), col.darkened(0.22))
	for vent in range(4):
		var vent_x := -11.5 + float(vent) * 0.7
		draw_line(Vector2(vent_x, -3.4), Vector2(vent_x, 3.4), Color(0.17, 0.21, 0.16), 0.6)
	draw_rect(Rect2(-7.5, -5.3, 7.0, 10.6), col.lightened(0.04))
	draw_rect(Rect2(-7.5, -5.3, 7.0, 10.6), dark, false, 1.0)
	draw_line(Vector2(-6.5, -4.2), Vector2(-2.0, -4.2), armor, 0.8)
	draw_rect(Rect2(8.7, -4.9, 4.0, 9.8), col.darkened(0.10))
	draw_line(Vector2(9.5, -3.8), Vector2(12.0, -3.8), armor, 0.8)
	draw_line(Vector2(9.5, 3.8), Vector2(12.0, 3.8), armor, 0.8)
	draw_rect(Rect2(14.0, -4.5, 2.2, 9.0), dark)
	draw_rect(Rect2(13.5, -4.1, 1.0, 1.7), Color(0.62, 0.67, 0.49))
	draw_rect(Rect2(13.5, 2.4, 1.0, 1.7), Color(0.62, 0.67, 0.49))

	# Compact roof hatch and forward-facing machine gun.
	draw_rect(Rect2(-1.0, -5.0, 7.0, 10.0), col.darkened(0.16))
	draw_rect(Rect2(-1.0, -5.0, 7.0, 10.0), dark, false, 1.0)
	draw_circle(Vector2(2.5, 0), 3.5, dark)
	draw_circle(Vector2(2.5, 0), 2.7, Color(0.42, 0.49, 0.33))
	draw_arc(Vector2(2.5, 0), 2.7, 0.0, TAU, 16, armor, 0.8)
	draw_rect(Rect2(4.5, -1.0, 6.0, 2.0), dark)
	draw_line(Vector2(5.2, -0.5), Vector2(9.0, -0.5), armor, 0.7)
	draw_rect(Rect2(9.8, -1.5, 1.8, 3.0), Color(0.35, 0.40, 0.29))


func _draw_tank(flash: bool, scale_f: float, heavy: bool, boss: bool) -> void:
	var col := body_color if not flash else Color(0.95, 0.93, 0.88)
	var dark := Color(0.13, 0.14, 0.13)
	var track_col := Color(0.17, 0.18, 0.17)

	var hl := 15.5 * scale_f
	var hw := 10.8 * scale_f

	# Ground shadow
	draw_rect(Rect2(-hl + 2.5, -hw + 2.5, hl * 2.0, hw * 2.0), Color(0, 0, 0, 0.42))

	# Animated caterpillar treads
	var tw := 3.8 * scale_f
	draw_rect(Rect2(-hl - 1, -hw - 1.5, hl * 2.0 + 2, tw), track_col)
	draw_rect(Rect2(-hl - 1, hw - tw + 1.5, hl * 2.0 + 2, tw), track_col)
	var tread_shift := fmod(_walk_anim * 2.2, 6.0)
	var tx := -hl + tread_shift
	while tx < hl:
		draw_line(Vector2(tx, -hw - 1.5), Vector2(tx, -hw + tw - 1.5), Color(0.28, 0.29, 0.27), 1.2)
		draw_line(Vector2(tx, hw - tw + 1.5), Vector2(tx, hw + 1.5), Color(0.28, 0.29, 0.27), 1.2)
		tx += 6.0

	# Main hull + beveled highlight
	draw_rect(Rect2(-hl, -hw + 1.6, hl * 2.0, (hw - 1.6) * 2.0), col)
	draw_rect(Rect2(-hl + 2, -hw + 3.2, hl * 1.6, (hw - 3.2) * 2.0), col.lightened(0.07))
	draw_rect(Rect2(-hl, -hw + 1.6, hl * 2.0, (hw - 1.6) * 2.0), dark, false, 1.8)

	# Engine grille louvers at rear
	draw_rect(Rect2(-hl + 2.2, -hw + 4.5, 5.5 * scale_f, (hw - 4.5) * 2.0), col.darkened(0.28))

	# Heavy side skirts / boss insignia stripes
	if heavy or boss:
		var stripe_col := Color(0.82, 0.24, 0.20) if boss else Color(0.76, 0.46, 0.22)
		draw_rect(Rect2(hl - 6.0 * scale_f, -hw + 3.0, 3.2 * scale_f, (hw - 3.0) * 2.0), stripe_col)

	# Turret with subtle scanning sway
	var tr := 7.0 * scale_f
	var turret_col := col.lightened(0.10) if not flash else col
	if boss:
		draw_rect(Rect2(-tr, -tr * 0.96, tr * 1.95, tr * 1.92), turret_col)
		draw_rect(Rect2(-tr, -tr * 0.96, tr * 1.95, tr * 1.92), dark, false, 2.0)
		draw_rect(Rect2(tr * 0.55, -5.2, 17.0 * scale_f, 3.6), dark)
		draw_rect(Rect2(tr * 0.55, 1.6, 17.0 * scale_f, 3.6), dark)
		# Muzzle brakes
		draw_rect(Rect2(tr * 0.55 + 15.0 * scale_f, -6.2, 4.0, 5.6), Color(0.32, 0.33, 0.32))
		draw_rect(Rect2(tr * 0.55 + 15.0 * scale_f, 0.6, 4.0, 5.6), Color(0.32, 0.33, 0.32))
		draw_circle(Vector2(-2.0, 0), 4.6, Color(0.84, 0.25, 0.20))
	else:
		draw_circle(Vector2(-1.0, 0), tr, turret_col)
		draw_arc(Vector2(-1.0, 0), tr, 0.0, TAU, 16, dark, 1.7)
		var barrel_len := (14.2 if heavy else 11.8) * scale_f
		var barrel_w := 3.6 if heavy else 2.6
		draw_line(Vector2(2.0, 0), Vector2(barrel_len, 0), dark, barrel_w)
		if heavy:
			draw_rect(Rect2(barrel_len - 2.0, -3.4, 4.2, 6.8), Color(0.30, 0.32, 0.30))
		draw_circle(Vector2(-2.6, 0), tr * 0.38, col.darkened(0.20))


func _draw_light_tank(flash: bool) -> void:
	var hull_col := Color(0.30, 0.34, 0.39) if not flash else Color(0.95, 0.93, 0.88)
	var armor_col := Color(0.39, 0.44, 0.50) if not flash else hull_col
	var dark := Color(0.10, 0.12, 0.15)
	var track_col := Color(0.16, 0.18, 0.21)
	var steel := Color(0.49, 0.54, 0.59) if not flash else hull_col

	draw_rect(Rect2(-15.0, -11.0, 34.0, 25.0), Color(0, 0, 0, 0.42))

	# Compact parallel tracks with exposed road wheels and moving tread cleats.
	for side in [-1.0, 1.0]:
		var track_y: float = side * 9.5
		draw_rect(Rect2(-16.5, track_y - 2.5, 33.0, 5.0), track_col)
		draw_rect(Rect2(-14.8, track_y - 1.7, 29.5, 3.4), Color(0.25, 0.28, 0.31))
		var tread_shift := fmod(_walk_anim * 2.0, 4.5)
		var tread_x := -16.0 + tread_shift
		while tread_x < 17.0:
			draw_line(Vector2(tread_x, track_y - 2.2), Vector2(tread_x, track_y + 2.2), Color(0.39, 0.42, 0.45), 0.8)
			tread_x += 4.5
		for wheel_x in [-11.5, -6.0, -0.5, 5.0, 10.5]:
			draw_circle(Vector2(wheel_x, track_y), 2.0, dark)
			draw_circle(Vector2(wheel_x, track_y), 1.15, Color(0.43, 0.47, 0.50))
			draw_circle(Vector2(wheel_x, track_y), 0.45, dark)

	# Low angular hull, tapered at the front and broad over the tracks.
	var hull := PackedVector2Array([
		Vector2(-15.0, -7.0), Vector2(-12.0, -8.2), Vector2(8.5, -8.2),
		Vector2(13.0, -6.2), Vector2(16.0, -3.2), Vector2(16.0, 3.2),
		Vector2(13.0, 6.2), Vector2(8.5, 8.2), Vector2(-12.0, 8.2),
		Vector2(-15.0, 7.0)
	])
	draw_colored_polygon(hull, hull_col)
	var hull_outline: PackedVector2Array = hull.duplicate()
	hull_outline.append(hull[0])
	draw_polyline(hull_outline, dark, 1.5)
	draw_line(Vector2(-11.5, -7.0), Vector2(8.0, -7.0), steel, 0.9)
	draw_line(Vector2(-11.5, 7.0), Vector2(8.0, 7.0), dark, 0.9)

	# Side armor and the sloped front plate pick up the reference's layered steel panels.
	draw_colored_polygon(PackedVector2Array([
		Vector2(-10.0, -7.3), Vector2(7.5, -7.3), Vector2(11.0, -5.7),
		Vector2(8.0, -4.7), Vector2(-9.0, -5.0)
	]), armor_col)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-10.0, 7.3), Vector2(7.5, 7.3), Vector2(11.0, 5.7),
		Vector2(8.0, 4.7), Vector2(-9.0, 5.0)
	]), hull_col.darkened(0.18))
	draw_colored_polygon(PackedVector2Array([
		Vector2(9.0, -5.8), Vector2(14.0, -4.2), Vector2(15.2, -2.3),
		Vector2(15.2, 2.3), Vector2(14.0, 4.2), Vector2(9.0, 5.8),
		Vector2(10.3, 0.0)
	]), hull_col.lightened(0.08))
	draw_line(Vector2(10.2, -4.8), Vector2(14.2, -3.4), steel, 0.7)
	draw_line(Vector2(10.2, 4.8), Vector2(14.2, 3.4), dark, 0.7)

	# Rear engine deck and louvered vents.
	draw_rect(Rect2(-13.0, -4.7, 4.2, 9.4), hull_col.darkened(0.24))
	for vent in range(4):
		var vent_x := -12.1 + float(vent) * 0.8
		draw_line(Vector2(vent_x, -3.5), Vector2(vent_x, 3.5), steel.darkened(0.34), 0.7)
	draw_rect(Rect2(-7.4, -5.7, 3.2, 11.4), hull_col.lightened(0.06))
	draw_rect(Rect2(-7.4, -5.7, 3.2, 11.4), dark, false, 0.8)

	# Small centered turret, rotating cannon, and hatch details.
	draw_circle(Vector2(-0.2, 0.0), 7.0, dark)
	draw_circle(Vector2(-0.2, 0.0), 6.2, armor_col)
	draw_arc(Vector2(-0.2, 0.0), 6.2, 0.0, TAU, 20, steel, 0.9)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-5.3, -3.5), Vector2(-3.2, -5.0), Vector2(2.8, -4.2),
		Vector2(5.2, -2.0), Vector2(5.2, 2.0), Vector2(2.8, 4.2),
		Vector2(-3.2, 5.0), Vector2(-5.3, 3.5)
	]), hull_col.lightened(0.12))
	draw_rect(Rect2(4.0, -1.5, 9.0, 3.0), dark)
	draw_rect(Rect2(5.0, -0.8, 7.0, 0.65), steel)
	draw_rect(Rect2(12.2, -2.0, 2.8, 4.0), armor_col.darkened(0.16))
	draw_line(Vector2(12.8, -1.1), Vector2(14.3, -1.1), steel, 0.6)
	draw_circle(Vector2(-1.6, 0.0), 2.3, hull_col.darkened(0.22))
	draw_arc(Vector2(-1.6, 0.0), 2.3, 0.0, TAU, 14, steel, 0.7)
	draw_line(Vector2(-3.0, -1.2), Vector2(-0.4, -1.2), steel, 0.6)
	draw_rect(Rect2(5.8, -5.6, 1.3, 1.3), Color(0.72, 0.25, 0.20) if not flash else hull_col)
	draw_rect(Rect2(5.8, 4.3, 1.3, 1.3), Color(0.72, 0.25, 0.20) if not flash else hull_col)
