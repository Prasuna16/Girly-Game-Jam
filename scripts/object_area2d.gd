extends CharacterBody2D

var dragging := false
var last_screen_pos := Vector2.ZERO
var is_hovered := false
var base_modulate: Color = Color.WHITE
var sprite_node: Sprite2D = null
var base_sprite_scale: Vector2 = Vector2.ONE
var base_z_index: int = 0
var lift_tween: Tween = null

const DRAG_SPEED := 14.0
const TOUCH_GRAB_RADIUS := 24.0
const MOUSE_GRAB_RADIUS := 12.0

func _ready() -> void:
	add_to_group("draggable_furniture")
	base_modulate = modulate
	base_z_index = z_index
	sprite_node = get_node_or_null("Sprite2D")
	if sprite_node:
		base_sprite_scale = sprite_node.scale

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if GameState.active_drag_object != null:
				return
			# Ignore clicks on UI buttons/joystick (handled by GUI)
			if _is_pointer_over_ui():
				return
			if GameState.doll_mode:
				if is_mouse_over():
					GameState.request_bubble.emit("It's too heavy for me to move. Human! Help me!", "human")
				return
			var pointer_pos := get_global_mouse_position()
			var use_touch := DisplayServer.is_touchscreen_available() or GameState.control_mode == "touch"
			var grab_radius := TOUCH_GRAB_RADIUS if use_touch else MOUSE_GRAB_RADIUS
			if _is_closest_grab_candidate(pointer_pos, grab_radius):
				_try_start_drag()
		else:
			if dragging:
				_stop_drag()

func _is_pointer_over_ui() -> bool:
	return get_viewport().gui_get_hovered_control() != null

func _is_closest_grab_candidate(pointer_pos: Vector2, max_radius: float) -> bool:
	var direct_hit := is_mouse_over()
	var my_dist := 0.0 if direct_hit else global_position.distance_to(pointer_pos)
	if not direct_hit and my_dist > max_radius:
		return false

	for node in get_tree().get_nodes_in_group("draggable_furniture"):
		if node == self or not is_instance_valid(node):
			continue
		var other_direct: bool = node.is_mouse_over()
		var other_dist: float = 0.0 if other_direct else node.global_position.distance_to(pointer_pos)
		if other_dist < my_dist:
			return false
		if other_dist == my_dist and node.get_instance_id() < get_instance_id():
			return false
	return true

func _try_start_drag() -> void:
	var main_node = get_tree().root.find_child("Main", true, false)
	if main_node and "game_started" in main_node and not main_node.game_started:
		return

	var light_node = get_tree().root.find_child("DollLight2D", true, false)
	var doll_node = get_tree().root.find_child("Doll", true, false)
	if not light_node or not doll_node:
		return

	var distance = global_position.distance_to(doll_node.global_position)
	var base_radius = light_node.texture.get_width() / 2.0
	var current_reach = base_radius * light_node.texture_scale

	if distance >= current_reach:
		GameState.request_bubble.emit("Too dark to see this object clearly.", "human")
		return

	if not has_line_of_sight(doll_node.global_position):
		GameState.request_bubble.emit("A wall or door is blocking the sight!", "human")
		return

	dragging = true
	GameState.active_drag_object = self
	last_screen_pos = get_viewport().get_mouse_position()
	z_index = base_z_index + 10
	_animate_lift(true)

func _stop_drag() -> void:
	dragging = false
	if GameState.active_drag_object == self:
		GameState.active_drag_object = null
	z_index = base_z_index
	_animate_lift(false)
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)

func _animate_lift(lifted: bool) -> void:
	if lift_tween:
		lift_tween.kill()
	lift_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK if lifted else Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if sprite_node:
		lift_tween.tween_property(sprite_node, "scale", base_sprite_scale * (1.14 if lifted else 1.0), 0.16)
	var target_mod := base_modulate * Color(1.38, 1.38, 1.25) if lifted else base_modulate
	lift_tween.tween_property(self, "modulate", target_mod, 0.16)

func has_line_of_sight(doll_pos: Vector2) -> bool:
	var space_state = get_world_2d().direct_space_state
	var query = PhysicsRayQueryParameters2D.create(doll_pos, global_position)
	query.collision_mask = 1
	var result = space_state.intersect_ray(query)
	return result.is_empty()

func _process(_delta: float) -> void:
	if GameState.doll_mode:
		if dragging:
			_stop_drag()
		elif is_hovered:
			is_hovered = false
			modulate = base_modulate
			Input.set_default_cursor_shape(Input.CURSOR_ARROW)
		return

	if dragging:
		Input.set_default_cursor_shape(Input.CURSOR_DRAG)
		var screen_pos := get_viewport().get_mouse_position()
		var screen_delta := screen_pos - last_screen_pos
		last_screen_pos = screen_pos
		if screen_delta != Vector2.ZERO:
			var cam := get_viewport().get_camera_2d()
			var zoom := cam.zoom if cam else Vector2.ONE
			var motion := (screen_delta / zoom).limit_length(DRAG_SPEED)
			move_and_collide(motion)
		return

	var hovered_now = is_mouse_over()
	if hovered_now:
		is_hovered = true
		modulate = base_modulate * Color(1.3, 1.3, 1.15)
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND)
	elif is_hovered:
		is_hovered = false
		modulate = base_modulate
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)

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
