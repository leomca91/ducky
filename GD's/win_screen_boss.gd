extends CanvasLayer

func _ready():
	add_to_group("win_screen")
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer        = 100
	visible      = false 

	var bg               = ColorRect.new()
	bg.color             = Color(0, 0, 0, 1) # This matches the boss's fade to black perfectly
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var label                  = Label.new()
	label.text                 = "VICTORY!"
	label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	label.add_theme_font_size_override("font_size", 64)
	label.add_theme_color_override("font_color", Color(1, 0.9, 0.2, 1))
	label.offset_left          = -250
	label.offset_right         = 250
	label.offset_top           = -120
	label.offset_bottom        = -40
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(label)

	var continue_btn               = Button.new()
	continue_btn.text              = "Continue"
	continue_btn.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	continue_btn.offset_left       = -100
	continue_btn.offset_right      = 100
	continue_btn.offset_top        = 0
	continue_btn.offset_bottom     = 50
	continue_btn.add_theme_font_size_override("font_size", 28)
	continue_btn.pressed.connect(_on_continue)
	add_child(continue_btn)

	var quit_btn                = Button.new()
	quit_btn.text               = "Quit"
	quit_btn.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	quit_btn.offset_left        = -100
	quit_btn.offset_right       = 100
	quit_btn.offset_top         = 70
	quit_btn.offset_bottom      = 120
	quit_btn.add_theme_font_size_override("font_size", 28)
	quit_btn.pressed.connect(_on_quit)
	add_child(quit_btn)

func show_win_screen():
	visible = true
	get_tree().paused = true 
	
	# Smoothly fade in the Victory text and buttons!
	var tween = create_tween()
	for child in get_children():
		child.modulate.a = 0.0
		tween.parallel().tween_property(child, "modulate:a", 1.0, 0.6)

func _on_continue():
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().change_scene_to_file("res://Scenes/level_2.tscn")

func _on_quit():
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().change_scene_to_file("res://title.tscn")
