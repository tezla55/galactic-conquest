class_name CostButton
extends Button


const GAP := 10.0
const PAD := 8.0
const MARK := 16.0
const PRICE_SIZE := 14

var price := 0
var step := 1


func set_offer(label: String, amount: int, upgrade := 1) -> void:
	price = amount
	step = upgrade
	text = label.to_upper()
	alignment = HORIZONTAL_ALIGNMENT_LEFT if amount > 0 else HORIZONTAL_ALIGNMENT_CENTER
	var box := get_theme_stylebox("normal")
	var width := get_theme_font("font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1,
		get_theme_font_size("font_size")).x + box.get_minimum_size().x
	if amount > 0:
		width += GAP + _badge_width()
	custom_minimum_size.x = ceilf(width)
	queue_redraw()


func _badge_width() -> float:
	return PAD * 2.0 + MARK + 5.0 + Tokens.FONT_BOLD.get_string_size(str(price),
		HORIZONTAL_ALIGNMENT_LEFT, -1, PRICE_SIZE).x


static func draw_mark(on: CanvasItem, centre: Vector2, radius: float, color: Color, strokes := 1) -> void:
	on.draw_arc(centre, radius, 0.0, TAU, 32, color, 1.5, true)
	var gap := radius * 0.42
	for i in strokes:
		var x := (i - (strokes - 1) * 0.5) * gap
		on.draw_line(centre + Vector2(x, -radius * 0.5), centre + Vector2(x, radius * 0.5), color, 1.5, true)


func _draw() -> void:
	if price <= 0:
		return
	var box := get_theme_stylebox("normal")
	var width := _badge_width()
	var height := 22.0
	var rect := Rect2(size.x - box.get_margin(SIDE_RIGHT) * 0.5 - width, (size.y - height) * 0.5, width, height)
	var ink := Color(Tokens.WARNING, 0.45 if disabled else 1.0)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.0, 0.0, 0.0, 0.45)
	back.set_corner_radius_all(int(height * 0.5))
	draw_style_box(back, rect)
	draw_mark(self, Vector2(rect.position.x + PAD + MARK * 0.5, rect.get_center().y), MARK * 0.5, ink, step)
	var font := Tokens.FONT_BOLD
	var baseline := rect.get_center().y + (font.get_ascent(PRICE_SIZE) - font.get_descent(PRICE_SIZE)) * 0.5
	draw_string(font, Vector2(rect.position.x + PAD + MARK + 5.0, baseline), str(price),
		HORIZONTAL_ALIGNMENT_LEFT, -1, PRICE_SIZE, ink)
