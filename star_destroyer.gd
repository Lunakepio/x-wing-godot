extends Node3D

@onready var canons = [$"canon-1", $"canon-2", $"canon-3", $"canon-4", $"canon-5", $"canon-6", $"canon-7", $"canon-8", $"canon-9", $"canon-10"]
var Bullet = load("res://bullet.tscn")

@export var bullet_speed: float = 150.0
@export var bullet_color: Color = Color.LAWN_GREEN

var rng = RandomNumberGenerator.new()
var fire_rate = 0.5
var current_canon = 0
var fire_cooling = 0

func shoot():
	if shoot and fire_cooling >= fire_rate:
		fire_cooling = 0
		fire_rate = rng.randf_range(0.05, 0.2)
		current_canon = floor(rng.randf_range(0., canons.size()))
		var new_bullet = Bullet.instantiate()
		new_bullet.global_transform = canons[current_canon].global_transform
		var forward_direction = canons[current_canon].global_transform.basis.z
		new_bullet.direction = forward_direction
		new_bullet.speed = bullet_speed
		new_bullet.set_bullet_color(bullet_color)
		#new_bullet.scale = 0.021
		get_tree().current_scene.add_child(new_bullet)
	
func _physics_process(delta: float):
	shoot()
	fire_cooling += delta
