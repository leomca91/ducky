extends Area2D

const SPEED = 250.0
const PROJECTILE_DAMAGE = 10 # Added damage amount!

var direction = 1.0
var has_hit   = false

@onready var sprite = $AnimatedSprite2D

func _ready():
	body_entered.connect(_on_body_entered)
	if sprite.sprite_frames and sprite.sprite_frames.has_animation("Spit"):
		sprite.play("Spit")

func launch(dir: float, spawn_pos: Vector2):
	direction       = dir
	global_position = spawn_pos
	sprite.flip_h   = dir < 0

func _physics_process(delta):
	if has_hit:
		return
	position.x += direction * SPEED * delta
	var player = get_tree().get_first_node_in_group("player")
	if player and global_position.distance_to(player.global_position) > 800.0:
		queue_free()

func _on_body_entered(body):
	if has_hit:
		return
		
	if body.is_in_group("player"):
		# Pseudo-3D checks: Are they on the ground, and are they on the same depth plane?
		var is_on_ground = true
		if "visual_offset" in body:
			is_on_ground = body.visual_offset > -20.0
			
		var on_same_plane = abs(global_position.y - body.global_position.y) < 30.0
		
		# Only hit the player if they are on the ground AND on the same Y depth
		if is_on_ground and on_same_plane:
			has_hit = true
			if body.has_method("take_damage"):
				# FIXED: Pass damage amount first, then direction!
				body.take_damage(PROJECTILE_DAMAGE, direction)
			queue_free()
