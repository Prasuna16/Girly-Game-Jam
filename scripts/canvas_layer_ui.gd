extends CanvasLayer

@onready var torch_bar = $ProgressBar

func _ready():
	var doll = get_parent().get_node("Doll")
	if doll:
		doll.torch_changed.connect(_on_torch_changed)

func _on_torch_changed(new_value):
	torch_bar.value = new_value

	if new_value < 30:
		var alpha = lerp(0.4, 1.0, new_value / 30.0)
		torch_bar.modulate.a = alpha 
	else:
		torch_bar.modulate.a = 1.0
