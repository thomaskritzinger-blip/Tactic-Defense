extends Node2D

const EnemyScript = preload("res://scripts/game/enemy.gd")

signal detonated(mine: Node2D)

var grid_pos: Vector2i = Vector2i.ZERO
var trigger_radius: float = 24.0
var blast_radius: float = 64.0
var damage: float = 230.0
var _blink_time: float = 0.0
var is_spent: bool = false


func setup(g_pos: Vector2i, cfg: Dictionary) -> void:
	grid_pos = g_pos
	position = GameData.grid_to_world(g_pos)
	trigger_radius = float(cfg.get("trigger_radius", 24.0))
	blast_radius = float(cfg.get("radius", 64.0))
	damage = float(cfg.get("damage", 230.0))
	queue_redraw()


func step(sim_delta: float, enemies: Array) -> void:
	if is_spent:
		return
	_blink_time += sim_delta * 6.0
	queue_redraw()

	for e_val in enemies:
		if not is_instance_valid(e_val):
			continue
		var e: EnemyScript = e_val as EnemyScript
		if e == null or e.is_dead:
			continue
		if position.distance_to(e.position) <= trigger_radius + e.hit_radius:
			is_spent = true
			detonated.emit(self)
			return


func _draw() -> void:
	# Shadow
	draw_circle(Vector2(1.5, 2.0), 12.0, Color(0, 0, 0, 0.42))
	# Heavy steel anti-tank mine casing
	draw_circle(Vector2.ZERO, 11.5, Color(0.28, 0.30, 0.27))
	draw_arc(Vector2.ZERO, 11.5, 0.0, TAU, 16, Color(0.12, 0.13, 0.12), 1.8)
	# Pressure plate ring
	draw_circle(Vector2.ZERO, 6.8, Color(0.38, 0.40, 0.36))
	draw_arc(Vector2.ZERO, 6.8, 0.0, TAU, 12, Color(0.16, 0.17, 0.16), 1.2)
	# Rivets
	for i in range(6):
		var a := i * TAU / 6.0
		draw_circle(Vector2(cos(a), sin(a)) * 9.0, 1.2, Color(0.15, 0.16, 0.15))
	# Armed blinking LED
	var led_on := sin(_blink_time) > 0.0
	var led_col := Color(0.98, 0.25, 0.18) if led_on else Color(0.45, 0.12, 0.10)
	draw_circle(Vector2.ZERO, 2.8, led_col)
	if led_on:
		draw_circle(Vector2.ZERO, 5.5, Color(0.98, 0.25, 0.18, 0.28))
