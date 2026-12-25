extends CharacterBody2D


var dragging = false
var last_mouse_pos = Vector2.ZERO
var is_hovered = false
var base_modulate: Color = Color.WHITE

const DRAG_SPEED = 10

func _ready() -> void:
	base_modulate = modulate

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				if is_mouse_over():
					if GameState.doll_mode:
						GameState.request_bubble.emit("It's too heavy for me to move. Human! Help me!", "human")
						return

					var light_node = get_tree().root.find_child("DollLight2D", true, false)
					var doll_node = get_tree().root.find_child("Doll", true, false)
					
					if light_node and doll_node:
						# global_position gives the global position (not relative to parent) of the
						# self i.e., for whichever object this script is running
						var distance = global_position.distance_to(doll_node.global_position)
						# Get radius of my light node
						var base_radius = light_node.texture.get_width() / 2.0
						# Account for your shrinking battery (texture_scale)
						var current_reach = base_radius * light_node.texture_scale
						print("Distance: ", distance, " Current Radius: ", current_reach)

						if distance < current_reach:
							if has_line_of_sight(doll_node.global_position):
								dragging = true
								last_mouse_pos = get_global_mouse_position()
							else:
								GameState.request_bubble.emit("A wall or door is blocking the sight!", "human")
						else:
							GameState.request_bubble.emit("Too dark to see this object clearly.", "human")
					else:
						print("Light and Doll objects not found!")
			else:
				dragging = false

func has_line_of_sight(doll_pos: Vector2) -> bool:
	var space_state = get_world_2d().direct_space_state
	var query = PhysicsRayQueryParameters2D.create(doll_pos, global_position)
	
	# Mask 1 = Walls/Tilemap. This ignores the doll and furniture.
	query.collision_mask = 1 
	
	var result = space_state.intersect_ray(query)
	
	# If 'result' is empty, it means the ray hit nothing (No wall in the way!)
	return result.is_empty()

# Called every frame. 'delta' is the elapsed time since the previous frame.
#func _process(delta: float) -> void:
	#if dragging and !GameState.doll_mode:
		#var mouse_pos = get_global_mouse_position()
		#var motion = mouse_pos - last_mouse_pos
		#last_mouse_pos = mouse_pos
		#
		#motion = motion.limit_length(DRAG_SPEED)
		#
		#move_with_collision(motion)

func _process(delta: float) -> void:
	if GameState.doll_mode:
		if is_hovered or dragging:
			is_hovered = false
			dragging = false
			modulate = base_modulate
			Input.set_default_cursor_shape(Input.CURSOR_ARROW)
		return

	var hovered_now = is_mouse_over()
	if hovered_now or dragging:
		if not is_hovered:
			is_hovered = true
		modulate = base_modulate * Color(1.3, 1.3, 1.15)
		Input.set_default_cursor_shape(Input.CURSOR_DRAG if dragging else Input.CURSOR_POINTING_HAND)
	elif is_hovered:
		is_hovered = false
		modulate = base_modulate
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)

	if dragging:
		var mouse_pos = get_global_mouse_position()
		var motion = (mouse_pos - last_mouse_pos).limit_length(DRAG_SPEED)
		last_mouse_pos = mouse_pos

		move_and_collide(motion)

# Only move if it doesn't collide with other objects
func move_with_collision(motion: Vector2):
	# If there is no collision, move
	if not test_move(global_transform, motion):
		global_position += motion
		return

	# If there is no collision along x-axis, move along x-axis
	var motion_x = Vector2(motion.x, 0)
	if not test_move(global_transform, motion_x):
		global_position += motion_x

	# If there is no collision along y-axis, move along y-axis
	var motion_y = Vector2(0, motion.y)
	if not test_move(global_transform, motion_y):
		global_position += motion_y

# Checks if the mouse is on top of the object.
func is_mouse_over() -> bool:
	var space = get_world_2d().direct_space_state
	var mouse_pos = get_global_mouse_position()
	
	var query = PhysicsPointQueryParameters2D.new()
	query.position = mouse_pos
	query.collide_with_bodies = true
	
	var result = space.intersect_point(query)
	
	for r in result:
		if r.collider == self:
			return true
	
	return false
