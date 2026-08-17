extends CanvasLayer # Or Control, depending on what your root UI node is!

@onready var health_bar = $ProgressBar

func _ready():
	# Wait one frame to ensure the boss has fully loaded into the scene
	await get_tree().process_frame 
	
	# Find the boss
	var boss = get_tree().get_first_node_in_group("boss")
	
	if boss:
		# Connect the signals
		boss.health_changed.connect(_on_boss_health_changed)
		boss.died.connect(_on_boss_died)
		
		# Set the initial health bar values
		health_bar.max_value = boss.MAX_HEALTH
		health_bar.value = boss.health
		health_bar.show()
	else:
		print("WARNING: Boss UI couldn't find anything in the 'boss' group!")

func _on_boss_health_changed(new_health: int, max_health: int):
	health_bar.max_value = max_health
	health_bar.value = new_health

func _on_boss_died():
	# Hide the health bar when the boss is defeated
	health_bar.hide()
