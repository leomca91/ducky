extends CharacterBody2D

# --- SIGNALS FOR THE UI ---
signal health_changed(new_health, max_health)
signal boss_died

# --- STATS & MOVEMENT ---
const MAX_HEALTH = 300 
const FLOOR_TOP = 300.0    
const FLOOR_BOTTOM = 415.0 
const DEPTH_SPEED = 150.0       
const SLOW_DEPTH_SPEED = 45.0   

# --- STATE MACHINE & ATTACKS ---
enum State { IDLE, WINDUP, ATTACKING, OUT_OF_AMMO, RELOADING }
var current_state = State.RELOADING

# Must match the bullet's Type enum!
enum BulletType { BASE, HEAVY, BOUNCY, TRACKER, SPREAD }
var current_bullet_type = BulletType.BASE

var phase_timer = 4.0
const WINDUP_DURATION = 1.0 
const ATTACK_DURATION = 4.0
const OUT_OF_AMMO_DURATION = 2.8 
const RELOADING_DURATION = 4.0

var shoot_timer = 0.0
var current_shoot_rate = 0.8 # Slower default shoot rate
var facing_dir = -1.0 

@export var bullet_scene: PackedScene

var health = MAX_HEALTH
var is_dead = false
var player = null
var is_hurt = false

@onready var sprite = $AnimatedSprite2D
@onready var fire_point = $FirePoint 
@onready var feet_point = $FeetPoint 

func _ready():
	add_to_group("enemies")
	add_to_group("boss")
	
	sprite.animation_finished.connect(_on_animation_finished)
	sprite.play("cat_reload")
	
	await get_tree().process_frame
	
	player = get_tree().get_first_node_in_group("player")
	health_changed.emit(health, MAX_HEALTH)

func _physics_process(delta):
	if is_dead:
		return
		
	if feet_point:
		global_position.y = clamp(global_position.y, FLOOR_TOP - feet_point.position.y, FLOOR_BOTTOM - feet_point.position.y)
		
	if player:
		if player.global_position.x < global_position.x:
			facing_dir = -1.0
			sprite.flip_h = true 
		else:
			facing_dir = 1.0
			sprite.flip_h = false
			
		fire_point.position.x = abs(fire_point.position.x) * facing_dir
			
	if not is_hurt:
		phase_timer -= delta
		
		match current_state:
			State.IDLE:
				velocity = Vector2.ZERO
				if sprite.animation != "cat_idle": sprite.play("cat_idle")
				if phase_timer <= 0.0:
					_transition_to(State.WINDUP)
					
			State.WINDUP:
				velocity = Vector2.ZERO
				if sprite.animation != "cat_idle": sprite.play("cat_idle") 
				
				if phase_timer <= 0.0:
					_transition_to(State.ATTACKING)
					
			State.ATTACKING:
				if sprite.animation != "cat_shooting": sprite.play("cat_shooting")
				
				if player and fire_point:
					var target_y = player.global_position.y
					var current_gun_y = fire_point.global_position.y
					var y_difference = target_y - current_gun_y
					
					if abs(y_difference) > 15.0:
						velocity.y = sign(y_difference) * SLOW_DEPTH_SPEED
					else:
						velocity.y = 0
				else:
					velocity.y = 0
				
				shoot_timer -= delta
				if shoot_timer <= 0.0:
					_shoot()
					shoot_timer = current_shoot_rate
					
				if phase_timer <= 0.0:
					_transition_to(State.OUT_OF_AMMO)
					
			State.OUT_OF_AMMO:
				velocity = Vector2.ZERO
				if sprite.animation != "cat_outofammo": sprite.play("cat_outofammo")
				
				if sprite.frame <= 16:
					shoot_timer -= delta
					if shoot_timer <= 0.0:
						_shoot()
						shoot_timer = current_shoot_rate
				
				if phase_timer <= 0.0:
					_transition_to(State.RELOADING)
					
			State.RELOADING:
				if sprite.animation != "cat_reload": sprite.play("cat_reload")
				
				if player and fire_point:
					var target_y = player.global_position.y
					var current_gun_y = fire_point.global_position.y
					var y_difference = target_y - current_gun_y
					
					if abs(y_difference) > 15.0:
						velocity.y = sign(y_difference) * DEPTH_SPEED
					else:
						velocity.y = 0
				else:
					velocity.y = 0
					
				velocity.x = 0
					
				if phase_timer <= 0.0:
					_transition_to(State.WINDUP)
	else:
		velocity = Vector2.ZERO

	move_and_slide()

func _transition_to(new_state: State):
	current_state = new_state
	match new_state:
		State.IDLE:
			phase_timer = 1.0
		State.WINDUP:
			phase_timer = WINDUP_DURATION
		State.ATTACKING:
			phase_timer = ATTACK_DURATION
			
			# Pick a random attack type for this phase!
			current_bullet_type = randi() % 5
			
			# Adjust the firing rate based on the attack type
			match current_bullet_type:
				BulletType.HEAVY: current_shoot_rate = 1.2    # Very slow
				BulletType.SPREAD: current_shoot_rate = 1.0   # Slow
				BulletType.BOUNCY: current_shoot_rate = 0.7   # Medium
				BulletType.TRACKER: current_shoot_rate = 1.0  # Slow
				_: current_shoot_rate = 0.8                   # Default
				
			shoot_timer = 0.0 
		State.OUT_OF_AMMO:
			phase_timer = OUT_OF_AMMO_DURATION
		State.RELOADING:
			phase_timer = RELOADING_DURATION 

func _shoot():
	if not bullet_scene:
		return
		
	var dir = Vector2(facing_dir, 0).normalized()
	
	if current_bullet_type == BulletType.SPREAD:
		# Fire 3 bullets at different angles (-15, 0, and +15 degrees)
		var angles = [-0.25, 0.0, 0.25]
		for angle in angles:
			var bullet = bullet_scene.instantiate()
			get_parent().add_child(bullet)
			bullet.global_position = fire_point.global_position
			
			var spread_dir = dir.rotated(angle)
			if bullet.has_method("setup"):
				bullet.setup(current_bullet_type, spread_dir, player)
	else:
		# Standard single bullet
		var bullet = bullet_scene.instantiate()
		get_parent().add_child(bullet)
		bullet.global_position = fire_point.global_position
		
		if bullet.has_method("setup"):
			bullet.setup(current_bullet_type, dir, player)

func take_damage(amount: int, from_pos: Vector2 = Vector2.ZERO, attack_type: String = "jab"):
	if is_dead or is_hurt:
		return

	health -= amount
	is_hurt = true
	sprite.play("cat_hurt")

	health_changed.emit(health, MAX_HEALTH)

	if health <= 0:
		_die()

func _die():
	is_dead = true
	sprite.play("cat_hurt")
	boss_died.emit()
	
	await get_tree().create_timer(0.5).timeout
	queue_free()

func _on_animation_finished():
	if sprite.animation == "cat_hurt" and not is_dead:
		is_hurt = false
