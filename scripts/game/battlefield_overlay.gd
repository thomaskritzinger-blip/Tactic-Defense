extends Node2D

const BattlefieldScript = preload("res://scripts/game/battlefield.gd")

var battlefield: BattlefieldScript = null


func _draw() -> void:
	if is_instance_valid(battlefield):
		battlefield.draw_overlays(self)
