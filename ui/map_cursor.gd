class_name MapCursor
extends RefCounted


const CONE_DOT := 0.25
const HALF_PLANE_DOT := 0.0
const ANGLE_TIE := 0.05

var current_id: StringName = &""


func set_current(id: StringName) -> void:
	current_id = id


func step(positions: Dictionary, direction: Vector2) -> StringName:
	var next := next_id(positions, current_id, direction)
	if next != &"":
		current_id = next
	return current_id


static func next_id(positions: Dictionary, current_id: StringName, direction: Vector2) -> StringName:
	if positions.is_empty():
		return current_id
	var dir := direction.normalized()
	if dir.is_zero_approx():
		return current_id
	if not positions.has(current_id):
		return _nearest_to_origin(positions)

	var origin: Vector2 = positions[current_id]
	var found := _best_in_cone(positions, current_id, origin, dir, CONE_DOT)
	if found != &"":
		return found
	found = _best_in_cone(positions, current_id, origin, dir, HALF_PLANE_DOT)
	return found if found != &"" else current_id


static func next_adjacent(positions: Dictionary, current_id: StringName, direction: Vector2) -> StringName:
	if not positions.has(current_id):
		return next_id(positions, current_id, direction)
	var dir := direction.normalized()
	if dir.is_zero_approx():
		return current_id
	var axes: Array[Vector2] = [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN,
		Vector2(-1, -1).normalized(), Vector2(1, -1).normalized(), Vector2(-1, 1).normalized(), Vector2(1, 1).normalized()]
	var origin: Vector2 = positions[current_id]
	var neighbours: Array = []
	for key in positions:
		if key != current_id and ((positions[key] as Vector2) - origin).length_squared() >= 0.0001:
			neighbours.append(key)
	var owner_of := {}
	var placed := {}
	for pass_axes in [range(0, 4), range(4, 8)]:
		var pairs: Array = []
		for key in neighbours:
			if placed.has(key):
				continue
			var heading: Vector2 = ((positions[key] as Vector2) - origin).normalized()
			for i in pass_axes:
				pairs.append([acos(clampf(heading.dot(axes[i]), -1.0, 1.0)), String(key), i])
		pairs.sort()
		for pair in pairs:
			if placed.has(StringName(pair[1])) or owner_of.has(pair[2]):
				continue
			owner_of[pair[2]] = StringName(pair[1])
			placed[StringName(pair[1])] = true
	for i in axes.size():
		if axes[i].dot(dir) > 0.99 and owner_of.has(i):
			return owner_of[i]
	return next_id(positions, current_id, direction)


static func _best_in_cone(positions: Dictionary, current_id: StringName, origin: Vector2,
		dir: Vector2, minimum_dot: float) -> StringName:
	var best: StringName = &""
	var best_angle := INF
	var best_dist := INF
	for key in positions:
		if key == current_id:
			continue
		var delta: Vector2 = (positions[key] as Vector2) - origin
		if delta.length_squared() < 0.0001:
			continue
		var dist := delta.length()
		var dot := delta.normalized().dot(dir)
		if dot < minimum_dot:
			continue
		var angle := acos(clampf(dot, -1.0, 1.0))
		var better := false
		if angle < best_angle - ANGLE_TIE:
			better = true
		elif angle <= best_angle + ANGLE_TIE:
			if dist < best_dist - 0.0001:
				better = true
			elif is_equal_approx(dist, best_dist) and String(key) < String(best):
				better = true
		if better:
			best_angle = angle
			best_dist = dist
			best = key
	return best


static func _nearest_to_origin(positions: Dictionary) -> StringName:
	var best: StringName = &""
	var best_d := INF
	for key in positions:
		var d := (positions[key] as Vector2).length_squared()
		if d < best_d - 0.0001:
			best_d = d
			best = key
		elif is_equal_approx(d, best_d) and String(key) < String(best):
			best = key
	return best
