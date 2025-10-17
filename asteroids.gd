extends Node3D

@export var asteroids: Array[NodePath] = [
	^"asteroid-1",
	^"asteroid-2",
	^"asteroid-3",
	^"asteroid-4",
	^"asteroid-5"
]
@export var asteroid_count: int = 250
@export var spawn_radius: float = 1000.0
@export var rotation_speed_min: float = 0.1
@export var rotation_speed_max: float = 0.5

var spawned_asteroids: Array[Dictionary] = []
func _ready():
	randomize()
	spawn_asteroids()

func spawn_asteroids():
	for i in range(asteroid_count):
		var asteroid_template = get_node(asteroids[randi() % asteroids.size()])
		var new_asteroid = asteroid_template.duplicate()
		new_asteroid.position = Vector3(
			randf_range(-spawn_radius, spawn_radius),
			randf_range(-spawn_radius / 2, spawn_radius / 2),
			randf_range(-spawn_radius, spawn_radius)
		)
		
		new_asteroid.rotation = Vector3(
			randf_range(0, TAU),
			randf_range(0, TAU),
			randf_range(0, TAU)
		)
		
		var scale_factor = randf_range(1, 40)
		new_asteroid.scale = Vector3.ONE * scale_factor
		
		add_child(new_asteroid)
		spawned_asteroids.append({
			"node": new_asteroid,
			"rotation_axis": Vector3(
				randf_range(-1, 1),
				randf_range(-1, 1),
				randf_range(-1, 1)
			).normalized(),
			"rotation_speed": randf_range(rotation_speed_min, rotation_speed_max)
		})
		
func _process(delta):
	for asteroid_data in spawned_asteroids:
		var asteroid = asteroid_data["node"]
		var axis = asteroid_data["rotation_axis"]
		var speed = asteroid_data["rotation_speed"]
		
		# Rotate around the random axis
		asteroid.rotate(axis, speed * delta)
