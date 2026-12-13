extends Node2D

signal destroyed(obstacle: Node2D)
signal damaged(pos: Vector2, debris_color: Color)

var grid_pos: Vector2i = Vector2i.ZERO
var obstacle_type: String = "trees"
var display_name: String = "Baumgruppe"
var max_hp: float = 110.0
var hp: float = 110.0
var reward: int = 18

var is_targeted: bool = false
var is_selected: bool = false
var _hit_flash: float = 0.0
var _pulse_time: float = 0.0


func setup(g_pos: Vector2i, o_type: String) -> void:
	grid_pos = g_pos
	obstacle_type = o_type
	var cfg: Dictionary = GameData.OBSTACLES.get(o_type, GameData.OBSTACLES["trees"])
	display_name = str(cfg["name"])
	max_hp = float(cfg["hp"])
	hp = max_hp
	reward = int(cfg["reward"])
	position = GameData.grid_to_world(g_pos)
	queue_redraw()


func get_debris_color() -> Color:
	match obstacle_type:
		"trees":
			return Color(0.28, 0.36, 0.24)
		"crates":
			return Color(0.56, 0.46, 0.30)
		"sandbags":
			return Color(0.58, 0.54, 0.42)
		"house":
			return Color(0.48, 0.44, 0.40)
		_:
			return Color(0.46, 0.47, 0.44)


func take_damage(amount: float, damage_type: String) -> void:
	if hp <= 0.0:
		return
	var mult := GameData.get_damage_multiplier(damage_type, "obstacle")
	hp -= amount * mult
	_hit_flash = 0.10
	damaged.emit(position, get_debris_color())
	queue_redraw()
	if hp <= 0.0:
		hp = 0.0
		destroyed.emit(self)


func set_targeted(targeted: bool) -> void:
	is_targeted = targeted
	queue_redraw()


func set_selected(selected: bool) -> void:
	is_selected = selected
	queue_redraw()


func step(delta: float) -> void:
	var dirty := false
	if _hit_flash > 0.0:
		_hit_flash = maxf(0.0, _hit_flash - delta)
		dirty = true
	if is_targeted or is_selected:
		_pulse_time += delta * 5.2
		dirty = true
	if dirty:
		queue_redraw()


func _draw() -> void:
	var flash := _hit_flash > 0.0
	var dmg_ratio := 1.0 - clampf(hp / max_hp, 0.0, 1.0)

	# Ground cast shadow
	draw_circle(Vector2(3.5, 4.5), 24.0, Color(0.04, 0.05, 0.04, 0.42))

	match obstacle_type:
		"trees":
			_draw_trees(flash, dmg_ratio)
		"crates":
			_draw_crates(flash, dmg_ratio)
		"sandbags":
			_draw_sandbags(flash, dmg_ratio)
		"rock":
			_draw_rock(flash, dmg_ratio)
		"house":
			_draw_house(flash, dmg_ratio)
		_:
			_draw_rock(flash, dmg_ratio)

	if is_selected and not is_targeted:
		draw_rect(Rect2(-28, -28, 56, 56), Color(0.94, 0.80, 0.38, 0.65), false, 1.8)

	# Pulsing red tactical crosshair when targeted for demolition
	if is_targeted:
		var pulse := 1.0 + 0.09 * sin(_pulse_time)
		var r := 24.0 * pulse
		var col := Color(0.98, 0.28, 0.22, 0.94)
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 32, col, 2.4)
		draw_line(Vector2(-r - 6, 0), Vector2(-r + 7, 0), col, 2.4)
		draw_line(Vector2(r - 7, 0), Vector2(r + 6, 0), col, 2.4)
		draw_line(Vector2(0, -r - 6), Vector2(0, -r + 7), col, 2.4)
		draw_line(Vector2(0, r - 7), Vector2(0, r + 6), col, 2.4)
		draw_circle(Vector2.ZERO, 3.2, col)

	# Health bar (shown when damaged or targeted)
	if hp < max_hp or is_targeted:
		var w := 44.0
		var h := 5.5
		var y := -30.0
		draw_rect(Rect2(-w * 0.5 - 1, y - 1, w + 2, h + 2), Color(0.06, 0.07, 0.06, 0.92))
		var ratio := clampf(hp / max_hp, 0.0, 1.0)
		var bar_col := Color(0.90, 0.70, 0.24) if not is_targeted else Color(0.96, 0.38, 0.26)
		draw_rect(Rect2(-w * 0.5, y, w * ratio, h), bar_col)


func _draw_trees(flash: bool, dmg: float) -> void:
	var offsets: Array[Vector2] = [Vector2(-11, -8), Vector2(11, -6), Vector2(-5, 11), Vector2(11, 10)]
	var radii: Array[float] = [14.5, 13.5, 15.0, 11.5]
	for i in range(offsets.size()):
		if dmg > 0.65 and i == 3:
			continue
		if dmg > 0.85 and i == 1:
			continue
		var p: Vector2 = offsets[i]
		var r: float = radii[i]
		var base := Color(0.22, 0.28, 0.20) if not flash else Color(0.76, 0.74, 0.64)
		var mid := Color(0.28, 0.36, 0.24) if not flash else Color(0.84, 0.82, 0.72)
		var hi := Color(0.36, 0.44, 0.30) if not flash else Color(0.92, 0.90, 0.80)
		draw_circle(p + Vector2(2.5, 2.5), r, Color(0.06, 0.08, 0.06, 0.45))
		draw_circle(p, r, base)
		draw_circle(p + Vector2(-1.5, -1.5), r * 0.72, mid)
		draw_circle(p + Vector2(-3.0, -3.0), r * 0.42, hi)
		draw_arc(p, r, 0.0, TAU, 12, Color(0.12, 0.16, 0.11), 1.4)


func _draw_crates(flash: bool, dmg: float) -> void:
	var wood := Color(0.52, 0.44, 0.30) if not flash else Color(0.88, 0.82, 0.72)
	var dark := Color(0.24, 0.20, 0.14)
	var band := Color(0.30, 0.32, 0.28)
	draw_rect(Rect2(-21, -17, 23, 21), wood)
	draw_rect(Rect2(-21, -17, 23, 21), dark, false, 1.8)
	draw_line(Vector2(-21, -17), Vector2(2, 4), dark, 1.5)
	draw_rect(Rect2(-21, -9, 23, 4), band)
	draw_rect(Rect2(-14, -14, 9, 4), Color(0.78, 0.26, 0.20)) # Red munitions stencil
	if dmg < 0.7:
		draw_rect(Rect2(0, -6, 21, 23), wood.darkened(0.08))
		draw_rect(Rect2(0, -6, 21, 23), dark, false, 1.8)
		draw_line(Vector2(0, -6), Vector2(21, 17), dark, 1.5)
		draw_rect(Rect2(8, -6, 4, 23), band)
	draw_rect(Rect2(-17, 6, 15, 13), Color(0.32, 0.37, 0.28))
	draw_rect(Rect2(-17, 6, 15, 13), dark, false, 1.5)


func _draw_sandbags(flash: bool, _dmg: float) -> void:
	var bag := Color(0.57, 0.53, 0.42) if not flash else Color(0.88, 0.84, 0.76)
	var outline := Color(0.26, 0.24, 0.19)
	var positions: Array[Vector2] = [
		Vector2(-15, -11), Vector2(0, -15), Vector2(15, -11),
		Vector2(-18, 2), Vector2(18, 2),
		Vector2(-12, 13), Vector2(2, 16), Vector2(14, 12),
	]
	for p: Vector2 in positions:
		draw_circle(p + Vector2(1.5, 1.5), 7.5, Color(0, 0, 0, 0.3))
		draw_circle(p, 7.5, bag)
		draw_arc(p, 7.5, 0.0, TAU, 10, outline, 1.4)
	draw_line(Vector2(-9, -7), Vector2(9, 7), Color(0.22, 0.23, 0.22), 2.2)
	draw_line(Vector2(-9, 7), Vector2(9, -7), Color(0.22, 0.23, 0.22), 2.2)


func _draw_rock(flash: bool, dmg: float) -> void:
	var poly := PackedVector2Array([
		Vector2(-21, -8), Vector2(-10, -22), Vector2(12, -19),
		Vector2(23, -4), Vector2(18, 16), Vector2(-4, 22), Vector2(-22, 10),
	])
	var main_col := Color(0.41, 0.42, 0.40) if not flash else Color(0.84, 0.84, 0.82)
	var hi_col := Color(0.54, 0.55, 0.52) if not flash else Color(0.94, 0.94, 0.92)
	draw_colored_polygon(poly, main_col)
	draw_colored_polygon(PackedVector2Array([Vector2(-12, -14), Vector2(8, -14), Vector2(11, -2), Vector2(-6, 3), Vector2(-15, -3)]), hi_col)
	var closed_poly: PackedVector2Array = poly.duplicate()
	closed_poly.append(poly[0])
	draw_polyline(closed_poly, Color(0.18, 0.19, 0.18), 2.0)
	if dmg > 0.25:
		draw_line(Vector2(-8, -10), Vector2(4, 5), Color(0.12, 0.12, 0.12), 2.0)
		draw_line(Vector2(4, 5), Vector2(13, 2), Color(0.12, 0.12, 0.12), 1.5)


func _draw_house(flash: bool, dmg: float) -> void:
	var roof := Color(0.37, 0.35, 0.34) if not flash else Color(0.82, 0.80, 0.78)
	var wall := Color(0.53, 0.51, 0.48) if not flash else Color(0.90, 0.88, 0.85)
	var dark := Color(0.16, 0.16, 0.15)
	draw_rect(Rect2(-23, -20, 46, 40), wall)
	draw_rect(Rect2(-23, -20, 46, 40), dark, false, 2.2)
	draw_rect(Rect2(-20, -17, 40, 17), roof)
	draw_rect(Rect2(-20, 0, 40, 17), roof.darkened(0.15))
	draw_line(Vector2(-20, 0), Vector2(20, 0), Color(0.22, 0.21, 0.20), 2.6)
	# Roof tiles subtle ribs
	for rx in [-12.0, -4.0, 4.0, 12.0]:
		draw_line(Vector2(rx, -17), Vector2(rx, 17), Color(0.24, 0.23, 0.22, 0.45), 1.2)
	draw_rect(Rect2(9, -15, 8, 8), Color(0.27, 0.24, 0.23))
	if dmg > 0.30:
		draw_circle(Vector2(-5, 2), 10.0 * dmg + 3.5, Color(0.10, 0.10, 0.10))
		draw_arc(Vector2(-5, 2), 10.0 * dmg + 3.5, 0.0, TAU, 10, Color(0.34, 0.32, 0.29), 1.6)
