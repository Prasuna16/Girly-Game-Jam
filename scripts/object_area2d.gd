extends CharacterBody2D

class SelectionRing extends Node2D:
	var radius: float = 12.0
	var elapsed: float = 0.0

	func _ready() -> void:
		z_index = 20
		light_mask = 0
		var mat := CanvasItemMaterial.new()
		mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		material = mat

	func _process(delta: float) -> void:
		if not visible:
			return
		elapsed += delta
		queue_redraw()

	func _draw() -> void:
		var pulse: float = 1.0 + sin(elapsed * 6.0) * 0.08
		var r: float = radius * pulse
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 32, Color(1.0, 0.85, 0.45, 0.85), 1.6, true)
		draw_arc(Vector2.ZERO, r + 2.2, 0.0, TAU, 32, Color(1.0, 0.72, 0.82, 0.35), 1.2, true)
		var dirs: Array[Vector2] = [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]
		for d in dirs:
			var p: Vector2 = d * (r + 3.0)
			var perp: Vector2 = Vector2(-d.y, d.x)
			var pts := PackedVector2Array([
				p + d * 2.6,
				p - d * 0.6 + perp * 2.0,
				p - d * 0.6 - perp * 2.0
			])
			draw_colored_polygon(pts, Color(1.0, 0.90, 0.55, 0.9))

var dragging: bool = false
var is_selected: bool = false
var pressed_on_self: bool = false
var moved_during_drag: bool = false
var press_screen_pos: Vector2 = Vector2.ZERO
var last_screen_pos: Vector2 = Vector2.ZERO
var is_hovered: bool = false
var base_modulate: Color = Color.WHITE
var sprite_node: Sprite2D = null
var base_sprite_scale: Vector2 = Vector2.ONE
var base_z_index: int = 0
var lift_tween: Tween = null
var selection_ring: Node2D = null

const DRAG_SPEED: float = 14.0
const TOUCH_GRAB_RADIUS: float = 24.0
const MOUSE_GRAB_RADIUS: float = 12.0

func _ready() -> void:
	add_to_group("draggable_furniture")
	base_modulate = modulate
	base_z_index = z_index
	sprite_node = get_node_or_null("Sprite2D")
	if sprite_node:
		base_sprite_scale = sprite_node.scale
	selection_ring = SelectionRing.new()
	selection_ring.radius = _estimate_ring_radius()
	selection_ring.visible = false
	add_child(selection_ring)

func _estimate_ring_radius() -> float:
	var col: CollisionShape2D = get_node_or_null("CollisionShape2D")
	if col and col.shape is RectangleShape2D:
		var rect_shape: RectangleShape2D = col.shape
		return maxf(rect_shape.size.x, rect_shape.size.y) * 0.6 + 3.0
	if col and col.shape is CircleShape2D:
		var circ_shape: CircleShape2D = col.shape
		return circ_shape.radius + 4.0
	return 12.0

func select() -> void:
	if GameState.selected_drag_object and is_instance_valid(GameState.selected_drag_object) and GameState.selected_drag_object != self:
		GameState.selected_drag_object.deselect()
	GameState.selected_drag_object = self
	is_selected = true
	if selection_ring:
		selection_ring.visible = true

func deselect() -> void:
	is_selected = false
	if GameState.selected_drag_object == self:
		GameState.selected_drag_object = null
	if selection_ring:
		selection_ring.visible = false
	if not dragging and not is_hovered:
		modulate = base_modulate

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
			var pointer_pos: Vector2 = get_global_mouse_position()
			var use_touch: bool = DisplayServer.is_touchscreen_available() or GameState.control_mode == "touch"
			var grab_radius: float = TOUCH_GRAB_RADIUS if use_touch else MOUSE_GRAB_RADIUS
			if _is_closest_grab_candidate(pointer_pos, grab_radius):
				_try_start_drag(true)
			elif is_selected and not _has_any_grab_candidate(pointer_pos, grab_radius):
				_try_start_drag(false)
		else:
			if dragging:
				var was_tap_away: bool = (not pressed_on_self) and (not moved_during_drag)
				_stop_drag()
				if was_tap_away:
					deselect()

func _is_pointer_over_ui() -> bool:
	return get_viewport().gui_get_hovered_control() != null

func _has_any_grab_candidate(pointer_pos: Vector2, max_radius: float) -> bool:
	for node in get_tree().get_nodes_in_group("draggable_furniture"):
		if not is_instance_valid(node):
			continue
		if node.is_mouse_over():
			return true
		if node.global_position.distance_to(pointer_pos) <= max_radius:
			return true
	return false

func _is_closest_grab_candidate(pointer_pos: Vector2, max_radius: float) -> bool:
	var direct_hit: bool = is_mouse_over()
	var my_dist: float = 0.0 if direct_hit else global_position.distance_to(pointer_pos)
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

func _try_start_drag(on_self: bool) -> void:
	var main_node: Node = get_tree().root.find_child("Main", true, false)
	if main_node and "game_started" in main_node and not main_node.game_started:
		return

	var light_node: PointLight2D = get_tree().root.find_child("DollLight2D", true, false)
	var doll_node: Node2D = get_tree().root.find_child("Doll", true, false)
	if not light_node or not doll_node:
		return

	var distance: float = global_position.distance_to(doll_node.global_position)
	var base_radius: float = light_node.texture.get_width() / 2.0
	var current_reach: float = base_radius * light_node.texture_scale

	if distance >= current_reach:
		GameState.request_bubble.emit("Too dark to see this object clearly.", "human")
		if not on_self:
			deselect()
		return

	if not has_line_of_sight(doll_node.global_position):
		GameState.request_bubble.emit("A wall or door is blocking the sight!", "human")
		if not on_self:
			deselect()
		return

	if on_self:
		select()

	dragging = true
	pressed_on_self = on_self
	moved_during_drag = false
	GameState.active_drag_object = self
	var sp: Vector2 = get_viewport().get_mouse_position()
	press_screen_pos = sp
	last_screen_pos = sp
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
	var target_mod: Color = base_modulate * Color(1.38, 1.38, 1.25) if lifted else (base_modulate * Color(1.22, 1.22, 1.12) if is_selected else base_modulate)
	lift_tween.tween_property(self, "modulate", target_mod, 0.16)

func has_line_of_sight(doll_pos: Vector2) -> bool:
	var space_state: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(doll_pos, global_position)
	query.collision_mask = 1
	var result: Dictionary = space_state.intersect_ray(query)
	return result.is_empty()

func _process(_delta: float) -> void:
	if GameState.doll_mode:
		if dragging:
			_stop_drag()
		if is_selected:
			deselect()
		if is_hovered:
			is_hovered = false
			modulate = base_modulate
			Input.set_default_cursor_shape(Input.CURSOR_ARROW)
		return

	if dragging:
		Input.set_default_cursor_shape(Input.CURSOR_DRAG)
		var screen_pos: Vector2 = get_viewport().get_mouse_position()
		if screen_pos.distance_to(press_screen_pos) > 5.0:
			moved_during_drag = true
		var screen_delta: Vector2 = screen_pos - last_screen_pos
		last_screen_pos = screen_pos
		if screen_delta != Vector2.ZERO:
			var cam: Camera2D = get_viewport().get_camera_2d()
			var zoom: Vector2 = cam.zoom if cam else Vector2.ONE
			var motion: Vector2 = (screen_delta / zoom).limit_length(DRAG_SPEED)
			move_and_collide(motion)
		return

	var hovered_now: bool = is_mouse_over()
	if hovered_now:
		is_hovered = true
		modulate = base_modulate * Color(1.3, 1.3, 1.15)
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND)
	elif is_hovered:
		is_hovered = false
		modulate = base_modulate * Color(1.22, 1.22, 1.12) if is_selected else base_modulate
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)

func is_mouse_over() -> bool:
	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	var mouse_pos: Vector2 = get_global_mouse_position()
	var query := PhysicsPointQueryParameters2D.new()
	query.position = mouse_pos
	query.collide_with_bodies = true
	var result: Array[Dictionary] = space.intersect_point(query)
	for r in result:
		if r.collider == self:
			return true
	return false
