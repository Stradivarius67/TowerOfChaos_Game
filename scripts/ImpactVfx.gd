extends Sprite2D

# Одноразовый эффект из vfx-атласа (вспышка, облако пыли):
# расширяется, гаснет и удаляется.

var life := 0.35
var max_life := 0.35
var grow := 1.5
var base_scale := 0.3

static func spawn(parent: Node, tex: Texture2D, col: int, row: int, pos: Vector2,
		duration: float = 0.35, size: float = 0.3, tint: Color = Color.WHITE) -> void:
	var fx = load("res://scripts/ImpactVfx.gd").new()
	fx.texture = tex
	fx.region_enabled = true
	var cw := float(tex.get_width()) / 6.0
	var ch := float(tex.get_height()) / 5.0
	fx.region_rect = Rect2(roundf(col * cw) + 2, roundf(row * ch) + 2, floorf(cw) - 4, floorf(ch) - 4)
	fx.position = pos
	fx.life = duration
	fx.max_life = duration
	fx.base_scale = size
	fx.modulate = tint
	fx.rotation = randf() * TAU
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	fx.material = mat
	parent.add_child(fx)

func _process(delta: float) -> void:
	life -= delta
	if life <= 0:
		queue_free()
		return
	var t := 1.0 - life / max_life
	var s := base_scale * (1.0 + t * grow)
	scale = Vector2(s, s)
	modulate.a = 1.0 - t * t
