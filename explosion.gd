extends GPUParticles3D
var geometry_material: ShaderMaterial
@onready var sound = $"explosion-sound"
@onready var area = $Area3D
@onready var collisionShape = $Area3D/CollisionShape3D
func _ready():
	restart()
	emitting = true
	sound.play()
	sound.pitch_scale = randf_range(0.8, 1.2)
	for child in get_children():
		if child is GPUParticles3D:
			child.restart()
			child.emitting = true
	await get_tree().create_timer(6).timeout
	queue_free()
