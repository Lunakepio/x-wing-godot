extends Control

@onready var arms = [$"Node2D/Arm-top", $"Node2D/Arm-bottom", $"Node2D/Arm-left", $"Node2D/Arm-right"]
var rest_offset := 100.0
var shoot_offset := 60.0

func _ready():
	print("crosshair")
	arms[0].position = Vector2(0, -rest_offset)   # Top
	arms[1].position = Vector2(0, rest_offset)    # Bottom
	arms[2].position = Vector2(-rest_offset, 0)   # Left
	arms[3].position = Vector2(rest_offset, 0)    # Right

func shoot():
	for i in range(arms.size()):
		var arm = arms[i]
		var shoot_pos = Vector2.ZERO
		var rest_pos = Vector2.ZERO
		
		match i:
			0: # Top
				shoot_pos = Vector2(0, -shoot_offset)
				rest_pos = Vector2(0, -rest_offset)
			1: # Bottom
				shoot_pos = Vector2(0, shoot_offset)
				rest_pos = Vector2(0, rest_offset)
			2: # Left
				shoot_pos = Vector2(-shoot_offset, 0)
				rest_pos = Vector2(-rest_offset, 0)
			3: # Right
				shoot_pos = Vector2(shoot_offset, 0)
				rest_pos = Vector2(rest_offset, 0)
		
		var tween = get_tree().create_tween()
		tween.tween_property(arm, "position", shoot_pos, 0.05).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tween.tween_property(arm, "position", rest_pos, 0.05).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
