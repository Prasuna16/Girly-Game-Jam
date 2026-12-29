extends Node2D

@export var hearing_radius: float = 165.0
@export var noise_threshold: float = 75.0
@export var awake_duration: float = 4.0
@export var awake_drain_multiplier: float = 2.6

class PawShadow extends Node2D:
	var owner_cat: Node = null

	func _ready() -> void:
		z_index = 40
		light_mask = 0
		var mat := CanvasItemMaterial.new()
		mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		material = mat

	func _draw() -> void:
		if not is_instance_valid(owner_cat):
			return
		var st: String = owner_cat.state
		if st != "telegraph" and st != "swiping":
			return
		var prog: float = owner_cat.telegraph_progress
		var t: float = owner_cat.anim_time
		var alpha: float = lerpf(0.18, 0.58, prog) if st == "telegraph" else 0.55
		var s: float = lerpf(1.45, 0.92, prog) if st == "telegraph" else 0.92
		var col := Color(0.05, 0.02, 0.09, alpha)

		# Looming dark plum-black paw silhouette (main pad + 4 toe ovals)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(s, s))
		draw_circle(Vector2(0.0, 2.0), 14.0, col)
		draw_circle(Vector2(-13.0, -7.0), 6.2, col)
		draw_circle(Vector2(-5.0, -14.0), 6.5, col)
		draw_circle(Vector2(5.0, -14.0), 6.5, col)
		draw_circle(Vector2(13.0, -7.0), 6.2, col)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		# Subtle pulsing warm-amber warning ring during telegraph
		if st == "telegraph":
			var pulse: float = 1.0 + sin(t * 16.0) * 0.08
			var ring_r: float = lerpf(28.0, 17.0, prog) * pulse
			var ring_a: float = lerpf(0.45, 0.95, prog)
			draw_arc(Vector2.ZERO, ring_r, 0.0, TAU, 32, Color(1.0, 0.72, 0.28, ring_a), 2.0, true)
			draw_arc(Vector2.ZERO, ring_r + 1.5, -PI * 0.5, -PI * 0.5 + TAU * prog, 32, Color(1.0, 0.38, 0.32, ring_a), 2.2, true)


class HeadAlertOverlay extends Node2D:
	var owner_cat: Node = null

	func _draw() -> void:
		if not is_instance_valid(owner_cat):
			return
		var st: String = owner_cat.state
		var t: float = owner_cat.anim_time
		if st == "telegraph":
			var bob: float = absf(sin(t * 16.0)) * 5.0
			var col := Color(1.0, 0.42, 0.32, 0.95)
			draw_line(Vector2(0.0, -22.0 - bob), Vector2(0.0, -42.0 - bob), col, 4.4, true)
			draw_circle(Vector2(0.0, -13.0 - bob), 3.4, col)
		elif st == "watching" and owner_cat.disturbance > 0.22:
			var prog: float = owner_cat.disturbance
			var bob2: float = sin(t * 8.0) * 2.5
			var qcol := Color(1.0, 0.82, 0.36, clampf(prog, 0.35, 0.95))
			draw_arc(Vector2(0.0, -27.0 + bob2), 16.0, -PI * 0.5, -PI * 0.5 + TAU * prog, 28, qcol, 3.2, true)


var disturbance: float = 0.0
var is_awake: bool = false
var state: String = "watching" # "watching", "telegraph", "swiping", "cooldown"
var anim_time: float = 0.0
var last_noise_time: float = -10.0
var telegraph_timer: float = 0.0
var telegraph_progress: float = 0.0
var quiet_timer: float = 0.0
var cooldown_timer: float = 0.0
var current_peek: float = 72.0

var target_world_pos: Vector2 = Vector2.ZERO
var target_furniture: Node = null
var batted_furniture: CharacterBody2D = null
var bat_velocity: Vector2 = Vector2.ZERO
var bat_timer: float = 0.0

var hinted_stir: bool = false
var hinted_freeze: bool = false
var hinted_swipe: bool = false

var cat_layer: CanvasLayer = null
var head_pivot: Node2D = null
var head_sprite: Sprite2D = null
var head_alert: HeadAlertOverlay = null
var paw_sprite: Sprite2D = null
var paw_shadow_sprite: Sprite2D = null
var paw_world_shadow: PawShadow = null
var swipe_tween: Tween = null

const HEAD_SCALE: Vector2 = Vector2(0.98, 0.98)
const PAW_SCALE: Vector2 = Vector2(1.08, 1.08)
const HEAD_FULL_HEIGHT: float = 109.0
const CALM_PEEK: float = 72.0
const STIR_PEEK: float = 100.0
const TELEGRAPH_PEEK: float = 109.0
const TELEGRAPH_DURATION: float = 1.15
const FREEZE_CANCEL_TIME: float = 0.45
const COOLDOWN_DURATION: float = 1.6
const SWIPE_WORLD_RADIUS: float = 44.0
const TORCH_PENALTY: float = 12.0

func _ready() -> void:
	add_to_group("sleeping_cats")
	GameState.furniture_noise.connect(_on_furniture_noise)
	z_index = 5

	# World-space looming paw shadow
	paw_world_shadow = PawShadow.new()
	paw_world_shadow.owner_cat = self
	paw_world_shadow.visible = false
	add_child(paw_world_shadow)

	# Screen-space giant cat layer (below MobileControls=20, HintSystem=25, EndScreenUI=28, SettingsMenu=30)
	cat_layer = CanvasLayer.new()
	cat_layer.layer = 14
	add_child(cat_layer)

	head_pivot = Node2D.new()
	cat_layer.add_child(head_pivot)

	head_sprite = Sprite2D.new()
	if ResourceLoader.exists("res://sprites/giant_cat_head.png"):
		head_sprite.texture = load("res://sprites/giant_cat_head.png")
	head_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	head_sprite.centered = false
	head_sprite.scale = HEAD_SCALE
	head_sprite.modulate = Color(0.92, 0.88, 0.96, 1.0)
	if head_sprite.texture:
		var hs: Vector2 = head_sprite.texture.get_size()
		head_sprite.offset = Vector2(-hs.x * 0.5, -hs.y)
	head_pivot.add_child(head_sprite)

	head_alert = HeadAlertOverlay.new()
	head_alert.owner_cat = self
	head_alert.position = Vector2(0.0, -HEAD_FULL_HEIGHT)
	head_pivot.add_child(head_alert)

	paw_shadow_sprite = Sprite2D.new()
	if ResourceLoader.exists("res://sprites/giant_cat_paw.png"):
		paw_shadow_sprite.texture = load("res://sprites/giant_cat_paw.png")
	paw_shadow_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	paw_shadow_sprite.flip_v = true
	paw_shadow_sprite.centered = false
	paw_shadow_sprite.scale = PAW_SCALE
	paw_shadow_sprite.modulate = Color(0.04, 0.02, 0.08, 0.35)
	if paw_shadow_sprite.texture:
		var pss: Vector2 = paw_shadow_sprite.texture.get_size()
		paw_shadow_sprite.offset = Vector2(-pss.x * 0.5, 0.0)
	paw_shadow_sprite.visible = false
	cat_layer.add_child(paw_shadow_sprite)

	paw_sprite = Sprite2D.new()
	if ResourceLoader.exists("res://sprites/giant_cat_paw.png"):
		paw_sprite.texture = load("res://sprites/giant_cat_paw.png")
	paw_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	paw_sprite.flip_v = true
	paw_sprite.centered = false
	paw_sprite.scale = PAW_SCALE
	paw_sprite.modulate = Color(0.94, 0.90, 0.97, 1.0)
	if paw_sprite.texture:
		var ps: Vector2 = paw_sprite.texture.get_size()
		paw_sprite.offset = Vector2(-ps.x * 0.5, 0.0)
	# Seamless furry arm extension so paw never detaches from screen edge on high swipes
	var arm_ext := Polygon2D.new()
	arm_ext.polygon = PackedVector2Array([
		Vector2(-38.0, 260.0), Vector2(38.0, 260.0),
		Vector2(44.0, 720.0), Vector2(-44.0, 720.0)
	])
	arm_ext.color = Color(0.13, 0.12, 0.16, 1.0)
	arm_ext.show_behind_parent = true
	paw_sprite.add_child(arm_ext)
	paw_sprite.visible = false
	cat_layer.add_child(paw_sprite)

func _on_furniture_noise(world_pos: Vector2, speed: float) -> void:
	if state == "swiping" or state == "cooldown":
		return
	if speed <= noise_threshold:
		return

	last_noise_time = anim_time
	target_world_pos = world_pos
	if GameState.active_drag_object and is_instance_valid(GameState.active_drag_object):
		target_furniture = GameState.active_drag_object

	if state == "watching":
		var dt: float = maxf(get_process_delta_time(), 0.008)
		var excess: float = clampf((speed - noise_threshold) / 120.0, 0.35, 1.6)
		disturbance = minf(1.0, disturbance + excess * 1.75 * dt)
		if disturbance > 0.35 and not hinted_stir:
			hinted_stir = true
			GameState.request_bubble.emit("Shhh! The giant cat spotted movement—drag slowly!", "cat_stir")
		if disturbance >= 1.0:
			state = "telegraph"
			is_awake = true
			telegraph_timer = TELEGRAPH_DURATION
			telegraph_progress = 0.0
			quiet_timer = 0.0
			if paw_world_shadow:
				paw_world_shadow.global_position = target_world_pos
				paw_world_shadow.visible = true
	elif state == "telegraph":
		quiet_timer = 0.0

func _is_overlay_active() -> bool:
	if get_tree().paused:
		return true
	var end_ui: Node = get_tree().root.find_child("EndScreenUI", true, false)
	if end_ui and "current_overlay" in end_ui and end_ui.current_overlay != null and is_instance_valid(end_ui.current_overlay):
		return true
	return false

func _physics_process(delta: float) -> void:
	if bat_timer > 0.0 and is_instance_valid(batted_furniture):
		batted_furniture.move_and_collide(bat_velocity * delta)
		bat_velocity = bat_velocity.lerp(Vector2.ZERO, minf(1.0, delta * 7.5))
		bat_timer -= delta
		if bat_timer <= 0.0:
			batted_furniture = null
			bat_velocity = Vector2.ZERO

func _process(delta: float) -> void:
	anim_time += delta
	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	var head_x: float = vp_size.x * 0.68

	# Fade gently when paused or EndScreen is open
	var target_alpha: float = 0.25 if _is_overlay_active() else 1.0
	if head_pivot:
		head_pivot.modulate.a = lerpf(head_pivot.modulate.a, target_alpha, minf(1.0, delta * 10.0))
	if paw_sprite:
		paw_sprite.modulate.a = target_alpha
	if paw_shadow_sprite:
		paw_shadow_sprite.modulate.a = 0.35 * target_alpha

	# State machine updates
	if state == "watching":
		is_awake = false
		if disturbance > 0.0 and (anim_time - last_noise_time) > 0.35:
			disturbance = maxf(0.0, disturbance - 0.16 * delta)
		if paw_world_shadow:
			paw_world_shadow.visible = false
	elif state == "telegraph":
		is_awake = true
		quiet_timer += delta
		if is_instance_valid(target_furniture):
			target_world_pos = target_furniture.global_position
		if paw_world_shadow:
			paw_world_shadow.visible = true
			paw_world_shadow.global_position = paw_world_shadow.global_position.lerp(target_world_pos, minf(1.0, delta * 16.0))
			paw_world_shadow.queue_redraw()
		if quiet_timer >= FREEZE_CANCEL_TIME:
			# Freeze succeeded!
			state = "watching"
			is_awake = false
			disturbance = 0.2
			telegraph_progress = 0.0
			if paw_world_shadow:
				paw_world_shadow.visible = false
			if not hinted_freeze:
				hinted_freeze = true
				GameState.request_bubble.emit("Phew! Freezing worked—the cat lost interest!", "cat_freeze")
		else:
			telegraph_timer -= delta
			telegraph_progress = clampf(1.0 - telegraph_timer / TELEGRAPH_DURATION, 0.0, 1.0)
			if telegraph_timer <= 0.0:
				_start_swipe()
	elif state == "swiping":
		is_awake = true
		if paw_world_shadow:
			paw_world_shadow.queue_redraw()
		if paw_shadow_sprite and paw_sprite:
			paw_shadow_sprite.position = paw_sprite.position + Vector2(10.0, 10.0)
			paw_shadow_sprite.rotation = paw_sprite.rotation
			paw_shadow_sprite.visible = paw_sprite.visible
	elif state == "cooldown":
		is_awake = false
		cooldown_timer -= delta
		if paw_world_shadow:
			paw_world_shadow.visible = false
		if cooldown_timer <= 0.0:
			state = "watching"
			disturbance = 0.0

	# Update giant cat head position, bob, quiver, and tilt
	if head_pivot:
		var target_peek: float = CALM_PEEK
		if state == "telegraph" or state == "swiping":
			target_peek = TELEGRAPH_PEEK
		elif state == "watching":
			target_peek = lerpf(CALM_PEEK, STIR_PEEK, disturbance)
		elif state == "cooldown":
			target_peek = CALM_PEEK - 12.0

		current_peek = lerpf(current_peek, target_peek, minf(1.0, delta * 8.0))
		var bob: float = sin(anim_time * 2.0) * 3.0
		var quiver_x: float = 0.0
		if state == "telegraph" or (state == "watching" and disturbance > 0.65):
			quiver_x = sin(anim_time * 42.0) * (1.8 if state == "telegraph" else 1.0)

		head_pivot.position = Vector2(head_x + quiver_x, vp_size.y + maxf(0.0, HEAD_FULL_HEIGHT - current_peek) + maxf(0.0, bob))

		# Subtle head tilt tracking active furniture or Doll
		var look_world: Vector2 = target_world_pos
		if state == "watching" and disturbance < 0.15:
			var doll: Node2D = get_tree().root.find_child("Doll", true, false)
			if doll and is_instance_valid(doll):
				look_world = doll.global_position
		var look_screen: Vector2 = get_viewport().get_canvas_transform() * look_world
		var tilt_target: float = clampf((look_screen.x - head_x) / 600.0, -1.0, 1.0) * 0.08
		head_pivot.rotation = lerpf(head_pivot.rotation, tilt_target, minf(1.0, delta * 6.0))

		if head_alert:
			head_alert.queue_redraw()

func _start_swipe() -> void:
	state = "swiping"
	telegraph_progress = 1.0

	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	var head_x: float = vp_size.x * 0.68
	var origin := Vector2(head_x - 80.0, vp_size.y + 60.0)
	var target_screen: Vector2 = get_viewport().get_canvas_transform() * target_world_pos
	target_screen.x = clampf(target_screen.x, 80.0, vp_size.x - 80.0)
	target_screen.y = clampf(target_screen.y, 70.0, vp_size.y - 70.0)

	var dir_vec: Vector2 = target_screen - origin
	var aim_angle: float = atan2(dir_vec.x, -dir_vec.y)

	if paw_sprite:
		paw_sprite.visible = true
		paw_sprite.position = origin
		paw_sprite.rotation = aim_angle
	if paw_shadow_sprite:
		paw_shadow_sprite.visible = true
		paw_shadow_sprite.position = origin + Vector2(10.0, 10.0)
		paw_shadow_sprite.rotation = aim_angle

	if swipe_tween:
		swipe_tween.kill()
	swipe_tween = create_tween()
	swipe_tween.tween_property(paw_sprite, "position", target_screen, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	swipe_tween.tween_callback(_on_paw_impact)
	swipe_tween.tween_interval(0.16)
	swipe_tween.tween_property(paw_sprite, "position", origin + Vector2(0.0, 20.0), 0.36).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	swipe_tween.tween_callback(_on_swipe_finished)

func _on_paw_impact() -> void:
	# 1. Force-stop active furniture drag
	if GameState.active_drag_object and is_instance_valid(GameState.active_drag_object):
		if GameState.active_drag_object.has_method("_stop_drag"):
			GameState.active_drag_object._stop_drag()

	# 2. Physically bat the targeted furniture across the room (collision-safe)
	if is_instance_valid(target_furniture) and target_furniture is CharacterBody2D:
		var push_dir: Vector2 = (target_world_pos - Vector2(0.0, 120.0)).normalized()
		if push_dir.length_squared() < 0.01:
			push_dir = Vector2.LEFT
		else:
			var side_sign: float = -1.0 if fmod(anim_time, 2.0) < 1.0 else 1.0
			var perp := Vector2(-push_dir.y, push_dir.x) * side_sign
			push_dir = (push_dir * 0.45 + perp * 0.85).normalized()
		batted_furniture = target_furniture as CharacterBody2D
		bat_velocity = push_dir * 210.0
		bat_timer = 0.30

	# 3. Screen shake + startled swipe sound
	var main_node: Node = get_tree().root.find_child("Main", true, false)
	if main_node and "shake_strength" in main_node and GameState.screen_shake_enabled:
		main_node.shake_strength = 8.0
	if ResourceLoader.exists("res://audio/rattling-locked-door.mp3"):
		GameState.play_sfx("res://audio/rattling-locked-door.mp3", -6.0, 1.45, 0.3, 0.15)

	# 4. Torch penalty if Doll is close to the swipe
	var hit_doll: bool = false
	var doll: CharacterBody2D = get_tree().root.find_child("Doll", true, false)
	if doll and is_instance_valid(doll):
		if doll.global_position.distance_to(target_world_pos) <= SWIPE_WORLD_RADIUS:
			hit_doll = true
			if "torch_life" in doll and not doll.won and not doll.failed:
				doll.torch_life = maxf(0.0, doll.torch_life - TORCH_PENALTY)
				doll.torch_changed.emit(doll.torch_life)
			var knock: Vector2 = (doll.global_position - target_world_pos).normalized()
			if knock == Vector2.ZERO:
				knock = Vector2.DOWN
			doll.move_and_collide(knock * 14.0)

	if not hinted_swipe:
		hinted_swipe = true
	if hit_doll:
		GameState.request_bubble.emit("Whoa! The cat swatted my candle! Freeze when you see its shadow!", "cat_swipe")
	else:
		GameState.request_bubble.emit("Whoa! The cat batted the furniture! Freeze when you see its shadow!", "cat_swipe")

func _on_swipe_finished() -> void:
	if paw_sprite:
		paw_sprite.visible = false
	if paw_shadow_sprite:
		paw_shadow_sprite.visible = false
	if paw_world_shadow:
		paw_world_shadow.visible = false
	state = "cooldown"
	is_awake = false
	cooldown_timer = COOLDOWN_DURATION
	disturbance = 0.0
	telegraph_progress = 0.0

func _exit_tree() -> void:
	GameState.cat_drain_multiplier = 1.0
