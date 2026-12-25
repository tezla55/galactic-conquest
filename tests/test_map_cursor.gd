extends TestCase


func _grid() -> Dictionary:
	return {
		&"c": Vector2(0, 0),
		&"r": Vector2(10, 0),
		&"l": Vector2(-10, 0),
		&"u": Vector2(0, -10),
		&"d": Vector2(0, 10),
		&"ur": Vector2(10, -10),
		&"dl": Vector2(-10, 10),
	}


func test_basic_directions() -> void:
	var g := _grid()
	equal(MapCursor.next_id(g, &"c", Vector2.RIGHT), &"r", "right")
	equal(MapCursor.next_id(g, &"c", Vector2.LEFT), &"l", "left")
	equal(MapCursor.next_id(g, &"c", Vector2.UP), &"u", "up")
	equal(MapCursor.next_id(g, &"c", Vector2.DOWN), &"d", "down")


func test_diagonal_prefers_direct_candidate() -> void:
	var g := _grid()
	equal(MapCursor.next_id(g, &"c", Vector2(1, -1)), &"ur", "diagonal picks the on-axis world")


func test_straight_push_beats_a_nearer_off_axis_world() -> void:
	var p := {
		&"me": Vector2(0, 0),
		&"left": Vector2(-100, 0),
		&"near_diag": Vector2(-30, -30),
	}
	equal(MapCursor.next_id(p, &"me", Vector2.LEFT), &"left", "straight left picks the 90-degree-left world")


func test_same_direction_tie_goes_to_the_nearer_world() -> void:
	var p := {
		&"me": Vector2(0, 0),
		&"far": Vector2(100, 0),
		&"near": Vector2(20, 0),
	}
	equal(MapCursor.next_id(p, &"me", Vector2.RIGHT), &"near", "same angle -> nearer")


func test_no_candidate_behind_stays_put() -> void:
	var p := {
		&"r": Vector2(10, 0),
		&"f": Vector2(20, 0),
	}
	equal(MapCursor.next_id(p, &"r", Vector2.LEFT), &"r", "no wrap")


func test_half_plane_fallback() -> void:
	var p := {
		&"a": Vector2(0, 0),
		&"b": Vector2(10, 9),
	}
	var q := {
		&"a": Vector2(0, 0),
		&"b": Vector2(1, 9),
	}
	equal(MapCursor.next_id(p, &"a", Vector2.RIGHT), &"b", "inside cone")
	equal(MapCursor.next_id(q, &"a", Vector2.RIGHT), &"b", "fallback half-plane")


func test_missing_current_picks_nearest_to_origin() -> void:
	var p := {
		&"far": Vector2(50, 50),
		&"near": Vector2(2, 0),
		&"mid": Vector2(10, 0),
	}
	equal(MapCursor.next_id(p, &"missing", Vector2.RIGHT), &"near")


func test_empty_and_zero_direction() -> void:
	equal(MapCursor.next_id({}, &"x", Vector2.RIGHT), &"x", "empty stays")
	equal(MapCursor.next_id(_grid(), &"c", Vector2.ZERO), &"c", "zero direction stays")


func test_step_mutates_current() -> void:
	var cursor := MapCursor.new()
	cursor.set_current(&"c")
	equal(cursor.step(_grid(), Vector2.RIGHT), &"r")
	equal(cursor.current_id, &"r", "step updates current")
	equal(cursor.step(_grid(), Vector2.DOWN), &"d", "next step from the new current")


func test_a_cluster_of_neighbours_can_each_be_reached() -> void:
	var positions := {&"here": Vector2.ZERO}
	for pair in [[&"a", 10.0], [&"b", 30.0], [&"c", 50.0]]:
		positions[pair[0]] = Vector2.from_angle(deg_to_rad(-float(pair[1]))) * 100.0
	var reached := {}
	for d in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		reached[MapCursor.next_adjacent(positions, &"here", d)] = true
	for id in [&"a", &"b", &"c"]:
		check(reached.has(id), "%s can be reached" % id)


func test_adjacent_move_with_nothing_that_way_stays_or_falls_back() -> void:
	var positions := {&"here": Vector2.ZERO, &"east": Vector2(100, 0)}
	equal(MapCursor.next_adjacent(positions, &"here", Vector2.RIGHT), &"east")
	equal(MapCursor.next_adjacent(positions, &"here", Vector2.DOWN), &"east", "the old fallback still finds the only world in front")
	equal(MapCursor.next_adjacent(positions, &"east", Vector2.LEFT), &"here")
