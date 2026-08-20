extends CanvasLayer

@onready var health_bar = $ProgressBar
@onready var hp_label = $ProgressBar/HPLabel # Make sure your Label is named this!

func _ready():
	# Turn off the built-in percentage text
	health_bar.show_percentage = false
	
	# Find the cat boss in the scene tree
	var boss = get_tree().get_first_node_in_group("boss")
	
	if boss:
		# Connect the boss's signals to this UI
		boss.health_changed.connect(_on_health_changed)
		boss.boss_died.connect(_on_boss_died)
		
		# Set initial bar values
		health_bar.max_value = boss.MAX_HEALTH
		health_bar.value = boss.health
		
		# Set initial text
		if hp_label:
			hp_label.text = str(boss.health) + " / " + str(boss.MAX_HEALTH)
	else:
		print("Boss UI couldn't find the boss! Make sure cat_boss is in the scene.")

func _on_health_changed(new_health: int, max_health: int):
	# Update the bar visual
	health_bar.max_value = max_health
	health_bar.value = new_health
	
	# Update the text visual
	if hp_label:
		hp_label.text = str(new_health) + " / " + str(max_health)

func _on_boss_died():
	# Hide the health bar when the boss is defeated
	health_bar.hide()
