extends CharacterBody2D

const FLOOR_TOP          = 250.0
const FLOOR_BOTTOM       = 450.0
const BASE_SPEED         = 112.0
const ATTACK_RATE        = 2.0
const TONGUE_RANGE       = 80.0
const TONGUE_DAMAGE      = 15 # Added damage amount!
const SPIT_RANGE         = 250.0
const SPIT_MIN_RANGE     = 90.0
const MAX_HEALTH         = 30
const HEAL_THRESHOLD_1   = 0.33
const HEAL_THRESHOLD_2   = 0.20
const HEAL_THRESHOLD_3   = 0.10
const SPEED_BOOST        = 1.15
const DEPTH_SPEED        = 50.0
const SPIT_SCENE         = "res://Scenes/frog_spit.tscn"
const HEAL_FAILSAFE_TIME = 2.0
const MIN_SCALE      = 0.85
const MAX_SCALE      = 1.0
const WEIGHT             = 9.0
const SLIDE_FRICTION     = 8.0
const ATTACK_WARN        = 0.25 

var health               = MAX_HEALTH
var speed                = BASE_SPEED
var player               = null
var attack_timer         = 0.0
var is_dead              = false
var is_attacking         = false
var is_healing           = false
var heal_anim_timer      = 0.0
var heal_count           = 0
var has_healed_1         = false
var has_healed_2         = false
var has_healed_3         = false
var attack_anim_timer    = 0.0
var flash_timer          = 0.0
var flash_color          = Color(1, 1, 1, 1)
var is_flashing          = false
var boss_hud             = null
var invincible_timer     = 0.0
var slide_velocity       = 0.0

var is_warning           = false
var warn_timer           = 0.0
var pending_attack       = ""

@onready var sprite        = $AnimatedSprite2D
@onready var snd_ribbet    = $SndRibbet
@onready var snd_hurt      = $SndHurt
@onready var snd_heal      = $SndHeal
@onready var snd_levelup   = $SndLevelUp
@onready var snd_fireball  = $SndFireball
@onready var snd_rumble    = $SndRumble

const FLASH_SHADER = """
shader_type canvas_item;
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 0.0);
void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	if (tex.a > 0.0) {
		COLOR = mix(tex, vec4(flash_color.rgb, tex.a), flash_color.a);
	} else {
		COLOR = tex;
	}
}
"""

func _ready():
	add_to_group("enemies")
	add_to_group("boss")
	sprite.animation_finished.connect(_on_animation_finished)
	sprite.play("Idle")
	position.y = FLOOR_BOTTOM

	snd_ribbet.stream   = preload("res://Sounds/Ribbet.mp3")
	snd_hurt.stream     = preload("res://Sounds/Hurt.wav")
	snd_heal.stream     = preload("res://Sounds/FrogInvis.wav")
	snd_levelup.stream  = preload("res://Sounds/FrogLevelUp.wav")
	snd_fireball.stream = preload("res://Sounds/FireBall.wav")
	snd_rumble.stream   = preload("res://Sounds/Rummble.wav")

	var shader      = Shader.new()
	shader.code     = FLASH_SHADER
	var mat         = ShaderMaterial.new()
	mat.shader      = shader
	sprite.material = mat

	await get_tree().process_frame
	player   = get_tree().get_first_node_in_group("player")
	boss_hud = get_tree().get_first_node_in_group("boss_hud")
	if boss_hud:
		boss_hud.set_max_health(MAX_HEALTH)

func _on_animation_finished():
	match sprite.animation:
		"Tongue", "Spit":
			is_attacking      = false
			attack_anim_timer = 0.0
			sprite.play("Idle")
		"Hurt":
			if not is_dead:
				sprite.play("Idle")
		"Heal":
			is_healing      = false
			heal_anim_timer = 0.0
			sprite.play("Idle")
			snd_levelup.play()

func _physics_process(delta):
	if is_dead or player == null:
		return

	if is_healing:
		heal_anim_timer += delta
		if heal_anim_timer > HEAL_FAILSAFE_TIME:
			is_healing      = false
			heal_anim_timer = 0.0
			sprite.play("Idle")
			snd_levelup.play()
		velocity.x = 0
		move_and_slide()
		return

	if abs(slide_velocity) > 1.0:
		position.x    += slide_velocity * delta
		slide_velocity = lerp(slide_velocity, 0.0, SLIDE_FRICTION * delta)
	else:
		slide_velocity = 0.0

	if is_flashing:
		flash_timer -= delta
		var alpha = clamp(flash_timer / 0.15, 0.0, 1.0)
		(sprite.material as ShaderMaterial).set_shader_parameter(
			"flash_color", Color(flash_color.r, flash_color.g, flash_color.b, alpha)
		)
		if flash_timer <= 0.0:
			is_flashing = false
			_clear_flash()

	if is_warning:
		warn_timer -= delta
		var pulse = abs(sin(warn_timer * 40.0))
		(sprite.material as ShaderMaterial).set_shader_parameter(
			"flash_color", Color(0.2, 0.4, 1.0, pulse * 0.8) 
		)
		velocity.x = 0
		if warn_timer <= 0.0:
			is_warning = false
			_clear_flash()
			if pending_attack == "tongue":
				_do_tongue()
			elif pending_attack == "spit":
				_do_spit()

	if invincible_timer > 0.0:
		invincible_timer -= delta

	attack_timer -= delta

	_check_heal()

	if not is_attacking and not is_healing and not is_warning:
		var hdist      = abs(global_position.x - player.global_position.x)
		var depth_diff = player.position.y - position.y

		_move_toward_player(depth_diff)

		if attack_timer <= 0.0:
			if hdist <= TONGUE_RANGE:
				_start_warning("tongue")
			elif hdist <= SPIT_RANGE and hdist > SPIT_MIN_RANGE:
				_start_warning("spit")

	if is_attacking:
		attack_anim_timer += delta
		if attack_anim_timer > 3.0:
			is_attacking      = false
			attack_anim_timer = 0.0
			sprite.play("Idle")

	velocity.y = 0
	move_and_slide()

	position.y = clamp(position.y, FLOOR_TOP, FLOOR_BOTTOM)

	var t  = (position.y - FLOOR_TOP) / (FLOOR_BOTTOM - FLOOR_TOP)
	var sc = lerp(MIN_SCALE, MAX_SCALE, t)
	scale  = Vector2(sc, sc)

func _move_toward_player(depth_diff: float):
	var hdist = abs(global_position.x - player.global_position.x)
	var dir   = sign(player.global_position.x - global_position.x)

	if hdist > TONGUE_RANGE:
		velocity.x    = dir * speed
		sprite.flip_h = dir < 0
		if sprite.animation != "Move":
			sprite.play("Move")
		
		if player and player.has_method("apply_screen_shake"):
			player.apply_screen_shake(2.0, 0.1)
	else:
		velocity.x = 0
		if sprite.animation != "Idle" and not is_attacking:
			sprite.play("Idle")

	if abs(depth_diff) > 2.0:
		position.y += sign(depth_diff) * DEPTH_SPEED * get_physics_process_delta_time()

func _check_heal():
	var pct = float(health) / float(MAX_HEALTH)
	if not has_healed_1 and pct <= HEAL_THRESHOLD_1:
		has_healed_1 = true
		_do_heal()
	elif not has_healed_2 and has_healed_1 and pct <= HEAL_THRESHOLD_2:
		has_healed_2 = true
		_do_heal()
	elif not has_healed_3 and has_healed_2 and pct <= HEAL_THRESHOLD_3:
		has_healed_3 = true
		_do_heal()

func _do_heal():
	is_healing       = true
	is_attacking     = false
	is_warning       = false 
	invincible_timer = 3.0
	heal_anim_timer  = 0.0
	velocity.x       = 0
	heal_count      += 1
	speed            = BASE_SPEED * pow(SPEED_BOOST, heal_count)
	health           = MAX_HEALTH
	sprite.play("Heal")
	snd_heal.play()
	snd_rumble.play()
	
	if player and player.has_method("apply_screen_shake"):
		player.apply_screen_shake(10.0, 1.0)
		
	if boss_hud:
		boss_hud.heal_to_full()

func _start_warning(attack_type: String):
	is_warning     = true
	warn_timer     = ATTACK_WARN
	pending_attack = attack_type
	velocity.x     = 0
	sprite.play("Idle")

func _do_tongue():
	is_attacking      = true
	attack_anim_timer = 0.0
	attack_timer      = ATTACK_RATE
	velocity.x        = 0
	sprite.play("Tongue")
	snd_ribbet.play()
	
	if player and player.has_method("apply_screen_shake"):
		player.apply_screen_shake(5.0, 0.2)
		
	_tongue_damage()

func _tongue_damage():
	await get_tree().create_timer(0.3).timeout
	if is_dead or player == null:
		return
	var hdist = abs(global_position.x - player.global_position.x)
	var ddist = abs(position.y - player.position.y)
	if hdist <= TONGUE_RANGE + 10.0 and ddist < 40.0:
		var dir = sign(player.global_position.x - global_position.x)
		# FIXED: Pass TONGUE_DAMAGE first, then the direction!
		player.take_damage(TONGUE_DAMAGE, dir)

func _do_spit():
	is_attacking      = true
	attack_anim_timer = 0.0
	attack_timer      = ATTACK_RATE
	velocity.x        = 0
	sprite.play("Spit")
	snd_fireball.play()
	
	if player and player.has_method("apply_screen_shake"):
		player.apply_screen_shake(4.0, 0.2)
		
	_spit_projectile()

func _spit_projectile():
	await get_tree().create_timer(0.4).timeout
	if is_dead:
		return
	var spit_scene = load(SPIT_SCENE)
	if spit_scene == null:
		return
	var spit = spit_scene.instantiate()
	get_parent().add_child(spit)
	var dir = sign(player.global_position.x - global_position.x)
	spit.launch(dir, global_position)

func _flash(color: Color):
	flash_color = color
	flash_timer = 0.15
	is_flashing = true
	(sprite.material as ShaderMaterial).set_shader_parameter(
		"flash_color", Color(color.r, color.g, color.b, 1.0)
	)

func take_damage(amount: int, from_pos: Vector2, attack_type: String = "jab"):
	if is_dead:
		return
	if invincible_timer > 0.0:
		return
	if is_healing:
		return

	health -= amount
	_flash(Color(1, 1, 1))
	snd_hurt.play()

	var knockback = _calculate_knockback(amount, attack_type)
	var dir_x     = sign(global_position.x - from_pos.x)
	slide_velocity += dir_x * knockback * 8.0

	if boss_hud:
		boss_hud.take_damage(amount)

	if health <= 0:
		if has_healed_3:
			_die()
		else:
			health = 1

func _calculate_knockback(amount: int, attack_type: String) -> float:
	var weight_factor = 1.0 - ((WEIGHT - 1.0) / 9.0)
	match attack_type:
		"jab":
			return 1.5 * weight_factor
		"spam":
			return 1.0 * weight_factor
		"smash":
			var base = 20.0 + amount * 1.0
			return base * weight_factor
		"usmash":
			return 6.0 * weight_factor
		_:
			return 2.0 * weight_factor

func _clear_flash():
	(sprite.material as ShaderMaterial).set_shader_parameter(
		"flash_color", Color(1, 1, 1, 0)
	)

func _fade_to_black():
	var canvas = CanvasLayer.new()
	canvas.layer = 99 # Placed just under the win screen!
	get_tree().current_scene.add_child(canvas)
	
	var black_screen = ColorRect.new()
	black_screen.color = Color(0, 0, 0, 0) 
	black_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(black_screen)
	
	var fade_tween = get_tree().create_tween()
	fade_tween.tween_property(black_screen, "color:a", 1.0, 1.5)

func _die():
	is_dead    = true
	velocity.x = 0
	sprite.play("Hurt")

	Engine.time_scale = 0.3
	
	if player and player.has_method("apply_screen_shake"):
		player.apply_screen_shake(15.0, 1.5)

	# FADE TO BLACK TRIGGERS HERE
	_fade_to_black()

	# Wait for the slow-mo death animation & fade to finish
	await get_tree().create_timer(1.5).timeout

	Engine.time_scale = 1.0

	# Find the win screen and show it!
	var win_screen = get_tree().get_first_node_in_group("win_screen")
	if win_screen:
		win_screen.show_win_screen()
	else:
		# WARNING: If you see this in your output log, it means you forgot to drag the Win Screen into the Boss scene!
		print("ERROR: Win Screen not found! Loading Level 2 automatically.")
		get_tree().change_scene_to_file("res://Scenes/level_2.tscn")
