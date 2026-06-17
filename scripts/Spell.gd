extends Node2D
class_name MinervaBolt

# «Молния Минервы» — заклинание Максимуса.
# Движется сама; попадания по врагам/боссу и стенам проверяет Main.

const TextureLoader = preload("res://scripts/TextureLoader.gd")
const BOLT_PATH := "res://assets/sprites/spell-bolt-spritesheet.png"

var velocity := Vector2.ZERO
var damage := 30
var pierce := 1
var life := 1.4
var anim_t := 0.0
var dead := false
var behavior := "bolt"          # bolt | blast | frost | arc
var color := Color(0.55, 0.75, 1.0)
var radius := 0.0               # blast: радиус взрыва по площади
var slow := 0.0                 # frost: длительность замедления врага
var sprite: Sprite2D
var bolt_tex: Texture2D

func _ready() -> void:
	bolt_tex = TextureLoader.load_image_texture(BOLT_PATH)
	if bolt_tex:
		sprite = Sprite2D.new()
		sprite.texture = bolt_tex
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.region_enabled = true
		sprite.centered = true
		# заклинания крупнее, если бьют по площади
		var sc := 0.24 * (1.0 + radius / 160.0)
		sprite.scale = Vector2(sc, sc)
		sprite.modulate = color
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		sprite.material = mat
		add_child(sprite)

func _process(delta: float) -> void:
	anim_t += delta
	life -= delta
	position += velocity * delta
	if life <= 0:
		# не освобождаем себя сами — Main подметает по флагу dead
		dead = true
		visible = false
		return
	_update_sprite()
	queue_redraw()

func rect() -> Rect2:
	return Rect2(global_position.x - 10, global_position.y - 10, 20, 20)

func explode() -> void:
	if dead:
		return
	dead = true
	queue_free()

func _draw() -> void:
	if sprite:
		return
	var d := velocity.normalized() if velocity.length() > 1.0 else Vector2.RIGHT
	var perp := Vector2(-d.y, d.x)
	# шлейф вдоль направления полёта (работает и для вертикальных выстрелов)
	for i in range(5):
		var off: Vector2 = -d * (8.0 + i * 9.0) + perp * sin(anim_t * 30 + i) * 2.0
		var a: float = 0.42 - i * 0.08
		draw_circle(off, 7.0 - i, Color(0.55, 0.75, 1.0, a))
	# ядро молнии
	draw_circle(Vector2.ZERO, 9, Color(0.45, 0.7, 1.0, 0.55))
	draw_circle(Vector2.ZERO, 5.5, Color(0.85, 0.93, 1.0, 0.95))
	draw_circle(d * 2.0, 2.2, Color(1, 1, 1, 1))
	# золотые искры Минервы
	for i in range(3):
		var a2 := anim_t * 14.0 + i * TAU / 3.0
		var p := Vector2(cos(a2), sin(a2)) * 12.0
		draw_circle(p, 1.6, Color(0.95, 0.82, 0.4, 0.85))

func _update_sprite() -> void:
	if not sprite or not bolt_tex:
		return
	var d := velocity.normalized() if velocity.length() > 1.0 else Vector2.RIGHT
	sprite.rotation = d.angle()
	var cw := float(bolt_tex.get_width()) / 6.0
	var ch := float(bolt_tex.get_height())
	var col := int(anim_t * 18.0) % 6
	sprite.region_rect = Rect2(col * cw + 2, 2, cw - 4, ch - 4)
