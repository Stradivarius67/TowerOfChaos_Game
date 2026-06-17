extends Node

# ============================================================================
# CombatFX — централизованная «сочность» боя: хитстоп (freeze-frame) и тряска
# камеры. Вызывается из любого места статически: CombatFX.hit_stop(...),
# CombatFX.shake(...).
#
# Реализован как СИНГЛТОН-УЗЕЛ в стиле Sfx.gd (static var instance, узел
# добавляет Main). НЕ engine-autoload намеренно: автозагрузчики не создаются
# в CLI-смоук-тестах (--script SceneTree), и Main вызывал бы отсутствующий
# синглтон. При отсутствии узла все вызовы — тихий no-op.
#
# Хитстоп замедляет Engine.time_scale; тряска и восстановление хитстопа
# считаются по РЕАЛЬНОМУ времени (Time.get_ticks_usec), поэтому тряска не
# «залипает», пока время замедлено.
# ============================================================================

static var instance: Node = null

# Во сколько раз замедляется время на хитстопе и потолок силы тряски (для @export-настройки).
@export var hitstop_scale := 0.06
@export var shake_max := 9.0

var _camera: Camera2D
var _shake_amount := 0.0
var _shake_decay := 0.0
var _shake_time := 0.0
var _hitstop_until_us := 0
var _last_us := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS # работать и на паузе, и во время хитстопа
	_last_us = Time.get_ticks_usec()
	instance = self

func _exit_tree() -> void:
	if instance == self:
		Engine.time_scale = 1.0 # не оставить мир в замедлении при выгрузке
		instance = null

# --- статический API ---------------------------------------------------------
static func set_camera(cam: Camera2D) -> void:
	if instance:
		instance._camera = cam

static func hit_stop(duration: float) -> void:
	if instance:
		instance._hit_stop(duration)

static func shake(amount: float, duration: float) -> void:
	if instance:
		instance._shake(amount, duration)

# Удобный комбо-вызов «весомого попадания»: хитстоп + тряска разом.
static func impact(hitstop: float, shake_amount: float, shake_time := 0.14) -> void:
	if instance:
		instance._hit_stop(hitstop)
		instance._shake(shake_amount, shake_time)

# --- реализация --------------------------------------------------------------
func _hit_stop(duration: float) -> void:
	if duration <= 0.0:
		return
	Engine.time_scale = hitstop_scale
	_hitstop_until_us = maxi(_hitstop_until_us, Time.get_ticks_usec() + int(duration * 1_000_000.0))

func _shake(amount: float, duration: float) -> void:
	if amount <= 0.0 or duration <= 0.0:
		return
	_shake_amount = clampf(maxf(_shake_amount, amount), 0.0, shake_max)
	_shake_time = maxf(_shake_time, duration)
	_shake_decay = _shake_amount / maxf(duration, 0.01)

func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var rdelta := float(now - _last_us) / 1_000_000.0
	_last_us = now
	# восстановление хитстопа — по реальному времени, иначе при time_scale≈0 не вернётся
	if Engine.time_scale < 1.0 and now >= _hitstop_until_us:
		Engine.time_scale = 1.0
	if not is_instance_valid(_camera):
		return
	if _shake_time > 0.0:
		_shake_time -= rdelta
		_shake_amount = maxf(0.0, _shake_amount - _shake_decay * rdelta)
		_camera.offset = Vector2(randf_range(-_shake_amount, _shake_amount), randf_range(-_shake_amount, _shake_amount))
	elif _camera.offset != Vector2.ZERO:
		_camera.offset = _camera.offset.lerp(Vector2.ZERO, minf(1.0, 20.0 * rdelta))
		if _camera.offset.length() < 0.4:
			_camera.offset = Vector2.ZERO
