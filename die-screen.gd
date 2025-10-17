extends Control

@onready var animationPlayer = $AnimationPlayer

func _ready():
	visible = false
func die():
	visible = true
	animationPlayer.play('die')
