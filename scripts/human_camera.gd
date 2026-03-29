extends Camera2D

var zoom_level_human = Vector2(1, 1)
var zoom_level_focus = Vector2(2.5, 2.5)


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	# Start zoomed out so the human sees the whole house
	#zoom = zoom_level_human
	pass

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
