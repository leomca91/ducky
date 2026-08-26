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

# --- FIRE RATES ---
@export var base_shoot_rate: float = 0.3
@export var heavy_shoot_rate: float = 1.2
@export var bouncy_shoot_rate: float = 0.7
@export var tracker_shoot_rate: float = 1.0
@export var spread_shoot_rate: float = 1.0

# --- NEW: GRENADE VARIABLES ---
@export var grenade_scene: PackedScene
@export var grenade_speed: float = 400.0      
@export var grenade_radius: float = 75.0
@export var grenade_damage: int = 45          
@export var grenade_knockback: float = 1200.0 

var has_exploded = false

# --- MELEE VARIABLES ---
@export var attention_icon: Texture2D
@export var warning_x_offset: float = 40.0 
@export var warning_scale: float = 0.1 
@export var melee_wave_count: int = 3        
@export var melee_wave_delay: float = 0.25  

var warning_sprites = []
var lanes = [310.0, 325.0, 340.0, 355.0, 370.0, 385.0, 400.0, 415.0] 
var safe_lane_index = 0

# --- STATE MACHINE & ATTACKS ---
enum State { IDLE, WINDUP, ATTACKING, OUT_OF_AMMO, RELOADING, MELEE_WINDUP, MELEE_ATTACK, GRENADE }
var current_state = State.RELOADING

enum BulletType { BASE, HEAVY, BOUNCY, TRACKER, SPREAD, MELEE_BEAM }
var current_bullet_type = BulletType.BASE

var phase_timer = 4.0
const WINDUP_DURATION = 1.0 
const ATTACK_DURATION = 4.0
const OUT_OF_AMMO_DURATION = 2.8 
const RELOADING_DURATION = 4.0
const MELEE_WINDUP_DURATION = 1.5 

var shoot_timer = 0.0
var current_shoot_rate = 0.8 
var facing_dir = -1.0 

@export var bullet_scene: PackedScene

var health = MAX_HEALTH
var is_dead = false
var player = null

@onready var sprite = $AnimatedSprite2D
@onready var fire_point = $FirePoint 
@onready var feet_point = $FeetPoint 

func _ready():
	add_to_group("enemies")
	add_to_group("boss")
	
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
			
	phase_timer -= delta
	
	match current_state:
		State.IDLE:
			velocity = Vector2.ZERO
			if sprite.animation != "cat_idle": sprite.play("cat_idle")
			if phase_timer <= 0.0:
				_choose_next_attack()
				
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
				_choose_next_attack()
				
		State.MELEE_WINDUP:
			velocity = Vector2.ZERO
			if sprite.animation != "cat_idle": sprite.play("cat_idle")
			if phase_timer <= 0.0:
				_transition_to(State.MELEE_ATTACK)
				
		State.MELEE_ATTACK:
			velocity = Vector2.ZERO
			if sprite.animation != "cat_melee": sprite.play("cat_melee")
			if phase_timer <= 0.0:
				_transition_to(State.RELOADING)
				
		State.GRENADE:
			velocity = Vector2.ZERO
			if sprite.animation != "cat_grenade": sprite.play("cat_grenade")
			
			# Trigger the throw exactly on frame 10 of the animation
			if sprite.frame >= 10 and not has_exploded:
				_throw_grenade()
				has_exploded = true
				
			if phase_timer <= 0.0:
				_transition_to(State.RELOADING)

	move_and_slide()

# --- DECISION LOGIC ---
func _choose_next_attack():
	var rand = randf()
	if rand <= 0.25:
		_transition_to(State.MELEE_WINDUP)
	elif rand <= 0.50:
		_transition_to(State.GRENADE)
	else:
		_transition_to(State.WINDUP)

# --- TRANSITIONS ---
func _transition_to(new_state: State):
	current_state = new_state
	match new_state:
		State.IDLE:
			phase_timer = 1.0
		State.WINDUP:
			phase_timer = WINDUP_DURATION
		State.ATTACKING:
			phase_timer = ATTACK_DURATION
			current_bullet_type = randi() % 5
			match current_bullet_type:
				BulletType.HEAVY: current_shoot_rate = heavy_shoot_rate
				BulletType.SPREAD: current_shoot_rate = spread_shoot_rate
				BulletType.BOUNCY: current_shoot_rate = bouncy_shoot_rate
				BulletType.TRACKER: current_shoot_rate = tracker_shoot_rate
				_: current_shoot_rate = base_shoot_rate
			shoot_timer = 0.0 
		State.OUT_OF_AMMO:
			phase_timer = OUT_OF_AMMO_DURATION
		State.RELOADING:
			phase_timer = RELOADING_DURATION 
		State.MELEE_WINDUP:
			phase_timer = MELEE_WINDUP_DURATION
			_show_melee_warnings()
		State.MELEE_ATTACK:
			phase_timer = (melee_wave_count * melee_wave_delay) + 0.5 
			_clear_warnings()
			_fire_bullet_wall()
		State.GRENADE:
			phase_timer = 1.6 
			has_exploded = false

# --- GRENADE LOGIC ---
func _throw_grenade():
	if not grenade_scene:
		print("WARNING: Grenade scene not assigned in Inspector!")
		return
		
	var grenade = grenade_scene.instantiate()
	get_parent().add_child(grenade)
	
	# Spawn it at the cat's hand (fire_point)
	grenade.global_position = fire_point.global_position
	
	# Figure out exactly where the floor is based on the cat's feet
	var ground_level = global_position.y
	if feet_point:
		ground_level = feet_point.global_position.y
	
	# Tell the grenade which way to go and pass it the stats PLUS the floor level!
	var dir = Vector2(facing_dir, 0).normalized()
	if grenade.has_method("setup"):
		grenade.setup(dir, grenade_speed, grenade_damage, grenade_knockback, grenade_radius, ground_level)

# --- MELEE LOGIC ---
func _show_melee_warnings():
	safe_lane_index = randi() % lanes.size()
	
	for i in range(lanes.size()):
		if abs(lanes[i] - lanes[safe_lane_index]) < 25.0:
			if i == safe_lane_index:
				var safe_mark = ColorRect.new()
				safe_mark.color = Color(0.2, 1.0, 0.2, 0.4) 
				var lane_width = 800.0
				safe_mark.size = Vector2(lane_width, 60) 
				var start_x = global_position.x + (warning_x_offset * facing_dir)
				if facing_dir == -1:
					safe_mark.position = Vector2(start_x - lane_width, lanes[i] - 30)
				else:
					safe_mark.position = Vector2(start_x, lanes[i] - 30)
				get_parent().add_child(safe_mark)
				warning_sprites.append(safe_mark)
			continue 
			
		var warning = Sprite2D.new()
		warning.texture = attention_icon
		warning.scale = Vector2(warning_scale, warning_scale) 
		warning.global_position = Vector2(global_position.x + (warning_x_offset * facing_dir), lanes[i])
		get_parent().add_child(warning)
		warning_sprites.append(warning)

func _clear_warnings():
	for warning in warning_sprites:
		if is_instance_valid(warning):
			warning.queue_free()
	warning_sprites.clear()
	
func _fire_bullet_wall():
	var dir = Vector2(facing_dir, 0).normalized()
	for wave in range(melee_wave_count):
		if is_dead:
			break 
		for i in range(lanes.size()):
			if abs(lanes[i] - lanes[safe_lane_index]) < 25.0:
				continue
			var bullet = bullet_scene.instantiate()
			get_parent().add_child(bullet)
			bullet.global_position = Vector2(global_position.x + (warning_x_offset * facing_dir), lanes[i])
			if bullet.has_method("setup"):
				bullet.setup(BulletType.BASE, dir, null) 
		if wave < melee_wave_count - 1:
			await get_tree().create_timer(melee_wave_delay).timeout

# --- EXISTING COMBAT LOGIC ---
func _shoot():
	if not bullet_scene:
		return
		
	var dir = Vector2(facing_dir, 0).normalized()
	
	if current_bullet_type == BulletType.SPREAD:
		var angles = [-0.25, 0.0, 0.25]
		for angle in angles:
			var bullet = bullet_scene.instantiate()
			get_parent().add_child(bullet)
			bullet.global_position = fire_point.global_position
			var spread_dir = dir.rotated(angle)
			if bullet.has_method("setup"):
				bullet.setup(current_bullet_type, spread_dir, player)
	else:
		var bullet = bullet_scene.instantiate()
		get_parent().add_child(bullet)
		bullet.global_position = fire_point.global_position
		if bullet.has_method("setup"):
			bullet.setup(current_bullet_type, dir, player)

func take_damage(amount: int, from_pos: Vector2 = Vector2.ZERO, attack_type: String = "jab"):
	if is_dead:
		return

	health -= amount
	health_changed.emit(health, MAX_HEALTH)

	if health <= 0:
		_die()

func _die():
	is_dead = true
	_clear_warnings()
	boss_died.emit()
	
	# NEW: Find the final win screen and show it!
	var win_screen = get_tree().get_first_node_in_group("final_win_screen")
	if win_screen:
		win_screen.show_win_screen()
	else:
		print("ERROR: final_win_screen not found in the scene!")
	
	await get_tree().create_timer(0.5).timeout
	queue_free()
