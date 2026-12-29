extends CanvasLayer

@onready var torch_bar: ProgressBar = $ProgressBar

var stand_label: Label = null
var stand_bar: ProgressBar = null
var stand_fill_style: StyleBoxFlat = null
var anim_time: float = 0.0

func _ready() -> void:
	var doll: Node = get_parent().get_node_or_null("Doll")
	if doll:
		doll.torch_changed.connect(_on_torch_changed)
	_build_stand_indicator()

func _build_stand_indicator() -> void:
	stand_label = Label.new()
	stand_label.text = "Stand"
	stand_label.offset_left = -24.0
	stand_label.offset_top = 26.0
	stand_label.offset_right = 20.0
	stand_label.offset_bottom = 44.0
	stand_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	stand_label.add_theme_font_size_override("font_size", 12)
	stand_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.76, 0.92))
	stand_label.add_theme_color_override("font_shadow_color", Color(0.08, 0.04, 0.12, 0.75))
	stand_label.add_theme_constant_override("shadow_offset_x", 1)
	stand_label.add_theme_constant_override("shadow_offset_y", 1)
	stand_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stand_label)

	stand_bar = ProgressBar.new()
	stand_bar.offset_left = 22.0
	stand_bar.offset_top = 30.0
	stand_bar.offset_right = 112.0
	stand_bar.offset_bottom = 40.0
	stand_bar.min_value = 0.0
	stand_bar.max_value = 100.0
	stand_bar.value = 100.0
	stand_bar.show_percentage = false
	stand_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var bg_style := StyleBoxFlat.new()
	bg_style.bg_color = Color(0.14, 0.09, 0.17, 0.88)
	bg_style.border_color = Color(0.88, 0.68, 0.36, 0.75)
	bg_style.set_border_width_all(1)
	bg_style.set_corner_radius_all(6)

	stand_fill_style = StyleBoxFlat.new()
	stand_fill_style.bg_color = Color(1.0, 0.76, 0.28, 1.0)
	stand_fill_style.set_corner_radius_all(5)

	stand_bar.add_theme_stylebox_override("background", bg_style)
	stand_bar.add_theme_stylebox_override("fill", stand_fill_style)
	add_child(stand_bar)

func _process(delta: float) -> void:
	if not stand_bar or not stand_fill_style:
		return
	anim_time += delta
	var total_e: float = 0.0
	var max_e: float = 0.0
	var any_draft: bool = false
	for lamp_node in get_tree().get_nodes_in_group("lamps"):
		if is_instance_valid(lamp_node) and "available_energy" in lamp_node and "max_lamp_energy" in lamp_node:
			total_e += float(lamp_node.available_energy)
			max_e += float(lamp_node.max_lamp_energy)
			if "in_draft" in lamp_node and lamp_node.in_draft:
				any_draft = true

	var pct: float = clampf((total_e / max_e) * 100.0, 0.0, 100.0) if max_e > 0.0 else 0.0
	stand_bar.value = lerpf(stand_bar.value, pct, minf(1.0, delta * 12.0))

	if max_e <= 0.0:
		stand_bar.visible = false
		stand_label.visible = false
		return

	stand_bar.visible = true
	stand_label.visible = true

	if total_e <= 0.0:
		stand_bar.modulate.a = 0.45
		stand_label.modulate.a = 0.55
		stand_fill_style.bg_color = Color(0.55, 0.50, 0.58, 1.0)
	elif any_draft:
		var pulse: float = 0.5 + 0.5 * sin(anim_time * 12.0)
		stand_bar.modulate.a = 1.0
		stand_label.modulate.a = 1.0
		stand_fill_style.bg_color = Color(1.0, 0.76, 0.28, 1.0).lerp(Color(0.68, 0.88, 1.0, 1.0), pulse * 0.75)
	else:
		stand_bar.modulate.a = 1.0
		stand_label.modulate.a = 1.0
		stand_fill_style.bg_color = Color(1.0, 0.76, 0.28, 1.0)

func _on_torch_changed(new_value: float) -> void:
	torch_bar.value = new_value
	if new_value < 30.0:
		var alpha: float = lerpf(0.4, 1.0, new_value / 30.0)
		torch_bar.modulate.a = alpha
	else:
		torch_bar.modulate.a = 1.0
