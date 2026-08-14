extends CharacterBody2D

# We need these signals so the BossUI script can hear when health changes!
signal health_changed(new_health, max_health)
signal boss_died

const MAX_HEALTH = 400 
const FLOOR_BOTTOM = 450.0

var health = MAX_HEALTH
var is_dead = false
var player = null
var is_hurt = false

@onready var sprite = $AnimatedSprite2D

func _ready():
	# Add to groups so the player and UI can find it
	add_to_group("enemies")
	add_to_group("boss")
	
	sprite.animation_finished.connect(_on_animation_finished)
	sprite.play("cat_idle")
	
	# Wait one frame to make sure everything else is loaded
	await get_tree().process_frame
	
	player = get_tree().get_first_node_in_group("player")
	
	# Tell the UI to set the health bar to full at the start
	health_changed.emit(health, MAX_HEALTH)


func _physics_process(delta):
	if is_dead:
		return
		
	# We removed the line that forced position.y to 450.0!
	# Now the boss will stay exactly where you placed him in the editor.
	
	move_and_slide()

func take_damage(amount: int, from_pos: Vector2 = Vector2.ZERO, attack_type: String = "jab"):
	if is_dead:
		return

	health -= amount
	is_hurt = true
	sprite.play("cat_hurt")

	# Emit the signal so your BossUI updates!
	health_changed.emit(health, MAX_HEALTH)

	if health <= 0:
		_die()

func _die():
	is_dead = true
	sprite.play("cat_hurt")
	
	# Tell the UI the boss is dead so it can hide the bar
	boss_died.emit()
	
	queue_free()

func _on_animation_finished():
	if sprite.animation == "cat_hurt" and not is_dead:
		is_hurt = false
		sprite.play("cat_idle")
