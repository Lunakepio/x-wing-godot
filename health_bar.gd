extends Control
@onready var healthBar = $HealthBar
@onready var damageBar = $DamageBar
var health = 100

var active_flash_tween: Tween = null
var active_damage_tween: Tween = null
var damage_timer: SceneTreeTimer = null

func take_damage(amount: float):
	health -= amount
	health = max(health, 0)
	
	healthBar.value = health
	if active_flash_tween:
		active_flash_tween.kill()
	if active_damage_tween:
		active_damage_tween.kill()
	
	active_flash_tween = create_tween()
	active_flash_tween.tween_property(damageBar, "modulate", Color(2.454, 1.27, 0.0, 1.0), 0.01).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	active_flash_tween.tween_property(damageBar, "modulate", Color(1.825, 0.937, 0.0, 1.0), 0.7).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUART)
	
	if damage_timer:
		damage_timer.timeout.disconnect(_on_damage_delay_complete)
	
	damage_timer = get_tree().create_timer(1.5)
	damage_timer.timeout.connect(_on_damage_delay_complete)

func _on_damage_delay_complete():
	if active_damage_tween:
		active_damage_tween.kill()
	
	active_damage_tween = create_tween()
	active_damage_tween.tween_property(damageBar, "value", health, 1.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)

func heal_damage(amount: float):
	health += amount
	health = min(health, 100)
	
	damageBar.value = health
	
	if active_flash_tween:
		active_flash_tween.kill()
	if active_damage_tween:
		active_damage_tween.kill()
	
	active_flash_tween = create_tween()
	active_flash_tween.tween_property(damageBar, "modulate", Color(0.0, 2.454, 2.146, 1.0), 0.01).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	active_flash_tween.tween_property(damageBar, "modulate", Color(0.0, 1.638, 1.868, 1.0), 0.7).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUART)
	
	if damage_timer:
		damage_timer.timeout.disconnect(_on_damage_delay_complete)
	
	damage_timer = get_tree().create_timer(1.5)
	damage_timer.timeout.connect(_on_heal_delay_complete)

func _on_heal_delay_complete():
	if active_damage_tween:
		active_damage_tween.kill()
	
	active_damage_tween = create_tween()
	active_damage_tween.tween_property(healthBar, "value", health, 1.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)
