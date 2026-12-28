extends Node2D

@export var draft_direction: Vector2 = Vector2.DOWN
@export var draft_length: float = 110.0
@export var draft_width: float = 34.0
@export var drain_multiplier: float = 3.0

var current_length: float = 110.0
var is_blocked: bool = false
var was_blocked: bool = false
var doll_in_this_draft: bool = false
var hinted_draft: bool = false
var hinted_blocked: bool = false
var anim_time: float = 0.0

func _ready() -> void:
	add_to_group("window_drafts")
	z_index = 15
	light_mask = 0
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = mat
	current_length = draft_length

func _physics_process(delta: float) -> void:
	anim_time += delta
	var dir: Vector2 = draft_direction.normalized()
	var perp: Vector2 = Vector2(-dir.y, dir.x)

	# Cast 3 rays to check if draggable furniture or walls block the draft
	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	var offsets: Array[float] = [-draft_width * 0.35, 0.0, draft_width * 0.35]
	var lengths: Array[float] = [draft_length, draft_length, draft_length]
	for i in range(3):
		var start_pt: Vector2 = global_position + perp * offsets[i] + dir * 2.0
		var end_pt: Vector2 = start_pt + dir * draft_length
		var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(start_pt, end_pt)
		query.collision_mask = 5 # walls (1) + furniture (4), ignores Doll (2)
		var result: Dictionary = space.intersect_ray(query)
		if not result.is_empty():
			var hit_pos: Vector2 = result["position"]
			lengths[i] = start_pt.distance_to(hit_pos)

	current_length = minf(lengths[1], maxf(lengths[0], lengths[2]))
	is_blocked = current_length < 26.0
	if is_blocked and not was_blocked and not hinted_blocked:
		hinted_blocked = true
		GameState.request_bubble.emit("Nice! Blocking that window stopped the freezing draft!", "draft_blocked")
	was_blocked = is_blocked

	# Check if Doll is inside the active unblocked draft corridor
	var doll_node: Node2D = get_tree().root.find_child("Doll", true, false)
	var in_now: bool = false
	if doll_node and not is_blocked:
		var rel: Vector2 = doll_node.global_position - global_position
		var proj: float = rel.dot(dir)
		var lat: float = absf(rel.dot(perp))
		if proj >= 0.0 and proj <= current_length and lat <= draft_width * 0.5:
			in_now = true
			if not hinted_draft:
				hinted_draft = true
				GameState.request_bubble.emit("Brrr! This cold draft drains my torch fast—Human, block the window!", "draft_warn")
	doll_in_this_draft = in_now

	# Sync global draft drain multiplier across all window drafts
	var max_mult: float = 1.0
	for d_node in get_tree().get_nodes_in_group("window_drafts"):
		if is_instance_valid(d_node) and d_node.doll_in_this_draft:
			max_mult = maxf(max_mult, float(d_node.drain_multiplier))
	GameState.draft_drain_multiplier = max_mult
	queue_redraw()

func _exit_tree() -> void:
	GameState.draft_drain_multiplier = 1.0

func _draw() -> void:
	var dir: Vector2 = draft_direction.normalized()
	var perp: Vector2 = Vector2(-dir.y, dir.x)
	var half_w: float = draft_width * 0.5

	# Cool icy-blue cracked window frame at the origin
	var win_a: Vector2 = perp * -half_w
	var win_b: Vector2 = perp * half_w
	draw_line(win_a, win_b, Color(0.68, 0.88, 1.0, 0.85), 4.0, true)
	draw_line(win_a + dir * 2.0, win_b + dir * 2.0, Color(0.90, 0.97, 1.0, 0.65), 1.5, true)

	if current_length > 6.0:
		# Translucent icy draft corridor
		var p1: Vector2 = perp * -half_w
		var p2: Vector2 = perp * half_w
		var p3: Vector2 = perp * half_w + dir * current_length
		var p4: Vector2 = perp * -half_w + dir * current_length
		var alpha: float = 0.06 if is_blocked else (0.14 if doll_in_this_draft else 0.10)
		draw_colored_polygon(PackedVector2Array([p1, p2, p3, p4]), Color(0.55, 0.82, 1.0, alpha))

		# 6 animated drifting frost streaks stopping right at blocking furniture
		for i in range(6):
			var lane: float = (float(i) / 5.0 - 0.5) * (draft_width * 0.78)
			var speed: float = 0.85 + float(i % 3) * 0.22
			var prog: float = fmod(anim_time * speed + float(i) * 0.37, 1.0)
			var seg_start: float = prog * maxf(0.0, current_length - 10.0)
			var seg_end: float = minf(current_length, seg_start + 14.0)
			var wave: float = sin(anim_time * 4.5 + float(i) * 1.7) * 2.0
			var s_pos: Vector2 = perp * (lane + wave) + dir * seg_start
			var e_pos: Vector2 = perp * (lane + wave) + dir * seg_end
			var fade: float = sin(prog * PI)
			draw_line(s_pos, e_pos, Color(0.78, 0.94, 1.0, 0.62 * fade), 1.4, true)
