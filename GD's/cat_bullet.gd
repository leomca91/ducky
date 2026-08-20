extends Area2D

# --- BULLET TYPES ---
enum Type { BASE, HEAVY, BOUNCY, TRACKER, SPREAD }
var current_type = Type.BASE

# NEW: Tweak this in the Inspector! Higher = sharper angle & more bounces
@export var bounce_steepness: float = 1.5 

var speed: float = 400.0 
var damage: int = 10
var direction: Vector2 = Vector2.RIGHT
var has_hit = false
var bounce_dir_y: float = -1.0 # Starts by bouncing UP
var player: Node2D = null

func setup(type: Type, dir: Vector2, target_player: Node2D = null):
	current_type = type
	direction = dir
	player = target_player
	
	match current_type:
		Type.BASE:
			modulate = Color(1, 1, 1, 1) # White
			speed = 400.0
			damage = 10
		Type.HEAVY:
			modulate = Color(1, 0.2, 0.2, 1) # Red
			speed = 200.0 # Half speed
			damage = 20 # Double damage
			scale = Vector2(1.5, 1.5)
		Type.BOUNCY:
			modulate = Color(0.8, 0.2, 1, 1) # Purple
			speed = 350.0
			damage = 10
		Type.TRACKER:
			modulate = Color(0.2, 0.4, 1, 1) # Blue
			speed = 180.0
			damage = 10
		Type.SPREAD:
			modulate = Color(0.2, 1, 0.2, 1) # Green
			speed = 500.0
			damage = 5
			scale = Vector2(0.7, 0.7)
			
	rotation = direction.angle()

func _ready():
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
		
	var timer = get_tree().create_timer(5.0)
	timer.timeout.connect(queue_free)

func _physics_process(delta):
	if has_hit:
		return
		
	match current_type:
		Type.BASE, Type.HEAVY, Type.SPREAD:
			position += direction * speed * delta
			
		Type.BOUNCY:
			# UPDATED: Now uses your bounce_steepness variable!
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
			return 
		elif current_type == Type.TRACKER:
			direction.y *= -1.0 
			return
		elif current_type in [Type.BASE, Type.HEAVY, Type.SPREAD]:
			queue_free()
			return
		
	if body.is_in_group("player"):
		var is_on_ground = true
		if "visual_offset" in body:
			is_on_ground = body.visual_offset > -20.0
			
		var on_same_plane = abs(global_position.y - body.global_position.y) < 30.0
		
		if current_type in [Type.BOUNCY, Type.TRACKER]:
			is_on_ground = true
			
		if is_on_ground and on_same_plane:
			has_hit = true
			if body.has_method("take_damage"):
				body.take_damage() 
			queue_free()
