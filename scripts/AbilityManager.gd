extends Node

# ============================================================================
# AbilityManager — авторитетный реестр способностей героя (Задача 2).
#
# Синглтон в стиле Sfx/CombatFX (узел добавляет Main). НЕ engine-autoload:
# автозагрузчики не создаются в CLI-смоук-тестах. Состояние и has()/grant()
# сделаны СТАТИЧЕСКИМИ — гейты и тесты могут спрашивать реестр даже без узла;
# узел нужен лишь для сигнала ability_granted.
#
# Данные способностей — в манифесте ABILITIES (словарь, идиома проекта вместо
# .tres). Движение героя НЕ переписывается: Player по-прежнему держит свои
# can_double/air_dash/wall_claw, а менеджер — единый источник правды для гейтов
# и сохранений (to_save_dict/from_save_dict, см. Задачу 5).
# ============================================================================

signal ability_granted(id: StringName)

# id -> метаданные. unlocks_tag — тип гейта, который снимает способность;
# player_flag — поле в Player, включающее саму механику.
const ABILITIES := {
	&"double_jump": {
		"name": "Крылья Меркурия", "desc": "двойной прыжок — [W] в воздухе",
		"unlocks_tag": &"gate_high", "color": Color(1.0, 0.82, 0.36), "player_flag": "can_double"
	},
	&"air_dash": {
		"name": "Шаг Хаоса", "desc": "рывок в воздухе — [K]",
		"unlocks_tag": &"gate_wide", "color": Color(0.85, 0.5, 1.0), "player_flag": "air_dash"
	},
	&"wall_cling": {
		"name": "Коготь Башни", "desc": "цепляйся за стену и прыгай — [W]",
		"unlocks_tag": &"gate_wall", "color": Color(0.4, 1.0, 0.95), "player_flag": "wall_claw"
	},
}

# Свиток-пикап (scrollD/A/W) -> id способности.
const SCROLL_ABILITY := { "scrollD": &"double_jump", "scrollA": &"air_dash", "scrollW": &"wall_cling" }

static var instance: Node = null
static var _unlocked: Dictionary = {} # StringName -> true

func _ready() -> void:
	instance = self

func _exit_tree() -> void:
	if instance == self:
		instance = null

# --- API ---------------------------------------------------------------------
static func has_ability(id: StringName) -> bool:
	return bool(_unlocked.get(id, false))

static func grant(id: StringName) -> bool:
	# true, если способность открыта впервые
	if not ABILITIES.has(id) or _unlocked.has(id):
		return false
	_unlocked[id] = true
	if instance:
		instance.ability_granted.emit(id)
	return true

static func reset() -> void:
	_unlocked = {}

static func ability_for_scroll(scroll: String) -> StringName:
	return SCROLL_ABILITY.get(scroll, &"")

static func data(id: StringName) -> Dictionary:
	return ABILITIES.get(id, {})

# --- сериализация (для SaveManager, Задача 5) --------------------------------
static func to_save_dict() -> Dictionary:
	var ids: Array = []
	for k in _unlocked.keys():
		ids.append(str(k))
	return { "unlocked": ids }

static func from_save_dict(d: Dictionary) -> void:
	_unlocked = {}
	for k in d.get("unlocked", []):
		_unlocked[StringName(k)] = true
