extends CanvasLayer

func _ready():
	# Using a new group name so it doesn't conflict with the Level 1 screen
	add_to_group("final_win_screen")
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer        = 100
	visible      = false 

	var bg               = ColorRect.new()
	bg.color             = Color(0, 0, 0, 1) 
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var label                  = Label.new()
	label.text                 = "GAME CLEARED!"
	label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	label.add_theme_font_size_override("font_size", 64)
	label.add_theme_color_override("font_color", Color(1, 0.9, 0.2, 1))
	label.offset_left          = -300
	label.offset_right         = 300
	label.offset_top           = -120
	label.offset_bottom        = -40
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(label)

	var restart_btn                = Button.new()
	restart_btn.text               = "Restart (Level 1)"
	restart_btn.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	restart_btn.offset_left        = -150
	restart_btn.offset_right       = 150
	restart_btn.offset_top         = 0
	restart_btn.offset_bottom      = 50
	restart_btn.add_theme_font_size_override("font_size", 28)
	restart_btn.pressed.connect(_on_restart)
	add_child(restart_btn)

	var quit_btn                = Button.new()
	quit_btn.text               = "Title Screen"
	quit_btn.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	quit_btn.offset_left        = -150
	quit_btn.offset_right       = 150
	quit_btn.offset_top         = 70
	quit_btn.offset_bottom      = 120
	quit_btn.add_theme_font_size_override("font_size", 28)
	quit_btn.pressed.connect(_on_quit)
	add_child(quit_btn)

func show_win_screen():
	visible = true
	get_tree().paused = true 
	
	# Smoothly fade in the text and buttons
	var tween = create_tween()
	for child in get_children():
		child.modulate.a = 0.0
		tween.parallel().tween_property(child, "modulate:a", 1.0, 0.6)

func _on_restart():
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().change_scene_to_file("res://Scenes/game.tscn")

func _on_quit():
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().change_scene_to_file("res://Scenes/title.tscn")
