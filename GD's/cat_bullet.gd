extends Area2D

const SPEED = 600.0
const DAMAGE = 10

var direction: Vector2 = Vector2.RIGHT
var has_hit = false

func _ready():
	# Safely connect the hit signal in code so you don't have to do it in the editor!
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
		
	# Destroy the bullet after 4 seconds so they don't fly infinitely and lag the game
	var timer = get_tree().create_timer(4.0)
	timer.timeout.connect(queue_free)

func set_direction(new_dir: Vector2):
	direction = new_dir
	# This automatically rotates your fish sprite so it points where it's flying
	rotation = direction.angle()

func _physics_process(delta):
	if has_hit:
		return
		
	# Move the bullet forward every single frame
	position += direction * SPEED * delta

func _on_body_entered(body):
	if has_hit:
		return
		
	if body.is_in_group("player"):
		# --- 2.5D DEPTH CHECKS ---
		# Check if the player is in the air (using your visual_offset logic)
		var is_on_ground = true
		if "visual_offset" in body:
			is_on_ground = body.visual_offset > -20.0
			
		# Check if the bullet and the player are on the same Y depth
		var on_same_plane = abs(global_position.y - body.global_position.y) < 30.0
		
		# Only hit the player if they are on the ground AND on the same Y depth!
		if is_on_ground and on_same_plane:
			has_hit = true
			if body.has_method("take_damage"):
				# Some of your scripts take an amount, others just trigger a hit. 
				# Adjust this line if your player script expects (DAMAGE) instead!
				body.take_damage() 
			
			# Destroy the fish after a successful hit
			queue_free()
