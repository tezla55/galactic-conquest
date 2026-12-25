extends Control


var points: Dictionary = {}
var links: Array = []
var worlds: Dictionary = {}


func _draw() -> void:
	if points.is_empty():
		return
	var box := Rect2(points.values()[0], Vector2.ZERO)
	for at: Vector2 in points.values():
		box = box.expand(at)
	const PAD := 8.0
	var room := size - Vector2(PAD, PAD) * 2.0
	var fit := minf(room.x / maxf(box.size.x, 0.001), room.y / maxf(box.size.y, 0.001))
	var offset := (size - box.size * fit) * 0.5
	var to_screen := func(at: Vector2) -> Vector2:
		return offset + Vector2(at.x - box.position.x, box.end.y - at.y) * fit
	for link: Array in links:
		if points.has(link[0]) and points.has(link[1]):
			draw_line(to_screen.call(points[link[0]]), to_screen.call(points[link[1]]),
				Color(1.0, 1.0, 1.0, 0.35), 1.0, true)
	for id in points:
		var world := worlds.has(id)
		draw_circle(to_screen.call(points[id]), 4.5 if world else 2.0,
			Color.WHITE if world else Color(1.0, 1.0, 1.0, 0.65), true, -1.0, true)
