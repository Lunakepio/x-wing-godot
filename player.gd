extends CharacterBody3D

const MAX_SPEED = 3000.0
const MIN_SPEED = 1000.0
const SPEED_DAMP = 2.
var current_speed = 1000.0


const MAX_ROTATION_SPEED = 2.0
var rotation_speed = 0.0
const ANIMATION_SPEED = 5.0


@export var camera_node: Camera3D
@export var camera_target: Node3D
@onready var model_node = $CollisionShape3D/model_node
const CAMERA_FOV_NORMAL = 50.0
const CAMERA_FOV_AIMING = 30.0
const CAMERA_FOV_BOOST = 60.0
@onready var camera_attributes = $"../WorldEnvironment".camera_attributes

var isAlive = true

@export var lock_range: float = 1000.0
@export var lock_angle: float = 35.0
@export var lock_time: float = 0.5
var current_target: Node3D = null
var lock_progress: float = 0.0
var is_locked: bool = false
var potential_targets: Array[Node3D] = []

var mouse_input = Vector2.ZERO
var last_mouse_input = Vector2.ZERO
var input_dir = Vector3.ZERO
var cursor_speed = 0.0
var overshoot = 0.0

var volume = -2.

var speed_gas = 50.0
var health = 100.0
const dead_zone = 0.1
const input_scale = 1

@onready var guns = [$"CollisionShape3D/model_node/Gun2", $"CollisionShape3D/model_node/Gun3", $"CollisionShape3D/model_node/Gun4", $"CollisionShape3D/model_node/Gun1"]
@onready var main = get_tree().current_scene
@onready var gunLight = $CollisionShape3D/model_node/gunLight
@onready var gunFlare = $CollisionShape3D/model_node/gunLight/gunFlare
@onready var flames = $CollisionShape3D/model_node/flames
@onready var convergence_point = $CollisionShape3D/convergence
@onready var crosshair = $CollisionShape3D/convergence/SubViewport/Crosshair
@onready var healthBar = $"../hud container/SubViewport/Control"
@onready var hudContainer = $"../hud container"
@onready var postprocessing = $"../CanvasLayer/Postprocessing"
@onready var engine_sound = $CollisionShape3D/model_node/engine
@onready var lock_ui = $"../hud container/SubViewport/Lock-reticle"
@onready var smoke = $CollisionShape3D/model_node/smoke
@onready var hitSound = $"CollisionShape3D/model_node/hit-sound"
@onready var animationPlayer = $CollisionShape3D/model_node/AnimationPlayer
@onready var dieScreen = $"../CanvasLayer/Control2"
@onready var collisionshape = $CollisionShape3D


var engine_pitch = 1
var Bullet = load("res://bullet.tscn")
var Missile = load("res://missile.tscn")
const fire_rate = 0.07
var fire_cooling = 0
var flameDamp = 0.
var current_canon = 0

func damp_value(current, target, smoothness, delta):
	return lerp(current, target, 1.0 - exp(-smoothness * delta))
	
func _ready():
	for enemy in get_tree().get_nodes_in_group("Enemies"):
		enemy.exploded.connect(_on_enemy_exploded)
	update_potential_targets()

func update_inputs():
	input_dir.x = Input.get_joy_axis(0, JOY_AXIS_LEFT_X) * input_scale if abs(Input.get_joy_axis(0, JOY_AXIS_LEFT_X)) >= dead_zone else 0. 
	input_dir.y = Input.get_joy_axis(0, JOY_AXIS_LEFT_Y) * input_scale if abs(Input.get_joy_axis(0, JOY_AXIS_LEFT_Y)) >= dead_zone else 0.

func update_potential_targets():
	potential_targets.clear()
	for node in get_tree().get_nodes_in_group("Enemies"):
		if node is Node3D and is_instance_valid(node):
			potential_targets.append(node)

func handle_targeting(delta: float):
	if current_target == null or not is_instance_valid(current_target):
		is_locked = false
		lock_progress = 0.0
		current_target = null
		return
	
	if is_target_valid(current_target):
		lock_progress = min(lock_progress + delta / lock_time, 1.0)
		if lock_progress >= 1.0 and not is_locked:
			is_locked = true
			print("🎯 TARGET LOCKED!")
			vibrate(0.3, 0.5, 0.2)
	else:
		lock_progress = max(lock_progress - delta / (lock_time * 0.5), 0.0)
		if lock_progress <= 0.0:
			if is_locked:
				print("❌ Lock lost")
			is_locked = false
			current_target = null

func spawn_explosion():
	var explosion = preload("res://explosion.tscn").instantiate()
	explosion.global_position = model_node.global_position
	get_tree().root.add_child(explosion)
	model_node.visible = false
	dieScreen.die()
	isAlive = false

func attempt_lock():
	var best_target: Node3D = null
	var best_score: float = INF
	
	update_potential_targets()
	
	for target in potential_targets:
		if not is_target_valid(target):
			continue
		
		var distance = global_position.distance_to(target.global_position)
		var to_target = (target.global_position - global_position).normalized()
		var forward = -global_transform.basis.z
		var angle = rad_to_deg(forward.angle_to(to_target))
		
		var score = angle + (distance / lock_range) * 10.0
		
		if score < best_score:
			best_score = score
			best_target = target
	
	if best_target != null:
		current_target = best_target
		lock_progress = 0.0
		is_locked = false
		print("🔍 Acquiring lock on target...")
	else:
		print("⚠️ No valid targets in range")

func is_target_valid(target: Node3D) -> bool:
	if target == null or not is_instance_valid(target):
		return false
	
	var distance = global_position.distance_to(target.global_position)
	if distance > lock_range:
		return false
	

	var to_target = (target.global_position - global_position).normalized()
	var forward = global_transform.basis.z
	var angle = rad_to_deg(forward.angle_to(to_target))
	
	return angle <= lock_angle

func get_lock_status() -> Dictionary:
	return {
		"has_target": current_target != null,
		"is_locked": is_locked,
		"lock_progress": lock_progress,
		"target_position": current_target.global_position if current_target else Vector3.ZERO
	}

func _on_damage_received(amount : float):
	health -= amount;
	healthBar.take_damage(amount)
	hitSound.pitch_scale = randf_range(1., 9.)
	hitSound.play()
	GlobalSignals.emit_signal("health_changed", health)
	var mat = hudContainer.get_active_material(0) as ShaderMaterial
	mat.set_shader_parameter("noise_strength", 0.0)
	
	var glitchTween = get_tree().create_tween()
	glitchTween.tween_property(mat, "shader_parameter/noise_strength", -amount * 0.001, 0.1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	glitchTween.tween_property(mat, "shader_parameter/noise_strength", 0., 1.2).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	var mat2 = postprocessing.material as ShaderMaterial
	mat2.set_shader_parameter("uChromaticAberration", 0.0)
	
	var CATween = get_tree().create_tween()
	CATween.tween_property(mat2, "shader_parameter/uChromaticAberration", amount * 0.001, 0.1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	CATween.tween_property(mat2, "shader_parameter/uChromaticAberration", 0., 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	camera_shake(amount * 0.005, amount * 0.001)
	vibrate(0.2, 0.3, fire_rate)
	if health <= 0:
		die()

func heal(amount:float):
	health += amount
	GlobalSignals.emit_signal("health_changed", health)
	healthBar.heal_damage(amount)
	
func vibrate(min_value:float, max_value:float, duration:float):
	#Input.start_joy_vibration(0, min_value, max_value, duration)
	print('f')

func die():
	if !isAlive:
		return
	animationPlayer.play('die')
	
	
	
func _on_enemy_exploded(explosion_pos: Vector3):
	var distance = global_position.distance_to(explosion_pos)
	var max_shake_distance = 400.0
	
	if distance < max_shake_distance:
		var intensity = clamp(1.0 - (distance / max_shake_distance), 0.0, 1.0)
		intensity = pow(intensity, 8)

		print(intensity)
		var duration = intensity 
		camera_shake(intensity, duration)
		vibrate(intensity, intensity * 2, duration * 3)
		var mat2 = postprocessing.material as ShaderMaterial
		mat2.set_shader_parameter("uChromaticAberration", 0.0)
		
		var CATween = get_tree().create_tween()
		CATween.tween_property(mat2, "shader_parameter/uChromaticAberration", intensity * 0.3, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		CATween.tween_property(mat2, "shader_parameter/uChromaticAberration", 0., intensity * 4.).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
		
func camera_shake(intensity: float, duration: float):
	var original_rotation = camera_target.rotation
	
	var shake_tween = get_tree().create_tween()
	shake_tween.set_parallel(true)
	
	var random_offset_x = randf_range(0.0, TAU)
	var random_offset_y = randf_range(0.0, TAU)
	var random_freq_x = randf_range(25.0, 35.0)
	var random_freq_y = randf_range(25.0, 35.0)
	
	var shake_callable = func(t: float):
		var progress = t / duration
		var ease_factor = sin(progress * PI / 2.0)
		var decay = exp(-3.0 * progress) * ease_factor
		var noise_x = randf_range(-1, 1)
		var noise_y = randf_range(-1, 1)
		
		var shake_x = (sin(t * random_freq_x + random_offset_x) + cos(t * random_freq_x * 0.7 + random_offset_x * 0.5) + noise_x) * intensity * decay
		var shake_y = (sin(t * random_freq_y + random_offset_y) + cos(t * random_freq_y * 1.1 + random_offset_y * 0.3) + noise_y) * intensity * decay
		
		camera_target.rotation.x = original_rotation.x + shake_x
		camera_target.rotation.y = original_rotation.y + shake_y
	
	shake_tween.tween_method(shake_callable, 0.0, duration, duration)
	shake_tween.chain().tween_property(camera_target, "rotation", original_rotation, 0.1)

func update_camera(delta, aiming):
	var target_fov = CAMERA_FOV_AIMING if aiming else CAMERA_FOV_NORMAL
	if current_speed < MAX_SPEED * 0.90:
		camera_node.fov = lerp(camera_node.fov, target_fov, 3.0 * delta)
	else :
		camera_node.fov = lerp(camera_node.fov, CAMERA_FOV_BOOST, 0.2 * delta)
	
	var target_pos = camera_target.global_position
	camera_node.global_position = camera_node.global_position.lerp(target_pos, 12.0 * delta)
	camera_attributes.dof_blur_amount = damp_value(camera_attributes.dof_blur_amount, 0.1 if aiming else 0.0, 3, delta)
	volume = damp_value(volume, -5. if aiming else -2., 2, delta)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Master"), volume)

	var target_quat = camera_target.global_transform.basis.get_rotation_quaternion()
	var current_quat = camera_node.global_transform.basis.get_rotation_quaternion()
	camera_node.global_transform.basis = Basis(current_quat.slerp(target_quat, 12.0 * delta))
	
func yaw(delta):
	var x = mouse_input.x
	
	var current_quat = quaternion
	var local_up = current_quat * Vector3.UP
	var yaw_quat = Quaternion(local_up, -x * 0.02)
	quaternion = yaw_quat * current_quat
	
	var target_z = (x * PI / 4.0) + (rotation_speed * 0.4) + (overshoot * 2.0)
	model_node.rotation.z = damp_value(model_node.rotation.z, target_z, ANIMATION_SPEED, delta)
	
	var target_x = (x + rotation_speed * 0.4 + overshoot * 10.0) * 2.0
	model_node.position.x = damp_value(model_node.position.x, target_x, ANIMATION_SPEED / 2.0, delta)

func pitch(delta):
	var y = mouse_input.y
	
	var current_quat = quaternion
	var local_right = current_quat * Vector3.RIGHT
	var pitch_quat = Quaternion(local_right, -y * 0.02)
	quaternion = pitch_quat * current_quat
	
	var target_y = -y * 1.0
	model_node.position.y = damp_value(model_node.position.y, target_y, ANIMATION_SPEED, delta)
	
func roll(left, right, delta):
	var input = float(right) - float(left)
	rotation_speed = damp_value(rotation_speed, input * MAX_ROTATION_SPEED, 2.0, delta)
	
	var current_quat = quaternion
	var local_forward = current_quat * Vector3.BACK
	var roll_quat = Quaternion(local_forward, rotation_speed * delta)
	quaternion = roll_quat * current_quat
	
func thrust(delta):
	var direction = global_transform.basis.z
	global_position += direction * current_speed * delta
	
func gas_control(forward, backward, delta):
	var input = float(forward) - float(backward)
	var target_speed = current_speed
	engine_pitch = 1 + 0.5 * current_speed / MAX_SPEED
	engine_sound.pitch_scale = engine_pitch
	
	if input > 0:
		target_speed = MAX_SPEED
	elif input < 0:
		target_speed = MIN_SPEED
	elif input == 0:
		target_speed = MAX_SPEED * 0.8
		
	flameDamp = damp_value(flameDamp, input, 2., delta)
	var flameScaleTarget = 0.777 + (abs(input - flameDamp) * 0.2) * input
	flames.scale.z = damp_value(flames.scale.z, flameScaleTarget, 12., delta)
	
	current_speed = damp_value(current_speed, target_speed, SPEED_DAMP, delta)

func update_boost_effects():
	if current_speed > MAX_SPEED * 0.95:
		vibrate(0.9, 1., fire_rate)

func missile():
	if not is_locked or current_target == null:
		print("⚠️ Cannot fire missile - no target locked!")
		return
	
	print("🚀 MISSILE LAUNCHED at locked target!")
	var new_missile = Missile.instantiate()
	new_missile.global_transform = global_transform

	if new_missile.has_method("set_target"):
		new_missile.set_target(current_target)
	
	get_tree().current_scene.add_child(new_missile)
	vibrate(0.4, 0.6, 0.3)

func update_lock_ui():
	if not is_instance_valid(lock_ui):
		return
	
	if current_target == null or not is_instance_valid(current_target):
		lock_ui.visible = false
		return
	var target_local = camera_node.global_transform.inverse() * current_target.global_position
	var is_behind = target_local.z > 0
	
	if is_behind:
		lock_ui.visible = false
		return
	
	var screen_pos = camera_node.unproject_position(current_target.global_position)
	
	var viewport_size = get_viewport().get_visible_rect().size
	
	if screen_pos.x >= 0 and screen_pos.x <= viewport_size.x and screen_pos.y >= 0 and screen_pos.y <= viewport_size.y:
		lock_ui.visible = true
		
		var centered_pos = screen_pos - lock_ui.size / 2.0
		
		if lock_ui is Control:
			lock_ui.position = centered_pos
		else:
			lock_ui.global_position = centered_pos + lock_ui.size / 2.0 
		
	else:
		lock_ui.visible = false
func shooting(shoot):
	gunLight.transform = guns[current_canon].transform
	if shoot and fire_cooling >= fire_rate:
		crosshair.shoot()
		fire_cooling = 0
		vibrate(0.01, 0.02, fire_rate / 2)
		var new_bullet = Bullet.instantiate()
		new_bullet.global_transform = guns[current_canon].global_transform
		var forward_direction = guns[current_canon].global_transform.basis.z
		new_bullet.set_bullet_color(Color(0.9, 0.453, 0.0, 1.0))
		new_bullet.speed = 1500000
		#new_bullet.damage = 100.
		new_bullet.direction = forward_direction
		get_tree().current_scene.add_child(new_bullet)
		var sound_player = guns[current_canon].get_node("gun-sound")
		sound_player.pitch_scale = randf_range(0.90, 1.10)
		sound_player.play()
		gunLight.light_intensity_lux = 200000.0
		var tween = get_tree().create_tween()
		tween.tween_property(gunLight, "light_intensity_lux", 0.0, fire_rate).set_trans(Tween.TRANS_LINEAR).set_ease(Tween.EASE_IN)
		gunFlare.scale = Vector3(0, 1., 1)
		var flare_tween = get_tree().create_tween()
		flare_tween.parallel().tween_property(gunFlare, "scale:x", 2.0, fire_rate).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		flare_tween.parallel().tween_property(gunFlare, "scale:y", 0., fire_rate).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		current_canon = (current_canon + 1) % guns.size()
		
func rotate_canons():
	for gun in guns:
		gun.look_at(convergence_point.global_position, Vector3.UP, true)
		
func _physics_process(delta):
	if not camera_node or not camera_target or not model_node:
		push_error("Missing node assignments! Assign camera_node, camera_target, and model_node in the inspector.")
		return
	
	var mouse_pos = get_window().get_mouse_position()
	var window_size = get_window().size
	var forward = Input.is_action_pressed("ui-up")
	var backward = Input.is_action_pressed("ui-down")
	var left = Input.is_action_pressed("ui-left")
	var right = Input.is_action_pressed("ui-right")
	var aiming = Input.is_action_pressed("ui_select") or Input.is_mouse_button_pressed(MouseButton.MOUSE_BUTTON_RIGHT)
	var shootingInput = Input.is_action_pressed("shoot")
	shootingInput = shootingInput or Input.is_mouse_button_pressed(MouseButton.MOUSE_BUTTON_LEFT)
	var normalized = Vector2(mouse_pos.x / window_size.x, mouse_pos.y / window_size.y)
	
	if Input.is_action_just_pressed("ui_focus_next"):
		attempt_lock()
		lock_ui.lockOn(lock_time)
	
	Input.is_action_just_pressed("ui_page_down") && _on_damage_received(randf() * 40.)
	Input.is_action_just_pressed("ui_page_up") && heal(randf() * 99.)
	Input.is_action_just_pressed("harpoon") && missile()

	var ndc = Vector2(normalized.x * 2 - 1, 1 - normalized.y * 2)
	mouse_input = ndc
	
	if health <= 0:
		return
	#collisionshape.rotation = model_node.rotation
	handle_targeting(delta)
	smoke.emitting = true if health < 50 else false
	update_camera(delta, aiming)
	move_and_slide()
	update_boost_effects()
	update_inputs()
	pitch(delta)
	yaw(delta)
	roll(left, right, delta)
	thrust(delta)
	gas_control(forward, backward, delta)
	shooting(shootingInput)
	rotate_canons()
	update_lock_ui()
	fire_cooling += delta
