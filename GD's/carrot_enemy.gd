extends Node2D

const SPEED          = 45.0 
const DEPTH_SPEED    = 30.0
const FLOOR_TOP      = 300.0
const FLOOR_BOTTOM   = 415.0
const ATTACK_RANGE   = 40.0  
const ATTACK_DAMAGE  = 10
const ATTACK_RATE    = 1.5
const MAX_HEALTH     = 70
const ATTACK_WARN    = 0.4
const SLIDE_FRICTION = 6.0
const WOBBLE_SPEED   = 15.0 
const WOBBLE_ANGLE   = 12.0 
const MIN_SCALE      = 0.85
const MAX_SCALE      = 1.0

var health            = MAX_HEALTH
var player            = null
var attack_timer      = 0.0
var is_dead           = false
var is_attacking      = false
var is_warning        = false
var is_active         = false
var warn_timer        = 0.0
var attack_anim_timer = 0.0
var flash_timer       = 0.0
var flash_color       = Color(1, 1, 1, 1)
var is_flashing       = false
var slide_velocity    = 0.0
var walk_timer        = 0.0 

# SHIELD MECHANICS
var has_shield        = true
var shield_health     = 3

@onready var sprite   = $AnimatedSprite2D
@onready var sword    = $CarritSword
@onready var shield   = $Sheild
@onready var notifier = $VisibleOnScreenNotifier2D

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
	player = get_tree().get_first_node_in_group("player")
	position.y = FLOOR_BOTTOM
	
	sword.rotation_degrees = 0
	
	sprite.play("Idle") 
	notifier.screen_entered.connect(_on_screen_entered)

	var shader      = Shader.new()
	shader.code     = FLASH_SHADER
	var mat         = ShaderMaterial.new()
	mat.shader      = shader
	sprite.material = mat

func _on_screen_entered():
	is_active = true

func _physics_process(delta):
	if is_dead or player == null:
		return

	if not is_active:
		sprite.play("Idle") 
		return

	if abs(slide_velocity) > 1.0:
		position.x     += slide_velocity * delta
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
		var pulse = abs(sin(warn_timer * 20.0))
		(sprite.material as ShaderMaterial).set_shader_parameter(
			"flash_color", Color(0.2, 0.4, 1.0, pulse * 0.8) 
		)
		if warn_timer <= 0.0:
			is_warning = false
			_clear_flash()
			_execute_attack()

	if is_attacking:
		attack_anim_timer += delta
		# Lowered this to 0.5 so the carrot resets right after the sword tween finishes
		if attack_anim_timer > 0.5:
			is_attacking      = false
			attack_anim_timer = 0.0

	attack_timer -= delta

	var hdist                = abs(global_position.x - player.global_position.x)
	var depth_dist           = abs(position.y - player.position.y)
	var player_visual_offset = player.visual_offset
	var on_same_plane        = depth_dist < 30.0 and player_visual_offset > -20.0

	if hdist <= ATTACK_RANGE and on_same_plane:
		if attack_timer <= 0.0 and not is_attacking and not is_warning:
			_start_warning()
	else:
		if is_attacking and hdist > ATTACK_RANGE + 10.0:
			is_attacking      = false
			attack_anim_timer = 0.0
		if not is_warning:
			_move_toward_player(delta)

	if not is_attacking and not is_warning and (hdist > ATTACK_RANGE or not on_same_plane):
		walk_timer += delta * WOBBLE_SPEED
		sprite.rotation_degrees = sin(walk_timer) * WOBBLE_ANGLE
	else:
		sprite.rotation_degrees = lerp(sprite.rotation_degrees, 0.0, 15.0 * delta)
		walk_timer = 0.0

	var t  = (position.y - FLOOR_TOP) / (FLOOR_BOTTOM - FLOOR_TOP)
	var sc = lerp(MIN_SCALE, MAX_SCALE, t)
	scale  = Vector2(sc, sc)

func _start_warning():
	is_warning = true
	warn_timer = ATTACK_WARN
	sprite.play("Idle") 

func _execute_attack():
	attack_timer      = ATTACK_RATE
	is_attacking      = true
	attack_anim_timer = 0.0
	sprite.play("Idle") # The sprite just idles while the sword tweens do the work!
	
	var dir = sign(player.global_position.x - global_position.x)
	if dir == 0: dir = 1 
	
	var base_sword_pos = sword.position
	var tween = create_tween()
	
	tween.set_parallel(true)
	tween.tween_property(sword, "rotation_degrees", -45.0 * dir, 0.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(sword, "position", base_sword_pos + Vector2(-5 * dir, -15), 0.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	
	tween.chain() 
	
	var swing_angle = 110.0 * dir
	tween.set_parallel(true)
	tween.tween_property(sword, "rotation_degrees", swing_angle, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(sword, "position", base_sword_pos + Vector2(15 * dir, 10), 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	
	tween.chain() 
	tween.tween_callback(_check_hit.bind(dir))
	
	tween.set_parallel(true)
	tween.tween_property(sword, "rotation_degrees", 0.0, 0.2).set_delay(0.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(sword, "position", base_sword_pos, 0.2).set_delay(0.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _check_hit(dir: float):
	if is_dead or player == null:
		return
		
	var hdist                = abs(global_position.x - player.global_position.x)
	var depth_dist           = abs(position.y - player.position.y)
	var player_visual_offset = player.visual_offset
	var on_same_plane        = depth_dist < 30.0 and player_visual_offset > -20.0
	
	if hdist <= ATTACK_RANGE + 6.0 and on_same_plane:
		if player.has_method("take_damage"):
			# FIXED: Pass ATTACK_DAMAGE first, then the direction!
			player.take_damage(ATTACK_DAMAGE, dir)

func _move_toward_player(delta):
	if is_attacking:
		return
		
	var dir = sign(player.global_position.x - global_position.x)
	position.x += dir * SPEED * delta
	
	var depth_diff = player.position.y - position.y
	if abs(depth_diff) > 2.0:
		position.y += sign(depth_diff) * DEPTH_SPEED * delta
		position.y  = clamp(position.y, FLOOR_TOP, FLOOR_BOTTOM)
		
	var is_facing_left = dir < 0
	sprite.flip_h = is_facing_left
	
	if is_facing_left:
		sword.position.x = -abs(sword.position.x)
		if is_instance_valid(shield): 
			shield.position.x = -abs(shield.position.x)
	else:
		sword.position.x = abs(sword.position.x)
		if is_instance_valid(shield):
			shield.position.x = abs(shield.position.x)
			
	# Always stay in the Idle animation while moving (the wobble takes care of the visual walk)
	sprite.play("Idle") 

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
		
	var attack_dir = sign(from_pos.x - global_position.x)
	var facing_dir = -1.0 if sprite.flip_h else 1.0
	
	# SHIELD LOGIC
	if has_shield and attack_dir == facing_dir:
		if attack_type == "jab" or attack_type == "spam":
			_flash(Color(0.8, 0.8, 0.8)) 
			return 
			
		elif attack_type == "smash" or attack_type == "usmash":
			shield_health -= 1
			_flash(Color(1, 1, 0)) 
			
			_spawn_hit_particles(shield.global_position, Color(1.0, 0.8, 0.0))
			
			var knockback_strength = 6.0
			var dir_x = sign(global_position.x - from_pos.x)
			slide_velocity += dir_x * knockback_strength * 10.0
			
			if shield_health <= 0:
				_break_shield()
			return 
	
	health -= amount
	_flash(Color(1, 0, 0)) 
	is_active = true

	var knockback_strength = 4.0 if amount <= 2 else 12.0
	var dir_x = sign(global_position.x - from_pos.x)
	slide_velocity += dir_x * knockback_strength * 10.0

	if health <= 0:
		_die()

func _spawn_hit_particles(spawn_pos: Vector2, spark_color: Color):
	var parts = CPUParticles2D.new()
	parts.emitting = false
	parts.one_shot = true
	parts.explosiveness = 0.95
	parts.amount = 15
	parts.lifetime = 0.4
	parts.spread = 180.0
	parts.gravity = Vector2(0, 0)
	parts.initial_velocity_min = 60.0
	parts.initial_velocity_max = 120.0
	parts.scale_amount_min = 3.0
	parts.scale_amount_max = 6.0
	parts.color = spark_color
	parts.global_position = spawn_pos
	
	get_tree().current_scene.add_child(parts)
	parts.emitting = true
	
	get_tree().create_timer(1.0).timeout.connect(parts.queue_free)

func _spawn_explosion_particles(spawn_pos: Vector2):
	var parts = CPUParticles2D.new()
	parts.emitting = false
	parts.one_shot = true
	parts.explosiveness = 1.0
	parts.amount = 30
	parts.lifetime = 0.6
	parts.spread = 180.0
	parts.gravity = Vector2(0, 50) 
	parts.initial_velocity_min = 100.0
	parts.initial_velocity_max = 200.0
	parts.scale_amount_min = 4.0
	parts.scale_amount_max = 8.0
	
	var gradient = Gradient.new()
	gradient.add_point(0.0, Color(1, 1, 1, 1))
	gradient.add_point(0.2, Color(1, 0.8, 0, 1))
	gradient.add_point(1.0, Color(1, 0.2, 0, 0))
	parts.color_ramp = gradient
	parts.global_position = spawn_pos
	
	get_tree().current_scene.add_child(parts)
	parts.emitting = true
	
	get_tree().create_timer(1.0).timeout.connect(parts.queue_free)

func _break_shield():
	has_shield = false
	
	_spawn_explosion_particles(shield.global_position)
	
	var break_tween = create_tween().set_parallel(true)
	
	var fly_dir = 1.0 if sprite.flip_h else -1.0
	var target_x = shield.position.x + (fly_dir * 120.0)
	var target_y = shield.position.y - 60.0 
	
	break_tween.tween_property(shield, "position", Vector2(target_x, target_y), 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	break_tween.tween_property(shield, "rotation_degrees", fly_dir * 720.0, 0.5) 
	break_tween.tween_property(shield, "modulate:a", 0.0, 0.5) 
	
	break_tween.chain().tween_callback(shield.queue_free)

func _die():
	is_dead = true
	
	var drop_tween = create_tween().set_parallel(true)
	drop_tween.tween_property(sword, "position:y", sword.position.y + 20, 0.3)
	drop_tween.tween_property(sword, "rotation_degrees", 90.0, 0.3)
	
	if is_instance_valid(shield):
		drop_tween.tween_property(shield, "position:y", shield.position.y + 20, 0.3)
		drop_tween.tween_property(shield, "rotation_degrees", -90.0, 0.3)
	
	_death_sequence()

func _death_sequence():
	var tween = create_tween()
	for i in range(4):
		tween.tween_callback(_flash.bind(Color(1, 0, 0))) 
		tween.tween_interval(0.1)
		tween.tween_callback(_clear_flash)
		tween.tween_interval(0.1)
		
	tween.tween_property(sprite, "modulate:a", 0.0, 0.3)
	tween.tween_property(sword, "modulate:a", 0.0, 0.3)
	
	if is_instance_valid(shield):
		tween.tween_property(shield, "modulate:a", 0.0, 0.3)
		
	tween.tween_callback(queue_free)

func _clear_flash():
	(sprite.material as ShaderMaterial).set_shader_parameter(
		"flash_color", Color(1, 1, 1, 0)
	)
