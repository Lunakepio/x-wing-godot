extends Node3D

func _process(delta: float):
	global_position.z += delta * 16.
