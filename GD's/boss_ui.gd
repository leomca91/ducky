extends CanvasLayer

@onready var health_bar = $ProgressBar

func _ready():
	# Find the cat boss in the scene tree
	var boss = get_tree().get_first_node_in_group("boss")
	
	if boss:
		# Connect the boss's signals to this UI
		boss.health_changed.connect(_on_health_changed)
		boss.boss_died.connect(_on_boss_died)
		
		# UPDATED: Use the new variable names here!
		health_bar.max_value = boss.MAX_HEALTH
		health_bar.value = boss.health
	else:
		print("Boss UI couldn't find the boss! Make sure cat_boss is in the scene.")

func _on_health_changed(new_health: int, max_health: int):
	health_bar.max_value = max_health
	health_bar.value = new_health

func _on_boss_died():
	# Hide the health bar when the boss is defeated
	health_bar.hide()
