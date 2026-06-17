extends StaticBody2D
class_name AbilityGate

# ============================================================================
# AbilityGate (Задача 2) — барьер, снимаемый ТОЛЬКО нужной способностью.
# Закрыт — твёрдая преграда (слой стен), подсвечен цветом нужной способности:
# телеграф «сюда вернусь, когда получу умение». Открывается, когда
# AbilityManager.has_ability(required_ability): коллизия выключается, завеса гаснет.
#
# Гейт самодостаточен и не трогает процедурную генерацию: это standalone-узел,
# который Main/тест-сцена ставят в мировой позиции (центр барьера).
# ============================================================================

const AbilityManager = preload("res://scripts/AbilityManager.gd")

@export var required_ability: StringName = &"double_jump"
@export var size: Vector2 = Vector2(26, 128)

signal gate_opened(gate)

var _open := false
var _shape: CollisionShape2D
var _t := 0.0

func _ready() -> void:
	collision_layer = 1 # как стена — блокирует игрока и врагов
	collision_mask = 0
	_shape = CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	_shape.shape = rect
	add_child(_shape)
	if AbilityManager.instance:
		AbilityManager.instance.ability_granted.connect(_on_ability_granted)
	if AbilityManager.has_ability(required_ability):
		_set_open(true, false)

func _on_ability_granted(id: StringName) -> void:
	if id == required_ability and not _open:
		_set_open(true, true)

func is_open() -> bool:
	return _open

func _set_open(v: bool, announce: bool) -> void:
	_open = v
	if _shape:
		_shape.set_deferred("disabled", v)
	queue_redraw()
	if v and announce:
		gate_opened.emit(self)

func _gate_color() -> Color:
	var d := AbilityManager.data(required_ability)
	return d.get("color", Color.WHITE)

func _process(delta: float) -> void:
	_t += delta
	# подстраховка, если способность уже была получена до подписки на сигнал
	if not _open and AbilityManager.has_ability(required_ability):
		_set_open(true, false)
	if not _open:
		queue_redraw()

func _draw() -> void:
	if _open:
		return
	var c := _gate_color()
	var half := size * 0.5
	var pulse := 0.45 + 0.25 * sin(_t * 4.0)
	# энергозавеса + рамка цвета способности + руны-засечки
	draw_rect(Rect2(-half, size), Color(c.r, c.g, c.b, 0.2 + 0.12 * sin(_t * 4.0)), true)
	draw_rect(Rect2(-half, size), Color(c.r, c.g, c.b, pulse), false, 3.0)
	for i in range(1, 4):
		var y := -half.y + size.y * i / 4.0
		draw_line(Vector2(-half.x, y), Vector2(half.x, y), Color(c.r, c.g, c.b, pulse * 0.8), 2.0)
