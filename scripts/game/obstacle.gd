extends Node2D

signal destroyed(obstacle: Node2D)
signal damaged(pos: Vector2, debris_color: Color)

var grid_pos: Vector2i = Vector2i.ZERO
var obstacle_type: String = "trees"
var display_name: String = "Energiekristalle"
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
			return Color(0.24, 0.82, 0.76)
		"crates":
			return Color(0.92, 0.68, 0.24)
		"sandbags":
			return Color(0.32, 0.54, 0.60)
		"house":
			return Color(0.42, 0.48, 0.52)
		"rock":
			return Color(0.36, 0.48, 0.54)
		_:
			return Color(0.36, 0.48, 0.54)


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
	draw_circle(Vector2(3.0, 4.0), 23.0, Color(0.02, 0.04, 0.05, 0.46))

	match obstacle_type:
		"trees":
			_draw_exo_crystals(flash, dmg_ratio)
		"crates":
			_draw_energy_crates(flash, dmg_ratio)
		"sandbags":
			_draw_shield_barricade(flash, dmg_ratio)
		"rock":
			_draw_plasma_barrier(flash, dmg_ratio)
		"house":
			_draw_relay_wreck(flash, dmg_ratio)
		_:
			_draw_plasma_barrier(flash, dmg_ratio)

	if is_selected and not is_targeted:
		var s := 27.0
		var sel_c := Color(0.24, 0.88, 0.96, 0.78)
		draw_polyline(PackedVector2Array([Vector2(-s, -s + 9), Vector2(-s, -s), Vector2(-s + 9, -s)]), sel_c, 2.0)
		draw_polyline(PackedVector2Array([Vector2(s - 9, -s), Vector2(s, -s), Vector2(s, -s + 9)]), sel_c, 2.0)
		draw_polyline(PackedVector2Array([Vector2(-s, s - 9), Vector2(-s, s), Vector2(-s + 9, s)]), sel_c, 2.0)
		draw_polyline(PackedVector2Array([Vector2(s - 9, s), Vector2(s, s), Vector2(s, s - 9)]), sel_c, 2.0)

	# Pulsing holographic red target lock when marked for demolition
	if is_targeted:
		var pulse := 1.0 + 0.09 * sin(_pulse_time)
		var r := 24.0 * pulse
		var col := Color(1.0, 0.28, 0.22, 0.96)
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 32, col, 2.4)
		draw_arc(Vector2.ZERO, r * 0.62, 0.0, TAU, 24, Color(1.0, 0.45, 0.28, 0.55), 1.2)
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
		draw_rect(Rect2(-w * 0.5 - 1, y - 1, w + 2, h + 2), Color(0.04, 0.07, 0.09, 0.94))
		var ratio := clampf(hp / max_hp, 0.0, 1.0)
		var bar_col := Color(0.24, 0.88, 0.96) if not is_targeted else Color(1.0, 0.34, 0.24)
		draw_rect(Rect2(-w * 0.5, y, w * ratio, h), bar_col)


# ==============================================================================
# 1. SCI-FI EXO-CRYSTALS & BIOLUMINESCENT FLORA (replaces "trees" — 4 variants!)
# ==============================================================================
func _draw_exo_crystals(flash: bool, dmg: float) -> void:
	var rock_base := Color(0.14, 0.19, 0.22) if not flash else Color(0.68, 0.78, 0.80)
	var rock_edge := Color(0.07, 0.10, 0.12)
	var cry_dark := Color(0.08, 0.44, 0.46) if not flash else Color(0.76, 0.94, 0.96)
	var cry_mid := Color(0.16, 0.74, 0.68) if not flash else Color(0.86, 0.98, 0.98)
	var cry_hi := Color(0.54, 0.98, 0.88) if not flash else Color(1.0, 1.0, 1.0)
	var bio_green := Color(0.24, 0.86, 0.52) if not flash else Color(0.88, 1.0, 0.92)
	var glow_a := (1.0 - dmg * 0.55) * 0.18

	# Subtle bioluminescent ambient glow on the ground
	draw_circle(Vector2.ZERO, 24.0, Color(cry_mid.r, cry_mid.g, cry_mid.b, glow_a))

	match _template_variant:
		0:
			# Sharp faceted Emerald-Cyan Crystal Spire Cluster
			draw_colored_polygon(PackedVector2Array([
				Vector2(-19, 8), Vector2(-12, -10), Vector2(4, -14),
				Vector2(18, -4), Vector2(16, 13), Vector2(-4, 18),
			]), rock_base)
			_draw_crystal_shard(Vector2(-10, 6), Vector2(-21, -15), 7.0, cry_dark, cry_mid, cry_hi, rock_edge)
			if dmg < 0.72:
				_draw_crystal_shard(Vector2(10, 8), Vector2(22, -10), 6.5, cry_dark, bio_green, cry_hi, rock_edge)
			if dmg < 0.55:
				_draw_crystal_shard(Vector2(-4, 12), Vector2(6, 23), 5.5, cry_dark, cry_mid, cry_hi, rock_edge)
			_draw_crystal_shard(Vector2(0, 6), Vector2(2, -24), 9.0, cry_dark, cry_mid, cry_hi, rock_edge)
		1:
			# Bioluminescent Exo-Flora Crystal Pods on Armored Alien Roots
			var pods: Array = [
				[Vector2(-13, -7), 12.5, cry_mid],
				[Vector2(11, -9), 11.0, bio_green],
				[Vector2(-6, 11), 12.0, bio_green],
				[Vector2(12, 10), 10.0, cry_mid],
			]
			draw_circle(Vector2.ZERO, 17.5, rock_base)
			draw_arc(Vector2.ZERO, 17.5, 0.0, TAU, 14, rock_edge, 1.6)
			for i in range(pods.size()):
				if dmg > 0.65 and i == 3:
					continue
				if dmg > 0.85 and i == 1:
					continue
				var p: Vector2 = pods[i][0]
				var r: float = float(pods[i][1])
				var pc: Color = pods[i][2]
				draw_circle(p, r, Color(0.08, 0.22, 0.24))
				draw_arc(p, r, 0.0, TAU, 12, rock_edge, 1.6)
				draw_circle(p, r * 0.72, pc.darkened(0.25))
				draw_circle(p + Vector2(-2.0, -2.5), r * 0.46, pc)
				draw_circle(p + Vector2(-3.2, -3.8), r * 0.20, cry_hi)
		2:
			# Massive Cobalt-Teal Monolith Crystal Outcrop
			var base_p := PackedVector2Array([
				Vector2(-21, 10), Vector2(-15, -14), Vector2(6, -18),
				Vector2(21, -2), Vector2(15, 17), Vector2(-8, 20),
			])
			draw_colored_polygon(base_p, rock_base)
			var base_o: PackedVector2Array = base_p.duplicate()
			base_o.append(base_p[0])
			draw_polyline(base_o, rock_edge, 1.6)
			var mono := PackedVector2Array([
				Vector2(-14, 12), Vector2(-16, -6), Vector2(-2, -24),
				Vector2(14, -12), Vector2(16, 8), Vector2(2, 18),
			])
			draw_colored_polygon(mono, cry_dark)
			draw_colored_polygon(PackedVector2Array([
				Vector2(-16, -6), Vector2(-2, -24), Vector2(4, -6), Vector2(-6, 4),
			]), cry_hi)
			draw_colored_polygon(PackedVector2Array([
				Vector2(-2, -24), Vector2(14, -12), Vector2(4, -6),
			]), cry_mid)
			draw_colored_polygon(PackedVector2Array([
				Vector2(4, -6), Vector2(14, -12), Vector2(16, 8), Vector2(2, 18),
			]), cry_mid.darkened(0.18))
			var mono_o: PackedVector2Array = mono.duplicate()
			mono_o.append(mono[0])
			draw_polyline(mono_o, rock_edge, 1.8)
			if dmg < 0.62:
				_draw_crystal_shard(Vector2(-14, 10), Vector2(-24, 18), 5.0, cry_dark, bio_green, cry_hi, rock_edge)
		3:
			# Glowing Hex-Mineral Field with Energy Veins
			var nodes: Array = [
				[Vector2(-14, -10), 9.0], [Vector2(9, -12), 10.0],
				[Vector2(-11, 11), 10.5], [Vector2(12, 9), 9.5], [Vector2(0, 0), 11.5],
			]
			# Glowing energy veins connecting crystals
			draw_line(Vector2(-14, -10), Vector2(0, 0), Color(cry_mid.r, cry_mid.g, cry_mid.b, 0.55), 2.0)
			draw_line(Vector2(9, -12), Vector2(0, 0), Color(bio_green.r, bio_green.g, bio_green.b, 0.55), 2.0)
			draw_line(Vector2(-11, 11), Vector2(0, 0), Color(cry_mid.r, cry_mid.g, cry_mid.b, 0.55), 2.0)
			draw_line(Vector2(12, 9), Vector2(0, 0), Color(bio_green.r, bio_green.g, bio_green.b, 0.55), 2.0)
			for i in range(nodes.size()):
				if dmg > 0.60 and i == 3:
					continue
				if dmg > 0.80 and i == 0:
					continue
				var p: Vector2 = nodes[i][0]
				var r: float = float(nodes[i][1])
				var hex := _hex_poly(p, r)
				draw_colored_polygon(hex, rock_base)
				var inner := _hex_poly(p, r * 0.68)
				draw_colored_polygon(inner, cry_mid if i % 2 == 0 else bio_green)
				draw_circle(p + Vector2(-1.5, -1.5), r * 0.28, cry_hi)
				var hex_o: PackedVector2Array = hex.duplicate()
				hex_o.append(hex[0])
				draw_polyline(hex_o, rock_edge, 1.4)


func _draw_crystal_shard(base_pt: Vector2, tip_pt: Vector2, half_w: float, col_dark: Color, col_mid: Color, col_hi: Color, outline: Color) -> void:
	var dir := (tip_pt - base_pt).normalized()
	var perp := Vector2(-dir.y, dir.x)
	var mid_pt := base_pt.lerp(tip_pt, 0.38)
	var p_left := mid_pt - perp * half_w
	var p_right := mid_pt + perp * half_w
	var poly := PackedVector2Array([base_pt, p_left, tip_pt, p_right])
	draw_colored_polygon(poly, col_dark)
	draw_colored_polygon(PackedVector2Array([base_pt, p_left, tip_pt]), col_hi)
	draw_colored_polygon(PackedVector2Array([base_pt, tip_pt, p_right]), col_mid)
	draw_polyline(PackedVector2Array([base_pt, p_left, tip_pt, p_right, base_pt]), outline, 1.5)


# ==============================================================================
# 2. SCI-FI PLASMA & TITANIUM ANTI-TANK BARRIERS (replaces "rock" — 4 variants!)
# ==============================================================================
func _draw_plasma_barrier(flash: bool, dmg: float) -> void:
	var ti_dark := Color(0.13, 0.17, 0.20) if not flash else Color(0.74, 0.80, 0.84)
	var ti_mid := Color(0.28, 0.35, 0.40) if not flash else Color(0.84, 0.90, 0.92)
	var ti_hi := Color(0.52, 0.64, 0.70) if not flash else Color(0.96, 0.98, 1.0)
	var cyan := Color(0.22, 0.88, 0.98) if not flash else Color(0.92, 1.0, 1.0)
	var amber := Color(0.96, 0.68, 0.18) if not flash else Color(1.0, 0.92, 0.66)
	var laser_red := Color(1.0, 0.34, 0.20) if not flash else Color(1.0, 0.80, 0.72)

	match _template_variant:
		0:
			# Heavy Titanium Sci-Fi Czech Hedgehog + Glowing Plasma Energy Hub
			_draw_sci_hedgehog(Vector2.ZERO, 22.0, 0.22, ti_dark, ti_mid, ti_hi, cyan, amber, dmg)
			if dmg < 0.75:
				draw_arc(Vector2.ZERO, 14.5, 0.0, TAU, 20, Color(cyan.r, cyan.g, cyan.b, 0.45), 1.6)
				draw_arc(Vector2.ZERO, 14.5, 0.0, TAU, 20, Color(cyan.r, cyan.g, cyan.b, 0.16), 5.0)
		1:
			# Twin Armored Laser-Pylon Energy Gate Barrier!
			var p_l := Vector2(-18, -11)
			var p_r := Vector2(18, 11)
			if dmg < 0.78:
				# Multi-layer plasma barrier beams between the two emitter pylons
				draw_line(p_l, p_r, Color(laser_red.r, laser_red.g, laser_red.b, 0.22), 12.0)
				draw_line(p_l, p_r, Color(amber.r, amber.g, amber.b, 0.85), 3.6)
				draw_line(p_l, p_r, Color(1.0, 0.95, 0.82, 0.95), 1.4)
				var perp := Vector2(-22.0, 36.0).normalized() * 6.5
				draw_line(p_l + perp, p_r + perp, Color(laser_red.r, laser_red.g, laser_red.b, 0.55), 1.8)
				draw_line(p_l - perp, p_r - perp, Color(laser_red.r, laser_red.g, laser_red.b, 0.55), 1.8)
			for p: Vector2 in [p_l, p_r]:
				var hex := _hex_poly(p, 10.5)
				draw_colored_polygon(hex, ti_mid)
				var hex_o: PackedVector2Array = hex.duplicate()
				hex_o.append(hex[0])
				draw_polyline(hex_o, ti_dark, 2.0)
				draw_circle(p, 5.2, ti_dark)
				draw_circle(p, 3.4, amber if dmg < 0.78 else ti_hi)
		2:
			# Armored Titanium Dragon's Teeth with Glowing Cyan Trim
			var teeth: Array = [
				[Vector2(-11, -9), 12.5],
				[Vector2(12, -7), 12.0],
				[Vector2(0, 11), 13.5],
			]
			for i in range(teeth.size()):
				if dmg > 0.68 and i == 1:
					continue
				var p: Vector2 = teeth[i][0]
				var s: float = float(teeth[i][1])
				_draw_sci_tooth(p, s, ti_dark, ti_mid, ti_hi, cyan, amber, dmg > 0.35)
		3:
			# Armored Tactical Force-Wall Barricade + Titanium Caltrop
			var blk := Rect2(-22, -15, 44, 16)
			draw_rect(Rect2(blk.position + Vector2(2.5, 3.0), blk.size), Color(0.02, 0.04, 0.05, 0.48))
			draw_rect(blk, ti_mid)
			draw_rect(Rect2(-20, -13, 40, 5), ti_hi)
			for sx: float in [-18.0, -6.0, 6.0]:
				draw_colored_polygon(PackedVector2Array([
					Vector2(sx, -14), Vector2(sx + 6.0, -14),
					Vector2(sx + 2.0, -2), Vector2(sx - 4.0, -2),
				]), amber)
			draw_rect(blk, ti_dark, false, 2.0)
			# Glowing plasma shield strip along front edge
			if dmg < 0.75:
				draw_line(Vector2(-21, 1), Vector2(21, 1), Color(cyan.r, cyan.g, cyan.b, 0.28), 6.0)
				draw_line(Vector2(-20, 1), Vector2(20, 1), cyan, 2.2)
			if dmg < 0.68:
				_draw_sci_hedgehog(Vector2(1, 12), 13.0, 0.35, ti_dark, ti_mid, ti_hi, cyan, amber, dmg)

	if dmg > 0.25:
		draw_line(Vector2(-7, -9), Vector2(4, 3), Color(0.06, 0.09, 0.11), 2.0)
		draw_line(Vector2(4, 3), Vector2(11, -1), Color(0.95, 0.55, 0.20, 0.85), 1.4)


func _draw_sci_hedgehog(center: Vector2, arm_len: float, base_rot: float, ti_dark: Color, ti_mid: Color, ti_hi: Color, cyan: Color, amber: Color, dmg: float) -> void:
	var angles: Array[float] = [base_rot, base_rot + TAU / 3.0, base_rot + 2.0 * TAU / 3.0]
	var beam_w: float = clampf(arm_len * 0.26, 3.6, 5.6)

	for i in range(3):
		if dmg > 0.78 and i == 2:
			continue
		var dir := Vector2(cos(angles[i]), sin(angles[i]))
		draw_line(center - dir * arm_len + Vector2(2.5, 3.5), center + dir * arm_len + Vector2(2.5, 3.5), Color(0.02, 0.04, 0.05, 0.48), beam_w + 2.2)

	for i in range(3):
		if dmg > 0.78 and i == 2:
			continue
		var dir := Vector2(cos(angles[i]), sin(angles[i]))
		var perp := Vector2(-dir.y, dir.x)
		var p1 := center - dir * arm_len
		var p2 := center + dir * arm_len
		draw_line(p1, p2, ti_dark, beam_w + 2.2)
		draw_line(p1, p2, ti_mid, beam_w)
		draw_line(p1 - perp * (beam_w * 0.28), p2 - perp * (beam_w * 0.28), ti_hi, 1.3)
		# Hazard tip & glowing emitter node
		draw_line(center + dir * (arm_len * 0.62), center + dir * (arm_len * 0.84), amber, beam_w * 0.72)
		draw_circle(p1, beam_w * 0.46, ti_dark)
		draw_circle(p2, beam_w * 0.46, ti_dark)
		draw_circle(p2, beam_w * 0.24, cyan)

	# Glowing energy core hub
	var hub_r := beam_w * 1.05
	draw_circle(center, hub_r + 1.5, ti_dark)
	draw_circle(center, hub_r, ti_mid)
	draw_circle(center, hub_r * 0.56, cyan)
	draw_circle(center, hub_r * 0.26, Color(0.92, 1.0, 1.0))


func _draw_sci_tooth(center: Vector2, s: float, ti_dark: Color, ti_mid: Color, ti_hi: Color, cyan: Color, amber: Color, damaged: bool) -> void:
	var bl := center + Vector2(-s, s * 0.85)
	var br := center + Vector2(s, s * 0.85)
	var tr := center + Vector2(s * 0.85, -s * 0.85)
	var tl := center + Vector2(-s * 0.85, -s * 0.85)
	var apex := center + Vector2(-s * 0.14, -s * 0.16)
	draw_colored_polygon(PackedVector2Array([tl, tr, apex]), ti_hi)
	draw_colored_polygon(PackedVector2Array([tl, bl, apex]), ti_mid)
	draw_colored_polygon(PackedVector2Array([bl, br, apex]), ti_mid.darkened(0.18))
	draw_colored_polygon(PackedVector2Array([tr, br, apex]), ti_dark)
	draw_polyline(PackedVector2Array([tl, tr, br, bl, tl]), ti_dark, 1.8)
	draw_line(tl, apex, Color(cyan.r, cyan.g, cyan.b, 0.55), 1.3)
	draw_line(tr, apex, ti_dark, 1.1)
	draw_line(bl, apex, ti_dark, 1.1)
	draw_line(br, apex, ti_dark, 1.1)
	draw_circle(apex, s * 0.22, amber if damaged else cyan)


# ==============================================================================
# 3. TACTICAL ENERGY CELL CONTAINERS (replaces "crates")
# ==============================================================================
func _draw_energy_crates(flash: bool, dmg: float) -> void:
	var hull := Color(0.24, 0.30, 0.34) if not flash else Color(0.84, 0.90, 0.92)
	var dark := Color(0.10, 0.14, 0.17)
	var cell := Color(0.96, 0.72, 0.20) if not flash else Color(1.0, 0.96, 0.78)
	var cyan := Color(0.24, 0.88, 0.96)

	# Primary armored energy container
	draw_rect(Rect2(-21, -17, 24, 22), hull)
	draw_rect(Rect2(-21, -17, 24, 22), dark, false, 2.0)
	draw_rect(Rect2(-17, -12, 16, 4.5), Color(cell.r, cell.g, cell.b, 0.30))
	draw_rect(Rect2(-16, -11, 14, 3.0), cell)
	draw_rect(Rect2(-16, -4, 14, 3.0), cyan)
	if dmg < 0.7:
		draw_rect(Rect2(0, -6, 21, 23), hull.darkened(0.12))
		draw_rect(Rect2(0, -6, 21, 23), dark, false, 2.0)
		draw_rect(Rect2(4, -1, 13, 3.5), cell)
		draw_rect(Rect2(4, 6, 13, 3.5), cell)
		draw_rect(Rect2(8, -6, 4, 23), Color(0.16, 0.20, 0.23, 0.75))
	# Aux capacitor pack
	draw_rect(Rect2(-18, 7, 16, 12), Color(0.18, 0.26, 0.28))
	draw_rect(Rect2(-18, 7, 16, 12), dark, false, 1.6)
	draw_circle(Vector2(-10, 13), 3.0, cyan)


# ==============================================================================
# 4. MODULAR HEXAGONAL SHIELD BARRICADE (replaces "sandbags")
# ==============================================================================
func _draw_shield_barricade(flash: bool, _dmg: float) -> void:
	var plate := Color(0.28, 0.36, 0.40) if not flash else Color(0.84, 0.92, 0.94)
	var dark := Color(0.11, 0.15, 0.18)
	var cyan := Color(0.24, 0.88, 0.96)
	var positions: Array[Vector2] = [
		Vector2(-15, -11), Vector2(0, -15), Vector2(15, -11),
		Vector2(-18, 2), Vector2(18, 2),
		Vector2(-12, 13), Vector2(2, 16), Vector2(14, 12),
	]
	for p: Vector2 in positions:
		var hex := _hex_poly(p, 7.6)
		draw_colored_polygon(hex, plate)
		var hex_o: PackedVector2Array = hex.duplicate()
		hex_o.append(hex[0])
		draw_polyline(hex_o, dark, 1.5)
		draw_circle(p, 2.0, cyan)
	# Central holo emitter cross
	draw_line(Vector2(-9, -7), Vector2(9, 7), Color(cyan.r, cyan.g, cyan.b, 0.65), 2.0)
	draw_line(Vector2(-9, 7), Vector2(9, -7), Color(cyan.r, cyan.g, cyan.b, 0.65), 2.0)
	draw_circle(Vector2.ZERO, 3.6, cyan)


# ==============================================================================
# 5. WRECKED ORBITAL RELAY BUNKER (replaces "house")
# ==============================================================================
func _draw_relay_wreck(flash: bool, dmg: float) -> void:
	var hull := Color(0.26, 0.32, 0.36) if not flash else Color(0.82, 0.88, 0.90)
	var roof := Color(0.18, 0.24, 0.28) if not flash else Color(0.76, 0.82, 0.86)
	var dark := Color(0.08, 0.11, 0.13)
	var cyan := Color(0.22, 0.84, 0.94)
	var amber := Color(0.96, 0.62, 0.18)

	# Armored beveled sci-fi relay structure
	var body := PackedVector2Array([
		Vector2(-18, -21), Vector2(18, -21), Vector2(24, -14), Vector2(24, 14),
		Vector2(18, 21), Vector2(-18, 21), Vector2(-24, 14), Vector2(-24, -14),
	])
	draw_colored_polygon(body, hull)
	var body_o: PackedVector2Array = body.duplicate()
	body_o.append(body[0])
	draw_polyline(body_o, dark, 2.2)

	draw_rect(Rect2(-18, -15, 36, 30), roof)
	draw_rect(Rect2(-18, -15, 36, 30), dark, false, 1.6)
	# Cooling vents & glowing reactor seam
	for rx: float in [-12.0, -4.0, 4.0]:
		draw_rect(Rect2(rx - 2, -12, 4, 24), Color(0.11, 0.15, 0.18))
	draw_line(Vector2(-16, 0), Vector2(6, 0), Color(cyan.r, cyan.g, cyan.b, 0.70), 2.0)
	# Damaged dish turret on right side
	draw_circle(Vector2(12, -2), 7.5, hull)
	draw_arc(Vector2(12, -2), 7.5, 0.0, TAU, 14, dark, 1.6)
	draw_arc(Vector2(12, -2), 4.8, -0.8, 1.4, 10, amber, 2.2)
	draw_circle(Vector2(-13, -11), 2.2, amber)

	if dmg > 0.30:
		draw_circle(Vector2(-5, 2), 9.5 * dmg + 3.5, Color(0.06, 0.08, 0.09))
		draw_arc(Vector2(-5, 2), 9.5 * dmg + 3.5, 0.0, TAU, 12, Color(0.96, 0.44, 0.16, 0.85), 1.8)


func _hex_poly(center: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(6):
		var a := float(i) * TAU / 6.0 + PI / 6.0
		pts.append(center + Vector2(cos(a), sin(a)) * r)
	return pts
