extends Node3D

@onready var model = $"x-wing"
@onready var particles = $GPUParticles3D

const maxFireSize = 0.07;
const maxParticleCount = 4000;
const maxHealth = 100;
var previousHealth = 100;

func _ready():
	GlobalSignals.health_changed.connect(update_damage_effects)

func update_damage_effects(health):
	var damage_ratio = 1.0 - clamp(health / maxHealth, 0.0, 1.0)
	
	var fire_size = damage_ratio * maxFireSize
	var mat = model.get_active_material(0)
	if mat and mat is ShaderMaterial:
		mat.set_shader_parameter("fire_size", fire_size)

	particles.amount = int(damage_ratio * maxParticleCount)
	particles.emitting = damage_ratio > 0.0
	if previousHealth < health:
		animate_circle_wave(mat)
	previousHealth = health;
	
func animate_circle_wave(mat: ShaderMaterial):
	if not mat:
		return
		
	mat.set_shader_parameter("uRadius", -2.0)
	mat.set_shader_parameter("glow_strength", 2.761)
	
	var tween = get_tree().create_tween()
	tween.set_parallel(true)
	
	tween.tween_method(
		func(value): mat.set_shader_parameter("uRadius", value),
		-0.0, 2.0, 1.5
	).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	
	tween.tween_method(
		func(value): mat.set_shader_parameter("glow_strength", value),
		2.761, 0.0, 0.7
	).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	
