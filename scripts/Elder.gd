extends Node2D

# Старик — пленённый эльф-летописец во Внутреннем дворе.
# Рассказывает об орках-строителях башни и предлагает узнать больше
# (телепорт в орочью пагоду). Дистанцию и ввод ведёт Main.

const SpriteDB = preload("res://scripts/SpriteDB.gd")

var elder_name := "Старый Эльф-Узник"
var used := false   # уже водил героя к оркам
var anim_t := 0.0
var facing := -1
var sprite: Node2D

func setup(p_name: String) -> void:
	elder_name = p_name

func _ready() -> void:
	sprite = SpriteDB.make("elder_chronicler")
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
	draw_string(font, Vector2(-70, -126), elder_name, HORIZONTAL_ALIGNMENT_CENTER, 140, 13,
		Color(0.8, 0.86, 1.0))
	# значок реплики (свиток), мягко покачивается
	var bob := sin(anim_t * 2.6) * 3.0
	var cy := -140.0 + bob
	draw_circle(Vector2(0, cy), 9, Color(0.1, 0.1, 0.16, 0.85))
	draw_circle(Vector2(0, cy), 9, Color(0.7, 0.8, 1.0, 0.5))
	draw_string(font, Vector2(-9, cy + 5), "?", HORIZONTAL_ALIGNMENT_CENTER, 18, 14,
		Color(0.8, 0.86, 1.0))
