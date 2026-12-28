extends Control

var earned_stars: int = 3
var star_scales: Array[float] = [0.0, 0.0, 0.0]

func _draw() -> void:
	var spacing := 76.0
	var center_y := size.y * 0.5
	var center_x := size.x * 0.5
	var outer_r := 28.0
	var inner_r := 12.5

	for i in range(3):
		var s := star_scales[i]
		if s <= 0.01:
			continue
		var cx := center_x + (float(i) - 1.0) * spacing
		var pts := _make_star_points(Vector2(cx, center_y), outer_r * s, inner_r * s)
		var is_earned := i < earned_stars
		var fill_col := Color(0.98, 0.78, 0.22) if is_earned else Color(0.82, 0.76, 0.70, 0.55)
		var line_col := Color(0.65, 0.42, 0.10) if is_earned else Color(0.55, 0.45, 0.38, 0.6)
		draw_colored_polygon(pts, fill_col)
		var outline := pts.duplicate()
		outline.append(pts[0])
		draw_polyline(outline, line_col, 2.5, true)

func _make_star_points(center: Vector2, outer_r: float, inner_r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(10):
		var angle := -PI * 0.5 + float(i) * (PI / 5.0)
		var r := outer_r if (i % 2 == 0) else inner_r
		pts.append(center + Vector2(cos(angle), sin(angle)) * r)
	return pts

func animate_stars(count: int) -> void:
	earned_stars = clampi(count, 0, 3)
	star_scales = [0.0, 0.0, 0.0]
	queue_redraw()
	for i in range(3):
		var tw := create_tween()
		tw.tween_interval(0.14 * float(i))
		tw.tween_method(
			func(val: float):
				star_scales[i] = val
				queue_redraw(),
			0.0, 1.0, 0.32
		).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
