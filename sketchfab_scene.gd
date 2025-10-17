extends Node3D

@onready var animation = $AnimationPlayer
var initial_position: Vector3
var is_dead: bool = false

func _ready():
	initial_position = global_position
	
	animation.animation_finished.connect(_on_animation_finished)
	
	animation.play("ATST Armature|Walking action")

func shootLeft():
	print("shoot")

func shootRight():
	print("shoot")

func die():
	if is_dead:
		return
	is_dead = true
	
	print("Character died.")
	
	animation.stop()
	animation.play("die")

func _on_animation_finished(anim_name: String):
	if is_dead:
		print("Death animation finished.")
		return
	
	animation.play(anim_name)
