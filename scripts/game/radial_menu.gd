extends Node2D

const TowerScript = preload("res://scripts/game/tower.gd")

signal build_chosen(tower_id: String, grid_pos: Vector2i)
signal upgrade_chosen(tower: Node2D)
signal sell_chosen(tower: Node2D)
signal priority_chosen(tower: Node2D)

const RING_RADIUS: float = 68.0
const BTN_RADIUS: float = 24.0
const FIELD_W: float = 1024.0
const FIELD_H: float = 640.0

var mode: String = "" # "", "build", "tower"
var grid_pos: Vector2i = Vector2i(-1, -1)
var target_tower: TowerScript = null
var _center: Vector2 = Vector2.ZERO
var _tile_world: Vector2 = Vector2.ZERO
var _open_anim: float = 0.0
var _buttons: Array = []
var _hovered_id: String = ""
var _current_gold: int = 0
var _mission_id: int = 1
var _font: Font


func _ready() -> void:
	_font = ThemeDB.fallback_font
	visible = false


func is_open() -> bool:
	return mode != ""


func open_build(g_pos: Vector2i, gold: int, mission_id: int) -> void:
	mode = "build"
	grid_pos = g_pos
	target_tower = null
	_current_gold = gold
	_mission_id = mission_id
	_tile_world = GameData.grid_to_world(g_pos)
	_center = _clamp_center(_tile_world)
	_open_anim = 0.0
	_hovered_id = ""
	visible = true
	_rebuild_buttons()
	queue_redraw()


func open_tower(tower: TowerScript, gold: int) -> void:
	if not is_instance_valid(tower):
		close()
		return
	mode = "tower"
	grid_pos = tower.grid_pos
	target_tower = tower
	_current_gold = gold
	_tile_world = tower.position
	_center = _clamp_center(_tile_world)
	_open_anim = 0.0
	_hovered_id = ""
	visible = true
	_rebuild_buttons()
	queue_redraw()


func close() -> void:
	mode = ""
	target_tower = null
	_buttons.clear()
	_hovered_id = ""
	visible = false
	queue_redraw()


func refresh_gold(gold: int) -> void:
	_current_gold = gold
	if mode != "":
		if mode == "tower" and not is_instance_valid(target_tower):
			close()
			return
		_rebuild_buttons()
		queue_redraw()


func step(delta: float, local_mouse: Vector2) -> void:
	if mode == "":
		return
	if mode == "tower" and not is_instance_valid(target_tower):
		close()
		return
	var dirty := false
	if _open_anim < 1.0:
		_open_anim = minf(1.0, _open_anim + delta * 9.0)
		dirty = true

	var new_hover := _hit_test_button(local_mouse)
	if new_hover != _hovered_id:
		_hovered_id = new_hover
		dirty = true
	if dirty:
		queue_redraw()


func try_click(local_mouse: Vector2) -> bool:
	if mode == "":
		return false
	var hit := _hit_test_button(local_mouse)
	if hit == "":
		return false

	for b_val in _buttons:
		var b: Dictionary = b_val
		if str(b["id"]) == hit:
			if not bool(b["enabled"]):
				AudioManager.play_sfx("ui_click", 0.5, -0.22)
				return true
			if mode == "build":
				var chosen_grid := grid_pos
				close()
				build_chosen.emit(hit, chosen_grid)
				return true
			elif mode == "tower" and is_instance_valid(target_tower):
				var t := target_tower
				if hit == "upgrade":
					upgrade_chosen.emit(t)
					if is_instance_valid(t):
						_rebuild_buttons()
						queue_redraw()
				elif hit == "sell":
					close()
					sell_chosen.emit(t)
				elif hit == "priority":
					priority_chosen.emit(t)
					if is_instance_valid(t):
						_rebuild_buttons()
						queue_redraw()
				return true
	return false


func get_hovered_range_preview() -> Dictionary:
	if mode == "" or _hovered_id == "":
		return {}
	for b_val in _buttons:
		var b: Dictionary = b_val
		if str(b["id"]) == _hovered_id and float(b.get("range_preview", 0.0)) > 0.0:
			return {
				"pos": _tile_world,
				"radius": float(b["range_preview"]),
				"color": Color(0.45, 0.90, 0.48) if bool(b["enabled"]) else Color(0.92, 0.30, 0.25),
			}
	return {}


func _clamp_center(world_pos: Vector2) -> Vector2:
	var pad := RING_RADIUS + BTN_RADIUS + 8.0
	return Vector2(
		clampf(world_pos.x, pad, FIELD_W - pad),
		clampf(world_pos.y, pad, FIELD_H - pad)
	)


func _rebuild_buttons() -> void:
	_buttons.clear()
	if mode == "build":
		# Only show weapons unlocked in this mission!
		var avail_towers: Array[String] = []
		for t_id in GameData.TOWER_ORDER:
			if GameData.is_tower_available_in_mission(t_id, _mission_id):
				avail_towers.append(t_id)

		var n := avail_towers.size()
		for i in range(n):
			var t_id: String = avail_towers[i]
			var cfg: Dictionary = GameData.TOWERS[t_id]
			var lv1: Dictionary = GameData.get_effective_tower_stats(t_id, 1)
			var cost: int = int(lv1["cost"])
			var angle := -PI * 0.5 + float(i) * TAU / float(maxi(1, n))
			if n == 2:
				angle = -PI * 0.75 if i == 0 else -PI * 0.25
			var off := Vector2(cos(angle), sin(angle)) * RING_RADIUS
			_buttons.append({
				"id": t_id,
				"offset": off,
				"label": Loc.tower_short(t_id),
				"sublabel": "$%d" % cost,
				"accent": cfg["accent"],
				"enabled": _current_gold >= cost,
				"range_preview": float(lv1["range"]),
				"kind": t_id,
			})
	elif mode == "tower" and is_instance_valid(target_tower):
		if target_tower.can_upgrade():
			var u_cost: int = target_tower.get_upgrade_cost()
			var next_stats: Dictionary = target_tower.get_level_stats(target_tower.level + 1)
			_buttons.append({
				"id": "upgrade",
				"offset": Vector2(0.0, -RING_RADIUS),
				"label": Loc.pick("UP ST.%d", "UP T%d") % (target_tower.level + 1),
				"sublabel": "$%d" % u_cost,
				"accent": Color(0.45, 0.85, 0.44),
				"enabled": _current_gold >= u_cost,
				"range_preview": float(next_stats["range"]),
				"kind": "upgrade",
			})
		elif target_tower.is_next_tier_locked_in_hangar():
			_buttons.append({
				"id": "upgrade",
				"offset": Vector2(0.0, -RING_RADIUS),
				"label": Loc.pick("IN DEFENSE RESEARCH FREISCHALTEN", "UNLOCK IN DEFENSE RESEARCH"),
				"sublabel": "RESEARCH",
				"accent": Color(0.84, 0.64, 0.26),
				"enabled": false,
				"range_preview": 0.0,
				"kind": "lock",
			})
		else:
			_buttons.append({
				"id": "upgrade",
				"offset": Vector2(0.0, -RING_RADIUS),
				"label": "MAX",
				"sublabel": Loc.pick("ST.3", "T3"),
				"accent": Color(0.86, 0.72, 0.30),
				"enabled": false,
				"range_preview": 0.0,
				"kind": "max",
			})

		_buttons.append({
			"id": "sell",
			"offset": Vector2(0.0, RING_RADIUS),
			"label": Loc.pick("VERKAUF", "SELL"),
			"sublabel": "+$%d" % target_tower.get_sell_value(),
			"accent": Color(0.90, 0.40, 0.30),
			"enabled": true,
			"range_preview": 0.0,
			"kind": "sell",
		})

		if target_tower.tower_id != "slow" and target_tower.tower_id != "radar":
			var p_short: String = Loc.priority_short(target_tower.target_priority)
			_buttons.append({
				"id": "priority",
				"offset": Vector2(RING_RADIUS, 0.0),
				"label": Loc.pick("ZIEL", "TARGET"),
				"sublabel": p_short,
				"accent": Color(0.44, 0.80, 0.92),
				"enabled": true,
				"range_preview": 0.0,
				"kind": "priority",
			})


func _hit_test_button(local_mouse: Vector2) -> String:
	var ease_s := 1.0 - pow(1.0 - _open_anim, 3.0)
	for b_val in _buttons:
		var b: Dictionary = b_val
		var off: Vector2 = b["offset"]
		var b_pos: Vector2 = _center + off * ease_s
		if local_mouse.distance_to(b_pos) <= BTN_RADIUS + 3.0:
			return str(b["id"])
	return ""


func _draw() -> void:
	if mode == "":
		return

	var ease_s := 1.0 - pow(1.0 - _open_anim, 3.0)

	if mode == "build":
		var half := float(GameData.TILE_SIZE) * 0.5 - 3.0
		draw_rect(Rect2(_tile_world - Vector2(half, half), Vector2(half * 2.0, half * 2.0)), Color(0.94, 0.78, 0.32, 0.22))
		draw_rect(Rect2(_tile_world - Vector2(half, half), Vector2(half * 2.0, half * 2.0)), Color(0.94, 0.78, 0.32, 0.92), false, 2.2)

	draw_arc(_center, RING_RADIUS * ease_s, 0.0, TAU, 40, Color(0.75, 0.72, 0.58, 0.42), 2.0)

	for b_val in _buttons:
		var b: Dictionary = b_val
		var off: Vector2 = b["offset"]
		var pos: Vector2 = _center + off * ease_s
		var hovered: bool = (str(b["id"]) == _hovered_id)
		var enabled: bool = bool(b["enabled"])
		var accent: Color = b["accent"]

		var r := BTN_RADIUS * (1.10 if hovered else 1.0)
		draw_circle(pos + Vector2(2, 3), r, Color(0.02, 0.02, 0.02, 0.55))

		var bg := Color(0.14, 0.16, 0.14, 0.95)
		if not enabled:
			bg = Color(0.13, 0.12, 0.12, 0.88)
		elif hovered:
			bg = Color(0.24, 0.27, 0.22, 0.98)
		draw_circle(pos, r, bg)

		var ring_col := accent if enabled else Color(0.50, 0.32, 0.24, 0.85)
		if hovered and enabled:
			ring_col = Color(1.0, 0.90, 0.48)
		draw_arc(pos, r, 0.0, TAU, 28, ring_col, 2.6 if hovered else 2.0)

		_draw_mini_icon(pos + Vector2(0, -6), str(b["kind"]), ring_col, enabled)

		if _font != null:
			var sub: String = str(b["sublabel"])
			var lbl: String = str(b["label"])
			var text_col := Color(0.95, 0.94, 0.88) if enabled else Color(0.84, 0.50, 0.38)
			draw_string(_font, pos + Vector2(-sub.length() * 3.1, 14.5), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, text_col)
			if hovered:
				var tip_y := -r - 12.0 if off.y <= 0.0 else r + 16.0
				var tw := float(lbl.length()) * 6.8 + 14.0
				draw_rect(Rect2(pos.x - tw * 0.5, pos.y + tip_y - 12.0, tw, 17.0), Color(0.08, 0.09, 0.08, 0.94))
				draw_rect(Rect2(pos.x - tw * 0.5, pos.y + tip_y - 12.0, tw, 17.0), ring_col, false, 1.2)
				draw_string(_font, Vector2(pos.x - tw * 0.5 + 7.0, pos.y + tip_y + 1.0), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.96, 0.86))


func _draw_mini_icon(p: Vector2, kind: String, col: Color, enabled: bool) -> void:
	var c := col if enabled else col.darkened(0.30)
	match kind:
		"mg":
			draw_circle(p, 5.2, c.darkened(0.25))
			draw_line(p + Vector2(0, -1.5), p + Vector2(11, -1.5), c, 2.2)
			draw_line(p + Vector2(0, 2.0), p + Vector2(11, 2.0), c, 2.2)
		"cannon":
			draw_rect(Rect2(p.x - 6, p.y - 5, 11, 10), c.darkened(0.25))
			draw_line(p + Vector2(2, 0), p + Vector2(12, 0), c, 4.2)
		"sniper":
			draw_arc(p, 7.0, 0.0, TAU, 16, c, 1.5)
			draw_line(p + Vector2(-9, 0), p + Vector2(9, 0), c, 1.4)
			draw_line(p + Vector2(0, -9), p + Vector2(0, 9), c, 1.4)
		"slow":
			draw_arc(p, 6.5, 0.0, TAU, 16, c, 1.8)
			draw_line(p, p + Vector2(0, -4.5), c, 1.8)
			draw_line(p, p + Vector2(3.5, 1.5), c, 1.8)
		"radar":
			draw_arc(p + Vector2(-2, 0), 7.5, -0.9, 0.9, 12, c, 2.6)
			draw_line(p + Vector2(-2, 0), p + Vector2(8, 0), c, 1.8)
			draw_circle(p + Vector2(8, 0), 2.0, c)
		"upgrade":
			draw_polyline(PackedVector2Array([p + Vector2(-7, 3), p + Vector2(0, -6), p + Vector2(7, 3)]), c, 2.8)
			draw_line(p + Vector2(0, -4), p + Vector2(0, 7), c, 2.6)
		"lock":
			draw_rect(Rect2(p.x - 5, p.y - 1, 10, 8), c)
			draw_arc(p + Vector2(0, -2), 4.0, PI, TAU, 10, c, 2.0)
		"max":
			draw_circle(p, 5.5, c)
		"sell":
			draw_line(p + Vector2(-6, -5), p + Vector2(6, 5), c, 2.5)
			draw_line(p + Vector2(-6, 5), p + Vector2(6, -5), c, 2.5)
		"priority":
			draw_arc(p, 6.5, 0.0, TAU, 14, c, 1.8)
			draw_circle(p, 2.4, c)
