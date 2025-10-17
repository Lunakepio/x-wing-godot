extends Skeleton3D

var Bullet = load("res://bullet.tscn")
@export var bullet_speed := 150.0
@export var bullet_color := Color(11.65, 3.543, 0.0, 1.0)

var canons = []
var current_canon = 0

var left_cannon_idx = -1
var right_cannon_idx = -1


func _ready():
	left_cannon_idx = find_bone("HeavyCannon.L_021")
	right_cannon_idx = find_bone("HeavyCannon.R_022")
	
	if left_cannon_idx == -1:
		push_error("Left cannon bone not found!")
	if right_cannon_idx == -1:
		push_error("Right cannon bone not found!")
	
	print("=== Available Bones ===")
	for i in range(get_bone_count()):
		print(i, ": ", get_bone_name(i))

func get_cannon_world_transform(bone_idx: int) -> Transform3D:
	if bone_idx == -1:
		return Transform3D()
	
	var bone_global = get_bone_global_pose(bone_idx)
	return global_transform * bone_global

func shootLeft():
	shoot_from_bone(left_cannon_idx)
	current_canon = 0

func shootRight():
	shoot_from_bone(right_cannon_idx)
	current_canon = 1

func shoot_from_bone(bone_idx: int):
	if bone_idx == -1:
		push_error("Invalid bone index!")
		return
	
	var cannon_transform = get_cannon_world_transform(bone_idx)
	
	var new_bullet = Bullet.instantiate()
	
	var forward_direction = cannon_transform.basis.y
	
	var bullet_transform = Transform3D()
	bullet_transform.origin = cannon_transform.origin
	
	bullet_transform.basis.z = forward_direction
	bullet_transform.basis.x = cannon_transform.basis.x
	bullet_transform.basis.y = bullet_transform.basis.z.cross(bullet_transform.basis.x).normalized()
	bullet_transform.basis.x = bullet_transform.basis.y.cross(bullet_transform.basis.z).normalized()
	
	new_bullet.global_transform = bullet_transform
	new_bullet.direction = forward_direction
	new_bullet.speed = bullet_speed
	new_bullet.set_bullet_color(bullet_color)
	
	get_tree().current_scene.add_child(new_bullet)
	


func shoot_alternating():
	if current_canon == 0:
		shootLeft()
		current_canon = 1
	else:
		shootRight()
		current_canon = 0
