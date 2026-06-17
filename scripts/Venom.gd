extends Node2D

# Вражеский снаряд. kind:
#  "venom" — ядовитый плевок: дуга с гравитацией, отравляет;
#  "bolt"  — магический выстрел (Магистр/Гекс): летит прямо, цвет настраивается.
# Main ведёт коллизии и уборку.

const GRAVITY := 980.0

var kind := "venom"
var color := Color(0.45, 0.95, 0.35)
var velocity := Vector2.ZERO
var damage := 9
var poison_duration := 3.0
var life := 4.0
var anim_t := 0.0
var dead := false

func _process(delta: float) -> void:
	anim_t += delta
	life -= delta
	if kind == "venom":
		velocity.y += GRAVITY * delta
	position += velocity * delta
	if life <= 0:
		dead = true
		visible = false
		return
	queue_redraw()

func rect() -> Rect2:
	return Rect2(global_position.x - 8, global_position.y - 8, 16, 16)

func _draw() -> void:
	var glow := Color(color.r, color.g, color.b, 0.4)
	var core := Color(minf(color.r + 0.4, 1.0), minf(color.g + 0.4, 1.0), minf(color.b + 0.4, 1.0))
	draw_circle(Vector2.ZERO, 8.5, glow)
	draw_circle(Vector2.ZERO, 5.5, color)
	draw_circle(Vector2(-1.5, -2), 2.0, core)
	var b := absf(sin(anim_t * 9.0))
	draw_circle(Vector2(4, -4) * b, 1.6, Color(core.r, core.g, core.b, 0.8 - b * 0.4))
