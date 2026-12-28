extends Control

var icon_type: String = "gear"
var icon_color: Color = Color(1.0, 0.88, 0.92)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()

func set_icon(new_type: String, new_color: Color) -> void:
	icon_type = new_type
	icon_color = new_color
	queue_redraw()

func _draw() -> void:
	var c: Vector2 = size * 0.5
	if icon_type == "gear":
		_draw_gear(c)
	elif icon_type == "bulb":
		_draw_bulb(c)
	elif icon_type == "help":
		_draw_help(c)
	elif icon_type == "lock":
		_draw_lock(c)
	elif icon_type == "close":
		_draw_close(c)

func _draw_gear(c: Vector2) -> void:
	var tooth_inner: float = 9.0
	var tooth_outer: float = 13.8
	var tooth_width: float = 4.6
	for i in range(8):
		var angle: float = float(i) * (TAU / 8.0)
		var dir: Vector2 = Vector2(cos(angle), sin(angle))
		draw_line(c + dir * tooth_inner, c + dir * tooth_outer, icon_color, tooth_width, true)
	draw_arc(c, 8.6, 0.0, TAU, 24, icon_color, 3.6, true)
	draw_arc(c, 4.0, 0.0, TAU, 16, icon_color, 1.8, true)

func _draw_bulb(c: Vector2) -> void:
	var bulb_c: Vector2 = c + Vector2(0.0, -1.5)
	var bulb_r: float = 7.5
	# Soft radiating light rays
	var ray_angles: Array[float] = [-PI * 0.5, -PI * 0.78, -PI * 0.22, -PI * 1.05, PI * 0.05]
	for a in ray_angles:
		var dir: Vector2 = Vector2(cos(a), sin(a))
		draw_line(bulb_c + dir * 10.8, bulb_c + dir * 14.0, icon_color, 2.0, true)
	# Bulb body
	draw_arc(bulb_c, bulb_r, 0.0, TAU, 24, icon_color, 2.3, true)
	# Warm filament dot inside
	draw_circle(bulb_c, 2.1, Color(icon_color.r, icon_color.g, icon_color.b, 0.85))
	# Neck / screw base
	draw_line(bulb_c + Vector2(-4.0, 7.2), bulb_c + Vector2(4.0, 7.2), icon_color, 2.2, true)
	draw_line(bulb_c + Vector2(-3.2, 10.4), bulb_c + Vector2(3.2, 10.4), icon_color, 2.2, true)
	draw_line(bulb_c + Vector2(-1.8, 13.0), bulb_c + Vector2(1.8, 13.0), icon_color, 2.0, true)

func _draw_help(c: Vector2) -> void:
	draw_arc(c + Vector2(0.0, -3.8), 5.2, -PI * 0.95, PI * 0.35, 20, icon_color, 2.6, true)
	draw_line(c + Vector2(2.3, 0.8), c + Vector2(0.0, 4.2), icon_color, 2.6, true)
	draw_circle(c + Vector2(0.0, 9.2), 1.9, icon_color)

func _draw_lock(c: Vector2) -> void:
	draw_arc(c + Vector2(0.0, -2.5), 4.8, PI, TAU, 16, icon_color, 2.4, true)
	draw_rect(Rect2(c.x - 7.0, c.y - 2.0, 14.0, 11.0), icon_color, true)
	draw_circle(c + Vector2(0.0, 2.8), 1.7, Color(0.18, 0.13, 0.20, 1.0))

func _draw_close(c: Vector2) -> void:
	var d: float = 6.5
	draw_line(c + Vector2(-d, -d), c + Vector2(d, d), icon_color, 2.8, true)
	draw_line(c + Vector2(d, -d), c + Vector2(-d, d), icon_color, 2.8, true)
