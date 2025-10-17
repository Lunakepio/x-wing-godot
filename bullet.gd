extends RigidBody3D

# --- Properties ---
@export var speed: float = 150.0
@export var max_lifetime: float = 10.0
var time_alive: float = 0.0
var direction: Vector3 = Vector3.ZERO
@export var impact: PackedScene
#@export var explosion: PackedScene

@export var damage = 15;
@onready var mesh_instance: MeshInstance3D = $MeshInstance3D
var bullet_color: Color = Color.WHITE
@onready var collision_shape: CollisionShape3D = $CollisionShape3D

func _ready():
	can_sleep = false
	linear_velocity = direction * speed
	body_entered.connect(_on_body_entered)
	
	_apply_color()

func set_bullet_color(color: Color):
	bullet_color = color
	_apply_color()

func _apply_color():
	if mesh_instance == null:
		return
	
	var material = mesh_instance.get_active_material(0)
	if material == null:
		material = StandardMaterial3D.new()
		mesh_instance.set_surface_override_material(0, material)
	
	if not material is StandardMaterial3D:
		var new_mat = StandardMaterial3D.new()
		new_mat.emission = bullet_color
		mesh_instance.set_surface_override_material(0, new_mat)
	else:
		var mat_copy = material.duplicate()
		mat_copy.emission = bullet_color
		mesh_instance.set_surface_override_material(0, mat_copy)
func _physics_process(delta: float):
	time_alive += delta
	if time_alive >= max_lifetime:
		queue_free()
		
func _on_body_entered(body: Node3D):
	if body.is_in_group("Enemies"):
		spawn_impact_effect(body)
		body.take_damage(damage)
	if body.is_in_group("joueur"):
		spawn_impact_effect(body)
		body._on_damage_received(damage)
	spawn_impact_effect(null)
	queue_free()

func spawn_impact_effect(body):
	if impact == null:
		return
	var effect_instance = impact.instantiate()
	if body:
		effect_instance.global_position = body.global_position
	else :
		effect_instance.global_position = collision_shape.global_position
	get_tree().root.add_child(effect_instance)

#func spawn_explosion_effect():
	#var exp = explosion.instantiate()
	#exp.global_position = global_position
	#get_tree().root.add_child(exp)
	#
