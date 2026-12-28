extends CanvasLayer

var main_ref: Node = null
var joystick_touch_index: int = -1
var joystick_center: Vector2 = Vector2.ZERO
var joystick_radius: float = 65.0

var root_control: Control
var joy_base: Control
var joy_knob: Control
var mode_button: Button

func _ready() -> void:
	layer = 20
	_build_ui()
	GameState.settings_changed.connect(_apply_visibility)
	GameState.mode_changed.connect(_on_mode_changed)
	_apply_visibility()
	_update_mode_label()

func _apply_visibility() -> void:
	match GameState.control_mode:
		"touch":
			visible = true
		"keyboard":
			visible = false
			_reset_joystick()
		_:
			visible = DisplayServer.is_touchscreen_available()

func _build_ui() -> void:
	root_control = Control.new()
	root_control.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root_control)

	# Virtual Joystick (bottom-left)
	joy_base = Panel.new()
	joy_base.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	joy_base.offset_left = 40
	joy_base.offset_top = -190
	joy_base.offset_right = 190
	joy_base.offset_bottom = -40
	joy_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var base_style := StyleBoxFlat.new()
	base_style.bg_color = Color(1, 1, 1, 0.18)
	base_style.border_color = Color(1, 0.75, 0.82, 0.55)
	base_style.set_border_width_all(3)
	base_style.set_corner_radius_all(75)
	joy_base.add_theme_stylebox_override("panel", base_style)
	root_control.add_child(joy_base)

	joy_knob = Panel.new()
	joy_knob.size = Vector2(56, 56)
	joy_knob.position = Vector2(47, 47)
	joy_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var knob_style := StyleBoxFlat.new()
	knob_style.bg_color = Color(1, 0.72, 0.78, 0.75)
	knob_style.set_corner_radius_all(28)
	joy_knob.add_theme_stylebox_override("panel", knob_style)
	joy_base.add_child(joy_knob)

	# Mode Toggle Button (bottom-right)
	mode_button = Button.new()
	mode_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	mode_button.offset_left = -165
	mode_button.offset_top = -145
	mode_button.offset_right = -40
	mode_button.offset_bottom = -45
	mode_button.text = "Human\nMode"
	mode_button.focus_mode = Control.FOCUS_NONE
	var btn_style := StyleBoxFlat.new()
	btn_style.bg_color = Color(0.2, 0.14, 0.22, 0.75)
	btn_style.border_color = Color(1, 0.75, 0.82, 0.8)
	btn_style.set_border_width_all(3)
	btn_style.set_corner_radius_all(24)
	mode_button.add_theme_stylebox_override("normal", btn_style)
	mode_button.add_theme_stylebox_override("hover", btn_style)
	mode_button.add_theme_stylebox_override("pressed", btn_style)
	mode_button.add_theme_font_size_override("font_size", 20)
	mode_button.pressed.connect(_on_mode_pressed)
	root_control.add_child(mode_button)

func _on_mode_pressed() -> void:
	if is_instance_valid(main_ref) and main_ref.has_method("toggle_mode"):
		main_ref.toggle_mode()
		_update_mode_label()

func _on_mode_changed(_is_doll_mode: bool) -> void:
	_update_mode_label()

func _update_mode_label() -> void:
	if mode_button:
		mode_button.text = "Human\nMode" if GameState.doll_mode else "Doll\nMode"
	if joy_base:
		joy_base.visible = GameState.doll_mode
		joy_base.modulate.a = 1.0
		if not GameState.doll_mode:
			_reset_joystick()

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if GameState.control_mode == "keyboard":
			return
		if not visible:
			visible = true
		if not GameState.doll_mode:
			return
		var base_rect := joy_base.get_global_rect().grow(30.0)
		if event.pressed and joystick_touch_index == -1 and base_rect.has_point(event.position):
			joystick_touch_index = event.index
			joystick_center = joy_base.get_global_rect().get_center()
			_update_joystick(event.position)
		elif not event.pressed and event.index == joystick_touch_index:
			_reset_joystick()
	elif event is InputEventScreenDrag and event.index == joystick_touch_index:
		if GameState.doll_mode:
			_update_joystick(event.position)
		else:
			_reset_joystick()

func _update_joystick(touch_pos: Vector2) -> void:
	var diff := touch_pos - joystick_center
	var clamped := diff.limit_length(joystick_radius)
	joy_knob.position = (joy_base.size * 0.5) - (joy_knob.size * 0.5) + clamped
	GameState.touch_move_vector = clamped / joystick_radius

func _reset_joystick() -> void:
	joystick_touch_index = -1
	GameState.touch_move_vector = Vector2.ZERO
	if joy_knob and joy_base:
		joy_knob.position = (joy_base.size * 0.5) - (joy_knob.size * 0.5)
