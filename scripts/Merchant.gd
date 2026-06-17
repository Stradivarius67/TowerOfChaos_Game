extends Node2D

const SpriteDB = preload("res://scripts/SpriteDB.gd")
const WeaponDB = preload("res://scripts/WeaponDB.gd")
const SpellDB = preload("res://scripts/SpellDB.gd")

var merchant_name := "Торговец"
var offer_index := 0
var anim_t := 0.0
var sprite: Node2D
var offers := [
	{ "kind": "flask", "id": "", "price": 6, "name": "Фляга лечения" },
	{ "kind": "weapon", "id": "greatsword", "price": 10, "name": "Спата-двуручник" },
	{ "kind": "spell", "id": "fireball", "price": 12, "name": "Огонь Вулкана" },
	{ "kind": "upgrade", "id": "dmg", "price": 15, "name": "Заточка клинка" }
]

func setup(p_name: String) -> void:
	merchant_name = p_name

func _ready() -> void:
	sprite = SpriteDB.make("merchant")
	add_child(sprite)

func _process(delta: float) -> void:
	anim_t += delta
	if sprite and sprite.has_method("play"):
		sprite.play("idle")
	queue_redraw()

func current_offer() -> Dictionary:
	return offers[offer_index % offers.size()]

func advance_offer() -> void:
	offer_index = (offer_index + 1) % offers.size()

func offer_label() -> String:
	var o := current_offer()
	return "%s — %d золота" % [str(o["name"]), int(o["price"])]

func _draw() -> void:
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(-70, -124), merchant_name, HORIZONTAL_ALIGNMENT_CENTER, 140, 13,
		Color(0.95, 0.82, 0.48))
	var bob := sin(anim_t * 3.0) * 3.0
	draw_rect(Rect2(38, -42 + bob, 38, 28), Color("#271b15", 0.92))
	draw_rect(Rect2(42, -38 + bob, 30, 20), Color("#c39244", 0.65))
	draw_circle(Vector2(56, -28 + bob), 8, Color("#f0c45f"))
