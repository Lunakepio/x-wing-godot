extends Node3D

func _ready():
	var particles = get_node("sparks")
	var explosion = get_node('explosion')
	
	if particles and particles is GPUParticles3D:
		particles.emitting = true
		particles.one_shot = true
		explosion.emitting = true
		explosion.one_shot = true
		
		await get_tree().create_timer(particles.lifetime + 0.5).timeout
		queue_free()
