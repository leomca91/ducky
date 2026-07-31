extends Camera2D

var player          = null
var shake_intensity = 0.0
var shake_timer     = 0.0

func _ready():
	zoom         = Vector2(3, 3)
	limit_left   = 0
	limit_right  = 100000
	limit_top    = 0
	limit_bottom = 600

func _process(delta):
	if player == null:
		player = get_tree().get_first_node_in_group("player")
		return
		
	# Follow the player horizontally
	global_position.x = player.global_position.x
	global_position.y = 324
	
	# NEW: Apply the screen shake offset
	if shake_timer > 0.0:
		shake_timer -= delta
		offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * shake_intensity
	else:
		offset = Vector2.ZERO

# NEW: The function that triggers the shake
func apply_screen_shake(intensity: float, duration: float):
	shake_intensity = intensity
	shake_timer     = duration
