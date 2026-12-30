class_name Stamp
extends Control
## A rubber stamp: a smaller top line and a big verdict in a double frame.

var font: Font
var top_line := ""
var main_line := ""
var ink := Color("d1262b")

func setup(top: String, main: String, color: Color) -> void:
	top_line = top
	main_line = main
	ink = color
	queue_redraw()

func _draw() -> void:
	if font == null:
		return
	var w := size.x
	var h := size.y
	var outer := StyleBoxFlat.new()
	outer.bg_color = Color(ink, 0.05)
	outer.border_color = ink
	outer.set_border_width_all(10)
	outer.set_corner_radius_all(28)
	draw_style_box(outer, Rect2(0, 0, w, h))
	var inner := StyleBoxFlat.new()
	inner.draw_center = false
	inner.border_color = ink
	inner.set_border_width_all(3)
	inner.set_corner_radius_all(18)
	draw_style_box(inner, Rect2(17, 17, w - 34, h - 34))
	var big := _fit(main_line, 112, w - 70.0)
	if top_line != "":
		var small := _fit(top_line, 30, w - 60.0)
		draw_string(font, Vector2(0, h * 0.30), top_line, HORIZONTAL_ALIGNMENT_CENTER, w, small, ink)
		draw_line(Vector2(48, h * 0.39), Vector2(w - 48, h * 0.39), ink, 3.0)
		draw_string(font, Vector2(0, h * 0.62 + big * 0.36), main_line, HORIZONTAL_ALIGNMENT_CENTER, w, big, ink)
	else:
		draw_string(font, Vector2(0, h * 0.5 + big * 0.35), main_line, HORIZONTAL_ALIGNMENT_CENTER, w, big, ink)
	# worn ink
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 420:
		var p := Vector2(rng.randf() * w, rng.randf() * h)
		draw_circle(p, rng.randf_range(0.7, 2.2), Color(1.0, 0.98, 0.93, rng.randf_range(0.35, 0.85)))

func _fit(text: String, px: int, width: float) -> int:
	var measured := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	if measured > width:
		return int(px * width / measured)
	return px
