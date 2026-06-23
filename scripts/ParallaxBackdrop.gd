extends Node
class_name ParallaxBackdrop

# Нарисованные parallax-задники (этап графики B.7) вместо код-вектора
# _draw_*_backdrop. Структура слоёв (по методичке environment-design):
#   • небо   — экранный градиент (всегда заполняет кадр), CanvasLayer -5;
#   • far     — дальние силуэты, медленный скролл 0.12, размыты/десатурированы;
#   • near    — ближние силуэты, скролл 0.30, чётче/темнее.
# Силуэты тайлятся по горизонтали (motion_mirroring) и тинтуются под ambient
# биома (атмосферная перспектива). Текстуры — assets/backgrounds/parallax/.

const TileDB = preload("res://scripts/TileDB.gd")
const TextureLoader = preload("res://scripts/TextureLoader.gd")
const DIR := "res://assets/backgrounds/parallax/"
const VIEW := Vector2(1280, 720)

# небо по теме: (верх, низ). День (двор) — светлый.
const SKY := {
	"catacomb":    [Color(0.10, 0.09, 0.16), Color(0.05, 0.045, 0.085)],
	"barracks":    [Color(0.12, 0.09, 0.06), Color(0.06, 0.045, 0.03)],
	"gardens":     [Color(0.07, 0.12, 0.08), Color(0.03, 0.06, 0.04)],
	"observatory": [Color(0.06, 0.10, 0.16), Color(0.03, 0.05, 0.09)],
	"sanctum":     [Color(0.12, 0.06, 0.16), Color(0.06, 0.03, 0.09)],
	"crypt":       [Color(0.05, 0.11, 0.11), Color(0.02, 0.06, 0.06)],
	"aqueduct":    [Color(0.07, 0.11, 0.16), Color(0.03, 0.06, 0.09)],
	"forge":       [Color(0.16, 0.07, 0.03), Color(0.07, 0.03, 0.015)],
	"outskirts":   [Color(0.11, 0.08, 0.09), Color(0.05, 0.04, 0.045)],
	"courtyard":   [Color(0.62, 0.74, 0.86), Color(0.84, 0.80, 0.70)],
	"orc_palace":  [Color(0.14, 0.05, 0.07), Color(0.07, 0.025, 0.035)],
}
const SKY_DEFAULT := [Color(0.09, 0.09, 0.14), Color(0.05, 0.05, 0.08)]

var _sky_layer: CanvasLayer
var _sky_tex: GradientTexture2D
var _pbg: ParallaxBackground
var _far_spr: Sprite2D
var _near_spr: Sprite2D
var _far: ParallaxLayer
var _near: ParallaxLayer
var _fg_pbg: ParallaxBackground
var _fg: ParallaxLayer
var _fg_spr: Sprite2D

func _ready() -> void:
	# небо — экранный градиент, всегда заполняет кадр
	_sky_layer = CanvasLayer.new()
	_sky_layer.layer = -5
	add_child(_sky_layer)
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 1.0])
	grad.colors = PackedColorArray([Color.BLACK, Color.BLACK])
	_sky_tex = GradientTexture2D.new()
	_sky_tex.gradient = grad
	_sky_tex.fill_from = Vector2(0.5, 0.0)
	_sky_tex.fill_to = Vector2(0.5, 1.0)
	_sky_tex.width = 8
	_sky_tex.height = 256
	var sky := TextureRect.new()
	sky.texture = _sky_tex
	sky.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sky.stretch_mode = TextureRect.STRETCH_SCALE
	sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sky_layer.add_child(sky)

	# силуэты — ParallaxBackground (сам следит за камерой и скроллит)
	_pbg = ParallaxBackground.new()
	_pbg.layer = -4
	add_child(_pbg)
	_far = ParallaxLayer.new()
	_far.motion_scale = Vector2(0.12, 0.0) # медленный гориз. параллакс; верт. заперт на экран (y=0)
	_pbg.add_child(_far)
	_far_spr = Sprite2D.new()
	_far_spr.centered = false
	_far.add_child(_far_spr)
	_near = ParallaxLayer.new()
	_near.motion_scale = Vector2(0.30, 0.0)
	_pbg.add_child(_near)
	_near_spr = Sprite2D.new()
	_near_spr.centered = false
	_near.add_child(_near_spr)

	# foreground — ПЕРЕД миром (layer 1), скроллит быстрее камеры («прохожу мимо»)
	_fg_pbg = ParallaxBackground.new()
	_fg_pbg.layer = 1
	add_child(_fg_pbg)
	_fg = ParallaxLayer.new()
	_fg.motion_scale = Vector2(1.25, 0.0) # быстрее камеры гориз.; верт. заперт на верх экрана
	_fg_pbg.add_child(_fg)
	_fg_spr = Sprite2D.new()
	_fg_spr.centered = false
	_fg.add_child(_fg_spr)

func set_biome(biome_id: int) -> void:
	var theme := str(TileDB.style_for(biome_id)["theme"])
	var sky: Array = SKY.get(theme, SKY_DEFAULT)
	_sky_tex.gradient.colors = PackedColorArray([sky[0], sky[1]])

	var far_tex := TextureLoader.load_image_texture(DIR + theme + "_far.png")
	var near_tex := TextureLoader.load_image_texture(DIR + theme + "_near.png")
	_far_spr.texture = far_tex
	_near_spr.texture = near_tex
	# тайлинг по горизонтали + вертикальная посадка «на горизонт» (низ кадра)
	# силуэты на «горизонте» (середина-низ кадра), чтобы читались в открытых зонах
	if far_tex:
		_far.motion_mirroring = Vector2(far_tex.get_width(), 0)
		_far_spr.position = Vector2(0, 520 - int(far_tex.get_height() * 0.82))
	if near_tex:
		_near.motion_mirroring = Vector2(near_tex.get_width(), 0)
		_near_spr.position = Vector2(0, 560 - int(near_tex.get_height() * 0.98))
	# атмосферная перспектива + подгон под ambient (силуэты светлее неба → читаются)
	var amb := TileDB.ambient(biome_id)
	_far_spr.modulate = Color(amb.r * 1.2, amb.g * 1.2, amb.b * 1.28, 0.62)
	_near_spr.modulate = Color(amb.r * 1.5, amb.g * 1.45, amb.b * 1.5, 0.9)

	# foreground (свисает сверху, полупрозрачный — не мешает геймплею)
	var fg_tex := TextureLoader.load_image_texture(DIR + theme + "_fg.png")
	_fg_spr.texture = fg_tex
	if fg_tex:
		_fg.motion_mirroring = Vector2(fg_tex.get_width(), 0)
		_fg_spr.position = Vector2(0, 0)
	# foreground в тени (тёмный силуэт), полупрозрачный — рамка, не помеха
	_fg_spr.modulate = Color(0.28, 0.30, 0.30, 0.66)

# Скрыть задник (напр. в туториале со своим фоновым изображением).
func set_shown(v: bool) -> void:
	if _sky_layer:
		_sky_layer.visible = v
	if _pbg:
		_pbg.visible = v
	if _fg_pbg:
		_fg_pbg.visible = v
