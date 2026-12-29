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

	# Exclude candle stand bodies so a thin stand does not block its own draft
	var exclude_rids: Array[RID] = []
	for lamp_node in get_tree().get_nodes_in_group("lamps"):
		if is_instance_valid(lamp_node):
			var lp: Node = lamp_node.get_parent()
			if lp is CollisionObject2D:
				exclude_rids.append((lp as CollisionObject2D).get_rid())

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
		query.exclude = exclude_rids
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
				GameState.request_bubble.emit("Brrr! This cold draft blows down my candle fast—Human, block the window!", "draft_warn")
	doll_in_this_draft = in_now

	# Check if any movable candle stand is inside this active unblocked draft corridor
	for lamp_node in get_tree().get_nodes_in_group("lamps"):
		if not is_instance_valid(lamp_node) or not lamp_node.has_method("set_in_draft"):
			continue
		var lamp_in: bool = false
		if not is_blocked:
			var lrel: Vector2 = lamp_node.global_position - global_position
			var lproj: float = lrel.dot(dir)
			var llat: float = absf(lrel.dot(perp))
			if lproj >= 0.0 and lproj <= current_length and llat <= draft_width * 0.5:
				lamp_in = true
		lamp_node.set_in_draft(get_instance_id(), lamp_in)

	# Sync global draft drain multiplier across all window drafts
	var max_mult: float = 1.0
	for d_node in get_tree().get_nodes_in_group("window_drafts"):
		if is_instance_valid(d_node) and d_node.doll_in_this_draft:
			max_mult = maxf(max_mult, float(d_node.drain_multiplier))
	GameState.draft_drain_multiplier = max_mult
	queue_redraw()

func _exit_tree() -> void:
	for lamp_node in get_tree().get_nodes_in_group("lamps"):
		if is_instance_valid(lamp_node) and lamp_node.has_method("set_in_draft"):
			lamp_node.set_in_draft(get_instance_id(), false)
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

	# 1. Clean recessed wooden dollhouse window (flush inside the 8px wall: dir = -8..0)
	# Outer dark-walnut casing
	draw_colored_polygon(PackedVector2Array([
		perp * -(half_w + 2.0) - dir * 8.0,
		perp * (half_w + 2.0) - dir * 8.0,
		perp * (half_w + 2.0) + dir * 0.5,
		perp * -(half_w + 2.0) + dir * 0.5
	]), Color(0.20, 0.12, 0.10, 1.0))

	# Warm mahogany window frame
	draw_colored_polygon(PackedVector2Array([
		perp * -(half_w + 0.8) - dir * 7.2,
		perp * (half_w + 0.8) - dir * 7.2,
		perp * (half_w + 0.8) - dir * 0.4,
		perp * -(half_w + 0.8) - dir * 0.4
	]), Color(0.46, 0.28, 0.20, 1.0))

	# Cream-wood inner sill lip
	draw_line(perp * -(half_w + 1.0) - dir * 0.2, perp * (half_w + 1.0) - dir * 0.2, Color(0.68, 0.48, 0.36, 0.85), 1.1)

	# Three recessed twilight-indigo glass panes with tiny moonlit glints
	var pane_inset: float = half_w - 1.2
	var pane_w: float = (pane_inset * 2.0 - 3.0) / 3.0
	for p_idx in range(3):
		var pa: float = -pane_inset + float(p_idx) * (pane_w + 1.5)
		var pb: float = pa + pane_w
		draw_colored_polygon(PackedVector2Array([
			perp * pa - dir * 6.4,
			perp * pb - dir * 6.4,
			perp * pb - dir * 1.4,
			perp * pa - dir * 1.4
		]), Color(0.14, 0.19, 0.35, 0.98))
		# Crisp mahogany divider highlight + subtle diagonal moon reflection
		var ga: Vector2 = perp * (pa + 1.5) - dir * 5.6
		var gb: Vector2 = perp * (pa + pane_w * 0.58) - dir * 2.4
		draw_line(ga, gb, Color(0.68, 0.76, 0.96, 0.35), 0.75)

	# Subtle cracked/ajar middle sash edge angled slightly inward
	var sash_a: Vector2 = perp * (-pane_w * 0.5) - dir * 1.2
	var sash_b: Vector2 = perp * (pane_w * 0.5) + dir * 0.4
	draw_line(sash_a, sash_b, Color(0.50, 0.32, 0.23, 0.96), 1.1)

	# 2. Petite dusty-rose tie-back curtains (neatly tucked on outer edges)
	var billow: float = 0.8 if is_blocked else (1.7 + sin(anim_time * 3.8) * 0.9)
	var sway_lat: float = 0.0 if is_blocked else sin(anim_time * 3.2 + 0.5) * 0.7
	for side in [-1.0, 1.0]:
		var c_out: Vector2 = perp * (side * (half_w + 0.6))
		var c_in: Vector2 = perp * (side * (half_w - 4.8))
		var hem_out: Vector2 = c_out + dir * (2.0 + billow * 0.45)
		var hem_in: Vector2 = c_in + dir * (2.2 + billow) + perp * (side * -0.9 + sway_lat)
		draw_colored_polygon(PackedVector2Array([
			c_out - dir * 0.6,
			c_in - dir * 0.6,
			hem_in,
			hem_out
		]), Color(0.52, 0.26, 0.39, 0.90))
		draw_line(hem_out, hem_in, Color(0.95, 0.88, 0.82, 0.55), 0.7)

	var gust_dir: float = sin(anim_time * 1.15) * 8.0 + sin(anim_time * 0.53) * 4.0
	var len_denom: float = maxf(draft_length, 1.0)

	if current_length > 4.0:
		# 3. Very subtle twilight-lavender mist bands fanning & bending into the room
		var bands: int = 4
		var base_alpha: float = 0.012 if is_blocked else (0.032 if doll_in_this_draft else 0.024)
		for b in range(bands):
			var t0: float = float(b) / float(bands)
			var t1: float = float(b + 1) / float(bands)
			var d0: float = t0 * current_length
			var d1: float = t1 * current_length
			var u0: float = d0 / len_denom
			var u1: float = d1 / len_denom
			var c0: float = gust_dir * u0 * u0
			var c1: float = gust_dir * u1 * u1
			var w0: float = half_w * (0.68 + u0 * 0.55)
			var w1: float = half_w * (0.68 + u1 * 0.55)
			var band_a: float = base_alpha * (1.0 - t0 * 0.78)
			draw_colored_polygon(PackedVector2Array([
				perp * (c0 - w0) + dir * d0,
				perp * (c0 + w0) + dir * d0,
				perp * (c1 + w1) + dir * d1,
				perp * (c1 - w1) + dir * d1
			]), Color(0.56, 0.62, 0.86, band_a))

	# 4. Four delicate organically fanning & curving moonlit breeze wisps
	var ribbon_count: int = 4
	for i in range(ribbon_count):
		var lane_norm: float = (float(i) / float(ribbon_count - 1)) * 1.44 - 0.72
		var lane_limit: float = _get_lane_limit(lane_norm)
		if lane_limit < 8.0:
			continue
		var speed: float = 0.42 + float(i % 2) * 0.14
		var prog: float = fmod(anim_time * speed + float(i) * 0.27, 1.0)
		var ribbon_len: float = minf(26.0, lane_limit * 0.42)
		var head_d: float = prog * (lane_limit + ribbon_len * 0.35)
		var tail_d: float = head_d - ribbon_len
		var clamped_tail: float = maxf(0.0, tail_d)
		var clamped_head: float = minf(lane_limit, head_d)
		if clamped_head - clamped_tail < 4.0:
			continue

		var segs: int = 10
		var pts := PackedVector2Array()
		var phase: float = anim_time * 4.0 + float(i) * 1.7
		for s in range(segs + 1):
			var st: float = float(s) / float(segs)
			var dist_s: float = lerpf(clamped_tail, clamped_head, st)
			var u: float = dist_s / len_denom
			var fan_lat: float = lane_norm * half_w * (0.52 + u * 0.72)
			var curve: float = gust_dir * u * u + sin(dist_s * 0.075 - phase) * (2.2 + u * 5.2) + cos(dist_s * 0.042 - anim_time * 2.1 + float(i) * 2.2) * (1.4 + u * 2.4)
			pts.append(perp * (fan_lat + curve) + dir * dist_s)

		var fade: float = sin(clampf(prog, 0.0, 1.0) * PI)
		var ribbon_alpha: float = (0.10 if is_blocked else 0.24) * fade
		draw_polyline(pts, Color(0.76, 0.80, 0.96, ribbon_alpha), 0.85, true)

	# 5. Three faint moonlit dust specks riding the breeze currents
	var mote_count: int = 3
	for p in range(mote_count):
		var lane_norm: float = fmod(float(p) * 0.39, 1.0) * 1.4 - 0.7
		var lane_limit: float = _get_lane_limit(lane_norm)
		if lane_limit < 6.0:
			continue
		var p_speed: float = 0.22 + float(p % 2) * 0.07
		var p_prog: float = fmod(anim_time * p_speed + float(p) * 0.31, 1.0)
		var p_dist: float = p_prog * lane_limit
		var pu: float = p_dist / len_denom
		var p_fan: float = lane_norm * half_w * (0.52 + pu * 0.72)
		var p_curve: float = gust_dir * pu * pu + sin(p_dist * 0.075 - (anim_time * 3.2 + float(p) * 2.1)) * (2.0 + pu * 4.5)
		var p_pos: Vector2 = perp * (p_fan + p_curve) + dir * p_dist
		var p_fade: float = sin(p_prog * PI)
		var p_alpha: float = (0.12 if is_blocked else 0.28) * p_fade
		draw_circle(p_pos, 0.65, Color(0.82, 0.84, 0.96, p_alpha))
