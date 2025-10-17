extends Node3D

@export var move_speed: float = 5500.0
@export var turn_speed: float = 1.5
@export var lifetime: float = 25.0
@export var lock_strength: float = 1.0 
@onready var missileSound = $missile

var target: Node3D = null
var life: float = 0.0

func set_target(new_target: Node3D):
	target = new_target

func _process(delta: float):
	if target != null and is_instance_valid(target):
		home_to_target(delta)
		if global_position.distance_to(target.global_position) < 5.:
			target.die()
			queue_free()
	
	move_forward(delta)
	
	life += delta
	if life >= lifetime:
		queue_free()

func spawn_explosion():
	var explosion = preload("res://explosion.tscn").instantiate()
	explosion.global_position = global_position
	get_tree().root.add_child(explosion)
	
func home_to_target(delta: float):
	var to_target = (target.global_position - global_position).normalized()
	var forward = global_transform.basis.z
	
	var target_basis = global_transform.basis
	var rotation_axis = forward.cross(to_target).normalized()
	var rotation_angle = forward.angle_to(to_target)
	
	if rotation_axis.length() > 0.001:
		var rotation_amount = min(rotation_angle, turn_speed * delta * lock_strength)
		global_transform.basis = global_transform.basis.rotated(rotation_axis, rotation_amount)

func move_forward(delta: float):
	global_transform.origin += global_transform.basis.z * move_speed * delta
