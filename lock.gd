extends Control

@onready var parent = $parent
@onready var arms = [$"parent/arm-top", $"parent/arm-bottom", $"parent/arm-left", $"parent/arm-right"]
@onready var animationPlayer = $AnimationPlayer
var lock_tween: Tween

const idle_speed := 1.0
var rotation_speed := 5.
const variation = 2.
const animSpeed = 4.

const baseColor = Color(0.404, 0.627, 0.996, 0.608)
const lockColor = Color(6.125, 2.381, 1.898, 1.0)
func _process(delta: float) -> void:
	parent.rotation -= delta * rotation_speed
	var t = Time.get_ticks_msec() / 1000.0  # seconds
	arms[0].position.y += variation * sin(t * animSpeed)
	arms[1].position.y -= variation * sin(t * animSpeed)
	arms[2].position.x += variation * sin(t * animSpeed)
	arms[3].position.x -= variation * sin(t * animSpeed)

func lockOn(duration: float):

	if lock_tween and lock_tween.is_valid():
		lock_tween.kill()
	
	lock_tween = get_tree().create_tween()

	parent.rotation = 0
	rotation_speed = 5.
	parent.scale = Vector2.ONE
	
	animationPlayer.stop()
	animationPlayer.seek(0.0, true)

	#lock_tween.parallel().tween_property(parent, "rotation", -PI * 2., duration).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	lock_tween.parallel().tween_property(parent, "scale", Vector2(0.2, 0.2), duration).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	lock_tween.tween_property(self, "rotation_speed", idle_speed, duration * 1.5).set_trans(Tween.TRANS_LINEAR)
	animationPlayer.play("lock")
	for i in range(arms.size()):
		var arm = arms[i]
		var arm_tween = get_tree().create_tween()
		arm_tween.set_parallel(true)
		arm.modulate = baseColor
		arm_tween.tween_property(arm, "modulate", lockColor, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
