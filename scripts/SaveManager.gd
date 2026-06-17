extends RefCounted

# ============================================================================
# SaveManager (Задача 5, адаптация под роглайт) — сейв ПОХОДА между стадиями.
#
# Статическая утилита в стиле Settings.gd (не autoload, не нода): пишет/читает
# user://savegame.cfg через ConfigFile. Сохраняются ТОЛЬКО данные, не ноды.
# Содержимое собирает Main из менеджеров и героя:
#   { mode, stage_index, defeated_bosses, player: Player.to_save_dict(),
#     abilities: AbilityManager.to_save_dict() }.
# Сейв пишется на переходе между стадиями — поход можно продолжить после выхода.
# ============================================================================

const SAVE_PATH := "user://savegame.cfg"

static func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

static func save_run(data: Dictionary) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("run", "data", data)
	cfg.save(SAVE_PATH)

static func load_run() -> Dictionary:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return {}
	var d = cfg.get_value("run", "data", {})
	return d if d is Dictionary else {}

static func clear() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
