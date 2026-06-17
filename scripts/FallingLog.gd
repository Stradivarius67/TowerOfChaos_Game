extends Node2D

var world: Node
var damage := 22
var velocity := Vector2.ZERO
var armed := true
var falling := false
var landed := false
var hit_done := false
var shake_t := 0.0

func _process(delta: float) -> void:
	if landed:
		queue_redraw()
		return
	if not falling:
		if world and world.player and absf(world.player.global_position.x - global_position.x) < 86.0:
			falling = true
			shake_t = 0.18
		queue_redraw()
		return
	if shake_t > 0.0:
		shake_t -= delta
		queue_redraw()
		return
	velocity.y = minf(880.0, velocity.y + 1650.0 * delta)
	position += velocity * delta
	if world and world.has_method("_solid_at") and world._solid_at(global_position + Vector2(0, 20)):
		landed = true
		falling = false
		velocity = Vector2.ZERO
		if world.hud:
			world.hud.flash("Бревно рухнуло — такие ловушки лучше провоцировать заранее.")
	queue_redraw()

func active() -> bool:
	return falling and shake_t <= 0.0 and not landed

func rect() -> Rect2:
	return Rect2(global_position.x - 54, global_position.y - 16, 108, 32)

func _draw() -> void:
	var xoff := sin(Time.get_ticks_msec() * 0.05) * 3.0 if shake_t > 0.0 else 0.0
	var col := Color("#5f3a1f")
	draw_rect(Rect2(-56 + xoff, -13, 112, 26), col)
	draw_rect(Rect2(-56 + xoff, -13, 112, 5), Color("#8a5a32"))
	for x in [-42, -14, 16, 44]:
		draw_line(Vector2(x + xoff, -15), Vector2(x - 8 + xoff, 15), Color("#2f1a11", 0.55), 3)
	draw_circle(Vector2(-56 + xoff, 0), 14, Color("#7b4a25"))
	draw_circle(Vector2(56 + xoff, 0), 14, Color("#7b4a25"))
	if not falling and not landed:
		draw_line(Vector2(-42, -16), Vector2(-42, -92), Color("#5b5147", 0.55), 2)
		draw_line(Vector2(42, -16), Vector2(42, -92), Color("#5b5147", 0.55), 2)
