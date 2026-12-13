extends Node2D

const EnemyScript = preload("res://scripts/game/enemy.gd")
const ObstacleScript = preload("res://scripts/game/obstacle.gd")

signal impacted(projectile: Node2D, hit_pos: Vector2)
signal smoke_trail(pos: Vector2)

var kind: String = "bullet" # "bullet" or "shell"
var damage: float = 10.0
var damage_type: String = "bullet"
var splash_radius: float = 0.0
var speed: float = 560.0

var target_enemy: EnemyScript = null
var target_obstacle: ObstacleScript = null
var target_pos: Vector2 = Vector2.ZERO
var _velocity_dir: Vector2 = Vector2.RIGHT
var _start_pos: Vector2 = Vector2.ZERO
var _total_dist: float = 1.0
var _traveled: float = 0.0
var _smoke_timer: float = 0.0
var is_done: bool = false


func setup(start_pos: Vector2, p_kind: String, p_damage: float, p_damage_type: String, p_splash: float, target: Node2D) -> void:
	position = start_pos
	_start_pos = start_pos
	kind = p_kind
	damage = p_damage
	damage_type = p_damage_type
	splash_radius = p_splash
	target_enemy = target as EnemyScript if is_instance_valid(target) else null
	target_obstacle = target as ObstacleScript if is_instance_valid(target) else null
	speed = 700.0 if kind == "bullet" else 390.0
	if is_instance_valid(target_enemy):
		target_pos = target_enemy.position
	elif is_instance_valid(target_obstacle):
		target_pos = target_obstacle.position
	_total_dist = maxf(1.0, start_pos.distance_to(target_pos))
	_velocity_dir = (target_pos - start_pos).normalized()
	queue_redraw()


func step(sim_delta: float) -> void:
	if is_done:
		return

	if is_instance_valid(target_enemy):
		if not target_enemy.is_dead:
			target_pos = target_enemy.position
		else:
			target_enemy = null
	elif is_instance_valid(target_obstacle):
		if target_obstacle.hp > 0.0:
			target_pos = target_obstacle.position
		else:
			target_obstacle = null

	var to_target := target_pos - position
	var dist := to_target.length()
	var step_dist := speed * sim_delta

	if dist <= step_dist + 4.0:
		position = target_pos
		is_done = true
		impacted.emit(self, target_pos)
		return

	_velocity_dir = to_target.normalized()
	position += _velocity_dir * step_dist
	_traveled += step_dist

	# Parabolic cannon shell smoke trail
	if kind == "shell":
		_smoke_timer -= sim_delta
		if _smoke_timer <= 0.0:
			_smoke_timer = 0.045
			var frac := clampf(_traveled / _total_dist, 0.0, 1.0)
			var lift := sin(frac * PI) * minf(34.0, _total_dist * 0.16)
			smoke_trail.emit(position + Vector2(0.0, -lift))

	queue_redraw()


func _draw() -> void:
	var angle := _velocity_dir.angle()
	if kind == "bullet":
		draw_set_transform(Vector2.ZERO, angle, Vector2.ONE)
		draw_line(Vector2(-12, 0), Vector2(4, 0), Color(1.0, 0.80, 0.32, 0.90), 2.4)
		draw_circle(Vector2(3.5, 0), 2.2, Color(1.0, 0.98, 0.86))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		# Parabolic lobbed artillery shell with ground shadow!
		var frac := clampf(_traveled / _total_dist, 0.0, 1.0)
		var lift := sin(frac * PI) * minf(34.0, _total_dist * 0.16)
		var arc_scale := 1.0 + sin(frac * PI) * 0.35
		# Ground shadow directly beneath shell
		draw_circle(Vector2.ZERO, 4.2 * (1.0 - sin(frac * PI) * 0.25), Color(0.04, 0.04, 0.04, 0.38))
		# Elevated shell body
		draw_set_transform(Vector2(0.0, -lift), angle, Vector2(arc_scale, arc_scale))
		draw_rect(Rect2(-5.5, -2.8, 11.0, 5.6), Color(0.22, 0.22, 0.20))
		draw_circle(Vector2(4.5, 0), 2.6, Color(1.0, 0.68, 0.24))
		draw_circle(Vector2(-6.5, 0), 2.4, Color(0.95, 0.50, 0.16, 0.65))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
