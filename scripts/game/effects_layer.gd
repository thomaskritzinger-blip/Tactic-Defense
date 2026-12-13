extends Node2D

const VisualAssets = preload("res://scripts/game/visual_assets.gd")

signal camera_shake_requested(intensity: float, duration: float)

var _decals: Array = []       # {pos, radius, kind, angle, time, duration}
var _wrecks: Array = []       # {pos, angle, scale, time, duration}
var _smokes: Array = []       # {pos, vel, size, time, duration, color}
var _explosions: Array = []   # {pos, max_radius, time, duration, is_big, sparks}
var _rings: Array = []        # {pos, max_radius, time, duration, color, width}
var _beams: Array = []        # {from, to, time, duration, color, width}
var _arcs: Array = []         # {points, time, duration, color}
var _debris: Array = []       # {pos, vel, size, color, time, duration}
var _texts: Array = []        # {pos, text, color, time, duration}
var _bombers: Array = []      # {start, end, dir, time, duration, target, radius, bombs_total, bombs_dropped, per_bomb_damage}

var _font: Font


func _ready() -> void:
	VisualAssets.ensure_loaded()
	_font = ThemeDB.fallback_font


func clear_all() -> void:
	_decals.clear()
	_wrecks.clear()
	_smokes.clear()
	_explosions.clear()
	_rings.clear()
	_beams.clear()
	_arcs.clear()
	_debris.clear()
	_texts.clear()
	_bombers.clear()
	queue_redraw()


func add_crater(pos: Vector2, radius: float = 22.0, kind: String = "crater", duration: float = 4.5) -> void:
	# Avoid stacking dark scorch marks on top of each other on the road
	if kind == "crater":
		for i in range(_decals.size() - 1, -1, -1):
			var existing: Dictionary = _decals[i]
			if str(existing["kind"]) == "crater":
				var ep: Vector2 = existing["pos"]
				if ep.distance_to(pos) < 16.0:
					existing["time"] = 0.0
					existing["radius"] = maxf(float(existing["radius"]), radius)
					existing["duration"] = maxf(float(existing["duration"]), duration)
					queue_redraw()
					return
	_decals.append({
		"pos": pos,
		"radius": radius,
		"kind": kind,
		"angle": randf() * TAU,
		"time": 0.0,
		"duration": duration,
	})
	if _decals.size() > 28:
		_decals.pop_front()
	queue_redraw()


func spawn_wreck(pos: Vector2, angle: float, scale_f: float = 1.0) -> void:
	_wrecks.append({
		"pos": pos,
		"angle": angle,
		"scale": scale_f,
		"time": 0.0,
		"duration": 2.4,
	})
	if _wrecks.size() > 16:
		_wrecks.pop_front()
	queue_redraw()


func spawn_smoke(pos: Vector2, size_f: float = 12.0, col: Color = Color(0.24, 0.24, 0.22, 0.55), duration: float = 0.75) -> void:
	_smokes.append({
		"pos": pos,
		"vel": Vector2(randf_range(-10.0, 14.0), randf_range(-24.0, -10.0)),
		"size": size_f,
		"time": 0.0,
		"duration": duration,
		"color": col,
	})
	if _smokes.size() > 120:
		_smokes.pop_front()
	queue_redraw()


func spawn_hit_spark(pos: Vector2, col: Color = Color(1.0, 0.86, 0.42)) -> void:
	for i in range(4):
		var a := randf() * TAU
		var spd := randf_range(35.0, 85.0)
		_debris.append({
			"pos": pos,
			"vel": Vector2(cos(a), sin(a)) * spd,
			"size": 2.2,
			"color": col,
			"time": 0.0,
			"duration": 0.18,
		})
	queue_redraw()


func spawn_debris(pos: Vector2, count: int = 8, col: Color = Color(0.45, 0.40, 0.32)) -> void:
	for i in range(count):
		var a := randf() * TAU
		var spd := randf_range(40.0, 120.0)
		_debris.append({
			"pos": pos,
			"vel": Vector2(cos(a), sin(a)) * spd,
			"size": randf_range(2.5, 4.8),
			"color": col,
			"time": 0.0,
			"duration": randf_range(0.28, 0.48),
		})
	queue_redraw()


func spawn_electric_arc(from_pos: Vector2, to_pos: Vector2, col: Color = Color(0.45, 0.88, 1.0, 0.92)) -> void:
	var pts := PackedVector2Array()
	pts.append(from_pos)
	var dir := to_pos - from_pos
	var perp := Vector2(-dir.y, dir.x).normalized()
	var segs := 5
	for i in range(1, segs):
		var t := float(i) / float(segs)
		var jitter := randf_range(-9.0, 9.0)
		pts.append(from_pos.lerp(to_pos, t) + perp * jitter)
	pts.append(to_pos)
	_arcs.append({
		"points": pts,
		"time": 0.0,
		"duration": 0.22,
		"color": col,
	})
	queue_redraw()


func spawn_explosion(pos: Vector2, radius: float = 42.0, is_big: bool = false) -> void:
	_explosions.append({
		"pos": pos,
		"max_radius": radius,
		"time": 0.0,
		"duration": 0.58 if is_big else 0.36,
		"is_big": is_big,
		"sparks": _make_sparks(12 if is_big else 6, radius * 1.2),
	})
	var smoke_cnt := 3 if is_big else 2
	for i in range(smoke_cnt):
		var off := Vector2(randf_range(-radius * 0.25, radius * 0.25), randf_range(-radius * 0.25, radius * 0.25))
		spawn_smoke(pos + off, radius * (0.58 if is_big else 0.48), Color(0.24, 0.24, 0.22, 0.48), 0.80 if is_big else 0.52)
	if is_big:
		add_crater(pos, radius * 0.42, "crater", 4.2)
		camera_shake_requested.emit(6.5, 0.28)
	queue_redraw()


func spawn_ring(pos: Vector2, max_radius: float, color: Color, duration: float = 0.38, width: float = 3.0) -> void:
	_rings.append({
		"pos": pos,
		"max_radius": max_radius,
		"time": 0.0,
		"duration": duration,
		"color": color,
		"width": width,
	})
	queue_redraw()


func spawn_beam(from_pos: Vector2, to_pos: Vector2, color: Color, duration: float = 0.16, width: float = 2.8) -> void:
	_beams.append({
		"from": from_pos,
		"to": to_pos,
		"time": 0.0,
		"duration": duration,
		"color": color,
		"width": width,
	})
	queue_redraw()


func spawn_floating_text(pos: Vector2, text: String, color: Color = Color(0.95, 0.85, 0.45)) -> void:
	_texts.append({
		"pos": pos,
		"text": text,
		"color": color,
		"time": 0.0,
		"duration": 1.15,
	})
	queue_redraw()


func spawn_airstrike(target_pos: Vector2, radius: float, total_damage: float, bomb_count: int) -> void:
	var dir := Vector2(1.0, -0.35).normalized()
	_bombers.append({
		"start": target_pos - dir * 580.0,
		"end": target_pos + dir * 580.0,
		"dir": dir,
		"time": 0.0,
		"duration": 1.55,
		"target": target_pos,
		"radius": radius,
		"bombs_total": bomb_count,
		"bombs_dropped": 0,
		"per_bomb_damage": total_damage / float(maxi(1, bomb_count)),
	})
	AudioManager.play_sfx("airstrike_whistle", 0.9, 0.04)
	queue_redraw()


func _make_sparks(count: int, dist: float) -> Array:
	var out: Array = []
	for i in range(count):
		var a := randf() * TAU
		var d := randf_range(dist * 0.45, dist)
		out.append(Vector2(cos(a), sin(a)) * d)
	return out


func step(sim_delta: float, on_airstrike_bomb: Callable) -> void:
	var dirty := false

	for i in range(_decals.size() - 1, -1, -1):
		var d: Dictionary = _decals[i]
		d["time"] = float(d["time"]) + sim_delta
		dirty = true
		if float(d["time"]) >= float(d["duration"]):
			_decals.remove_at(i)

	for i in range(_wrecks.size() - 1, -1, -1):
		var w: Dictionary = _wrecks[i]
		w["time"] = float(w["time"]) + sim_delta
		dirty = true
		if float(w["time"]) < 1.15 and randf() < sim_delta * 3.8:
			var wp: Vector2 = w["pos"]
			spawn_smoke(wp + Vector2(randf_range(-5, 5), randf_range(-5, 5)), 10.0, Color(0.24, 0.23, 0.22, 0.42), 0.62)
		if float(w["time"]) >= float(w["duration"]):
			_wrecks.remove_at(i)

	for i in range(_smokes.size() - 1, -1, -1):
		var sm: Dictionary = _smokes[i]
		sm["time"] = float(sm["time"]) + sim_delta
		var sp: Vector2 = sm["pos"]
		var sv: Vector2 = sm["vel"]
		sm["pos"] = sp + sv * sim_delta
		dirty = true
		if float(sm["time"]) >= float(sm["duration"]):
			_smokes.remove_at(i)

	for i in range(_debris.size() - 1, -1, -1):
		var db: Dictionary = _debris[i]
		db["time"] = float(db["time"]) + sim_delta
		var dp: Vector2 = db["pos"]
		var dv: Vector2 = db["vel"]
		db["pos"] = dp + dv * sim_delta
		db["vel"] = dv * maxf(0.0, 1.0 - sim_delta * 4.5)
		dirty = true
		if float(db["time"]) >= float(db["duration"]):
			_debris.remove_at(i)

	for i in range(_explosions.size() - 1, -1, -1):
		_explosions[i]["time"] = float(_explosions[i]["time"]) + sim_delta
		dirty = true
		if float(_explosions[i]["time"]) >= float(_explosions[i]["duration"]):
			_explosions.remove_at(i)

	for i in range(_rings.size() - 1, -1, -1):
		_rings[i]["time"] = float(_rings[i]["time"]) + sim_delta
		dirty = true
		if float(_rings[i]["time"]) >= float(_rings[i]["duration"]):
			_rings.remove_at(i)

	for i in range(_beams.size() - 1, -1, -1):
		_beams[i]["time"] = float(_beams[i]["time"]) + sim_delta
		dirty = true
		if float(_beams[i]["time"]) >= float(_beams[i]["duration"]):
			_beams.remove_at(i)

	for i in range(_arcs.size() - 1, -1, -1):
		_arcs[i]["time"] = float(_arcs[i]["time"]) + sim_delta
		dirty = true
		if float(_arcs[i]["time"]) >= float(_arcs[i]["duration"]):
			_arcs.remove_at(i)

	for i in range(_texts.size() - 1, -1, -1):
		_texts[i]["time"] = float(_texts[i]["time"]) + sim_delta
		var t_pos: Vector2 = _texts[i]["pos"]
		t_pos.y -= 28.0 * sim_delta
		_texts[i]["pos"] = t_pos
		dirty = true
		if float(_texts[i]["time"]) >= float(_texts[i]["duration"]):
			_texts.remove_at(i)

	for i in range(_bombers.size() - 1, -1, -1):
		var b: Dictionary = _bombers[i]
		b["time"] = float(b["time"]) + sim_delta
		dirty = true
		var frac := float(b["time"]) / float(b["duration"])
		var total: int = int(b["bombs_total"])
		var dropped: int = int(b["bombs_dropped"])
		if dropped < total:
			var trigger_frac: float = 0.28 + (float(dropped) / float(maxi(1, total - 1))) * 0.42 if total > 1 else 0.50
			if frac >= trigger_frac:
				b["bombs_dropped"] = dropped + 1
				var angle := randf() * TAU
				var dist: float = randf_range(0.0, float(b["radius"]) * 0.65)
				var target_center: Vector2 = b["target"]
				var impact_pos: Vector2 = target_center + Vector2(cos(angle), sin(angle)) * dist
				spawn_explosion(impact_pos, 60.0, true)
				AudioManager.play_sfx("explosion_big", 0.85, 0.1)
				if on_airstrike_bomb.is_valid():
					on_airstrike_bomb.call(impact_pos, float(b["radius"]) * 0.68, float(b["per_bomb_damage"]))
		if float(b["time"]) >= float(b["duration"]):
			_bombers.remove_at(i)

	if dirty:
		queue_redraw()


func _draw() -> void:
	# 1. Fading craters / rubble decals (never permanently blacken the road!)
	for d_val in _decals:
		var d: Dictionary = d_val
		var pos: Vector2 = d["pos"]
		var r: float = float(d["radius"])
		var t := clampf(float(d["time"]) / maxf(0.1, float(d["duration"])), 0.0, 1.0)
		var fade := 1.0 - pow(t, 1.8)
		if str(d["kind"]) == "rubble":
			draw_circle(pos, r * 0.92, Color(0.22, 0.21, 0.19, 0.36 * fade))
			for j in range(6):
				var a: float = float(d["angle"]) + float(j) * 1.05
				var p: Vector2 = pos + Vector2(cos(a), sin(a)) * (r * 0.48)
				draw_rect(Rect2(p - Vector2(3, 2), Vector2(6, 4)), Color(0.34, 0.33, 0.30, 0.50 * fade))
		else:
			draw_circle(pos, r, Color(0.14, 0.13, 0.12, 0.28 * fade))
			draw_circle(pos, r * 0.58, Color(0.09, 0.09, 0.08, 0.32 * fade))
			draw_arc(pos, r * 0.95, 0.0, TAU, 16, Color(0.30, 0.27, 0.23, 0.22 * fade), 1.3)

	# 2. Smoldering fading vehicle/tank wrecks
	for w_val in _wrecks:
		var w: Dictionary = w_val
		var t := clampf(float(w["time"]) / float(w["duration"]), 0.0, 1.0)
		var alpha := 1.0 - pow(t, 2.2)
		var pos: Vector2 = w["pos"]
		var sc: float = float(w["scale"])
		draw_set_transform(pos, float(w["angle"]), Vector2(sc, sc))
		draw_rect(Rect2(-14, -9, 28, 18), Color(0.12, 0.12, 0.11, alpha * 0.85))
		draw_rect(Rect2(-14, -9, 28, 18), Color(0.05, 0.05, 0.05, alpha * 0.9), false, 1.5)
		draw_circle(Vector2(-2, 0), 5.5, Color(0.08, 0.08, 0.08, alpha * 0.9))
		if t < 0.55 and VisualAssets.soft_glow != null:
			var ember := (1.0 - t / 0.55) * 0.65
			draw_texture_rect(VisualAssets.soft_glow, Rect2(-12, -12, 24, 24), false, Color(1.0, 0.42, 0.10, ember))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 3. Smoke puffs
	if VisualAssets.smoke_puff != null:
		for sm_val in _smokes:
			var sm: Dictionary = sm_val
			var t := clampf(float(sm["time"]) / float(sm["duration"]), 0.0, 1.0)
			var pos: Vector2 = sm["pos"]
			var sz := float(sm["size"]) * (0.7 + t * 1.15)
			var col: Color = sm["color"]
			col.a *= (1.0 - t)
			draw_texture_rect(VisualAssets.smoke_puff, Rect2(pos - Vector2(sz, sz), Vector2(sz * 2.0, sz * 2.0)), false, col)

	# 4. Expanding shockwave / radar rings
	for ring_val in _rings:
		var ring: Dictionary = ring_val
		var t := clampf(float(ring["time"]) / float(ring["duration"]), 0.0, 1.0)
		var r := lerpf(8.0, float(ring["max_radius"]), 1.0 - pow(1.0 - t, 2.0))
		var col: Color = ring["color"]
		col.a *= (1.0 - t)
		draw_arc(ring["pos"], r, 0.0, TAU, 36, col, float(ring["width"]))

	# 5. Electric radar shock arcs
	for arc_val in _arcs:
		var arc: Dictionary = arc_val
		var t := clampf(float(arc["time"]) / float(arc["duration"]), 0.0, 1.0)
		var pts: PackedVector2Array = arc["points"]
		var col: Color = arc["color"]
		col.a *= (1.0 - t)
		draw_polyline(pts, col, 2.6 * (1.0 - t * 0.4))
		draw_polyline(pts, Color(0.92, 0.98, 1.0, (1.0 - t) * 0.85), 1.1)

	# 6. Sniper AP tracer beams
	for beam_val in _beams:
		var beam: Dictionary = beam_val
		var t := clampf(float(beam["time"]) / float(beam["duration"]), 0.0, 1.0)
		var col: Color = beam["color"]
		col.a *= (1.0 - t)
		draw_line(beam["from"], beam["to"], col, float(beam["width"]) * (1.0 - t * 0.45))
		draw_line(beam["from"], beam["to"], Color(1.0, 0.98, 0.86, (1.0 - t) * 0.95), maxf(1.0, float(beam["width"]) * 0.35))

	# 7. Debris & hit sparks
	for db_val in _debris:
		var db: Dictionary = db_val
		var t := clampf(float(db["time"]) / float(db["duration"]), 0.0, 1.0)
		var col: Color = db["color"]
		col.a *= (1.0 - t)
		var dp: Vector2 = db["pos"]
		var ds: float = float(db["size"]) * (1.0 - t * 0.4)
		draw_rect(Rect2(dp - Vector2(ds * 0.5, ds * 0.5), Vector2(ds, ds)), col)

	# 8. Explosions (soft radial fireball + shock ring + sparks)
	for ex_val in _explosions:
		var ex: Dictionary = ex_val
		var t := clampf(float(ex["time"]) / float(ex["duration"]), 0.0, 1.0)
		var pos: Vector2 = ex["pos"]
		var max_r: float = float(ex["max_radius"])
		if t < 0.72:
			var ft := t / 0.72
			var fire_r := max_r * sin(ft * PI) * 1.05
			if VisualAssets.soft_glow != null:
				draw_texture_rect(VisualAssets.soft_glow, Rect2(pos - Vector2(fire_r * 1.4, fire_r * 1.4), Vector2(fire_r * 2.8, fire_r * 2.8)), false, Color(1.0, 0.48, 0.12, (1.0 - ft) * 0.85))
				draw_texture_rect(VisualAssets.soft_glow, Rect2(pos - Vector2(fire_r * 0.75, fire_r * 0.75), Vector2(fire_r * 1.5, fire_r * 1.5)), false, Color(1.0, 0.94, 0.62, (1.0 - ft) * 0.95))
			else:
				draw_circle(pos, fire_r * 0.8, Color(0.96, 0.46, 0.12, (1.0 - ft) * 0.88))
		var ring_r := max_r * (0.25 + t * 1.18)
		draw_arc(pos, ring_r, 0.0, TAU, 24, Color(0.98, 0.70, 0.34, (1.0 - t) * 0.65), 2.2)
		for sp_val in ex["sparks"]:
			var sp: Vector2 = sp_val
			var sp_pos: Vector2 = pos + sp * t
			draw_circle(sp_pos, 2.2 * (1.0 - t), Color(1.0, 0.84, 0.38, 1.0 - t))

	# 9. Airstrike bomber shadow flyover
	for b_val in _bombers:
		var b: Dictionary = b_val
		var frac := clampf(float(b["time"]) / float(b["duration"]), 0.0, 1.0)
		var b_start: Vector2 = b["start"]
		var b_end: Vector2 = b["end"]
		var pos: Vector2 = b_start.lerp(b_end, frac)
		var dir: Vector2 = b["dir"]
		var perp := Vector2(-dir.y, dir.x)
		var shadow_col := Color(0.04, 0.05, 0.05, 0.46)
		var nose := pos + dir * 44.0
		var tail := pos - dir * 36.0
		var wing_l := pos + dir * 4.0 + perp * 66.0
		var wing_r := pos + dir * 4.0 - perp * 66.0
		var wing_bl := pos - dir * 13.0 + perp * 58.0
		var wing_br := pos - dir * 13.0 - perp * 58.0
		var tail_l := tail + perp * 22.0
		var tail_r := tail - perp * 22.0
		draw_colored_polygon(PackedVector2Array([nose, pos + perp * 7.5, tail + perp * 4.0, tail - perp * 4.0, pos - perp * 7.5]), shadow_col)
		draw_colored_polygon(PackedVector2Array([pos + dir * 12.0, wing_l, wing_bl, pos - dir * 10.0]), shadow_col)
		draw_colored_polygon(PackedVector2Array([pos + dir * 12.0, wing_r, wing_br, pos - dir * 10.0]), shadow_col)
		draw_colored_polygon(PackedVector2Array([tail + dir * 6.0, tail_l, tail - dir * 4.0, tail_r]), shadow_col)

	# 10. Floating tactical text
	if _font != null:
		for ft_val in _texts:
			var ft: Dictionary = ft_val
			var t := clampf(float(ft["time"]) / float(ft["duration"]), 0.0, 1.0)
			var col: Color = ft["color"]
			col.a = 1.0 - pow(t, 1.8)
			var shadow := Color(0.0, 0.0, 0.0, col.a * 0.90)
			var text_str: String = ft["text"]
			var p: Vector2 = ft["pos"] - Vector2(text_str.length() * 3.8, 0.0)
			draw_string(_font, p + Vector2(1, 1), text_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, shadow)
			draw_string(_font, p, text_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, col)
