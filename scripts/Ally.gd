extends Node2D

# Дружественный легионер-наставник обучающего уровня.
# Стоит на месте, при подходе героя Main показывает его подсказку в HUD.
# Над головой — имя и значок реплики.

const SpriteDB = preload("res://scripts/SpriteDB.gd")

var ally_name := "Легионер"
var tip := ""
var actor_id := "legion_instructor"
var anim_t := 0.0
var facing := 1
var sprite: Node2D

func setup(p_name: String, p_tip: String, p_actor_id: String = "legion_instructor") -> void:
	ally_name = p_name
	tip = p_tip
	actor_id = p_actor_id

func _ready() -> void:
	sprite = SpriteDB.make(actor_id)
	add_child(sprite)

func _process(delta: float) -> void:
	anim_t += delta
	if sprite and sprite.has_method("play"):
		sprite.play("idle")
		sprite.flip_h = facing < 0
	queue_redraw()

func face_to(x: float) -> void:
	facing = 1 if x > global_position.x else -1

func _draw() -> void:
	var font := ThemeDB.fallback_font
	# имя над головой
	draw_string(font, Vector2(-60, -118), ally_name, HORIZONTAL_ALIGNMENT_CENTER, 120, 13,
		Color(0.95, 0.85, 0.55))
	# значок реплики, мягко покачивается
	var bob := sin(anim_t * 3.0) * 3.0
	var cy := -132.0 + bob
	draw_circle(Vector2(0, cy), 9, Color(0.1, 0.09, 0.14, 0.85))
	draw_circle(Vector2(0, cy), 9, Color(0.95, 0.85, 0.55, 0.5))
	draw_string(font, Vector2(-9, cy + 5), "!", HORIZONTAL_ALIGNMENT_CENTER, 18, 14,
		Color(0.95, 0.85, 0.55))
