extends CharacterBody3D

const max_health = 500

var health: int
func _ready():
	health = max_health
	
func take_damage(amount: int):
	health -= amount
	
	if health <= 0:
		die()
		
		
func die():
	print("Enemy died!")
	emit_signal("exploded", global_position)
	spawn_explosion()
	global_position.z = 5000
	get_tree().create_timer(3.0).timeout.connect(queue_free)

func spawn_explosion():
	var explosion = preload("res://explosion.tscn").instantiate()
	explosion.global_position = global_position
	get_tree().root.add_child(explosion)
