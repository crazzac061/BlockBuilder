class_name StarRow
extends Control
## Draws a row of stars (filled = earned). Drawn by code so it works with any font.

var count := 0
var total := 3
var star_size := 28.0
var reveal := 99.0:
	set(v):
		reveal = v
		queue_redraw()


func _init(p_count := 0, p_size := 28.0, p_total := 3) -> void:
	count = p_count
	star_size = p_size
	total = p_total
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(star_size * (total + (total - 1) * 0.25), star_size)


## Pops the earned stars in one by one with a sound each.
func animate() -> void:
	reveal = 0.0
	for i in count:
		await get_tree().create_timer(0.35).timeout
		if not is_inside_tree():
			return
		reveal = i + 1.0
		Sfx.play("star")


func _draw() -> void:
	for i in total:
		var center := Vector2(i * star_size * 1.25 + star_size / 2.0, star_size / 2.0)
		var lit := i < count and i < reveal
		var pts := PackedVector2Array()
		for k in 10:
			var r := star_size * (0.5 if k % 2 == 0 else 0.22)
			var a := -PI / 2.0 + k * PI / 5.0
			pts.append(center + Vector2(cos(a), sin(a)) * r)
		draw_colored_polygon(pts, UiKit.GOLD if lit else Color(0.82, 0.85, 0.9, 0.9))
		pts.append(pts[0])
		draw_polyline(pts, Color("#b45309") if lit else Color(0.55, 0.6, 0.68), 2.0, true)
