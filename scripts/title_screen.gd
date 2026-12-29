extends Control

const FONT_BOLD_PATH: String = "res://font/Peaberry_Pixel_Font/Peaberry_Pixel_Font/Peaberry Regular Spacing/Peaberry-Bold.woff"
const FONT_MONO_PATH: String = "res://font/Peaberry_Pixel_Font/Peaberry_Pixel_Font/Peaberry Monospace/PeaberryMono.ttf"

class BackdropCanvas extends Control:
	var elapsed: float = 0.0
	var motes: Array[Dictionary] = []

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var rng := RandomNumberGenerator.new()
		rng.seed = 2026
		var colors: Array[Color] = [
			Color(1.0, 0.72, 0.80),
			Color(0.76, 0.64, 0.96),
			Color(1.0, 0.85, 0.45),
			Color(1.0, 0.95, 0.86)
		]
		for i in range(18):
			motes.append({
				"x": rng.randf_range(0.06, 0.94),
				"y": rng.randf_range(0.06, 0.94),
				"r": rng.randf_range(2.2, 5.2),
				"speed": rng.randf_range(0.012, 0.028),
				"phase": rng.randf_range(0.0, TAU),
				"color": colors[i % colors.size()]
			})

	func _process(delta: float) -> void:
		elapsed += delta
		for m in motes:
			m["y"] = fmod(float(m["y"]) - float(m["speed"]) * delta + 1.0, 1.0)
		queue_redraw()

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		var cx: float = w * 0.5

		# Deep cozy twilight-plum background
		draw_rect(Rect2(0, 0, w, h), Color(0.11, 0.08, 0.14, 1.0))

		# Subtle pitched dollhouse silhouette behind centerpiece
		var roof_pts := PackedVector2Array([
			Vector2(cx - 290, h * 0.30),
			Vector2(cx, h * 0.06),
			Vector2(cx + 290, h * 0.30),
			Vector2(cx + 250, h * 0.30),
			Vector2(cx + 250, h * 0.96),
			Vector2(cx - 250, h * 0.96),
			Vector2(cx - 250, h * 0.30)
		])
		draw_colored_polygon(roof_pts, Color(0.16, 0.11, 0.19, 0.85))
		draw_polyline(PackedVector2Array([
			Vector2(cx - 290, h * 0.30),
			Vector2(cx, h * 0.06),
			Vector2(cx + 290, h * 0.30)
		]), Color(0.95, 0.78, 0.55, 0.25), 3.0, true)

		# Subtle warm window panes on the sides of the dollhouse silhouette
		var win_col := Color(1.0, 0.82, 0.52, 0.07)
		draw_rect(Rect2(cx - 210, h * 0.42, 48, 60), win_col)
		draw_rect(Rect2(cx + 162, h * 0.42, 48, 60), win_col)

		# Soft flickering warm torch halo behind the Doll
		var halo_c := Vector2(cx, h * 0.48)
		var pulse: float = 1.0 + sin(elapsed * 2.8) * 0.045 + sin(elapsed * 6.3) * 0.015
		draw_circle(halo_c, 185.0 * pulse, Color(1.0, 0.72, 0.52, 0.06))
		draw_circle(halo_c, 128.0 * pulse, Color(1.0, 0.76, 0.62, 0.09))
		draw_circle(halo_c, 82.0 * pulse, Color(1.0, 0.84, 0.68, 0.13))

		# Delicate dotted bead-necklace arc divider under the title
		var bead_colors: Array[Color] = [
			Color(1.0, 0.70, 0.79, 0.92),
			Color(0.75, 0.62, 0.92, 0.92),
			Color(0.98, 0.82, 0.38, 0.92)
		]
		var num_beads: int = 15
		var arc_y: float = h * 0.265
		var arc_pts := PackedVector2Array()
		for i in range(num_beads):
			var t: float = float(i) / float(num_beads - 1)
			var bx: float = cx + (t - 0.5) * 340.0
			var by: float = arc_y + sin(t * PI) * 14.0
			arc_pts.append(Vector2(bx, by))
		draw_polyline(arc_pts, Color(0.95, 0.85, 0.72, 0.38), 1.5, true)
		for i in range(num_beads):
			var bc: Color = bead_colors[i % bead_colors.size()]
			var br: float = 5.0 if i == 7 else 3.8
			draw_circle(arc_pts[i], br + 1.5, Color(bc.r, bc.g, bc.b, 0.25))
			draw_circle(arc_pts[i], br, bc)

		# Gently drifting glowing beads & dust motes
		for m in motes:
			var mx: float = (float(m["x"]) + sin(elapsed * 0.7 + float(m["phase"])) * 0.015) * w
			var my: float = float(m["y"]) * h
			var mr: float = float(m["r"])
			var mc: Color = m["color"]
			var a: float = 0.28 + 0.22 * sin(elapsed * 2.0 + float(m["phase"]))
			draw_circle(Vector2(mx, my), mr * 2.2, Color(mc.r, mc.g, mc.b, a * 0.25))
			draw_circle(Vector2(mx, my), mr, Color(mc.r, mc.g, mc.b, a))

class MiniStars extends Control:
	var count: int = 0

	func _init(star_count: int) -> void:
		count = clampi(star_count, 0, 3)
		custom_minimum_size = Vector2(76, 24)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var spacing: float = 23.0
		var center_x: float = size.x * 0.5
		var center_y: float = size.y * 0.5
		for i in range(3):
			var cx: float = center_x + (float(i) - 1.0) * spacing
			var pts := PackedVector2Array()
			for j in range(10):
				var angle: float = -PI * 0.5 + float(j) * (PI / 5.0)
				var r: float = 8.8 if (j % 2 == 0) else 4.0
				pts.append(Vector2(cx + cos(angle) * r, center_y + sin(angle) * r))
			var earned: bool = i < count
			var fill_col: Color = Color(0.98, 0.78, 0.22) if earned else Color(0.42, 0.35, 0.44, 0.55)
			var line_col: Color = Color(0.62, 0.40, 0.10) if earned else Color(0.55, 0.48, 0.58, 0.65)
			draw_colored_polygon(pts, fill_col)
			var outline := pts.duplicate()
			outline.append(pts[0])
			draw_polyline(outline, line_col, 1.3, true)

class GableHeader extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2(0, 18)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var cx: float = size.x * 0.5
		draw_polyline(PackedVector2Array([
			Vector2(cx - 120, size.y),
			Vector2(cx, 2.0),
			Vector2(cx + 120, size.y)
		]), Color(1.0, 0.78, 0.62, 0.55), 2.5, true)
		draw_circle(Vector2(cx, 2.0), 3.5, Color(1.0, 0.85, 0.45, 0.9))

var doll_rect: TextureRect = null
var doll_base_y: float = 0.0
var bob_time: float = 0.0
var levels_overlay: ColorRect = null
var levels_scroll: ScrollContainer = null
var help_overlay: ColorRect = null
var settings_layer: CanvasLayer = null

var touch_scrolling: bool = false
var touch_scroll_dragged: bool = false
var touch_scroll_start_y: float = 0.0
var touch_scroll_last_y: float = 0.0

var font_bold: Font = null
var font_mono: Font = null

func _ready() -> void:
	font_bold = load(FONT_BOLD_PATH)
	font_mono = load(FONT_MONO_PATH)
	_build_backdrop()
	_build_centerpiece()
	_build_top_buttons()
	_build_levels_modal()
	_build_help_modal()

func _build_backdrop() -> void:
	var bg := BackdropCanvas.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

func _build_centerpiece() -> void:
	var center_vbox := VBoxContainer.new()
	center_vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	center_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	center_vbox.add_theme_constant_override("separation", 12)
	center_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center_vbox)

	var title_lbl := Label.new()
	title_lbl.text = "The Scattered Beads"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if font_bold:
		title_lbl.add_theme_font_override("font", font_bold)
	title_lbl.add_theme_font_size_override("font_size", 54)
	title_lbl.add_theme_color_override("font_color", Color(1.0, 0.95, 0.89))
	title_lbl.add_theme_color_override("font_shadow_color", Color(0.18, 0.09, 0.16, 0.85))
	title_lbl.add_theme_constant_override("shadow_offset_y", 4)
	center_vbox.add_child(title_lbl)

	var tagline := Label.new()
	tagline.text = "A tiny candle. A big dollhouse."
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if font_mono:
		tagline.add_theme_font_override("font", font_mono)
	tagline.add_theme_font_size_override("font_size", 16)
	tagline.add_theme_color_override("font_color", Color(0.95, 0.80, 0.85, 0.88))
	center_vbox.add_child(tagline)

	var spacer_top := Control.new()
	spacer_top.custom_minimum_size = Vector2(0, 20)
	spacer_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_vbox.add_child(spacer_top)

	# Pixel-art Doll gently bobbing in the torch halo
	var doll_holder := Control.new()
	doll_holder.custom_minimum_size = Vector2(112, 136)
	doll_holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	doll_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_vbox.add_child(doll_holder)

	doll_rect = TextureRect.new()
	doll_rect.texture = load("res://sprites/doll.png")
	doll_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	doll_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	doll_rect.size = Vector2(112, 128)
	doll_rect.position = Vector2(0, 4)
	doll_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	doll_base_y = 4.0
	doll_holder.add_child(doll_rect)

	var spacer_mid := Control.new()
	spacer_mid.custom_minimum_size = Vector2(0, 14)
	spacer_mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_vbox.add_child(spacer_mid)

	# Primary Play / Continue button
	var play_btn := Button.new()
	play_btn.text = "Continue" if GameState.unlocked_level > 1 else "Play"
	play_btn.custom_minimum_size = Vector2(240, 56)
	play_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	play_btn.focus_mode = Control.FOCUS_NONE
	if font_bold:
		play_btn.add_theme_font_override("font", font_bold)
	play_btn.add_theme_font_size_override("font_size", 26)
	play_btn.add_theme_color_override("font_color", Color(0.22, 0.12, 0.18))
	var play_normal := StyleBoxFlat.new()
	play_normal.bg_color = Color(1.0, 0.76, 0.82)
	play_normal.border_color = Color(1.0, 0.90, 0.62)
	play_normal.set_border_width_all(3)
	play_normal.set_corner_radius_all(28)
	play_normal.shadow_color = Color(1.0, 0.68, 0.76, 0.30)
	play_normal.shadow_size = 10
	var play_hover := play_normal.duplicate()
	play_hover.bg_color = Color(1.0, 0.84, 0.88)
	var play_press := play_normal.duplicate()
	play_press.bg_color = Color(0.95, 0.66, 0.74)
	play_btn.add_theme_stylebox_override("normal", play_normal)
	play_btn.add_theme_stylebox_override("hover", play_hover)
	play_btn.add_theme_stylebox_override("pressed", play_press)
	play_btn.pressed.connect(func(): GameState.load_level(GameState.unlocked_level))
	center_vbox.add_child(play_btn)

	# Secondary Levels button
	var levels_btn := Button.new()
	levels_btn.text = "Levels"
	levels_btn.custom_minimum_size = Vector2(240, 46)
	levels_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	levels_btn.focus_mode = Control.FOCUS_NONE
	if font_mono:
		levels_btn.add_theme_font_override("font", font_mono)
	levels_btn.add_theme_font_size_override("font_size", 20)
	levels_btn.add_theme_color_override("font_color", Color(1.0, 0.92, 0.90))
	var lvl_normal := StyleBoxFlat.new()
	lvl_normal.bg_color = Color(0.20, 0.14, 0.23, 0.90)
	lvl_normal.border_color = Color(1.0, 0.75, 0.82, 0.72)
	lvl_normal.set_border_width_all(2)
	lvl_normal.set_corner_radius_all(23)
	var lvl_hover := lvl_normal.duplicate()
	lvl_hover.bg_color = Color(0.28, 0.20, 0.32, 0.95)
	levels_btn.add_theme_stylebox_override("normal", lvl_normal)
	levels_btn.add_theme_stylebox_override("hover", lvl_hover)
	levels_btn.add_theme_stylebox_override("pressed", lvl_hover)
	levels_btn.pressed.connect(_open_levels)
	center_vbox.add_child(levels_btn)

func _build_top_buttons() -> void:
	var icon_script: Script = load("res://scripts/ui_icon.gd")

	# How to Play (?) button
	var help_btn := Button.new()
	help_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	help_btn.offset_left = -156
	help_btn.offset_top = 18
	help_btn.offset_right = -92
	help_btn.offset_bottom = 82
	help_btn.focus_mode = Control.FOCUS_NONE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.18, 0.13, 0.20, 0.85)
	style.border_color = Color(1.0, 0.75, 0.82, 0.75)
	style.set_border_width_all(2)
	style.set_corner_radius_all(16)
	help_btn.add_theme_stylebox_override("normal", style)
	help_btn.add_theme_stylebox_override("hover", style)
	help_btn.add_theme_stylebox_override("pressed", style)
	help_btn.pressed.connect(_open_help)
	add_child(help_btn)

	if icon_script:
		var help_icon: Control = icon_script.new()
		help_icon.set_anchors_preset(Control.PRESET_FULL_RECT)
		help_icon.set_icon("help", Color(1.0, 0.88, 0.92))
		help_btn.add_child(help_icon)

	# Settings gear button (reuses settings_menu.gd in title-screen mode)
	var settings_script: Script = load("res://scripts/settings_menu.gd")
	if settings_script:
		settings_layer = settings_script.new()
		settings_layer.on_title_screen = true
		add_child(settings_layer)

func _make_modal_card(title_text: String, width: float, show_gable: bool) -> Dictionary:
	var overlay := ColorRect.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.05, 0.03, 0.07, 0.76)
	overlay.visible = false
	add_child(overlay)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(width, 0)
	panel.offset_left = -width * 0.5
	panel.offset_right = width * 0.5
	panel.offset_top = -225
	panel.offset_bottom = 225
	var card_style := StyleBoxFlat.new()
	card_style.bg_color = Color(0.15, 0.10, 0.18, 0.97)
	card_style.border_color = Color(1.0, 0.78, 0.84, 0.9)
	card_style.set_border_width_all(3)
	card_style.set_corner_radius_all(20)
	card_style.set_content_margin_all(24)
	panel.add_theme_stylebox_override("panel", card_style)
	overlay.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	if show_gable:
		vbox.add_child(GableHeader.new())

	var header := HBoxContainer.new()
	header.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(header)

	var pad := Control.new()
	pad.custom_minimum_size = Vector2(36, 0)
	header.add_child(pad)

	var title := Label.new()
	title.text = title_text
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if font_bold:
		title.add_theme_font_override("font", font_bold)
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.88))
	header.add_child(title)

	var close_btn := Button.new()
	close_btn.custom_minimum_size = Vector2(36, 36)
	close_btn.focus_mode = Control.FOCUS_NONE
	var cstyle := StyleBoxFlat.new()
	cstyle.bg_color = Color(0.24, 0.16, 0.27, 0.9)
	cstyle.border_color = Color(1.0, 0.75, 0.82, 0.65)
	cstyle.set_border_width_all(2)
	cstyle.set_corner_radius_all(10)
	close_btn.add_theme_stylebox_override("normal", cstyle)
	close_btn.add_theme_stylebox_override("hover", cstyle)
	close_btn.add_theme_stylebox_override("pressed", cstyle)
	var icon_script: Script = load("res://scripts/ui_icon.gd")
	if icon_script:
		var x_icon: Control = icon_script.new()
		x_icon.set_anchors_preset(Control.PRESET_FULL_RECT)
		x_icon.set_icon("close", Color(1.0, 0.85, 0.88))
		close_btn.add_child(x_icon)
	close_btn.pressed.connect(func(): overlay.visible = false)
	header.add_child(close_btn)

	return {"overlay": overlay, "vbox": vbox}

func _build_levels_modal() -> void:
	var modal: Dictionary = _make_modal_card("Dollhouse Map", 540.0, true)
	levels_overlay = modal["overlay"]
	var outer_vbox: VBoxContainer = modal["vbox"]

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0.0, 340.0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.scroll_deadzone = 14
	scroll.follow_focus = false
	outer_vbox.add_child(scroll)
	levels_scroll = scroll

	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 10)
	scroll.add_child(vbox)

	var icon_script: Script = load("res://scripts/ui_icon.gd")
	for level_def in GameState.LEVELS:
		var lid: int = int(level_def["id"])
		var lname: String = str(level_def["name"])
		var lsub: String = str(level_def.get("subtitle", ""))
		var is_unlocked: bool = lid <= GameState.unlocked_level
		var stars: int = GameState.get_level_stars(lid)

		var card_btn := Button.new()
		card_btn.custom_minimum_size = Vector2(0, 74)
		card_btn.focus_mode = Control.FOCUS_NONE
		card_btn.mouse_filter = Control.MOUSE_FILTER_PASS
		card_btn.disabled = not is_unlocked
		card_btn.modulate.a = 1.0 if is_unlocked else 0.55

		var cst := StyleBoxFlat.new()
		cst.bg_color = Color(0.24, 0.17, 0.27, 0.96) if is_unlocked else Color(0.18, 0.14, 0.20, 0.72)
		cst.border_color = Color(0.98, 0.80, 0.54, 0.85) if is_unlocked else Color(0.45, 0.38, 0.48, 0.5)
		cst.set_border_width_all(2)
		cst.set_corner_radius_all(14)
		var cst_hover := cst.duplicate()
		cst_hover.bg_color = Color(0.32, 0.22, 0.35, 0.98)
		card_btn.add_theme_stylebox_override("normal", cst)
		card_btn.add_theme_stylebox_override("hover", cst_hover)
		card_btn.add_theme_stylebox_override("pressed", cst_hover)
		card_btn.add_theme_stylebox_override("disabled", cst)

		var row := HBoxContainer.new()
		row.set_anchors_preset(Control.PRESET_FULL_RECT)
		row.offset_left = 18
		row.offset_right = -18
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 14)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card_btn.add_child(row)

		var floor_badge := PanelContainer.new()
		floor_badge.custom_minimum_size = Vector2(74, 40)
		floor_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		floor_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var bstyle := StyleBoxFlat.new()
		bstyle.bg_color = Color(1.0, 0.76, 0.82, 0.20) if is_unlocked else Color(0.5, 0.45, 0.52, 0.15)
		bstyle.border_color = Color(1.0, 0.78, 0.84, 0.6) if is_unlocked else Color(0.5, 0.45, 0.52, 0.4)
		bstyle.set_border_width_all(1)
		bstyle.set_corner_radius_all(8)
		floor_badge.add_theme_stylebox_override("panel", bstyle)
		row.add_child(floor_badge)

		var f_lbl := Label.new()
		f_lbl.text = "Floor %d" % lid
		f_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		f_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		if font_mono:
			f_lbl.add_theme_font_override("font", font_mono)
		f_lbl.add_theme_font_size_override("font_size", 13)
		f_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.90))
		f_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		floor_badge.add_child(f_lbl)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.alignment = BoxContainer.ALIGNMENT_CENTER
		info.add_theme_constant_override("separation", 2)
		info.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(info)

		var name_lbl := Label.new()
		name_lbl.text = lname
		if font_bold:
			name_lbl.add_theme_font_override("font", font_bold)
		name_lbl.add_theme_font_size_override("font_size", 20)
		name_lbl.add_theme_color_override("font_color", Color(1.0, 0.95, 0.89))
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info.add_child(name_lbl)

		var sub_lbl := Label.new()
		sub_lbl.text = lsub
		if font_mono:
			sub_lbl.add_theme_font_override("font", font_mono)
		sub_lbl.add_theme_font_size_override("font_size", 13)
		sub_lbl.add_theme_color_override("font_color", Color(0.86, 0.78, 0.88, 0.85))
		sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info.add_child(sub_lbl)

		if is_unlocked:
			var ms := MiniStars.new(stars)
			ms.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(ms)
		else:
			var lock_box := HBoxContainer.new()
			lock_box.alignment = BoxContainer.ALIGNMENT_CENTER
			lock_box.add_theme_constant_override("separation", 6)
			lock_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(lock_box)
			if icon_script:
				var li: Control = icon_script.new()
				li.custom_minimum_size = Vector2(24, 24)
				li.set_icon("lock", Color(0.82, 0.76, 0.84))
				lock_box.add_child(li)
			var lk_lbl := Label.new()
			lk_lbl.text = "Locked"
			if font_mono:
				lk_lbl.add_theme_font_override("font", font_mono)
			lk_lbl.add_theme_font_size_override("font_size", 13)
			lk_lbl.add_theme_color_override("font_color", Color(0.82, 0.76, 0.84))
			lk_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			lock_box.add_child(lk_lbl)

		card_btn.pressed.connect(func():
			if not touch_scroll_dragged:
				GameState.load_level(lid)
		)
		vbox.add_child(card_btn)

func _build_help_modal() -> void:
	var modal: Dictionary = _make_modal_card("How to Play", 460.0, false)
	help_overlay = modal["overlay"]
	var vbox: VBoxContainer = modal["vbox"]

	var lines: Array[String] = [
		"Move Doll:  WASD / Arrows / Joystick",
		"Switch Mode:  X  or  Mode Button",
		"Human Mode:  Tap & drag lit furniture",
		"Hints:  H  or  Lightbulb icon"
	]
	for line in lines:
		var lbl := Label.new()
		lbl.text = line
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if font_mono:
			lbl.add_theme_font_override("font", font_mono)
		lbl.add_theme_font_size_override("font_size", 16)
		lbl.add_theme_color_override("font_color", Color(0.98, 0.92, 0.90))
		vbox.add_child(lbl)

	var tip := Label.new()
	tip.text = "Find all scattered beads before your candle fades!"
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if font_mono:
		tip.add_theme_font_override("font", font_mono)
	tip.add_theme_font_size_override("font_size", 14)
	tip.add_theme_color_override("font_color", Color(1.0, 0.80, 0.62))
	vbox.add_child(tip)

func _open_levels() -> void:
	if help_overlay:
		help_overlay.visible = false
	if levels_overlay:
		levels_overlay.visible = true

func _open_help() -> void:
	if levels_overlay:
		levels_overlay.visible = false
	if help_overlay:
		help_overlay.visible = true

func _reset_touch_scroll() -> void:
	touch_scrolling = false
	touch_scroll_dragged = false

func _input(event: InputEvent) -> void:
	if not (levels_overlay and levels_overlay.visible and levels_scroll):
		return
	if event is InputEventScreenTouch:
		if event.pressed and levels_scroll.get_global_rect().has_point(event.position):
			touch_scrolling = true
			touch_scroll_dragged = false
			touch_scroll_start_y = event.position.y
			touch_scroll_last_y = event.position.y
		elif not event.pressed and touch_scrolling:
			call_deferred("_reset_touch_scroll")
	elif event is InputEventScreenDrag and touch_scrolling:
		var dy: float = event.position.y - touch_scroll_last_y
		touch_scroll_last_y = event.position.y
		levels_scroll.scroll_vertical = maxi(0, levels_scroll.scroll_vertical - int(round(dy)))
		if absf(event.position.y - touch_scroll_start_y) > 14.0:
			touch_scroll_dragged = true

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if levels_overlay and levels_overlay.visible:
			levels_overlay.visible = false
		elif help_overlay and help_overlay.visible:
			help_overlay.visible = false

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if levels_overlay and levels_overlay.visible:
			levels_overlay.visible = false
		elif help_overlay and help_overlay.visible:
			help_overlay.visible = false

func _process(delta: float) -> void:
	bob_time += delta
	if doll_rect:
		doll_rect.position.y = doll_base_y + sin(bob_time * 2.2) * 5.0
