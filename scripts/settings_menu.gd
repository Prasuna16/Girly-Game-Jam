extends CanvasLayer

var overlay: ColorRect
var panel: PanelContainer
var control_opt: OptionButton
var sound_chk: CheckButton
var vol_slider: HSlider
var ambient_chk: CheckButton
var shake_chk: CheckButton
var on_title_screen: bool = false

func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not on_title_screen:
		get_tree().set_quit_on_go_back(false)
	_build_ui()
	_sync_from_state()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if not on_title_screen or overlay.visible:
			toggle_menu()

func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# Top-right Gear Button
	var gear_btn := Button.new()
	gear_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	gear_btn.offset_left = -64
	gear_btn.offset_top = 18 if on_title_screen else 42
	gear_btn.offset_right = -16
	gear_btn.offset_bottom = 66 if on_title_screen else 90
	gear_btn.focus_mode = Control.FOCUS_NONE
	var gear_style := StyleBoxFlat.new()
	gear_style.bg_color = Color(0.18, 0.13, 0.2, 0.8)
	gear_style.border_color = Color(1.0, 0.75, 0.82, 0.75)
	gear_style.set_border_width_all(2)
	gear_style.set_corner_radius_all(12)
	gear_btn.add_theme_stylebox_override("normal", gear_style)
	gear_btn.add_theme_stylebox_override("hover", gear_style)
	gear_btn.add_theme_stylebox_override("pressed", gear_style)
	gear_btn.pressed.connect(toggle_menu)
	root.add_child(gear_btn)

	var icon_script: Script = load("res://scripts/ui_icon.gd")
	if icon_script:
		var gear_icon: Control = icon_script.new()
		gear_icon.set_anchors_preset(Control.PRESET_FULL_RECT)
		gear_icon.set_icon("gear", Color(1.0, 0.88, 0.92))
		gear_btn.add_child(gear_icon)

	# Dimmed Backdrop
	overlay = ColorRect.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.05, 0.03, 0.07, 0.72)
	overlay.visible = false
	root.add_child(overlay)

	# Centered Settings Card
	panel = PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -210
	panel.offset_top = -200
	panel.offset_right = 210
	panel.offset_bottom = 200
	var card_style := StyleBoxFlat.new()
	card_style.bg_color = Color(0.14, 0.1, 0.16, 0.96)
	card_style.border_color = Color(1.0, 0.75, 0.82, 0.9)
	card_style.set_border_width_all(3)
	card_style.set_corner_radius_all(18)
	card_style.set_content_margin_all(24)
	panel.add_theme_stylebox_override("panel", card_style)
	overlay.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	panel.add_child(vbox)

	var title := Label.new()
	title.text = "Settings"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.9))
	vbox.add_child(title)

	# Controls row
	var ctrl_row := HBoxContainer.new()
	var ctrl_lbl := Label.new()
	ctrl_lbl.text = "Controls"
	ctrl_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ctrl_row.add_child(ctrl_lbl)
	control_opt = OptionButton.new()
	control_opt.add_item("Auto", 0)
	control_opt.add_item("Keyboard", 1)
	control_opt.add_item("Touch UI", 2)
	control_opt.item_selected.connect(_on_control_selected)
	ctrl_row.add_child(control_opt)
	vbox.add_child(ctrl_row)

	# Master Sound toggle
	sound_chk = CheckButton.new()
	sound_chk.text = "Sound Effects & Audio"
	sound_chk.toggled.connect(_on_sound_toggled)
	vbox.add_child(sound_chk)

	# Volume slider
	var vol_row := HBoxContainer.new()
	var vol_lbl := Label.new()
	vol_lbl.text = "Volume"
	vol_lbl.custom_minimum_size = Vector2(90, 0)
	vol_row.add_child(vol_lbl)
	vol_slider = HSlider.new()
	vol_slider.min_value = 0.0
	vol_slider.max_value = 1.0
	vol_slider.step = 0.05
	vol_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vol_slider.value_changed.connect(_on_volume_changed)
	vol_row.add_child(vol_slider)
	vbox.add_child(vol_row)

	# Ambient hum toggle
	ambient_chk = CheckButton.new()
	ambient_chk.text = "Ambient Room Hum"
	ambient_chk.toggled.connect(_on_ambient_toggled)
	vbox.add_child(ambient_chk)

	# Screen shake toggle
	shake_chk = CheckButton.new()
	shake_chk.text = "Camera Shake"
	shake_chk.toggled.connect(_on_shake_toggled)
	vbox.add_child(shake_chk)

	# Action Buttons
	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 12)
	vbox.add_child(btn_row)

	var resume_btn := Button.new()
	resume_btn.text = "Close" if on_title_screen else "Resume"
	resume_btn.custom_minimum_size = Vector2(130 if on_title_screen else 105, 42)
	resume_btn.pressed.connect(toggle_menu)
	btn_row.add_child(resume_btn)

	var restart_btn := Button.new()
	restart_btn.text = "Restart"
	restart_btn.custom_minimum_size = Vector2(105, 42)
	restart_btn.visible = not on_title_screen
	restart_btn.pressed.connect(_on_restart)
	btn_row.add_child(restart_btn)

	var title_btn := Button.new()
	title_btn.text = "Title"
	title_btn.custom_minimum_size = Vector2(105, 42)
	title_btn.visible = not on_title_screen
	title_btn.pressed.connect(_on_title)
	btn_row.add_child(title_btn)

func _sync_from_state() -> void:
	match GameState.control_mode:
		"keyboard": control_opt.select(1)
		"touch": control_opt.select(2)
		_: control_opt.select(0)
	sound_chk.button_pressed = GameState.sound_enabled
	vol_slider.value = GameState.master_volume
	ambient_chk.button_pressed = GameState.ambient_enabled
	shake_chk.button_pressed = GameState.screen_shake_enabled

func toggle_menu() -> void:
	overlay.visible = not overlay.visible
	if not on_title_screen:
		get_tree().paused = overlay.visible

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if not on_title_screen or overlay.visible:
			toggle_menu()

func _on_control_selected(idx: int) -> void:
	GameState.control_mode = ["auto", "keyboard", "touch"][idx]
	_save_and_emit()

func _on_sound_toggled(pressed: bool) -> void:
	GameState.sound_enabled = pressed
	GameState.apply_audio_settings()
	_save_and_emit()

func _on_volume_changed(val: float) -> void:
	GameState.master_volume = val
	GameState.apply_audio_settings()
	_save_and_emit()

func _on_ambient_toggled(pressed: bool) -> void:
	GameState.ambient_enabled = pressed
	_save_and_emit()

func _on_shake_toggled(pressed: bool) -> void:
	GameState.screen_shake_enabled = pressed
	_save_and_emit()

func _save_and_emit() -> void:
	GameState.save_settings()
	GameState.settings_changed.emit()

func _on_restart() -> void:
	get_tree().paused = false
	GameState.reset_game()
	get_tree().reload_current_scene()

func _on_title() -> void:
	get_tree().paused = false
	GameState.reset_game()
	get_tree().change_scene_to_file("res://scenes/title_screen.tscn")
