extends SceneTree

const LevelGenerator = preload("res://scripts/LevelGenerator.gd")

const COURTYARD := LevelGenerator.BIOME_COURTYARD
const ORC := LevelGenerator.BIOME_ORC

# Полный маршрут истории: пролог (застава/двор/орк) + спринтовые ярусы.
# can_double/can_dash отмечают, какие способности игрок УЖЕ получил к этой
# стадии (свитки лежат в biome 0 — двойной прыжок, biome 1 — рывок в воздухе).
const SPRINT := [
	{ "kind": "level", "biome": 11, "boss": "" },
	{ "kind": "arena", "biome": 11, "boss": "tentacle_legionary" },
	{ "kind": "level", "biome": 0, "boss": "" },
	{ "kind": "arena", "biome": 0, "boss": "gargoyle" },
	{ "kind": "level", "biome": 1, "boss": "" },
	{ "kind": "arena", "biome": 1, "boss": "reaper" },
	{ "kind": "level", "biome": 2, "boss": "" },
	{ "kind": "arena", "biome": 2, "boss": "mantis" },
	{ "kind": "level", "biome": 6, "boss": "" },
	{ "kind": "arena", "biome": 6, "boss": "gorgon" },
	{ "kind": "level", "biome": 3, "boss": "" },
	{ "kind": "arena", "biome": 3, "boss": "soul" },
	{ "kind": "level", "biome": 7, "boss": "" },
	{ "kind": "level", "biome": 8, "boss": "" },
	{ "kind": "level", "biome": 9, "boss": "" },
	{ "kind": "level", "biome": 10, "boss": "" },
	{ "kind": "level", "biome": 4, "boss": "" },
	{ "kind": "arena", "biome": 5, "boss": "hex" }
]

# Пролог истории до спринта: до него у героя НЕТ ни одной способности.
const STORY_PREFIX := [
	{ "kind": "level", "biome": COURTYARD, "boss": "" },
	{ "kind": "arena", "biome": COURTYARD, "boss": "orc_samurai" }
]

func _check_route(label: String, route: Array, start_seed: int) -> void:
	# симулируем прогрессию способностей и проверяем достижимость каждого уровня
	# ровно с тем набором умений, который есть у игрока на входе в стадию
	var can_double := false
	var can_dash := false
	for i in range(route.size()):
		var stage: Dictionary = route[i]
		var arena := str(stage["kind"]) == "arena"
		var biome := int(stage["biome"])
		var level: Dictionary = LevelGenerator.generate(start_seed + i, biome, arena, str(stage["boss"]), can_double, can_dash)
		assert(int(level["w"]) > 0 and int(level["h"]) > 0)
		assert(level["spawn"] is Vector2)
		assert((level["exit"] is Vector2) or bool(level["is_arena"]))
		if arena:
			assert(level["boss_spawn"] is Vector2 and str(level["boss"]) != "")
		else:
			assert(level["enemies"].size() > 0)
			# жёсткая гарантия: выход и свитки достижимы текущим прыжком героя
			assert(LevelGenerator._validate(level, can_double, can_dash),
				"%s: стадия %d (biome %d) недостижима при can_double=%s" % [label, i, biome, str(can_double)])
		# свитки яруса открывают способности для ПОСЛЕДУЮЩИХ стадий
		if biome == 0:
			can_double = true
		elif biome == 1:
			can_dash = true

func _init() -> void:
	# Внутренний двор в истории генерируется без двойного прыжка — главный баг
	for s in range(24):
		var court: Dictionary = LevelGenerator.generate(4200 + s, COURTYARD, false, "", false, false)
		assert(LevelGenerator._validate(court, false, false),
			"Внутренний двор недостижим одиночным прыжком (seed %d)" % s)

	_check_route("story", STORY_PREFIX + SPRINT, 1000)
	_check_route("sprint", SPRINT, 5000)

	# разнообразие: на 40 сидах должны встретиться все три стиля раскладки
	var styles := {}
	for s in range(40):
		var lv: Dictionary = LevelGenerator.generate(s * 331 + 7, s % 5)
		styles[int(lv.get("style", 0))] = true
		assert(lv["enemies"].size() > 0)
	assert(styles.size() == 3, "должны генерироваться все 3 стиля, найдено: %d" % styles.size())
	print("STAGE_SMOKE_OK styles=%s" % str(styles.keys()))
	quit()
