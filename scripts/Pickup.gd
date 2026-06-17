extends Area2D

signal picked(kind: String)

const TextureLoader = preload("res://scripts/TextureLoader.gd")
const HUD_PATH := "res://assets/ui/hud-icons.png"

var kind := "gold"
var hud_tex: Texture2D
var sprite: Sprite2D
var base_y := 0.0
var time := 0.0

func setup(item_kind: String) -> void:
	kind = item_kind

func _ready() -> void:
	hud_tex = TextureLoader.load_image_texture(HUD_PATH)
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 15
	shape.shape = circle
	add_child(shape)

	sprite = Sprite2D.new()
	sprite.texture = hud_tex
	sprite.region_enabled = true
	sprite.centered = true
	sprite.scale = Vector2(0.28, 0.28)
	add_child(sprite)
	_update_region()

	base_y = position.y
	body_entered.connect(_on_body_entered)

func _process(delta: float) -> void:
	time += delta
	position.y = base_y + sin(time * 4.0) * 4.0
	if sprite:
		sprite.rotation = sin(time * 2.4) * 0.08

func _update_region() -> void:
	if not hud_tex or not sprite:
		return
	# атлас иконок: 5 колонок × 4 ряда
	var cell := Vector2(hud_tex.get_width() / 5.0, hud_tex.get_height() / 4.0)
	var col := 4 # золото — монета с профилем легионера
	var row := 0
	if kind == "flask":
		col = 1; row = 0
	elif kind == "ammo": # кристалл маны
		col = 0; row = 1
	elif kind == "scrollD": # крылья — двойной прыжок
		col = 1; row = 1
	elif kind == "scrollA": # росчерк — воздушный рывок
		col = 2; row = 1
	elif kind == "scrollW": # коготь — цепляние за стены
		col = 3; row = 1
	elif kind == "shield": # зеркальный щит Персея
		col = 4; row = 3
	sprite.region_rect = Rect2(Vector2(col, row) * cell + Vector2(2, 2), cell - Vector2(4, 4))
	var s := 36.0 / (cell.y - 4)
	sprite.scale = Vector2(s, s)

func _on_body_entered(body: Node) -> void:
	if body.name != "Maximus":
		return
	picked.emit(kind)
	queue_free()
