extends Area2D

# This will create a box in the Inspector so you can choose a different 
# destination for every single teleporter!
@export var next_scene_path: String = ""

func _ready():
	body_entered.connect(_on_body_entered)

func _on_body_entered(body):
	if body.is_in_group("player"):
		if next_scene_path != "":
			get_tree().change_scene_to_file(next_scene_path)
		else:
			print("WARNING: No next scene path was set for this teleporter!")
