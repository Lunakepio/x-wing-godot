extends MeshInstance3D

@onready var particles = $GPUParticles3D

const maxFireSize = 0.02;
const maxParticleCount = 4000;
const maxHealth = 100;
 
func update_damage_effects(health: float):
	var damage_ratio = 1.0 - clamp(health / maxHealth, 0.0, 1.0)
	
	var fire_size = damage_ratio * maxFireSize
	get_active_material(0).set_shader_parameter("fire_size", fire_size)
	
	particles.amount = int(damage_ratio * maxParticleCount)
	particles.emitting = damage_ratio > 0.0
