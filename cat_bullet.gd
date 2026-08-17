extends Area2D

const SPEED = 600.0 
var direction = 1.0
var has_hit = false

@onready var sprite = $Sprite2D

func _ready():
	body_entered.connect(_on_body_entered)

func launch(dir: float, spawn_pos: Vector2):
	direction = dir
	global_position = spawn_pos
	
	# Flip the bullet sprite if shooting to the left
	sprite.flip_h = (dir < 0)

func _physics_process(delta):
	if has_hit:
		return
		
	# Move the bullet forward based on the boss's direction
	position.x += direction * SPEED * delta
	
	var player = get_tree().get_first_node_in_group("player")
	if player and global_position.distance_to(player.global_position) > 1200.0:
		queue_free()

func _on_body_entered(body):
	if has_hit:
		return
		
	if body.is_in_group("player"):
		var is_on_ground = true
		if "visual_offset" in body:
			is_on_ground = body.visual_offset > -20.0
			
		var on_same_plane = abs(global_position.y - body.global_position.y) < 30.0
		
		if is_on_ground and on_same_plane:
			has_hit = true
			if body.has_method("take_damage"):
				body.take_damage(direction)
			queue_free()
