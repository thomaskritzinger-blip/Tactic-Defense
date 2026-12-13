extends Control

# Reusable crisp WWII vector artwork widget for weapon symbols, top-down T1-T3 turrets,
# special abilities, and Hangar research stat icons (matching original Hangar & Arsenal UI).

var icon_mode: String = "turret" # "symbol", "turret", "stat"
var weapon_id: String = "mg"
var tier: int = 1 # 1..3
var is_locked: bool = false
var draw_plate_bg: bool = false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func configure(p_mode: String, p_id: String, p_tier: int = 1, p_locked: bool = false, p_plate_bg: bool = false) -> void:
	var clamped_tier := clampi(p_tier, 1, 3)
	if (
		icon_mode == p_mode
		and weapon_id == p_id
		and tier == clamped_tier
		and is_locked == p_locked
		and draw_plate_bg == p_plate_bg
	):
		return
	icon_mode = p_mode
	weapon_id = p_id
	tier = clamped_tier
	is_locked = p_locked
	draw_plate_bg = p_plate_bg
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w < 4.0 or h < 4.0:
		return

	if draw_plate_bg:
		var bg_col := Color(0.16, 0.18, 0.16, 0.92) if not is_locked else Color(0.14, 0.14, 0.14, 0.80)
		draw_rect(Rect2(Vector2.ZERO, size), bg_col)
		draw_rect(Rect2(1.0, 1.0, w - 2.0, h - 2.0), Color(0.32, 0.35, 0.31), false, 1.5)

	var scale_f := minf(w, h) / 64.0
	draw_set_transform(size * 0.5, 0.0, Vector2(scale_f, scale_f))

	if icon_mode == "symbol":
		_draw_symbol(weapon_id)
	elif icon_mode == "stat":
		_draw_stat_icon(weapon_id)
	else:
		if weapon_id == "mine" or weapon_id == "teleport" or weapon_id == "airstrike" or weapon_id == "abilities":
			_draw_symbol(weapon_id)
		else:
			_draw_turret(weapon_id, tier)

	if is_locked:
		_draw_lock_badge()

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _tint(c: Color) -> Color:
	if not is_locked:
		return c
	var lum := c.r * 0.30 + c.g * 0.59 + c.b * 0.11
	return Color(lum * 0.65, lum * 0.66, lum * 0.64, c.a * 0.78)


# ==============================================================================
# 1. AUTHENTIC WEAPON & ABILITY SYMBOLS (Screenshot 1 left bar & Screenshot 2)
# ==============================================================================
func _draw_symbol(id: String) -> void:
	var ink := _tint(Color(0.10, 0.11, 0.10))
	match id:
		"mg":
			# 3 staggered horizontal rifle cartridges (matching Screenshot 1 & 2!)
			_draw_h_bullet(Vector2(-19.0, -14.0), 30.0, 7.2)
			_draw_h_bullet(Vector2(-10.0, 0.0), 30.0, 7.2)
			_draw_h_bullet(Vector2(-19.0, 14.0), 30.0, 7.2)
		"cannon":
			# Upright heavy artillery shell (matching Screenshot 1 & 2!)
			var brass := _tint(Color(0.76, 0.73, 0.56))
			var shell_tip := _tint(Color(0.58, 0.60, 0.56))
			var hi := _tint(Color(0.92, 0.90, 0.80))
			# Rim base
			draw_rect(Rect2(-10.5, 20.0, 21.0, 5.0), brass)
			draw_rect(Rect2(-10.5, 20.0, 21.0, 5.0), ink, false, 2.0)
			# Shell casing body
			draw_rect(Rect2(-9.0, -4.0, 18.0, 24.0), brass)
			draw_rect(Rect2(-5.5, -2.0, 4.0, 20.0), hi)
			draw_rect(Rect2(-9.0, -4.0, 18.0, 24.0), ink, false, 2.0)
			# Tapered warhead cone
			var cone := PackedVector2Array([
				Vector2(-9.0, -4.0),
				Vector2(-6.5, -17.0),
				Vector2(0.0, -25.0),
				Vector2(6.5, -17.0),
				Vector2(9.0, -4.0),
			])
			draw_colored_polygon(cone, shell_tip)
			var cone_out: PackedVector2Array = cone.duplicate()
			cone_out.append(cone[0])
			draw_polyline(cone_out, ink, 2.0)
			# Driving band
			draw_rect(Rect2(-9.0, -5.5, 18.0, 3.6), _tint(Color(0.84, 0.60, 0.24)))
			draw_rect(Rect2(-9.0, -5.5, 18.0, 3.6), ink, false, 1.4)
		"sniper":
			# Sniper optical crosshair reticle (matching Screenshot 1 & 2!)
			var lens := _tint(Color(0.68, 0.74, 0.76))
			draw_circle(Vector2.ZERO, 21.0, lens)
			draw_arc(Vector2.ZERO, 21.0, 0.0, TAU, 32, ink, 2.6)
			draw_arc(Vector2.ZERO, 14.0, 0.0, TAU, 24, _tint(Color(0.24, 0.28, 0.30, 0.55)), 1.2)
			draw_line(Vector2(-26.0, 0.0), Vector2(26.0, 0.0), ink, 2.2)
			draw_line(Vector2(0.0, -26.0), Vector2(0.0, 26.0), ink, 2.2)
			# Mil-dot ticks
			for d: float in [-11.0, 11.0]:
				draw_line(Vector2(d, -3.5), Vector2(d, 3.5), ink, 1.6)
				draw_line(Vector2(-3.5, d), Vector2(3.5, d), ink, 1.6)
			draw_circle(Vector2.ZERO, 3.2, _tint(Color(0.90, 0.22, 0.18)))
		"slow":
			# Tactical stopwatch / cryo-timer (matching Screenshot 1 & 2!)
			var rim := _tint(Color(0.66, 0.76, 0.80))
			var face := _tint(Color(0.92, 0.95, 0.94))
			# Top crown & side button
			draw_rect(Rect2(-6.5, -26.5, 13.0, 5.5), rim)
			draw_rect(Rect2(-6.5, -26.5, 13.0, 5.5), ink, false, 1.8)
			draw_rect(Rect2(-3.0, -21.5, 6.0, 5.0), rim)
			draw_line(Vector2(13.0, -14.0), Vector2(18.0, -19.0), ink, 4.0)
			# Watch body
			draw_circle(Vector2(0.0, 3.0), 20.5, rim)
			draw_arc(Vector2(0.0, 3.0), 20.5, 0.0, TAU, 28, ink, 2.4)
			draw_circle(Vector2(0.0, 3.0), 16.0, face)
			draw_arc(Vector2(0.0, 3.0), 16.0, 0.0, TAU, 24, ink, 1.4)
			# Clock ticks
			for i in range(4):
				var a := float(i) * PI * 0.5
				var p1 := Vector2(0.0, 3.0) + Vector2(cos(a), sin(a)) * 11.5
				var p2 := Vector2(0.0, 3.0) + Vector2(cos(a), sin(a)) * 15.0
				draw_line(p1, p2, ink, 1.8)
			# Hands
			draw_line(Vector2(0.0, 3.0), Vector2(0.0, -8.5), ink, 2.6)
			draw_line(Vector2(0.0, 3.0), Vector2(9.5, 3.0), _tint(Color(0.18, 0.58, 0.78)), 2.6)
			draw_circle(Vector2(0.0, 3.0), 2.8, ink)
		"radar":
			# Parabolic radar dish (matching Screenshot 1 & 2!)
			var dish_col := _tint(Color(0.84, 0.87, 0.80))
			var green_sig := _tint(Color(0.28, 0.72, 0.28))
			# Pedestal
			draw_colored_polygon(PackedVector2Array([
				Vector2(-12.0, 22.0), Vector2(-6.0, 10.0), Vector2(4.0, 10.0), Vector2(10.0, 22.0)
			]), _tint(Color(0.42, 0.46, 0.40)))
			draw_polyline(PackedVector2Array([
				Vector2(-12.0, 22.0), Vector2(-6.0, 10.0), Vector2(4.0, 10.0), Vector2(10.0, 22.0), Vector2(-12.0, 22.0)
			]), ink, 2.0)
			# Dish bowl (tilted toward upper-right)
			var pts := PackedVector2Array()
			for i in range(13):
				var t := float(i) / 12.0
				var ang := lerpf(1.75, 4.35, t)
				pts.append(Vector2(-3.0, -2.0) + Vector2(cos(ang) * 16.0, sin(ang) * 21.0))
			draw_colored_polygon(pts, dish_col)
			var out_pts: PackedVector2Array = pts.duplicate()
			out_pts.append(pts[0])
			draw_polyline(out_pts, ink, 2.2)
			# Receiver needle
			draw_line(Vector2(-7.0, -2.0), Vector2(11.0, -8.0), ink, 2.4)
			draw_circle(Vector2(11.0, -8.0), 3.2, green_sig)
			draw_arc(Vector2(11.0, -8.0), 3.2, 0.0, TAU, 10, ink, 1.4)
			# Signal waves
			draw_arc(Vector2(11.0, -8.0), 9.0, -0.75, 0.55, 10, green_sig, 2.2)
			draw_arc(Vector2(11.0, -8.0), 15.0, -0.75, 0.55, 10, green_sig, 2.0)
		"abilities":
			# Combined special-weapons emblem (mine + target rings, Screenshot 1 bottom tab!)
			var mine_c := _tint(Color(0.36, 0.38, 0.34))
			var red_c := _tint(Color(0.86, 0.30, 0.22))
			# Target rings bottom-right
			draw_circle(Vector2(6.0, 7.0), 16.0, _tint(Color(0.84, 0.84, 0.78)))
			draw_arc(Vector2(6.0, 7.0), 16.0, 0.0, TAU, 24, ink, 2.0)
			draw_arc(Vector2(6.0, 7.0), 10.5, 0.0, TAU, 20, red_c, 2.2)
			draw_circle(Vector2(6.0, 7.0), 4.5, red_c)
			# Spiked mine upper-left
			for i in range(6):
				var a := float(i) * TAU / 6.0
				var p1 := Vector2(-8.0, -7.0) + Vector2(cos(a), sin(a)) * 9.0
				var p2 := Vector2(-8.0, -7.0) + Vector2(cos(a), sin(a)) * 16.0
				draw_line(p1, p2, ink, 3.0)
			draw_circle(Vector2(-8.0, -7.0), 11.5, mine_c)
			draw_arc(Vector2(-8.0, -7.0), 11.5, 0.0, TAU, 18, ink, 2.0)
			draw_circle(Vector2(-8.0, -7.0), 4.0, red_c)
			# Diagonal tactical slash
			draw_line(Vector2(-20.0, 18.0), Vector2(20.0, -20.0), ink, 2.4)
		"mine":
			# Anti-tank mine with prongs & glowing red pressure cap
			var body_c := _tint(Color(0.34, 0.38, 0.32))
			var cap_c := _tint(Color(0.92, 0.28, 0.20))
			for i in range(8):
				var a := float(i) * TAU / 8.0
				var p1 := Vector2(cos(a), sin(a)) * 13.0
				var p2 := Vector2(cos(a), sin(a)) * 23.0
				draw_line(p1, p2, ink, 4.0)
				draw_circle(p2, 2.6, _tint(Color(0.56, 0.58, 0.54)))
			draw_circle(Vector2.ZERO, 16.5, body_c)
			draw_arc(Vector2.ZERO, 16.5, 0.0, TAU, 24, ink, 2.4)
			draw_arc(Vector2.ZERO, 11.0, 0.0, TAU, 20, _tint(Color(0.54, 0.58, 0.50)), 1.6)
			draw_circle(Vector2.ZERO, 6.2, cap_c)
			draw_arc(Vector2.ZERO, 6.2, 0.0, TAU, 14, ink, 1.8)
			draw_circle(Vector2(-1.8, -1.8), 1.8, _tint(Color(1.0, 0.78, 0.65)))
		"teleport":
			# Chrono-Teleport cyan swirling vortex
			var cy := _tint(Color(0.28, 0.78, 0.96))
			var cy_dark := _tint(Color(0.14, 0.42, 0.56))
			draw_circle(Vector2.ZERO, 21.0, _tint(Color(0.12, 0.26, 0.34, 0.85)))
			draw_arc(Vector2.ZERO, 21.0, 0.0, TAU, 28, cy, 2.8)
			draw_arc(Vector2.ZERO, 14.5, 0.4, 2.7, 16, cy, 3.2)
			draw_arc(Vector2.ZERO, 14.5, 3.55, 5.85, 16, cy, 3.2)
			# Rewind arrow tips
			draw_colored_polygon(PackedVector2Array([Vector2(-15.5, 2.0), Vector2(-10.0, -5.0), Vector2(-18.5, -6.5)]), cy)
			draw_colored_polygon(PackedVector2Array([Vector2(15.5, -2.0), Vector2(10.0, 5.0), Vector2(18.5, 6.5)]), cy)
			draw_circle(Vector2.ZERO, 8.0, cy_dark)
			draw_circle(Vector2.ZERO, 4.5, _tint(Color(0.86, 0.98, 1.0)))
		"airstrike":
			# WWII bomber over red target reticle
			var red_c := _tint(Color(0.92, 0.32, 0.20))
			var plane_c := _tint(Color(0.32, 0.36, 0.30))
			# Target reticle behind
			draw_arc(Vector2(4.0, 5.0), 17.5, 0.0, TAU, 24, red_c, 2.0)
			draw_arc(Vector2(4.0, 5.0), 9.5, 0.0, TAU, 18, red_c, 1.6)
			draw_line(Vector2(-16.0, 5.0), Vector2(24.0, 5.0), red_c, 1.6)
			draw_line(Vector2(4.0, -15.0), Vector2(4.0, 25.0), red_c, 1.6)
			# Bomber silhouette angled upper-right
			draw_set_transform(size * 0.5, -0.55, Vector2(minf(size.x, size.y) / 64.0, minf(size.x, size.y) / 64.0))
			# Wings
			draw_colored_polygon(PackedVector2Array([
				Vector2(-5.0, -23.0), Vector2(4.0, -22.0), Vector2(6.0, 22.0), Vector2(-5.0, 23.0)
			]), plane_c)
			# Twin engines
			draw_rect(Rect2(2.0, -13.0, 8.0, 5.0), ink)
			draw_rect(Rect2(2.0, 8.0, 8.0, 5.0), ink)
			# Fuselage
			draw_colored_polygon(PackedVector2Array([
				Vector2(-21.0, -2.5), Vector2(16.0, -4.0), Vector2(23.0, 0.0), Vector2(16.0, 4.0), Vector2(-21.0, 2.5)
			]), _tint(Color(0.42, 0.47, 0.38)))
			# Tailplane
			draw_rect(Rect2(-22.0, -9.5, 6.0, 19.0), plane_c)
			# Cockpit glass
			draw_rect(Rect2(8.0, -2.2, 6.5, 4.4), _tint(Color(0.76, 0.90, 0.96)))
			# Restore unrotated scale transform
			var sf := minf(size.x, size.y) / 64.0
			draw_set_transform(size * 0.5, 0.0, Vector2(sf, sf))


func _draw_h_bullet(pos: Vector2, length: float, thickness: float) -> void:
	var ink := _tint(Color(0.10, 0.11, 0.10))
	var case_col := _tint(Color(0.76, 0.75, 0.66))
	var tip_col := _tint(Color(0.62, 0.54, 0.36))
	var body_len := length * 0.68
	var half_t := thickness * 0.5
	draw_rect(Rect2(pos.x, pos.y - half_t, body_len, thickness), case_col)
	draw_rect(Rect2(pos.x, pos.y - half_t, body_len, thickness), ink, false, 1.6)
	var tip := PackedVector2Array([
		Vector2(pos.x + body_len, pos.y - half_t),
		Vector2(pos.x + length, pos.y),
		Vector2(pos.x + body_len, pos.y + half_t),
	])
	draw_colored_polygon(tip, tip_col)
	var tip_out: PackedVector2Array = tip.duplicate()
	tip_out.append(tip[0])
	draw_polyline(tip_out, ink, 1.6)


# ==============================================================================
# 2. TOP-DOWN WWII TURRET ILLUSTRATIONS (Tiers 1, 2, 3 — Screenshot 1 top row!)
# ==============================================================================
func _draw_turret(id: String, lvl: int) -> void:
	var ink := _tint(Color(0.10, 0.11, 0.10))
	var olive := _tint(Color(0.38, 0.48, 0.34))
	var olive_dark := _tint(Color(0.24, 0.32, 0.22))
	var olive_hi := _tint(Color(0.54, 0.64, 0.48))
	var steel := _tint(Color(0.34, 0.37, 0.35))
	var steel_hi := _tint(Color(0.54, 0.58, 0.54))
	var gold := _tint(Color(0.92, 0.76, 0.30))

	# Subtle shadow & bunker octagonal base pad
	draw_circle(Vector2(2.0, 3.0), 22.0, Color(0.02, 0.03, 0.02, 0.30))
	var pad_pts := _octagon(20.0 if lvl == 1 else (21.5 if lvl == 2 else 23.0))
	draw_colored_polygon(pad_pts, _tint(Color(0.34, 0.36, 0.33)))
	var pad_out: PackedVector2Array = pad_pts.duplicate()
	pad_out.append(pad_pts[0])
	draw_polyline(pad_out, ink, 1.8)

	if lvl >= 3:
		for i in range(4):
			var a := float(i) * PI * 0.5 + PI * 0.25
			var rp := Vector2(cos(a), sin(a)) * 17.5
			draw_circle(rp, 3.0, gold)
			draw_arc(rp, 3.0, 0.0, TAU, 8, ink, 1.1)

	match id:
		"mg":
			var accent := _tint(Color(0.84, 0.72, 0.32))
			if lvl == 1:
				# Classic MG T1 with angled wing gun-shield + single barrel pointing UP (Screenshot 1 col 1!)
				draw_rect(Rect2(-2.6, -26.0, 5.2, 20.0), steel)
				draw_rect(Rect2(-2.6, -26.0, 5.2, 20.0), ink, false, 1.8)
				draw_colored_polygon(PackedVector2Array([
					Vector2(-18.0, -2.0), Vector2(-8.0, -8.0), Vector2(8.0, -8.0), Vector2(18.0, -2.0),
					Vector2(16.0, 4.0), Vector2(7.0, 1.0), Vector2(-7.0, 1.0), Vector2(-16.0, 4.0)
				]), olive)
				draw_polyline(PackedVector2Array([
					Vector2(-18.0, -2.0), Vector2(-8.0, -8.0), Vector2(8.0, -8.0), Vector2(18.0, -2.0),
					Vector2(16.0, 4.0), Vector2(7.0, 1.0), Vector2(-7.0, 1.0), Vector2(-16.0, 4.0), Vector2(-18.0, -2.0)
				]), ink, 1.8)
				draw_circle(Vector2(0.0, 4.0), 9.0, olive_dark)
				draw_arc(Vector2(0.0, 4.0), 9.0, 0.0, TAU, 16, ink, 1.8)
				draw_circle(Vector2(0.0, 4.0), 4.0, accent)
			elif lvl == 2:
				# Armored hex MG T2 turret with reinforced cooling jacket (Screenshot 1 col 2!)
				draw_rect(Rect2(-3.0, -27.0, 6.0, 18.0), steel)
				draw_rect(Rect2(-4.8, -21.0, 9.6, 8.0), steel_hi)
				draw_rect(Rect2(-3.0, -27.0, 6.0, 18.0), ink, false, 1.8)
				var hex := PackedVector2Array([
					Vector2(-9.0, -10.0), Vector2(9.0, -10.0), Vector2(14.5, 1.0),
					Vector2(10.0, 14.0), Vector2(-10.0, 14.0), Vector2(-14.5, 1.0)
				])
				draw_colored_polygon(hex, olive)
				var hex_o: PackedVector2Array = hex.duplicate()
				hex_o.append(hex[0])
				draw_polyline(hex_o, ink, 2.0)
				draw_rect(Rect2(-7.0, 4.0, 14.0, 6.0), accent.darkened(0.2))
				draw_circle(Vector2(0.0, -1.0), 5.0, olive_hi)
				draw_arc(Vector2(0.0, -1.0), 5.0, 0.0, TAU, 14, ink, 1.4)
			else:
				# Heavy Twin-Barrel Fortress MG T3 (Screenshot 1 col 3!)
				draw_rect(Rect2(-12.0, -27.0, 5.2, 20.0), steel)
				draw_rect(Rect2(6.8, -27.0, 5.2, 20.0), steel)
				draw_rect(Rect2(-13.2, -21.0, 7.6, 8.0), steel_hi)
				draw_rect(Rect2(5.6, -21.0, 7.6, 8.0), steel_hi)
				draw_rect(Rect2(-12.0, -27.0, 5.2, 20.0), ink, false, 1.6)
				draw_rect(Rect2(6.8, -27.0, 5.2, 20.0), ink, false, 1.6)
				var hull := PackedVector2Array([
					Vector2(-15.0, -9.0), Vector2(15.0, -9.0), Vector2(17.5, 4.0),
					Vector2(10.0, 16.0), Vector2(-10.0, 16.0), Vector2(-17.5, 4.0)
				])
				draw_colored_polygon(hull, olive)
				var hull_o: PackedVector2Array = hull.duplicate()
				hull_o.append(hull[0])
				draw_polyline(hull_o, ink, 2.0)
				draw_line(Vector2(0.0, -9.0), Vector2(0.0, 16.0), ink, 1.6)
				draw_rect(Rect2(-9.0, 5.0, 18.0, 6.5), accent)
				draw_rect(Rect2(-9.0, 5.0, 18.0, 6.5), ink, false, 1.4)

		"cannon":
			var accent := _tint(Color(0.90, 0.50, 0.24))
			if lvl >= 3:
				# Twin heavy artillery barrels
				draw_rect(Rect2(-10.5, -28.0, 6.8, 22.0), steel)
				draw_rect(Rect2(3.7, -28.0, 6.8, 22.0), steel)
				draw_rect(Rect2(-11.8, -29.0, 9.4, 5.0), steel_hi)
				draw_rect(Rect2(2.4, -29.0, 9.4, 5.0), steel_hi)
				draw_rect(Rect2(-10.5, -28.0, 6.8, 22.0), ink, false, 1.6)
				draw_rect(Rect2(3.7, -28.0, 6.8, 22.0), ink, false, 1.6)
			else:
				var bw := 8.4 if lvl == 1 else 10.0
				draw_rect(Rect2(-bw * 0.5, -28.0, bw, 22.0), steel)
				draw_rect(Rect2(-bw * 0.65, -29.0, bw * 1.3, 5.5), steel_hi)
				draw_rect(Rect2(-bw * 0.5, -28.0, bw, 22.0), ink, false, 1.8)
				if lvl == 2:
					draw_rect(Rect2(-6.5, -18.0, 13.0, 6.0), olive_hi)
			var tw := 24.0 if lvl == 1 else (27.0 if lvl == 2 else 30.0)
			var th := 22.0 if lvl == 1 else 25.0
			draw_rect(Rect2(-tw * 0.5, -8.0, tw, th), olive)
			draw_rect(Rect2(-tw * 0.5, -8.0, tw, th), ink, false, 2.0)
			draw_rect(Rect2(-tw * 0.35, 6.0, tw * 0.70, 6.0), accent)
			draw_rect(Rect2(-tw * 0.35, 6.0, tw * 0.70, 6.0), ink, false, 1.4)
			draw_circle(Vector2(0.0, -1.0), 5.6, olive_hi)
			draw_arc(Vector2(0.0, -1.0), 5.6, 0.0, TAU, 14, ink, 1.6)

		"sniper":
			var accent := _tint(Color(0.56, 0.78, 0.94))
			var blen := 27.0 + float(lvl) * 1.5
			# Long precision PaK barrel
			draw_rect(Rect2(-2.6, -blen, 5.2, blen - 2.0), steel)
			draw_rect(Rect2(-5.2, -blen - 1.0, 10.4, 5.2), steel_hi)
			draw_rect(Rect2(-2.6, -blen, 5.2, blen - 2.0), ink, false, 1.6)
			if lvl >= 2:
				# Laser sight optic rail
				draw_line(Vector2(6.5, -20.0), Vector2(6.5, -4.0), accent, 2.4)
				draw_circle(Vector2(6.5, -20.0), 2.4, _tint(Color(0.96, 0.24, 0.20)))
			if lvl >= 3:
				draw_line(Vector2(-6.5, -20.0), Vector2(-6.5, -4.0), gold, 2.4)
			# Angled PaK armor shield
			var shield := PackedVector2Array([
				Vector2(-15.5, -5.0), Vector2(-10.5, -10.5), Vector2(10.5, -10.5), Vector2(15.5, -5.0),
				Vector2(13.0, 1.0), Vector2(-13.0, 1.0)
			])
			draw_colored_polygon(shield, _tint(Color(0.32, 0.38, 0.40)))
			var shield_o: PackedVector2Array = shield.duplicate()
			shield_o.append(shield[0])
			draw_polyline(shield_o, ink, 1.8)
			# Breech housing
			draw_circle(Vector2(0.0, 5.0), 10.5, _tint(Color(0.28, 0.34, 0.38)))
			draw_arc(Vector2(0.0, 5.0), 10.5, 0.0, TAU, 16, ink, 1.8)
			draw_circle(Vector2(0.0, 5.0), 4.8, accent)

		"slow":
			var cy := _tint(Color(0.32, 0.84, 0.96))
			var base_s := _tint(Color(0.26, 0.34, 0.38))
			draw_circle(Vector2.ZERO, 15.0, base_s)
			draw_arc(Vector2.ZERO, 15.0, 0.0, TAU, 20, ink, 2.0)
			# Radiating emitter fins (1, 2, or 3 based on tier!)
			var fin_cnt := lvl + 1
			for i in range(fin_cnt):
				var a := -PI * 0.5 + float(i) * TAU / float(fin_cnt)
				var p1 := Vector2(cos(a), sin(a)) * 8.0
				var p2 := Vector2(cos(a), sin(a)) * 21.0
				draw_line(p1, p2, steel_hi, 4.2)
				draw_circle(p2, 3.4, cy)
				draw_arc(p2, 3.4, 0.0, TAU, 10, ink, 1.4)
			# Glowing cryo core
			draw_circle(Vector2.ZERO, 9.2, cy)
			draw_arc(Vector2.ZERO, 9.2, 0.0, TAU, 18, ink, 1.8)
			draw_circle(Vector2.ZERO, 4.2, _tint(Color(0.86, 0.98, 1.0)))

		"radar":
			var gr := _tint(Color(0.46, 0.88, 0.38))
			draw_circle(Vector2.ZERO, 13.5, olive_dark)
			draw_arc(Vector2.ZERO, 13.5, 0.0, TAU, 18, ink, 1.8)
			# Sweep cone pointing up
			draw_colored_polygon(PackedVector2Array([
				Vector2.ZERO, Vector2(-13.0, -25.0), Vector2(13.0, -25.0)
			]), Color(gr.r, gr.g, gr.b, 0.24))
			# Parabolic dish (wider at higher tiers!)
			var dr := 14.0 + float(lvl) * 2.0
			draw_arc(Vector2(0.0, 4.0), dr, -2.55, -0.59, 16, _tint(Color(0.86, 0.90, 0.82)), 4.4)
			draw_arc(Vector2(0.0, 4.0), dr, -2.55, -0.59, 16, ink, 1.4)
			if lvl >= 2:
				draw_line(Vector2(-8.0, -4.0), Vector2(0.0, -18.0), ink, 1.8)
				draw_line(Vector2(8.0, -4.0), Vector2(0.0, -18.0), ink, 1.8)
			draw_line(Vector2(0.0, 2.0), Vector2(0.0, -18.0), gr, 2.4)
			draw_circle(Vector2(0.0, -18.0), 3.6, gr)
			draw_arc(Vector2(0.0, -18.0), 3.6, 0.0, TAU, 10, ink, 1.4)
			if lvl >= 3:
				draw_arc(Vector2(0.0, -18.0), 8.0, -2.4, -0.75, 12, gr, 2.0)


# ==============================================================================
# 3. HANGAR STAT UPGRADE ICONS (Screenshot 1 Rows 2, 3, 4!)
# ==============================================================================
func _draw_stat_icon(stat_key: String) -> void:
	var ink := _tint(Color(0.10, 0.11, 0.10))
	match stat_key:
		"damage":
			# Flaming exploding bullet (Screenshot 1 Row 2!)
			var flame_out := PackedVector2Array([
				Vector2(0.0, -24.0), Vector2(7.0, -13.0), Vector2(18.0, -17.0),
				Vector2(13.0, -4.0), Vector2(21.0, 6.0), Vector2(11.0, 11.0),
				Vector2(14.0, 20.0), Vector2(0.0, 15.0), Vector2(-14.0, 20.0),
				Vector2(-11.0, 11.0), Vector2(-21.0, 6.0), Vector2(-13.0, -4.0),
				Vector2(-18.0, -17.0), Vector2(-7.0, -13.0)
			])
			draw_colored_polygon(flame_out, _tint(Color(0.92, 0.30, 0.14)))
			var flame_in := PackedVector2Array([
				Vector2(0.0, -16.0), Vector2(5.0, -7.0), Vector2(12.0, -9.0),
				Vector2(9.0, 2.0), Vector2(12.0, 11.0), Vector2(0.0, 10.0),
				Vector2(-12.0, 11.0), Vector2(-9.0, 2.0), Vector2(-12.0, -9.0),
				Vector2(-5.0, -7.0)
			])
			draw_colored_polygon(flame_in, _tint(Color(0.98, 0.80, 0.24)))
			# Upright bullet in center
			draw_rect(Rect2(-5.0, -4.0, 10.0, 20.0), _tint(Color(0.84, 0.82, 0.72)))
			draw_rect(Rect2(-5.0, -4.0, 10.0, 20.0), ink, false, 1.8)
			var btip := PackedVector2Array([Vector2(-5.0, -4.0), Vector2(0.0, -15.0), Vector2(5.0, -4.0)])
			draw_colored_polygon(btip, _tint(Color(0.66, 0.56, 0.38)))
			var btip_o: PackedVector2Array = btip.duplicate()
			btip_o.append(btip[0])
			draw_polyline(btip_o, ink, 1.8)

		"range":
			# Flanged horizontal steel gun-barrel / range tube (Screenshot 1 Row 3!)
			var metal := _tint(Color(0.76, 0.78, 0.74))
			var metal_hi := _tint(Color(0.92, 0.93, 0.89))
			var metal_dark := _tint(Color(0.52, 0.54, 0.50))
			# Main barrel tube
			draw_rect(Rect2(-20.0, -7.0, 40.0, 14.0), metal)
			draw_rect(Rect2(-20.0, -5.0, 40.0, 4.0), metal_hi)
			draw_rect(Rect2(-20.0, 3.0, 40.0, 4.0), metal_dark)
			draw_rect(Rect2(-20.0, -7.0, 40.0, 14.0), ink, false, 2.0)
			# Left & right muzzle flanges
			draw_rect(Rect2(-24.0, -11.0, 8.0, 22.0), metal)
			draw_rect(Rect2(-24.0, -11.0, 8.0, 22.0), ink, false, 2.0)
			draw_rect(Rect2(16.0, -10.0, 8.0, 20.0), metal)
			draw_rect(Rect2(16.0, -10.0, 8.0, 20.0), ink, false, 2.0)

		"fire_rate":
			# 3 upright rifle cartridges side-by-side (Screenshot 1 Row 4!)
			for dx: float in [-13.0, 0.0, 13.0]:
				draw_rect(Rect2(dx - 4.2, -5.0, 8.4, 22.0), _tint(Color(0.80, 0.78, 0.68)))
				draw_rect(Rect2(dx - 4.2, -5.0, 8.4, 22.0), ink, false, 1.7)
				var tip := PackedVector2Array([
					Vector2(dx - 4.2, -5.0), Vector2(dx, -17.0), Vector2(dx + 4.2, -5.0)
				])
				draw_colored_polygon(tip, _tint(Color(0.64, 0.54, 0.36)))
				var tip_o: PackedVector2Array = tip.duplicate()
				tip_o.append(tip[0])
				draw_polyline(tip_o, ink, 1.7)


func _draw_lock_badge() -> void:
	var p := Vector2(18.0, 18.0)
	draw_circle(p, 10.5, Color(0.12, 0.13, 0.12, 0.92))
	draw_arc(p, 10.5, 0.0, TAU, 16, Color(0.76, 0.62, 0.28), 1.6)
	draw_rect(Rect2(p.x - 4.8, p.y - 0.5, 9.6, 6.8), Color(0.84, 0.70, 0.32))
	draw_arc(p + Vector2(0.0, -1.0), 3.4, PI, TAU, 10, Color(0.84, 0.70, 0.32), 2.0)


func _octagon(radius: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(8):
		var a := float(i) * TAU / 8.0 + PI / 8.0
		pts.append(Vector2(cos(a), sin(a)) * radius)
	return pts
