extends CharacterBody2D

# --- SIGNALS FOR THE UI ---
signal health_changed(new_health: int, max_health: int)
signal died

# --- STATS & MOVEMENT ---
const MAX_HEALTH = 400
const FLOOR_TOP = 300.0
const FLOOR_BOTTOM = 450.0
const DEPTH_SPEED = 60.0

# --- STATE MACHINE VARIABLES ---
enum State { IDLE, ATTACKING, RELOADING }
var current_state = State.IDLE

var phase_timer = 0.0
const ATTACK_DURATION = 4.0
const RELOADING_DURATION = 4.0
const SHOOT_RATE = 0.1 

var shoot_timer = 0.0
var facing_dir = -1.0 

@export var bullet_scene: PackedScene

var health = MAX_HEALTH
var is_dead = false

# --- NEW GUN SETTINGS ---
# I changed the Y to a positive number so it moves down to the gun barrel, 
# rather than up to the ceiling! You may need to tweak these slightly.
const GUN_OFFSET = Vector2(80, 20)      
const TARGET_OFFSET = Vector2(0, -20)   
const BULLET_SPREAD = 0.15              

# --- REFERENCES ---
@onready var sprite = $AnimatedSprite2D # Change this to AnimatedSprite2D if you are using one!

func _ready():
	add_to_group("boss")
	add_to_group("enemies")
	
	current_state = State.RELOADING
	phase_timer = RELOADING_DURATION

func _physics_process(delta):
	if is_dead:
		return
		
	phase_timer -= delta
	
	# --- FACE THE PLAYER ---
	var player = get_tree().get_first_node_in_group("player")
	if player:
		if player.global_position.x < global_position.x:
			facing_dir = -1.0
			sprite.flip_h = false # Assuming the default sprite faces left
		else:
			facing_dir = 1.0
			sprite.flip_h = true
	# -----------------------
	
	match current_state:
		State.IDLE:
			if phase_timer <= 0.0:
				_transition_to(State.ATTACKING)
				
		State.ATTACKING:
			shoot_timer -= delta
			if shoot_timer <= 0.0:
				_shoot()
				shoot_timer = SHOOT_RATE
				
			if phase_timer <= 0.0:
				_transition_to(State.RELOADING)
				
		State.RELOADING:
			if phase_timer <= 0.0:
				_transition_to(State.ATTACKING)
				
	move_and_slide()

func _transition_to(new_state: State):
	current_state = new_state
	match new_state:
		State.IDLE:
			phase_timer = 1.0
		State.ATTACKING:
			phase_timer = ATTACK_DURATION
			shoot_timer = SHOOT_RATE
		State.RELOADING:
			phase_timer = RELOADING_DURATION

func _shoot():
	if not bullet_scene:
		print("WARNING: No bullet scene assigned to Cat Boss!")
		return
		
	var bullet = bullet_scene.instantiate()
	get_parent().add_child(bullet)
	
	var spawn_pos = global_position
	# Apply the offset based on which way the cat is facing
	spawn_pos.x += GUN_OFFSET.x * facing_dir 
	spawn_pos.y += GUN_OFFSET.y
	bullet.global_position = spawn_pos
	
	var player = get_tree().get_first_node_in_group("player")
	if player:
		var target_pos = player.global_position + TARGET_OFFSET
		var dir = (target_pos - spawn_pos).normalized()
		
		dir.y += randf_range(-BULLET_SPREAD, BULLET_SPREAD)
		dir = dir.normalized()
		
		if bullet.has_method("set_direction"):
			bullet.set_direction(dir)

func take_damage(amount: int, hit_pos: Vector2, attack_type: String):
	if is_dead:
		return
		
	health -= amount
	health_changed.emit(health, MAX_HEALTH)
	
	if health <= 0:
		die()

func die():
	if is_dead:
		return
		
	is_dead = true
	died.emit()
	
	print("Cat Boss Defeated!")
	queue_free()
