extends CharacterBody2D

const SPEED              = 150.0
const JUMP_VEL           = -300.0
const JUMP_HOLD_BOOST    = -150.0
const JUMP_HOLD_TIME     = 0.2
const GRAVITY            = 800.0
const FALL_GRAVITY       = 1100.0
const FLAP_VEL           = -220.0
const MAX_FLAPS          = 8
const DEPTH_SPEED        = 80.0
const FLOOR_TOP          = 300.0
const FLOOR_BOTTOM       = 415.0
const SPAM_HOLD_TIME     = 0.4
const CROUCH_SPEED_MULT  = 0.3

# --- SCALE VARIABLES ---
const MIN_SCALE          = 0.85 
const MAX_SCALE          = 1.0
# -----------------------

const ROLL_SPEED         = 350.0
const ROLL_DEPTH_SPEED   = 200.0
const ROLL_DURATION      = 0.35
const ROLL_COOLDOWN      = 1.0
const LEFT_BOUNDARY      = 0.0
const ATTACK_SLOW        = 0.3
const MAX_HEALTH         = 100
const PARRY_HEAL         = 7
const PARRY_WINDOW       = 0.3
const PARRY_COOLDOWN     = 1.5 
const INVINCIBLE_TIME    = 0.5
const HIT_REACTION_DELAY = 0.2
const BASE_DAMAGE_TAKEN  = 11
const HEAVY_COOLDOWN     = 1.5
const COOLDOWN_FRAMES    = 7
const JAB_COOLDOWN       = 0.1

const DMG_RIGHT_HOOK     = 5
const DMG_SPAM_ATTACK    = 2
const DMG_FSMASH         = 12
const DMG_FTILT          = 10
const DMG_USMASH         = 18

const REACH_RIGHT_HOOK   = 60.0
const REACH_SPAM         = 55.0
const REACH_FSMASH       = 70.0
const REACH_FTILT        = 65.0
const REACH_USMASH       = 60.0
const SPAM_HIT_RATE      = 0.15

var is_jumping           = false
var jump_y               = 0.0
var visual_offset        = 0.0
var hold_timer           = 0.0
var current_attack       = ""
var flap_count           = 0
var has_inhaled          = false
var jump_hold_timer      = 0.0
var is_holding_jump      = false
var is_crouching         = false
var is_rolling           = false
var roll_timer           = 0.0
var roll_dir_x           = 0.0
var roll_dir_y           = 0.0
var roll_cooldown_timer  = 0.0
var is_dead              = false
var is_hurt              = false
var invincible_timer     = 0.0
var is_parrying          = false
var parry_timer          = 0.0
var parry_used           = false

# --- NEW: KNOCKBACK VARIABLE ---
var knockback_vel        = Vector2.ZERO

var shared_cooldown_timer = 0.0
var current_max_cooldown  = 1.5 

var health               = MAX_HEALTH
var hud                  = null
var spam_hit_timer       = 0.0
var cooldown_icon        = null
var jab_cooldown_timer   = 0.0

var q_used               = false
var e_used               = false
var r_used               = false

# Camera Shake Variables
var camera: Camera2D     = null
var shake_intensity      = 0.0
var shake_timer          = 0.0

@onready var sprite      = $AnimatedSprite2D
@onready var snd_hurt    = $SndHurt
@onready var snd_die     = $SndDie
@onready var snd_parry   = $SndParry
@onready var snd_roll    = $SndRoll

func _ready():
	sprite.animation_finished.connect(_on_animation_finished)
	position.y = FLOOR_BOTTOM
	add_to_group("player")

	snd_hurt.stream  = preload("res://Sounds/Hurt.wav")
	snd_die.stream   = preload("res://Sounds/Die.wav")
	snd_parry.stream = preload("res://Sounds/Fantacy sounds/WAV Files/SFX/Attacks/Sword Attacks Hits and Blocks/BetterParry.wav")
	snd_roll.stream  = preload("res://Sounds/Woosh.wav")

	camera = get_node_or_null("Camera2D")

	await get_tree().process_frame
	hud = get_tree().get_first_node_in_group("hud")
	if hud:
		hud.set_max_health(MAX_HEALTH)
		cooldown_icon = hud.get_node_or_null("CooldownIcon")
		if cooldown_icon:
			cooldown_icon.stop()
			cooldown_icon.scale = Vector2(2, 2)
			cooldown_icon.frame = COOLDOWN_FRAMES

func apply_screen_shake(intensity: float, duration: float):
	var cam = get_viewport().get_camera_2d()
	if cam and cam.has_method("apply_screen_shake"):
		cam.apply_screen_shake(intensity, duration)

func _on_animation_finished():
	match sprite.animation:
		"RightHook", "SpamAttack", "Land":
			current_attack = ""
		"Fsmash", "Ftilt", "Usmash":
			current_attack = ""
		"Inhale":
			sprite.play("Flapping")
		"Roll1":
			is_rolling     = false
			current_attack = ""
		"Hurt":
			is_hurt        = false 
		"Parry":
			is_parrying    = false
			parry_timer    = 0.0
			parry_used     = false
		"Death":
			pass

func _input(event):
	if is_dead:
		return

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if current_attack == "" and jab_cooldown_timer <= 0.0:
				hold_timer = 0.0
				spam_hit_timer = 0.0
				jab_cooldown_timer = JAB_COOLDOWN
				_start_attack("RightHook")
		else:
			hold_timer = 0.0
			if current_attack == "SpamAttack":
				current_attack = ""

	if event.is_action_pressed("attack_q"):
		if current_attack == "" and shared_cooldown_timer <= 0.0 and not is_hurt and not is_parrying:
			shared_cooldown_timer = HEAVY_COOLDOWN
			current_max_cooldown  = HEAVY_COOLDOWN
			_start_attack("Fsmash")

	if event.is_action_pressed("attack_e"):
		if current_attack == "" and shared_cooldown_timer <= 0.0 and not is_hurt and not is_parrying:
			shared_cooldown_timer = HEAVY_COOLDOWN
			current_max_cooldown  = HEAVY_COOLDOWN
			_start_attack("Ftilt")

	if event.is_action_pressed("attack_r"):
		if current_attack == "" and shared_cooldown_timer <= 0.0 and not is_hurt and not is_parrying:
			shared_cooldown_timer = HEAVY_COOLDOWN
			current_max_cooldown  = HEAVY_COOLDOWN
			_start_attack("Usmash")

	if event.is_action_pressed("parry"):
		if not is_parrying and not is_hurt and not is_dead and shared_cooldown_timer <= 0.0:
			current_attack = ""
			is_parrying = true
			is_rolling = false
			parry_timer = PARRY_WINDOW
			shared_cooldown_timer = PARRY_COOLDOWN
			current_max_cooldown  = PARRY_COOLDOWN
			sprite.play("Parry")

	if event.is_action_pressed("roll"):
		if not is_hurt and not is_parrying:
			_do_roll()

func _do_roll():
	if is_rolling or roll_cooldown_timer > 0.0:
		return
	is_rolling          = true
	roll_timer          = ROLL_DURATION
	current_attack      = "Roll1"
	roll_cooldown_timer = ROLL_COOLDOWN
	is_parrying         = true
	parry_timer         = ROLL_DURATION
	snd_roll.play()

	var dir_x  = Input.get_axis("move_left", "move_right")
	var dir_y  = Input.get_axis("move_up", "move_down")
	
	# --- STRICT STRAIGHT LINE ROLL LOGIC ---
	if dir_x == 0 and dir_y != 0:
		roll_dir_x = 0.0
		roll_dir_y = dir_y
	elif dir_x != 0 and dir_y == 0:
		roll_dir_x = dir_x
		roll_dir_y = 0.0
	elif dir_x != 0 and dir_y != 0:
		roll_dir_x = dir_x
		roll_dir_y = 0.0
	else:
		roll_dir_x = 1.0 if not sprite.flip_h else -1.0
		roll_dir_y = 0.0

	if roll_dir_x != 0:
		sprite.flip_h = roll_dir_x < 0
		
	sprite.play("Roll1")

func _start_attack(attack_name: String):
	if is_dead:
		return
	current_attack = attack_name
	sprite.play(attack_name)

	var damage      = 0
	var reach       = 0.0
	var attack_type = "jab"
	match attack_name:
		"RightHook":
			damage      = DMG_RIGHT_HOOK
			reach       = REACH_RIGHT_HOOK
			attack_type = "jab"
		"Fsmash":
			damage      = DMG_FSMASH
			reach       = REACH_FSMASH
			attack_type = "smash"
		"Ftilt":
			damage      = DMG_FTILT
			reach       = REACH_FTILT
			attack_type = "smash"
		"Usmash":
			damage      = DMG_USMASH
			reach       = REACH_USMASH
			attack_type = "usmash"

	if damage > 0:
		_hit_nearby_enemies(damage, reach, attack_type)

func _hit_nearby_enemies(damage: int, reach: float, attack_type: String = "jab"):
	var enemies = get_tree().get_nodes_in_group("enemies")
	for enemy in enemies:
		var dist      = global_position.distance_to(enemy.global_position)
		var hit_reach = reach * 1.5 if enemy.is_in_group("boss") else reach
		if dist < hit_reach:
			enemy.take_damage(damage, global_position, attack_type)

func _physics_process(delta):
	if is_dead:
		return

	if invincible_timer > 0.0:
		invincible_timer -= delta
		sprite.modulate.a = 0.5 if fmod(invincible_timer, 0.1) > 0.05 else 1.0
		if invincible_timer <= 0.0:
			invincible_timer = 0.0
			is_hurt = false
	else:
		sprite.modulate.a = 1.0
		is_hurt = false 

	# --- NEW: DECAY KNOCKBACK ---
	if knockback_vel.x != 0:
		knockback_vel.x = lerp(knockback_vel.x, 0.0, 5.0 * delta)
		if abs(knockback_vel.x) < 10.0:
			knockback_vel.x = 0.0

	if jab_cooldown_timer > 0.0 and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		jab_cooldown_timer -= delta
		if jab_cooldown_timer < 0.0:
			jab_cooldown_timer = 0.0

	if roll_cooldown_timer > 0.0:
		roll_cooldown_timer -= delta
		if roll_cooldown_timer < 0.0:
			roll_cooldown_timer = 0.0

	var max_cooldown_pct = 0.0
	if shared_cooldown_timer > 0.0:
		shared_cooldown_timer -= delta
		if shared_cooldown_timer < 0.0:
			shared_cooldown_timer = 0.0
		if current_max_cooldown > 0.0:
			max_cooldown_pct = shared_cooldown_timer / current_max_cooldown

	if max_cooldown_pct > 0.0:
		var visual_pct = 1.0 - max_cooldown_pct 
		var frame = int(visual_pct * COOLDOWN_FRAMES)
		frame = clamp(frame, 0, COOLDOWN_FRAMES)
		if cooldown_icon:
			cooldown_icon.frame = frame
	else:
		if cooldown_icon:
			cooldown_icon.frame = COOLDOWN_FRAMES

	if is_parrying and parry_timer > 0.0:
		parry_timer -= delta

	if current_attack == "SpamAttack":
		spam_hit_timer -= delta
		if spam_hit_timer <= 0.0:
			spam_hit_timer = SPAM_HIT_RATE
			_hit_nearby_enemies(DMG_SPAM_ATTACK, REACH_SPAM, "spam")

	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		hold_timer += delta
		if hold_timer >= SPAM_HOLD_TIME and current_attack != "SpamAttack":
			current_attack = "SpamAttack"
			spam_hit_timer = 0.0
			sprite.play("SpamAttack")
	else:
		hold_timer = 0.0

	is_crouching = Input.is_action_pressed("crouch") and not is_jumping and not is_rolling

	var attack_mult = ATTACK_SLOW if current_attack != "" else 1.0

	if is_rolling:
		roll_timer -= delta
		velocity.x  = roll_dir_x * ROLL_SPEED
		if is_jumping:
			if roll_dir_y != 0:
				visual_offset += roll_dir_y * ROLL_DEPTH_SPEED * delta
			jump_y        += FALL_GRAVITY * delta * 0.8
			visual_offset += jump_y * delta
			if visual_offset >= 0.0:
				visual_offset  = 0.0
				jump_y         = 0.0
				is_jumping     = false
				flap_count     = 0
				has_inhaled    = false
				sprite.play("Land")
				set_collision_mask_value(2, true) 
		else:
			if roll_dir_y != 0:
				position.y += roll_dir_y * ROLL_DEPTH_SPEED * delta
				position.y  = clamp(position.y, FLOOR_TOP, FLOOR_BOTTOM)
		if roll_timer <= 0.0:
			is_rolling     = false
			current_attack = ""
			is_parrying    = false 
	else:
		var dir_x  = Input.get_axis("move_left", "move_right")
		var spd    = SPEED * CROUCH_SPEED_MULT if is_crouching else SPEED * attack_mult
		
		# --- UPDATED: APPLY KNOCKBACK TO HORIZONTAL MOVEMENT ---
		velocity.x = (dir_x * spd) + knockback_vel.x

		if dir_x != 0:
			sprite.flip_h = dir_x < 0

		if not is_crouching:
			var dir_y = Input.get_axis("move_up", "move_down")
			var new_y = position.y + dir_y * DEPTH_SPEED * delta
			new_y     = clamp(new_y, FLOOR_TOP, FLOOR_BOTTOM)
			if dir_y < 0 and _check_platforms(new_y):
				pass
			else:
				position.y = new_y

	velocity.y = 0
	move_and_slide()

	if position.x < LEFT_BOUNDARY:
		position.x = LEFT_BOUNDARY

	if Input.is_action_just_pressed("jump") and not is_dead:
		if not is_jumping:
			is_jumping      = true
			has_inhaled     = false
			flap_count      = 0
			jump_y          = JUMP_VEL
			jump_hold_timer = 0.0
			is_holding_jump = true
			visual_offset   = 0.0
			current_attack  = ""
			is_parrying     = false 
			sprite.play("Jump")
			set_collision_mask_value(2, false) 
		elif flap_count < MAX_FLAPS:
			flap_count     += 1
			jump_y          = FLAP_VEL
			is_holding_jump = false
			if not has_inhaled:
				has_inhaled = true
				sprite.play("Inhale")
			else:
				sprite.play("Flapping")

	if is_holding_jump and Input.is_action_pressed("jump"):
		jump_hold_timer += delta
		if jump_hold_timer < JUMP_HOLD_TIME:
			jump_y = lerp(jump_y, JUMP_HOLD_BOOST, 0.3)
		else:
			is_holding_jump = false
	else:
		is_holding_jump = false

	if is_jumping and not is_rolling:
		var grav       = GRAVITY if jump_y < 0 else FALL_GRAVITY
		jump_y        += grav * delta
		visual_offset += jump_y * delta

		if visual_offset >= 0.0:
			visual_offset  = 0.0
			jump_y         = 0.0
			is_jumping     = false
			flap_count     = 0
			has_inhaled    = false
			sprite.play("Land")
			set_collision_mask_value(2, true) 

	sprite.position.y = visual_offset

	var t  = (position.y - FLOOR_TOP) / (FLOOR_BOTTOM - FLOOR_TOP)
	var sc = lerp(MIN_SCALE, MAX_SCALE, t)
	scale  = Vector2(sc, sc)

	if shake_timer > 0.0:
		shake_timer -= delta
		if camera:
			camera.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * shake_intensity
	else:
		if camera:
			camera.offset = Vector2.ZERO
	
	_update_animation()

func _check_platforms(new_y: float) -> bool:
	var platforms = get_tree().get_nodes_in_group("platforms")
	for platform in platforms:
		var pw = platform.platform_width * 0.5
		if global_position.x < platform.global_position.x - pw:
			continue
		if global_position.x > platform.global_position.x + pw:
			continue
		if position.y > platform.global_position.y and new_y <= platform.global_position.y:
			return true
	return false

func take_damage(amount: int = BASE_DAMAGE_TAKEN, knockback_dir: float = 0.0):
	if is_dead:
		return
	if invincible_timer > 0.0:
		return

	if is_parrying and parry_timer > 0.0:
		_successful_parry()
		return

	_resolve_hit_with_grace(amount, knockback_dir)

func _resolve_hit_with_grace(amount: int, knockback_dir: float):
	await get_tree().create_timer(HIT_REACTION_DELAY).timeout

	if is_dead:
		return

	if is_parrying and parry_timer > 0.0:
		_successful_parry()
		return

	if invincible_timer > 0.0:
		return

	is_hurt          = true
	invincible_timer = INVINCIBLE_TIME
	current_attack   = ""
	is_parrying      = false
	is_rolling       = false
	
	apply_screen_shake(8.0, 0.25)

	# NEW: Use the damage amount passed into the function!
	var actual_damage = amount
	
	if is_jumping:
		actual_damage = int(actual_damage * 0.6)

	health -= actual_damage
	sprite.play("Hurt")
	snd_hurt.play()

	if hud:
		hud.take_damage(actual_damage) 

	if health <= 0:
		die()

func _successful_parry():
	health = min(MAX_HEALTH, health + PARRY_HEAL)
	snd_parry.play()
	if hud:
		hud.heal(PARRY_HEAL)
	sprite.modulate = Color(0.2, 1.0, 0.2, 1.0)
	await get_tree().create_timer(0.15).timeout
	sprite.modulate = Color(1, 1, 1, 1)

func die():
	if is_dead:
		return
	is_dead = true
	sprite.play("Death")
	snd_die.play()
	set_physics_process(false)
	set_process_input(false)

	var death_screen = get_tree().get_first_node_in_group("death_screen")
	if death_screen == null:
		await get_tree().process_frame
		death_screen = get_tree().get_first_node_in_group("death_screen")

	if death_screen:
		death_screen.show_death_screen()
		get_tree().paused = true
	else:
		print("WARNING: death_screen not found in scene tree!")

func _update_animation():
	if is_dead:
		return
	if sprite.animation == "Land" and sprite.is_playing():
		return
	if sprite.animation == "Inhale" and sprite.is_playing():
		return
	if sprite.animation == "Hurt" and sprite.is_playing():
		return
	if sprite.animation == "Parry" and sprite.is_playing():
		return
	if current_attack != "" and sprite.is_playing():
		return

	var dir_x = Input.get_axis("move_left", "move_right")

	if is_jumping:
		if jump_y < 0:
			if flap_count == 0:
				sprite.play("Jump")
			elif sprite.animation != "Flapping" and sprite.animation != "Inhale":
				sprite.play("Flapping")
		else:
			if flap_count == 0:
				sprite.play("Falling")
	elif is_crouching:
		if dir_x != 0:
			sprite.play("Crouchwalk")
			sprite.flip_h = dir_x < 0
		else:
			sprite.play("Crouched")
	elif dir_x != 0 or Input.is_action_pressed("move_up") or Input.is_action_pressed("move_down"):
		sprite.play("Moving")
		if dir_x != 0:
			sprite.flip_h = dir_x < 0
	else:
		sprite.play("Idle")

# --- NEW: APPLY KNOCKBACK FUNCTION ---
func apply_knockback(force: Vector2):
	if is_dead:
		return
		
	# Store horizontal push momentum
	knockback_vel.x = force.x
	
	# Force the player into an airborne state so the Y force actually launches them!
	is_jumping = true
	is_rolling = false
	current_attack = ""
	is_holding_jump = false
	flap_count = MAX_FLAPS # Prevents the player from flying immediately out of a hit
	
	# Because of the 2.5D setup, the Y-axis launch from the boss is handled by jump_y
	jump_y = force.y
