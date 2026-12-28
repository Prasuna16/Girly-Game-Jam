extends Node2D

@export var draft_direction: Vector2 = Vector2.DOWN
@export var draft_length: float = 110.0
@export var draft_width: float = 34.0
@export var drain_multiplier: float = 3.0

var lane_lengths: Array[float] = []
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
	lane_lengths = [draft_length, draft_length, draft_length, draft_length, draft_length]

func _physics_process(delta: float) -> void:
	anim_time += delta
	var dir: Vector2 = draft_direction.normalized()
	var perp: Vector2 = Vector2(-dir.y, dir.x)

	# Cast 5 parallel rays with hit_from_inside = true so furniture pushed flush
	# against the window (even covering the ray origin) reliably blocks the draft.
	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	var ray_count: int = 5
	lane_lengths.resize(ray_count)
	var sorted_lengths: Array[float] = []
	for i in range(ray_count):
		var frac: float = (float(i) / float(ray_count - 1)) * 2.0 - 1.0 # -1..1
		var offset: float = frac * (draft_width * 0.42)
		var start_pt: Vector2 = global_position + perp * offset + dir * 2.0
		var end_pt: Vector2 = start_pt + dir * draft_length
		var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(start_pt, end_pt)
		query.collision_mask = 5 # walls (1) + furniture (4), ignores Doll (2)
		query.hit_from_inside = true
		var result: Dictionary = space.intersect_ray(query)
		var dist: float = draft_length
		if not result.is_empty():
			var hit_pos: Vector2 = result["position"]
			dist = start_pt.distance_to(hit_pos)
		lane_lengths[i] = dist
		sorted_lengths.append(dist)

	sorted_lengths.sort()
	# Median-biased length so a single centered furniture piece cleanly blocks it
	current_length = minf(sorted_lengths[2], (sorted_lengths[1] + sorted_lengths[3]) * 0.5)
	is_blocked = current_length < 34.0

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

func _get_lane_limit(lane_norm: float) -> float:
	if lane_lengths.is_empty():
		return current_length
	var idx_f: float = clampf((lane_norm + 1.0) * 0.5 * float(lane_lengths.size() - 1), 0.0, float(lane_lengths.size() - 1))
	var i0: int = int(floor(idx_f))
	var i1: int = mini(i0 + 1, lane_lengths.size() - 1)
	var t: float = idx_f - float(i0)
	return lerpf(lane_lengths[i0], lane_lengths[i1], t)

func _draw() -> void:
	var dir: Vector2 = draft_direction.normalized()
	var perp: Vector2 = Vector2(-dir.y, dir.x)
	var half_w: float = draft_width * 0.5

	# 1. Cozy cracked window sill & moonlight glass glow
	var win_a: Vector2 = perp * -half_w
	var win_b: Vector2 = perp * half_w
	draw_line(win_a - dir * 1.5, win_b - dir * 1.5, Color(0.24, 0.19, 0.17, 0.95), 5.5, true)
	draw_line(win_a, win_b, Color(0.62, 0.85, 1.0, 0.90), 3.0, true)
	draw_line(win_a + dir * 1.5, win_b + dir * 1.5, Color(0.92, 0.98, 1.0, 0.72), 1.2, true)
	# Subtle cracked-pane diagonals
	var crack_mid: Vector2 = perp * (-half_w * 0.15)
	draw_line(crack_mid, crack_mid + perp * 4.0 + dir * 2.5, Color(0.95, 0.99, 1.0, 0.55), 0.9, true)
	draw_line(crack_mid + perp * 3.0, crack_mid + perp * -2.0 + dir * 2.0, Color(0.95, 0.99, 1.0, 0.45), 0.9, true)

	if current_length > 4.0:
		# 2. Soft layered mist bands tapering gently outward
		var bands: int = 4
		var base_alpha: float = 0.025 if is_blocked else (0.055 if doll_in_this_draft else 0.04)
		for b in range(bands):
			var t0: float = float(b) / float(bands)
			var t1: float = float(b + 1) / float(bands)
			var d0: float = t0 * current_length
			var d1: float = t1 * current_length
			var w0: float = half_w * (0.96 + t0 * 0.16)
			var w1: float = half_w * (0.96 + t1 * 0.16)
			var band_a: float = base_alpha * (1.0 - t0 * 0.72)
			var poly := PackedVector2Array([
				perp * -w0 + dir * d0,
				perp * w0 + dir * d0,
				perp * w1 + dir * d1,
				perp * -w1 + dir * d1
			])
			draw_colored_polygon(poly, Color(0.62, 0.86, 1.0, band_a))

	# 3. Eight curving undulating wind ribbons clipped to each lane's exact obstacle
	var ribbon_count: int = 8
	for i in range(ribbon_count):
		var lane_norm: float = (float(i) / float(ribbon_count - 1)) * 1.68 - 0.84
		var lane_limit: float = _get_lane_limit(lane_norm)
		if lane_limit < 8.0:
			continue
		var speed: float = 0.55 + float(i % 3) * 0.18
		var prog: float = fmod(anim_time * speed + float(i) * 0.29, 1.0)
		var ribbon_len: float = minf(26.0, lane_limit * 0.45)
		var head_d: float = prog * (lane_limit + ribbon_len * 0.4)
		var tail_d: float = head_d - ribbon_len
		var clamped_tail: float = maxf(0.0, tail_d)
		var clamped_head: float = minf(lane_limit, head_d)
		if clamped_head - clamped_tail < 4.0:
			continue

		var segs: int = 8
		var pts := PackedVector2Array()
		var base_lat: float = lane_norm * half_w
		var freq: float = 0.14 + float(i % 2) * 0.05
		var phase: float = anim_time * 5.2 + float(i) * 1.4
		for s in range(segs + 1):
			var st: float = float(s) / float(segs)
			var dist_s: float = lerpf(clamped_tail, clamped_head, st)
			var swirl: float = sin(dist_s * freq - phase) * (2.4 + dist_s * 0.015)
			pts.append(perp * (base_lat + swirl) + dir * dist_s)

		var fade: float = sin(clampf(prog, 0.0, 1.0) * PI)
		var ribbon_alpha: float = (0.28 if is_blocked else 0.58) * fade
		var col: Color = Color(0.84, 0.95, 1.0, ribbon_alpha)
		draw_polyline(pts, col, 1.35, true)
		# Delicate trailing curl wisp at the tail
		if pts.size() >= 2:
			var curl_dir: Vector2 = perp * (1.0 if i % 2 == 0 else -1.0)
			var p_tail: Vector2 = pts[0]
			var curl_pts := PackedVector2Array([
				p_tail,
				p_tail - dir * 1.8 + curl_dir * 2.4,
				p_tail - dir * 0.4 + curl_dir * 4.2
			])
			draw_polyline(curl_pts, Color(0.84, 0.95, 1.0, ribbon_alpha * 0.55), 0.95, true)

	# 4. Fourteen drifting frost/dust particles
	var particle_count: int = 14
	for p in range(particle_count):
		var lane_norm: float = fmod(float(p) * 0.371, 1.0) * 1.72 - 0.86
		var lane_limit: float = _get_lane_limit(lane_norm)
		if lane_limit < 6.0:
			continue
		var p_speed: float = 0.28 + float(p % 4) * 0.09
		var p_prog: float = fmod(anim_time * p_speed + float(p) * 0.193, 1.0)
		var p_dist: float = p_prog * lane_limit
		var p_lat: float = lane_norm * half_w + sin(anim_time * 3.2 + float(p) * 2.1) * 3.0
		var p_pos: Vector2 = perp * p_lat + dir * p_dist
		var p_fade: float = sin(p_prog * PI)
		var p_r: float = 0.95 + float(p % 3) * 0.35
		var p_alpha: float = (0.30 if is_blocked else 0.72) * p_fade
		draw_circle(p_pos, p_r, Color(0.92, 0.98, 1.0, p_alpha))
