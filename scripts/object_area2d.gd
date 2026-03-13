extends CharacterBody2D

var dragging = false

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if dragging and !GameState.doll_mode:
		#print("yes?")
		#var drag_offset = global_position - get_global_mouse_position()
		var new_pos = get_global_mouse_position()
		var motion = new_pos - global_position
		if not test_move(global_transform, motion):
			global_position += motion

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed and get_global_mouse_position().distance_to(global_position) < 10:
				dragging = true
			elif not event.pressed:
				dragging = false
