extends MarginContainer

# This variable will be set by the Doll when she 'speaks'
var target_node: Node2D = null

# Offset to place the bubble above the Doll's head
@export var offset: Vector2 = Vector2(0, -70)

@onready var label = $MarginContainer/Label
@onready var background = $NinePatchRect

func _ready():
	# Start invisible and small for the "Pop" effect
	modulate.a = 0
	scale = Vector2(0.5, 0.5)
	
	# Ensure the bubble is centered on its own anchor point
	pivot_offset = size / 2

func _process(_delta):
	# This keeps the bubble pinned to the Doll even as she moves,
	# but keeps the text sharp because it's in the CanvasLayer.
	if target_node and is_instance_valid(target_node):
		var screen_pos = target_node.get_global_transform_with_canvas().origin
		# Position calculation: Doll's Screen Position + Vertical Offset - Half the Bubble's Width
		global_position = screen_pos + offset - (size / 2)
	else:
		# If the doll disappears, the bubble should too
		queue_free()

func show_text(content: String):
	label.text = content
	
	# 1. Wait a single frame for Godot to calculate the new text size
	await get_tree().process_frame
	
	# 2. Update pivot now that we know the new size (for a perfect center pop)
	pivot_offset = size / 2
	
	# 3. The "Gold & Pink" Pop Animation
	var tween = create_tween().set_parallel(true)
	# Fade in
	tween.tween_property(self, "modulate:a", 1.0, 0.2)
	# Pop scale (uses TRANS_BACK for a slight "bounce")
	tween.tween_property(self, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	
	# 4. Stay for 3 seconds, then vanish
	await get_tree().create_timer(3.0).timeout
	hide_bubble()

func hide_bubble():
	var tween = create_tween().set_parallel(true)
	tween.tween_property(self, "modulate:a", 0.0, 0.3)
	tween.tween_property(self, "scale", Vector2(0.7, 0.7), 0.3)
	tween.set_parallel(false)
	tween.tween_callback(queue_free)
