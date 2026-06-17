extends Node2D

var world: Node
var boss: Node
var velocity := Vector2.ZERO
var state := "flying"
var life := 5.5
var damage := 15
var hit_done := false
var hp := 1
var wiggle := 0.0
var stuck_normal := Vector2.ZERO

func setup(p_boss: Node, p_world: Node, p_velocity: Vector2) -> void:
	boss = p_boss
	world = p_world
	velocity = p_velocity

func _process(delta: float) -> void:
	wiggle += delta
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	if state == "flying":
		position += velocity * delta
		if world and world.has_method("_solid_at") and world._solid_at(global_position):
			state = "stuck"
			velocity = Vector2.ZERO
			life = 8.0
			hit_done = false
			if world.hud:
				world.hud.flash("Щупальце прилипло к поверхности — обруби его!")
	queue_redraw()

func active() -> bool:
	return state == "flying"

func rect() -> Rect2:
	return Rect2(global_position.x - 22, global_position.y - 22, 44, 44)

func hurt(_amount: int) -> bool:
	if state != "stuck" and state != "flying":
		return false
	if boss and is_instance_valid(boss) and boss.has_method("tentacle_cut"):
		boss.tentacle_cut()
	queue_free()
	return true

func _draw() -> void:
	var from := Vector2.ZERO
	if boss and is_instance_valid(boss):
		from = to_local(boss.global_position + Vector2(0, -76))
	var tip := Vector2.ZERO
	var mid := from.lerp(tip, 0.5) + Vector2(0, sin(wiggle * 9.0) * 14.0)
	var color := Color("#6b2547") if state == "flying" else Color("#8a2d56")
	draw_polyline([from, mid, tip], color, 9.0)
	draw_polyline([from, mid, tip], Color("#d06a8c", 0.65), 3.0)
	draw_circle(tip, 15, Color("#381023"))
	draw_circle(tip, 9, Color("#b74268"))
