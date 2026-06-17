extends Area2D

signal entered

const TextureLoader = preload("res://scripts/TextureLoader.gd")
const VFX_PATH := "res://assets/sprites/vfx-atlas.png"

var vfx_tex: Texture2D
var sprite: Sprite2D
var time := 0.0
var used := false

func _ready() -> void:
	vfx_tex = TextureLoader.load_image_texture(VFX_PATH)
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 34
	shape.shape = circle
	add_child(shape)

	sprite = Sprite2D.new()
	sprite.texture = vfx_tex
	sprite.region_enabled = true
	sprite.centered = true
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	sprite.material = mat
	add_child(sprite)
	body_entered.connect(_on_body_entered)

func _process(delta: float) -> void:
	time += delta
	if sprite and vfx_tex:
		# vfx-атлас 6×5: вихрь портала — ряд 4, колонка 4
		var cw: float = vfx_tex.get_width() / 6.0
		var ch: float = vfx_tex.get_height() / 5.0
		sprite.region_rect = Rect2(roundf(4 * cw) + 2, roundf(4 * ch) + 2, floorf(cw) - 4, floorf(ch) - 4)
		var s := 76.0 / (floorf(ch) - 4)
		sprite.scale = Vector2(s, s) * (1.0 + sin(time * 3.0) * 0.06)
		sprite.modulate = Color(0.8, 0.9, 1.2, 0.85 + sin(time * 5.0) * 0.15)
		sprite.rotation = time * 0.6
	queue_redraw()

func _draw() -> void:
	var pulse := 1.0 + sin(time * 4.0) * 0.08
	draw_circle(Vector2.ZERO, 28 * pulse, Color(0.25, 0.62, 1.0, 0.16))
	draw_arc(Vector2.ZERO, 32 * pulse, 0.0, TAU, 36, Color("#caa24a"), 3)
	draw_arc(Vector2.ZERO, 42 - pulse * 3.0, PI * 0.18, TAU * 0.82, 32, Color(0.45, 0.78, 1.0, 0.62), 2)

func _on_body_entered(body: Node) -> void:
	if used or body.name != "Maximus":
		return
	used = true
	entered.emit()
