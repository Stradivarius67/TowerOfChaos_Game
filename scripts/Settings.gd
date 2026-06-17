extends RefCounted

# Глобальные настройки игры (статические — работают и в CLI-тестах без автозагрузок).
# Сохраняются в user://settings.cfg.

const PATH := "user://settings.cfg"
const DIFFICULTY_NAMES := ["Легионер-новобранец", "Ветеран", "Преторианец"]

static var music_volume := 0.8   # 0..1
static var sfx_volume := 0.9     # 0..1
static var difficulty := 1       # 0 легко / 1 норма / 2 тяжко
static var fov := 1.45           # зум камеры: меньше — шире обзор
static var brightness := 1.0     # 0.6..1.4
static var loaded := false

static func enemy_hp_mult() -> float:
	return [0.7, 1.0, 1.4][clampi(difficulty, 0, 2)]

static func enemy_dmg_mult() -> float:
	return [0.6, 1.0, 1.45][clampi(difficulty, 0, 2)]

static func load_cfg() -> void:
	if loaded:
		return
	loaded = true
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	music_volume = clampf(float(cfg.get_value("audio", "music_volume", music_volume)), 0.0, 1.0)
	sfx_volume = clampf(float(cfg.get_value("audio", "sfx_volume", sfx_volume)), 0.0, 1.0)
	difficulty = clampi(int(cfg.get_value("game", "difficulty", difficulty)), 0, 2)
	fov = clampf(float(cfg.get_value("video", "fov", fov)), 1.0, 2.0)
	brightness = clampf(float(cfg.get_value("video", "brightness", brightness)), 0.5, 1.5)

static func save_cfg() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "music_volume", music_volume)
	cfg.set_value("audio", "sfx_volume", sfx_volume)
	cfg.set_value("game", "difficulty", difficulty)
	cfg.set_value("video", "fov", fov)
	cfg.set_value("video", "brightness", brightness)
	cfg.save(PATH)
