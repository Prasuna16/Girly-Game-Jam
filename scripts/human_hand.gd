extends CanvasLayer

var tex_open: Texture2D = null
var tex_grab: Texture2D = null
var open_offset: Vector2 = Vector2.ZERO
var grab_offset: Vector2 = Vector2.ZERO

var hand_pivot: Node2D = null
var shadow_sprite: Sprite2D = null
var hand_sprite: Sprite2D = null

var current_pos: Vector2 = Vector2.ZERO
var current_alpha: float = 0.0
var is_grabbing: bool = false
var idle_timer: float = 0.0
var last_target_pos: Vector2 = Vector2.ZERO
var initialized_pos: bool = false

const BASE_SCALE: Vector2 = Vector2(0.76, 0.76)
const OPEN_SHADOW_OFFSET: Vector2 = Vector2(7.0, 9.0)
const GRAB_SHADOW_OFFSET: Vector2 = Vector2(3.0, 4.0)

func _ready() -> void:
	layer = 16

	if ResourceLoader.exists("res://sprites/human_hand_open.png"):
		tex_open = load("res://sprites/human_hand_open.png")
	if ResourceLoader.exists("res://sprites/human_hand_grab.png"):
		tex_grab = load("res://sprites/human_hand_grab.png")

	if tex_open:
		var os: Vector2 = tex_open.get_size()
		open_offset = Vector2(-os.x * 0.36, -os.y * 0.12)
	if tex_grab:
		var gs: Vector2 = tex_grab.get_size()
		grab_offset = Vector2(-gs.x * 0.50, -gs.y * 0.16)

	hand_pivot = Node2D.new()
	hand_pivot.scale = BASE_SCALE
	hand_pivot.modulate.a = 0.0
	add_child(hand_pivot)

	shadow_sprite = Sprite2D.new()
	shadow_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	shadow_sprite.centered = false
	shadow_sprite.texture = tex_open
	shadow_sprite.offset = open_offset
	shadow_sprite.position = OPEN_SHADOW_OFFSET
	shadow_sprite.modulate = Color(0.04, 0.02, 0.08, 0.34)
	hand_pivot.add_child(shadow_sprite)

	hand_sprite = Sprite2D.new()
	hand_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hand_sprite.centered = false
	hand_sprite.texture = tex_open
	hand_sprite.offset = open_offset
	hand_sprite.modulate = Color(0.95, 0.91, 0.96, 1.0)
	hand_pivot.add_child(hand_sprite)

	GameState.mode_changed.connect(_on_mode_changed)

func _on_mode_changed(is_doll_mode: bool) -> void:
	if not is_doll_mode and not initialized_pos:
		var vp: Vector2 = get_viewport().get_visible_rect().size
		current_pos = Vector2(vp.x * 0.5, vp.y + 80.0)
		last_target_pos = current_pos
		initialized_pos = true

func _is_overlay_active() -> bool:
	if get_tree().paused:
		return true
	var end_ui: Node = get_tree().root.find_child("EndScreenUI", true, false)
	if end_ui and "current_overlay" in end_ui and end_ui.current_overlay != null and is_instance_valid(end_ui.current_overlay):
		return true
	return false

func _process(delta: float) -> void:
	if not hand_pivot or not hand_sprite or not shadow_sprite:
		return

	var vp: Vector2 = get_viewport().get_visible_rect().size
	var mouse_pos: Vector2 = get_viewport().get_mouse_position()
	var use_touch: bool = DisplayServer.is_touchscreen_available() or GameState.control_mode == "touch"
	if not initialized_pos:
		current_pos = Vector2(vp.x * 0.5, vp.y + 90.0)
		last_target_pos = mouse_pos
		initialized_pos = true

	var grabbing_now: bool = (not GameState.doll_mode) and (GameState.active_drag_object != null) and is_instance_valid(GameState.active_drag_object)
	if grabbing_now != is_grabbing:
		is_grabbing = grabbing_now
		if is_grabbing and tex_grab:
			hand_sprite.texture = tex_grab
			shadow_sprite.texture = tex_grab
			hand_sprite.offset = grab_offset
			shadow_sprite.offset = grab_offset
		elif tex_open:
			hand_sprite.texture = tex_open
			shadow_sprite.texture = tex_open
			hand_sprite.offset = open_offset
			shadow_sprite.offset = open_offset

	var target_pos: Vector2 = mouse_pos
	var target_alpha: float = 1.0

	if _is_overlay_active():
		target_alpha = 0.0
	elif GameState.doll_mode:
		target_alpha = 0.0
		target_pos = Vector2(current_pos.x, vp.y + 90.0)
	else:
		if use_touch:
			if is_grabbing:
				target_pos = (get_viewport().get_canvas_transform() * GameState.active_drag_object.global_position) + Vector2(-4.0, -8.0)
			elif GameState.selected_drag_object != null and is_instance_valid(GameState.selected_drag_object):
				target_pos = (get_viewport().get_canvas_transform() * GameState.selected_drag_object.global_position) + Vector2(-8.0, -14.0)
			else:
				target_pos = mouse_pos + Vector2(-18.0, -28.0)
		var hovering_ui: bool = get_viewport().gui_get_hovered_control() != null
		if hovering_ui and not is_grabbing:
			target_alpha = 0.15
		else:
			var moved: float = mouse_pos.distance_to(last_target_pos)
			if moved > 1.5 or is_grabbing or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
				idle_timer = 0.0
			else:
				idle_timer += delta
			if use_touch and not is_grabbing and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and idle_timer > 0.65:
				target_alpha = 0.55

	var prev_x: float = current_pos.x
	var lerp_pos: float = minf(1.0, delta * (20.0 if not GameState.doll_mode else 9.0))
	current_pos = current_pos.lerp(target_pos, lerp_pos)
	last_target_pos = mouse_pos

	var base_rot: float = 0.72 if use_touch else 0.0
	var vel_x: float = (current_pos.x - prev_x) / maxf(delta, 0.001)
	var target_rot: float = base_rot + clampf(vel_x * 0.00045, -0.15, 0.15)
	hand_pivot.rotation = lerpf(hand_pivot.rotation, target_rot, minf(1.0, delta * 12.0))
	hand_pivot.position = current_pos

	var target_scale: Vector2 = BASE_SCALE * (0.93 if is_grabbing else 1.0)
	hand_pivot.scale = hand_pivot.scale.lerp(target_scale, minf(1.0, delta * 16.0))

	var target_shadow: Vector2 = GRAB_SHADOW_OFFSET if is_grabbing else OPEN_SHADOW_OFFSET
	shadow_sprite.position = shadow_sprite.position.lerp(target_shadow, minf(1.0, delta * 16.0))

	current_alpha = lerpf(current_alpha, target_alpha, minf(1.0, delta * 14.0))
	hand_pivot.modulate.a = current_alpha
	hand_pivot.visible = current_alpha > 0.01
