extends CharacterBody3D

const MAX_SPEED = 80.0
const MIN_SPEED = 20.0
const SPEED_DAMP = 2.
var current_speed = 30.0

const MAX_ROTATION_SPEED = 2.0
var rotation_speed = 0.0
const ANIMATION_SPEED = 5.0

@export var camera_node: Camera3D
@export var camera_target: Node3D
@onready var model_node = $model_node
@onready var guns = [$"model_node/gun-1", $"model_node/gun-2"]
@onready var atat = $"../Sketchfab_Scene"
@onready var cable = $"../cable"
@export var atatOne = Node3D
@onready var cameraOrbit = $"camera-orbit"
var isPlayingCinematic = false
const CAMERA_FOV_NORMAL = 50.0
const CAMERA_FOV_AIMING = 30.0
const CAMERA_FOV_BOOST = 60.0
@onready var camera_attributes = $"../WorldEnvironment".camera_attributes
@onready var cinematicCamera = $"../Sketchfab_Scene/Camera3D"
var harpoonTime = 0
var isHarpooning = false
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

#@onready var guns = [$"CollisionShape3D/model_node/Gun2", $"CollisionShape3D/model_node/Gun3", $"CollisionShape3D/model_node/Gun4", $"CollisionShape3D/model_node/Gun1"]
@onready var main = get_tree().current_scene
#@onready var gunLight = $CollisionShape3D/model_node/gunLight
#@onready var gunFlare = $CollisionShape3D/model_node/gunLight/gunFlare
#@onready var flames = $CollisionShape3D/model_node/flames
#@onready var convergence_point = $CollisionShape3D/convergence
#@onready var crosshair = $CollisionShape3D/convergence/SubViewport/Crosshair
#@onready var healthBar = $"../hud container/SubViewport/Control"
#@onready var hudContainer = $"../hud container"
#@onready var postprocessing = $"../CanvasLayer/Postprocessing"
#@onready var engine_sound = $CollisionShape3D/model_node/engine
var engine_pitch = 1
var Bullet = load("res://bullet.tscn")
const fire_rate = 0.05
var fire_cooling = 0
var flameDamp = 0.
var current_canon = 0;
func damp_value(current, target, smoothness, delta):
	return lerp(current, target, 1.0 - exp(-smoothness * delta))
	

func update_inputs():
	input_dir.x = Input.get_joy_axis(0, JOY_AXIS_LEFT_X) * input_scale if abs(Input.get_joy_axis(0, JOY_AXIS_LEFT_X)) >= dead_zone else 0. 
	input_dir.y = Input.get_joy_axis(0, JOY_AXIS_LEFT_Y) * input_scale if abs(Input.get_joy_axis(0, JOY_AXIS_LEFT_Y)) >= dead_zone else 0.
	

#func heal(amount:float):
	#health += amount
	#GlobalSignals.emit_signal("health_changed", health)
	#healthBar.heal_damage(amount)
	
func vibrate(min_value:float, max_value:float, duration:float):
	Input.start_joy_vibration(0, min_value, max_value, duration)
		
func camera_shake(intensity: float, duration: float):
	var original_rotation = camera_target.rotation
	
	var shake_tween = get_tree().create_tween()
	shake_tween.set_parallel(true)
	
	#var time_elapsed = 0.0
	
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
	camera_node.global_transform.basis = Basis(current_quat.slerp(target_quat, 10.0 * delta))

	
func yaw(delta):
	var x = mouse_input.x
	
	# Get local up axis and rotate around it
	#var current_quat = quaternion
	#var local_up = current_quat * Vector3.UP
	#var yaw_quat = Quaternion(local_up, -x * 0.02)
	#quaternion = yaw_quat * current_quat  # premultiply
	rotation.y += -x * 0.025
	
	# Model animation
	var target_z = x * PI / 6
	model_node.rotation.z = damp_value(model_node.rotation.z, target_z, ANIMATION_SPEED, delta)
	
	var target_x = (x + rotation_speed + overshoot * 10.0) * 8.
	model_node.position.x = damp_value(model_node.position.x, target_x, ANIMATION_SPEED / 2.0, delta)

func pitch(delta):
	var y = -mouse_input.y
	
	# Get local right axis and rotate around it
	rotation.x = damp_value(rotation.x, y * 0.8, 2., delta)
	
	# Model animation
	var target_y = y * 2.
	model_node.position.y = damp_value(model_node.position.y, target_y, ANIMATION_SPEED, delta)
	
func thrust(delta):
	var direction = global_transform.basis.z
	global_position += direction * current_speed * delta
	
func gas_control(forward, backward, delta):
	var input = float(forward) - float(backward)
	var target_speed = current_speed
	engine_pitch = 1 + 0.5 * current_speed / MAX_SPEED
	#engine_sound.pitch_scale = engine_pitch
	
	if input > 0:
		target_speed = MAX_SPEED
	elif input < 0:
		target_speed = MIN_SPEED
	elif input == 0:
		target_speed = MAX_SPEED * 0.8
	
	current_speed = damp_value(current_speed, target_speed, SPEED_DAMP, delta)
	

func update_boost_effects():
	if current_speed > MAX_SPEED * 0.95:
		vibrate(0.9, 1., fire_rate)
		#var shake_amount = 0.002
		#camera_target.rotation.x += sin(Time.get_ticks_msec() * 0.05) * shake_amount
		#camera_target.rotation.y += cos(Time.get_ticks_msec() * 0.07) * shake_amount
		
	
	
func shooting(shoot):
	#gunLight.transform = guns[current_canon].transform
	if shoot and fire_cooling >= fire_rate:
		#crosshair.shoot()
		fire_cooling = 0
		vibrate(0.01, 0.02, fire_rate / 2)
		var new_bullet = Bullet.instantiate()
		new_bullet.global_transform = guns[current_canon].global_transform
		var forward_direction = guns[current_canon].global_transform.basis.z
		new_bullet.set_bullet_color(Color(3.974, 0.0, 0.737, 1.0))
		new_bullet.speed = 500
		new_bullet.direction = forward_direction
		get_tree().current_scene.add_child(new_bullet)
		#var sound_player = guns[current_canon].get_node("gun-sound")
		#sound_player.pitch_scale = randf_range(0.90, 1.10)
		#sound_player.volume_db = -2
		#sound_player.play()
		#gunLight.light_intensity_lux = 200000.0
		#var tween = get_tree().create_tween()
		#tween.tween_property(gunLight, "light_intensity_lux", 0.0, fire_rate).set_trans(Tween.TRANS_LINEAR).set_ease(Tween.EASE_IN)
		#gunFlare.scale = Vector3(0, 1., 1)
		#var flare_tween = get_tree().create_tween()
		#flare_tween.parallel().tween_property(gunFlare, "scale:x", 2.0, fire_rate).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		#flare_tween.parallel().tween_property(gunFlare, "scale:y", 0., fire_rate).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		current_canon = (current_canon + 1) % guns.size()
		#
#func rotate_canons():
	#for gun in guns:
		#gun.look_at(convergence_point.global_position, Vector3.UP, true)
		##gun.rotate_z(deg_to_rad(90))
		#
		
func harpoon():
	if global_position.distance_to(atatOne.global_position) <= 100.:
		cameraOrbit.scale = Vector3(6.0, 6., 6.)
		cable.start_rope()
		isHarpooning = true
	else:
		cameraOrbit.rotation.x = 0.
		cameraOrbit.rotation.y = 0.
		cameraOrbit.rotation.z = 0.
		cameraOrbit.scale = Vector3.ONE
		cable.destroy_rope()
		isHarpooning = false
		return
		
func killAtAt(delta):
	if isHarpooning:
		harpoonTime += delta
	else:
		harpoonTime = 0
	
	if harpoonTime >= 10.:
		atat.die()
		visible = false
		cinematicCamera.current = true
		isPlayingCinematic = true
		cable.stop_rope()
	
	if harpoonTime >= 15:
		visible = true
		cinematicCamera.current = false
		isPlayingCinematic = false
		cameraOrbit.rotation.x = 0.
		cameraOrbit.rotation.y = 0.
		cameraOrbit.rotation.z = 0.
		cameraOrbit.scale = Vector3.ONE
		cable.destroy_rope()
		isHarpooning = false
		return
		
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
	
	
	#Input.is_action_just_pressed("ui_page_down") && _on_damage_received(randf() * 40.)
	#Input.is_action_just_pressed("ui_page_up") && heal(randf() * 99.)

	var ndc = Vector2(normalized.x * 2 - 1, 1 - normalized.y * 2)
	mouse_input = ndc
	#return
	#velocity.y -= GRAVITY * delta
	update_camera(delta, aiming)
	move_and_slide()
	#update_boost_effects()
	update_inputs()
	pitch(delta)
	yaw(delta)
	#roll(left, right, delta)
	Input.is_action_just_pressed("harpoon") && harpoon()
	killAtAt(delta)
	print(harpoonTime)
	if !isPlayingCinematic:
		thrust(delta)
	gas_control(forward, backward, delta)
	shooting(shootingInput)
	#rotate_canons()
	fire_cooling += delta
