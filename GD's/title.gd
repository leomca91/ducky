extends Node2D

func _ready():
	var canvas = CanvasLayer.new()
	add_child(canvas)



	# --- 3. PLAY BUTTON ---
	var play_btn = Button.new()
	play_btn.text = "Play"
	play_btn.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	play_btn.offset_left = -120
	play_btn.offset_right = 120
	play_btn.offset_top = -10
	play_btn.offset_bottom = 50
	play_btn.add_theme_font_size_override("font_size", 32)
	play_btn.pressed.connect(_on_play)
	canvas.add_child(play_btn)

	# --- 4. QUIT BUTTON ---
	var quit_btn = Button.new()
	quit_btn.text = "Quit"
	quit_btn.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	quit_btn.offset_left = -120
	quit_btn.offset_right = 120
	quit_btn.offset_top = 70
	quit_btn.offset_bottom = 130
	quit_btn.add_theme_font_size_override("font_size", 32)
	quit_btn.pressed.connect(_on_quit)
	canvas.add_child(quit_btn)

func _on_play():
	get_tree().change_scene_to_file("res://Scenes/game.tscn")

func _on_quit():
	get_tree().quit()
