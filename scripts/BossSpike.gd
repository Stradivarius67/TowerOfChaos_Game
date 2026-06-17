extends Node2D
class_name BossSpikeHazard

var life := 1.65
var warmup := 0.55
var width := 128.0
var damage := 16
var tint := Color(0.82, 0.22, 0.9)
var hit_done := false

func setup(hazard_width: float, hazard_damage: int, hazard_tint: Color) -> void:
	width = hazard_width
	damage = hazard_damage
	tint = hazard_tint

func _process(delta: float) -> void:
	life -= delta
	queue_redraw()
	if life <= 0:
		queue_free()

func active() -> bool:
	return life <= 1.65 - warmup

func rect() -> Rect2:
	return Rect2(global_position.x - width * 0.5, global_position.y - 34, width, 34)

func _draw() -> void:
	var progress := clampf((1.65 - life) / warmup, 0.0, 1.0)
	if not active():
		draw_rect(Rect2(-width * 0.5, -6, width, 5), Color(tint.r, tint.g, tint.b, 0.25 + progress * 0.35))
		for i in range(int(width / 18.0)):
			var x := -width * 0.5 + 8 + i * 18
			draw_line(Vector2(x, -2), Vector2(x + 9, -18 * progress), Color(tint.r, tint.g, tint.b, 0.35), 2)
		return
	var fade := clampf(life / 0.75, 0.0, 1.0)
	for i in range(int(width / 18.0)):
		var x := -width * 0.5 + 5 + i * 18
		var h := 24 + (i % 3) * 8
		var p0 := Vector2(x, 0)
		var p1 := Vector2(x + 8, -h)
		var p2 := Vector2(x + 16, 0)
		draw_colored_polygon([p0, p1, p2], Color(tint.r, tint.g, tint.b, 0.8 * fade))
		draw_line(p0, p1, Color(0.08, 0.03, 0.1, fade), 2)
		draw_line(p1, p2, Color(1.0, 0.82, 1.0, 0.45 * fade), 1)
