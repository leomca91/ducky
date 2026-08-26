extends Area2D

# --- BULLET TYPES ---
enum Type { BASE, HEAVY, BOUNCY, TRACKER, SPREAD, MELEE_BEAM }
var current_type = Type.BASE

# Tweak this in the Inspector! Higher = sharper angle & more bounces
@export var bounce_steepness: float = 1.5 

var speed: float = 400.0 
var damage: int = 10
var direction: Vector2 = Vector2.RIGHT
var has_hit = false
var bounce_dir_y: float = -1.0 
var player: Node2D = null

@onready var player_hitbox = $PlayerHitbox

func setup(type: Type, dir: Vector2, target_player: Node2D = null):
	current_type = type
	direction = dir
	player = target_player
	
	match current_type:
		Type.BASE:
			modulate = Color(1, 1, 1, 1) 
			speed = 400.0
			damage = 10
		Type.HEAVY:
			modulate = Color(1, 0.2, 0.2, 1) 
			speed = 200.0 
			damage = 20 
			scale = Vector2(1.5, 1.5)
		Type.BOUNCY:
			modulate = Color(0.8, 0.2, 1, 1) 
			speed = 350.0
			damage = 10
		Type.TRACKER:
			modulate = Color(0.2, 0.4, 1, 1) 
			speed = 180.0
			damage = 10
		Type.SPREAD:
			modulate = Color(0.2, 1, 0.2, 1) 
			speed = 500.0
			damage = 5
			scale = Vector2(0.7, 0.7)
		Type.MELEE_BEAM:
			speed = 1000.0 # Very fast!
			damage = 15
			
			# Create a placeholder white square via code
			var square = ColorRect.new()
			square.size = Vector2(40, 40)
			square.position = Vector2(-20, -20)
			add_child(square)
			
			# Hide the fish sprite
			if has_node("Sprite2D"):
				$Sprite2D.hide()
			
	rotation = direction.angle()

func _ready():
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
		
	if player_hitbox and not player_hitbox.body_entered.is_connected(_on_player_hitbox_body_entered):
		player_hitbox.body_entered.connect(_on_player_hitbox_body_entered)
		
	var timer = get_tree().create_timer(5.0)
	timer.timeout.connect(queue_free)

func _physics_process(delta):
	if has_hit:
		return
		
	match current_type:
		Type.BASE, Type.HEAVY, Type.SPREAD, Type.MELEE_BEAM:
			position += direction * speed * delta
			
		Type.BOUNCY:
			position.x += direction.x * speed * delta
			position.y += bounce_dir_y * speed * bounce_steepness * delta
			rotation = Vector2(direction.x, bounce_dir_y * bounce_steepness).angle()
			
		Type.TRACKER:
			if player and is_instance_valid(player):
				var target_pos = player.global_position
				if "visual_offset" in player:
					target_pos.y += player.visual_offset 
					
				var desired_dir = global_position.direction_to(target_pos)
				direction = direction.lerp(desired_dir, 1.8 * delta).normalized()
				rotation = direction.angle()
			
			position += direction * speed * delta

func _on_body_entered(body):
	if has_hit:
		return
		
	if body.is_in_group("walls"):
		if current_type == Type.BOUNCY:
			bounce_dir_y *= -1.0 
		elif current_type == Type.TRACKER:
			direction.y *= -1.0 
		elif current_type in [Type.BASE, Type.HEAVY, Type.SPREAD, Type.MELEE_BEAM]:
			queue_free()

func _on_player_hitbox_body_entered(body):
	if has_hit:
		return
		
	if body.is_in_group("player"):
		var is_on_ground = true
		if "visual_offset" in body:
			is_on_ground = body.visual_offset > -20.0
			
		var on_same_plane = abs(global_position.y - body.global_position.y) < 30.0
		
		if current_type in [Type.BOUNCY, Type.TRACKER, Type.MELEE_BEAM]:
			is_on_ground = true
			
		if is_on_ground and on_same_plane:
			has_hit = true
			if body.has_method("take_damage"):
				# FIXED: Passing both damage amount and direction!
				body.take_damage(damage, sign(direction.x)) 
			queue_free()
