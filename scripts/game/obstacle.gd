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
var _template_variant: int = 0


func setup(g_pos: Vector2i, o_type: String) -> void:
	grid_pos = g_pos
	obstacle_type = o_type
	_template_variant = int(abs(g_pos.x * 37 + g_pos.y * 53 + (1 if o_type == "rock" else 0))) % 4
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
	var base := Color(0.28, 0.36, 0.20) if not flash else Color(0.76, 0.74, 0.64)
	var mid := Color(0.43, 0.52, 0.25) if not flash else Color(0.84, 0.82, 0.72)
	var hi := Color(0.68, 0.76, 0.31) if not flash else Color(0.92, 0.90, 0.80)
	var olive := Color(0.52, 0.62, 0.27) if not flash else hi
	var shadow := Color(0.04, 0.07, 0.09, 0.48)

	match _template_variant:
		0:
			var crowns: Array = [
				[Vector2(-12, -10), 15.5], [Vector2(12, -7), 14.0],
				[Vector2(-7, 12), 15.0], [Vector2(13, 12), 12.0],
			]
			for i in range(crowns.size()):
				if dmg > 0.65 and i == 3:
					continue
				if dmg > 0.85 and i == 1:
					continue
				var p: Vector2 = crowns[i][0]
				var r: float = crowns[i][1]
				draw_circle(p + Vector2(3.5, 4.0), r, shadow)
				draw_circle(p, r, base)
				draw_circle(p + Vector2(-2.0, -3.0), r * 0.68, mid)
				draw_circle(p + Vector2(-5.0, -7.0), r * 0.34, hi)
				draw_circle(p + Vector2(5.0, 3.0), r * 0.20, olive)
		1:
			var lobes: Array = [
				[Vector2(-16, 4), 13.5], [Vector2(-3, -10), 18.0],
				[Vector2(14, 1), 15.5], [Vector2(5, 14), 13.0],
			]
			for i in range(lobes.size()):
				if dmg > 0.72 and i == 3:
					continue
				var p: Vector2 = lobes[i][0]
				var r: float = lobes[i][1]
				draw_circle(p + Vector2(3.0, 4.0), r, shadow)
				draw_circle(p, r, base)
				draw_circle(p + Vector2(-3.0, -4.0), r * 0.76, olive)
				draw_circle(p + Vector2(-7.0, -8.0), r * 0.28, hi)
		2:
			draw_circle(Vector2(4, 10) + Vector2(4.0, 5.0), 17.0, shadow)
			draw_circle(Vector2(-10, 5) + Vector2(4.0, 5.0), 12.5, shadow)
			var top_poly := PackedVector2Array([
				Vector2(-20, 14), Vector2(-14, -8), Vector2(-4, -22),
				Vector2(8, -19), Vector2(16, -5), Vector2(20, 12),
				Vector2(8, 18), Vector2(-8, 20),
			])
			draw_colored_polygon(top_poly, base)
			draw_colored_polygon(PackedVector2Array([
				Vector2(-14, -5), Vector2(-4, -21), Vector2(7, -17),
				Vector2(10, -4), Vector2(-2, 4),
			]), mid)
			draw_colored_polygon(PackedVector2Array([
				Vector2(-4, -20), Vector2(7, -17), Vector2(3, -8),
				Vector2(-7, -10),
			]), hi)
			draw_circle(Vector2(10, 8), 10.0, olive)
			if dmg > 0.55:
				draw_circle(Vector2(-11, 10), 7.0, base.darkened(0.18))
		3:
			var bushlets: Array = [
				[Vector2(-17, -8), 10.5], [Vector2(-4, -13), 13.0],
				[Vector2(10, -10), 11.5], [Vector2(-10, 8), 13.5],
				[Vector2(5, 7), 15.0], [Vector2(17, 12), 8.5],
			]
			for i in range(bushlets.size()):
				if dmg > 0.60 and i == 5:
					continue
				if dmg > 0.82 and i == 2:
					continue
				var p: Vector2 = bushlets[i][0]
				var r: float = bushlets[i][1]
				draw_circle(p + Vector2(3.0, 3.5), r, shadow)
				draw_circle(p, r, base if i % 2 == 0 else olive)
				draw_circle(p + Vector2(-2.5, -3.5), r * 0.62, mid)
				draw_circle(p + Vector2(-5.0, -6.0), r * 0.25, hi)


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
	var main_col := Color(0.86, 0.70, 0.58) if not flash else Color(0.94, 0.90, 0.84)
	var mid_col := Color(0.72, 0.54, 0.43) if not flash else Color(0.86, 0.78, 0.68)
	var hi_col := Color(1.00, 0.84, 0.64) if not flash else Color(1.00, 0.96, 0.88)
	var dark_col := Color(0.48, 0.38, 0.34) if not flash else Color(0.72, 0.66, 0.58)
	var shadow := Color(0.04, 0.08, 0.12, 0.50)

	match _template_variant:
		0:
			var poly := PackedVector2Array([
				Vector2(-24, -5), Vector2(-15, -22), Vector2(7, -25),
				Vector2(24, -10), Vector2(20, 15), Vector2(-2, 23), Vector2(-23, 10),
			])
			draw_colored_polygon(poly, main_col)
			draw_colored_polygon(PackedVector2Array([
				Vector2(-15, -22), Vector2(7, -25), Vector2(10, -8),
				Vector2(-6, -1), Vector2(-20, -8),
			]), hi_col)
			draw_colored_polygon(PackedVector2Array([
				Vector2(10, -8), Vector2(24, -10), Vector2(20, 15),
				Vector2(4, 10),
			]), mid_col)
			draw_colored_polygon(PackedVector2Array([
				Vector2(-6, -1), Vector2(10, -8), Vector2(4, 10),
				Vector2(-2, 23), Vector2(-23, 10),
			]), main_col.darkened(0.10))
			draw_polyline(PackedVector2Array([poly[0], poly[1], poly[2], poly[3], poly[4], poly[5], poly[6], poly[0]]), dark_col, 1.8)
		1:
			var big := PackedVector2Array([
				Vector2(-21, -18), Vector2(-5, -27), Vector2(13, -20),
				Vector2(21, 2), Vector2(9, 20), Vector2(-12, 16), Vector2(-24, 3),
			])
			draw_colored_polygon(big, main_col)
			draw_colored_polygon(PackedVector2Array([
				Vector2(-21, -18), Vector2(-5, -27), Vector2(13, -20),
				Vector2(7, -7), Vector2(-11, -4),
			]), hi_col)
			draw_colored_polygon(PackedVector2Array([
				Vector2(7, -7), Vector2(13, -20), Vector2(21, 2),
				Vector2(9, 20), Vector2(4, 7),
			]), mid_col)
			draw_polyline(PackedVector2Array([big[0], big[1], big[2], big[3], big[4], big[5], big[6], big[0]]), dark_col, 1.8)
			if dmg < 0.62:
				draw_colored_polygon(PackedVector2Array([
					Vector2(13, 15), Vector2(24, 9), Vector2(28, 20),
					Vector2(20, 27), Vector2(10, 24),
				]), hi_col)
		2:
			var tall := PackedVector2Array([
				Vector2(-18, 18), Vector2(-20, -8), Vector2(-7, -25),
				Vector2(11, -21), Vector2(22, -4), Vector2(17, 19),
				Vector2(3, 25), Vector2(-12, 23),
			])
			draw_colored_polygon(tall, main_col)
			draw_colored_polygon(PackedVector2Array([
				Vector2(-7, -25), Vector2(11, -21), Vector2(13, -7),
				Vector2(2, 4), Vector2(-15, -2), Vector2(-20, -8),
			]), hi_col)
			draw_colored_polygon(PackedVector2Array([
				Vector2(13, -7), Vector2(22, -4), Vector2(17, 19),
				Vector2(3, 25), Vector2(2, 4),
			]), mid_col)
			draw_polyline(PackedVector2Array([tall[0], tall[1], tall[2], tall[3], tall[4], tall[5], tall[6], tall[7], tall[0]]), dark_col, 2.0)
		3:
			var pieces: Array = [
				[Vector2(-16, -5), PackedVector2Array([Vector2(-27, -1), Vector2(-21, -17), Vector2(-5, -13), Vector2(2, 2), Vector2(-7, 12), Vector2(-23, 10)])],
				[Vector2.ZERO, PackedVector2Array([Vector2(-7, 3), Vector2(3, -13), Vector2(18, -10), Vector2(24, 5), Vector2(14, 17), Vector2(-2, 16)])],
				[Vector2.ZERO, PackedVector2Array([Vector2(-17, 12), Vector2(-8, 8), Vector2(2, 18), Vector2(-3, 27), Vector2(-19, 24)])],
			]
			for i in range(pieces.size()):
				if dmg > 0.72 and i == 2:
					continue
				var poly: PackedVector2Array = pieces[i][1]
				draw_colored_polygon(poly, hi_col if i == 0 else main_col)
				var closed_poly: PackedVector2Array = poly.duplicate()
				closed_poly.append(poly[0])
				draw_polyline(closed_poly, dark_col, 1.5)
	if dmg > 0.25:
		draw_line(Vector2(-8, -12), Vector2(3, 3), dark_col, 2.0)
		draw_line(Vector2(3, 3), Vector2(12, 0), dark_col, 1.4)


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
