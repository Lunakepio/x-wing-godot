extends CharacterBody3D
class_name Enemy

enum State { IDLE, MOVE, CHASE }
var state = State.CHASE

@export var player: Node3D
@onready var model = $Sketchfab_Scene
@onready var guns = [$Sketchfab_Scene/Node3D, $Sketchfab_Scene/Node3D2]
@onready var smoke = $GPUParticles3D
@onready var blasterSound = $blasters
var Bullet = load("res://bullet.tscn")
@export var bullet_color: Color = Color.LAWN_GREEN
@export var bullet_speed: float = 1500.0
var enemy = load('res://tie.tscn')

var volley_rate = 2.
var shot_rate = 2.
const fire_rate = 0.2
var fire_cooling = 0
var volley_cooling = 0
var hit_taken = 1
@export var max_health: float = 100.
@export var idle_speed: float = 5.
@export var move_speed: float = 16.
@export var rotation_speed: float = 0.02
const ANIMATION_SPEED = 5.0
const MAX_ROTATION_SPEED = 2.0

signal exploded(position: Vector3)
@onready var hitSound = $"hit-sound"

var health: int
var input := Vector3.ZERO
var target_dir: Vector3
var change_timer := Vector2.ZERO
var direction_delay := Vector2(2.0, 2.0)

func damp_value(current, target, smoothness, delta):
	return lerp(current, target, 1.0 - exp(-smoothness * delta))

func _ready():
	health = max_health
	pick_new_direction()
	#Engine.time_scale = 0.4
	if player == null:
		var player_node = get_tree().get_first_node_in_group("player")
		if player_node:
			player = player_node

func take_damage(amount: int):
	hitSound.play()
	health -= amount
	hitSound.pitch_scale = hit_taken + randf_range(-0.2, 0.2)
	hit_taken += 1
	
	if health <= 0:
		die()
	state = State.MOVE
		
func shoot():
	if volley_cooling > volley_rate:
		if fire_cooling > fire_rate:
			shot_rate -= 1
			blasterSound.play()
			for gun in guns:
				fire_cooling = 0
				var new_bullet = Bullet.instantiate()
				new_bullet.global_transform = gun.global_transform
				var forward_direction = gun.global_transform.basis.z
				new_bullet.direction = forward_direction
				new_bullet.speed = bullet_speed
				new_bullet.set_bullet_color(bullet_color)
				#new_bullet.scale = 0.021
				get_tree().current_scene.add_child(new_bullet)
			if shot_rate <= 0:
				shot_rate = randf_range(1., 4.)
				volley_cooling = 0
				volley_rate = randf_range(1., 4.)
			
	
		
	
	

func die():
	print("Enemy died!")
	emit_signal("exploded", global_position)
	spawn_explosion()
	#global_position.z = 5000

	var num_new_enemies = randi_range(0, 3) 
	for i in range(num_new_enemies):
		var new_enemy = enemy.instantiate()
		var offset = Vector3(
			randf_range(-500, 500),
			randf_range(-500, 500),
			randf_range(-500, 500)
		)
		new_enemy.global_position = global_position + offset
		#new_enemy.state = State.CHASE

		get_tree().root.add_child(new_enemy)
	global_position.z = 5000
	get_tree().create_timer(3.0).timeout.connect(queue_free)


func spawn_explosion():
	var explosion = preload("res://explosion.tscn").instantiate()
	explosion.global_position = global_position
	get_tree().root.add_child(explosion)

func yaw(delta):
	var x = input.x
	var current_quat = quaternion
	var local_up = current_quat * Vector3.UP
	var yaw_quat = Quaternion(local_up, x * rotation_speed)
	quaternion = yaw_quat * current_quat

func pitch():
	var y = input.y
	var current_quat = quaternion
	var local_right = current_quat * Vector3.RIGHT
	var pitch_quat = Quaternion(local_right, -y * rotation_speed)
	quaternion = pitch_quat * current_quat

func thrust(delta):
	var direction = global_transform.basis.z
	var speed = idle_speed if state == State.IDLE else move_speed
	global_position += direction * speed * delta

func idle(delta):
	#yaw(delta)
	#pitch()
	shoot()
	thrust(delta)
	move_and_slide()

func move(delta):
	yaw(delta)
	pitch()
	thrust(delta)
	move_and_slide()
	

func chase_player(delta):
	var lead_distance = 10.
	var player_forward = player.global_transform.basis.z 
	var target_pos = player.global_position + lead_distance * player_forward
	var to_player = (target_pos - global_position).normalized()
	var local_dir = global_transform.basis.inverse() * to_player

	input.x = clamp(local_dir.x, -1.0, 1.0)
	input.y = clamp(local_dir.y, -1.0, 1.0)

	yaw(delta)
	pitch()
	shoot()

	var forward_dir = global_transform.basis.z
	global_position += forward_dir * move_speed * delta
	move_and_slide()

func _physics_process(delta):
	if !player:
		return
	
	change_timer.x += delta
	change_timer.y += delta
	fire_cooling += delta
	volley_cooling += delta
	
	if health < max_health / 1.7:
		smoke.emitting = true

	match state:
		State.IDLE:
			idle(delta)
			if global_position.distance_to(player.global_position) < 300.0:
				state = State.CHASE
		State.MOVE:
			move(delta)
		State.CHASE:
			chase_player(delta)
			#if global_position.distance_to(player.global_position) < 100.0:
				#state = State.MOVE

	if change_timer.x >= direction_delay.x:
		input.x = randf_range(-0.3, 0.3)
		change_timer.x = 0.0
		direction_delay.x = randf_range(2.0, 5.0)

	if change_timer.y >= direction_delay.y:
		input.y = randf_range(-1., 1.)
		change_timer.y = 0.0
		direction_delay.y = randf_range(2.0, 5.0)

func pick_new_direction():
	input = Vector3(randf_range(-0.3, 0.3), randf_range(-1, 1), randf_range(-1, 1))
	change_timer = Vector2.ZERO
	direction_delay = Vector2(randf_range(2.0, 5.0), randf_range(2.0, 5.0))
