extends StaticBody2D

@export var required_key_id: String = "need_key"
@export var switch_controlled: bool = false
var is_open: bool = false
var closed_y: float = 0.0
var move_tween: Tween = null
var gem_color: Color = Color(0.96, 0.76, 0.34)
var door_gem: Node2D = null

var sender_id: String = "door"

class DoorGem extends Node2D:
	var owner_door: Node = null
	var anim_time: float = 0.0

	func _ready() -> void:
		z_index = 2
		light_mask = 0
		var mat := CanvasItemMaterial.new()
		mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		material = mat

	func _process(delta: float) -> void:
		anim_time += delta
		if is_instance_valid(owner_door) and owner_door.is_open:
			queue_redraw()

	func _draw() -> void:
		if not is_instance_valid(owner_door):
			return
		var col: Color = owner_door.gem_color
		var opened: bool = owner_door.is_open
		if opened:
			var pulse: float = 1.0 + sin(anim_time * 6.0) * 0.16
			draw_circle(Vector2.ZERO, 6.2 * pulse, Color(col.r, col.g, col.b, 0.30))
		# Antique brass bevel + tinted gem + 1px glint
		draw_circle(Vector2.ZERO, 3.2, Color(0.68, 0.50, 0.24, 0.98))
		draw_circle(Vector2.ZERO, 2.0, col.lightened(0.24) if opened else col)
		draw_circle(Vector2(-0.6, -0.6), 0.7, Color(1.0, 0.98, 0.92, 0.95))

func _ready() -> void:
	closed_y = position.y
	if switch_controlled:
		var keyhole: CanvasItem = get_node_or_null("ColorRect")
		if keyhole:
			keyhole.hide()
		door_gem = DoorGem.new()
		door_gem.owner_door = self
		door_gem.position = Vector2.ZERO
		add_child(door_gem)

func set_gem_color(col: Color) -> void:
	gem_color = col
	if door_gem:
		door_gem.queue_redraw()

func _on_interaction_area_body_entered(body: Node2D) -> void:
	if body.name == "Doll" and not is_open:
		if switch_controlled:
			GameState.request_bubble.emit("No keyhole—maybe the matching brass medallion holds this door open!", sender_id)
			return
		if GameState.has_key(required_key_id):
			if body.torch_life > 20:
				GameState.play_sfx("res://audio/door_open.mp3")
				await get_tree().create_timer(1.2).timeout
				open_the_door()
			else:
				GameState.request_bubble.emit("I can't see the door lock..", sender_id)
		else:
			if GameState.has_any_key():
				GameState.play_sfx("res://audio/rattling-locked-door.mp3", 6, 1, 0.8, 0.2)
				GameState.request_bubble.emit("I don't have the right key for this door..", sender_id)
			else:
				GameState.request_bubble.emit("Oh! Looks like the door is locked.. I need a key!", sender_id)

func open_the_door() -> void:
	is_open = true
	if move_tween:
		move_tween.kill()
	move_tween = create_tween()
	move_tween.tween_property(self, "position:y", closed_y - 32.0, 1.0).set_trans(Tween.TRANS_SINE)
	$LightOccluder2D.hide()
	$CollisionShape2D.set_deferred("disabled", true)

func set_switch_open(should_open: bool) -> void:
	if should_open == is_open:
		return
	is_open = should_open
	if door_gem:
		door_gem.queue_redraw()
	if should_open:
		GameState.play_sfx("res://audio/door_open.mp3", -14.0, 1.1)
	if move_tween:
		move_tween.kill()
	move_tween = create_tween()
	var target_y: float = (closed_y - 32.0) if should_open else closed_y
	move_tween.tween_property(self, "position:y", target_y, 0.6).set_trans(Tween.TRANS_SINE)
	if should_open:
		$LightOccluder2D.hide()
		$CollisionShape2D.set_deferred("disabled", true)
	else:
		$LightOccluder2D.show()
		$CollisionShape2D.set_deferred("disabled", false)

func _on_interaction_area_body_exited(body: Node2D) -> void:
	if body.name == "Doll":
		GameState.cancel_bubble.emit(sender_id)
