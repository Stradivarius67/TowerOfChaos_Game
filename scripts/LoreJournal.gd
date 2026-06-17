extends Node

# ============================================================================
# LoreJournal (Задача 4) — собранные записи лора + флаги истории (StoryFlags).
#
# Синглтон в стиле Sfx/CombatFX (узел добавляет Main; состояние и API —
# статические, чтобы работать и без узла). Манифест записей — в LoreDB.
# Флаги истории меняют реплики бродячих NPC. Сериализуется в сейв похода
# (to_save_dict/from_save_dict, Задача 5).
# ============================================================================

const LoreDB = preload("res://scripts/LoreDB.gd")

signal lore_discovered(id: StringName)

static var instance: Node = null
static var _discovered: Dictionary = {} # id -> true
static var _flags: Dictionary = {}      # имя флага -> значение

func _ready() -> void:
	instance = self

func _exit_tree() -> void:
	if instance == self:
		instance = null

# --- записи -----------------------------------------------------------------
static func discover(id: StringName) -> bool:
	# true, если запись открыта впервые
	if not LoreDB.ENTRIES.has(id) or _discovered.has(id):
		return false
	_discovered[id] = true
	if instance:
		instance.lore_discovered.emit(id)
	return true

static func is_discovered(id: StringName) -> bool:
	return _discovered.has(id)

static func discovered_count() -> int:
	return _discovered.size()

# --- флаги истории ----------------------------------------------------------
static func set_flag(key: String, value: Variant) -> void:
	_flags[key] = value

static func get_flag(key: String, default_value: Variant = 0) -> Variant:
	return _flags.get(key, default_value)

static func reset() -> void:
	_discovered = {}
	_flags = {}

# --- сериализация -----------------------------------------------------------
static func to_save_dict() -> Dictionary:
	var ids: Array = []
	for k in _discovered.keys():
		ids.append(str(k))
	return { "discovered": ids, "flags": _flags.duplicate() }

static func from_save_dict(d: Dictionary) -> void:
	_discovered = {}
	for k in d.get("discovered", []):
		_discovered[StringName(k)] = true
	_flags = (d.get("flags", {}) as Dictionary).duplicate()
