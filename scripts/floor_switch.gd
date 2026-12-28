extends Area2D

@export var target_door_path: NodePath
@export var plate_size: Vector2 = Vector2(16.0, 16.0)
@export var accent_color: Color = Color(0.96, 0.76, 0.34)

class GemOverlay extends Node2D:
	var owner_switch: Node = null
	var anim_time: float = 0.0

	func _ready() -> void:
		z_index = 1
		light_mask = 0
		var mat := CanvasItemMaterial.new()
		mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		material = mat

	func _process(delta: float) -> void:
		anim_time += delta
		queue_redraw()

	func _draw() -> void:
		if not is_instance_valid(owner_switch):
			return
		var pressed: bool = owner_switch.is_pressed
		var col: Color = owner_switch.accent_color
		var cy: float = 0.5 if pressed else -0.5
		var center := Vector2(0.0, cy)

		if pressed:
			var pulse: float = 1.0 + sin(anim_time * 6.0) * 0.14
			# Soft pulsing warm radial glow halo (visible even under furniture)
			draw_circle(center, 8.5 * pulse, Color(col.r, col.g, col.b, 0.18))
			draw_circle(center, 5.0 * pulse, Color(col.r, col.g, col.b, 0.36))
			draw_arc(center, 7.6, 0.0, TAU, 24, Color(1.0, 0.92, 0.65, 0.35), 0.9, true)
			var bright_col := col.lightened(0.28)
			draw_circle(center, 2.6, bright_col)
			draw_circle(center + Vector2(-0.8, -0.8), 0.85, Color(1.0, 1.0, 0.95, 0.95))
		else:
			var gem_col := Color(col.r, col.g, col.b, 0.85)
			draw_circle(center, 2.6, gem_col)
			draw_circle(center + Vector2(-0.8, -0.8), 0.75, Color(1.0, 0.98, 0.90, 0.75))

var is_pressed: bool = false
var was_pressed: bool = false
var hinted_doll: bool = false
var hinted_furniture: bool = false
var synced_door_gem: bool = false
var target_door: Node = null
var plate_sprite: Sprite2D = null
var gem_overlay: GemOverlay = null

func _ready() -> void:
	collision_layer = 0
	collision_mask = 6 # Doll (2) + furniture (4)
	z_index = -5

	var col := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = plate_size
	col.shape = rect
	add_child(col)

	plate_sprite = Sprite2D.new()
	if ResourceLoader.exists("res://sprites/floor_plate.png"):
		plate_sprite.texture = load("res://sprites/floor_plate.png")
	plate_sprite.hframes = 2
	plate_sprite.frame = 0
	plate_sprite.scale = Vector2(0.5, 0.5)
	plate_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	plate_sprite.light_mask = 1
	add_child(plate_sprite)

	gem_overlay = GemOverlay.new()
	gem_overlay.owner_switch = self
	add_child(gem_overlay)

	if not target_door_path.is_empty():
		target_door = get_node_or_null(target_door_path)
		_sync_door_gem()

func _sync_door_gem() -> void:
	if not synced_door_gem and is_instance_valid(target_door):
		if target_door.has_method("set_gem_color"):
			target_door.set_gem_color(accent_color)
			synced_door_gem = true

func _physics_process(_delta: float) -> void:
	if not is_instance_valid(target_door) and not target_door_path.is_empty():
		target_door = get_node_or_null(target_door_path)
	if not synced_door_gem:
		_sync_door_gem()

	var has_doll: bool = false
	var has_furniture: bool = false
	for body in get_overlapping_bodies():
		if body.name == "Doll":
			has_doll = true
		elif body.is_in_group("draggable_furniture"):
			has_furniture = true

	is_pressed = has_doll or has_furniture
	if plate_sprite:
		plate_sprite.frame = 1 if is_pressed else 0

	if is_pressed != was_pressed:
		was_pressed = is_pressed
		if is_pressed:
			GameState.play_sfx("res://audio/torch_on.mp3", -16.0, 0.75, 0.1)
		if is_instance_valid(target_door) and target_door.has_method("set_switch_open"):
			target_door.set_switch_open(is_pressed)
		if has_furniture and not hinted_furniture:
			hinted_furniture = true
			GameState.request_bubble.emit("Nice! That keeps the medallion pressed down!", "switch_done")
		elif has_doll and not has_furniture and not hinted_doll:
			hinted_doll = true
			GameState.request_bubble.emit("Ooh, this brass medallion opens a door! Human, slide furniture onto it!", "switch_hint")
