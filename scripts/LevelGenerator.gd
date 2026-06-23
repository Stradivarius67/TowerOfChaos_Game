extends RefCounted
class_name TowerLevelGenerator

const TILE_EMPTY := 0
const TILE_SOLID := 1
const TILE_PLATFORM := 2
const TILE_SPIKE := 3
const TILE_FAKE := 4 # выглядит как стена, но проходима насквозь — секреты в стиле Hollow Knight

const BIOME_COURTYARD := 12 # Внутренний двор Башни (светлый)
const BIOME_ORC := 13       # Чертоги Орочьего Сёгуна (азиатский)

const BIOMES := [
	{
		"name": "Катакомбы Башни", "sub": "Ярус I", "song": "catacombs",
		"wall": "#262238", "wall_dark": "#1a1728", "edge": "#453e60", "inner": "#100d1a", "platform": "#6d6687",
		"enemy_pool": ["skel", "skel", "imp"]
	},
	{
		"name": "Казармы Легиона", "sub": "Ярус II", "song": "barracks",
		"wall": "#3a2e24", "wall_dark": "#281f18", "edge": "#5e4a34", "inner": "#171009", "platform": "#8a6a42",
		"enemy_pool": ["skel", "cult", "archer", "bomber", "skel"]
	},
	{
		"name": "Затопленные Сады", "sub": "Ярус III", "song": "catacombs",
		"wall": "#1c3326", "wall_dark": "#122218", "edge": "#33593f", "inner": "#0a1810", "platform": "#4d7c56",
		"enemy_pool": ["imp", "archer", "bomber", "cult", "skel"]
	},
	{
		"name": "Обсерватория Душ", "sub": "Ярус IV", "song": "sanctum",
		"wall": "#16263e", "wall_dark": "#0e1828", "edge": "#2e4a6e", "inner": "#0a1220", "platform": "#3f6f96",
		"enemy_pool": ["cult", "archer", "imp", "bomber", "cult"]
	},
	{
		"name": "Святилище Хаоса", "sub": "Ярус V", "song": "sanctum",
		"wall": "#33142e", "wall_dark": "#220d1f", "edge": "#5c2350", "inner": "#160820", "platform": "#8a3d70",
		"enemy_pool": ["cult", "imp", "archer", "bomber", "skel", "cult"]
	},
	{
		"name": "Тронный Зал Гекса", "sub": "Вершина Башни", "song": "sanctum",
		"wall": "#2c1030", "wall_dark": "#1c0a20", "edge": "#542060", "inner": "#130618", "platform": "#7a3388",
		"enemy_pool": []
	},
	{
		"name": "Лес Горгоны", "sub": "Изумрудная Чаща", "song": "forest",
		"wall": "#2c4a26", "wall_dark": "#1b2f16", "edge": "#4c7a38", "inner": "#101e0c", "platform": "#5e8a48",
		"enemy_pool": ["imp", "cult", "bomber", "archer", "imp"]
	},
	{
		"name": "Крипта Эха", "sub": "Забытый склеп", "song": "catacombs",
		"wall": "#17383a", "wall_dark": "#0d2225", "edge": "#2e7274", "inner": "#071113", "platform": "#5d928f",
		"enemy_pool": ["guard", "wraith", "skel", "archer", "guard"]
	},
	{
		"name": "Лунный Акведук", "sub": "Серебряные воды", "song": "forest",
		"wall": "#1c2d45", "wall_dark": "#101a2b", "edge": "#486d95", "inner": "#08101d", "platform": "#6f8fba",
		"enemy_pool": ["harpy", "lamia", "archer", "sentinel", "harpy"]
	},
	{
		"name": "Кузня Титанов", "sub": "Огненные недра", "song": "barracks",
		"wall": "#452214", "wall_dark": "#29120b", "edge": "#9a4a22", "inner": "#160805", "platform": "#b06132",
		"enemy_pool": ["guard", "bomber", "sentinel", "lamia", "guard"]
	},
	{
		"name": "Библиотека Забвения", "sub": "Архив проклятий", "song": "sanctum",
		"wall": "#2c1b40", "wall_dark": "#190f26", "edge": "#69468d", "inner": "#0f0718", "platform": "#8d64a8",
		"enemy_pool": ["wraith", "sentinel", "cult", "harpy", "lamia"]
	},
	{
		"name": "Предместье Черной башни", "sub": "Оскверненные улицы", "song": "barracks",
		"wall": "#3f332b", "wall_dark": "#241b1a", "edge": "#765f42", "inner": "#201819", "platform": "#9a7046",
		"enemy_pool": ["skel", "guard", "archer", "cult", "bomber", "imp"]
	},
	{
		"name": "Внутренний двор Башни", "sub": "Залитые солнцем галереи", "song": "barracks",
		"wall": "#c9b890", "wall_dark": "#a3906a", "edge": "#efe0bb", "inner": "#5f5b54", "platform": "#d8c79c",
		"enemy_pool": ["skel", "archer", "guard", "cult"]
	},
	{
		"name": "Чертоги Орочьего Сёгуна", "sub": "Тайная пагода", "song": "sanctum",
		"wall": "#5a2230", "wall_dark": "#3a1420", "edge": "#caa24a", "inner": "#2a1418", "platform": "#7a3a44",
		"enemy_pool": ["guard", "skel"]
	}
]

static func biome_data(index: int) -> Dictionary:
	return BIOMES[clampi(index, 0, BIOMES.size() - 1)]

static func _rng_shuffle(arr: Array, rng: RandomNumberGenerator) -> Array:
	# детерминированная тасовка Фишера-Йетса с засеянным RNG
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp
	return arr

static func _idx(x: int, y: int, w: int) -> int:
	return y * w + x

static func _set_tile(grid: Array, w: int, h: int, x: int, y: int, tile: int) -> void:
	if x <= 0 or y <= 0 or x >= w - 1 or y >= h - 1:
		return
	grid[_idx(x, y, w)] = tile

static func _carve(grid: Array, w: int, h: int, x: int, y: int, rw: int, rh: int) -> void:
	for yy in range(y, y + rh):
		for xx in range(x, x + rw):
			_set_tile(grid, w, h, xx, yy, TILE_EMPTY)

static func _floor_spot(grid: Array, w: int, room: Dictionary, guess_x: int) -> Vector2:
	var tx: int = clampi(guess_x, int(room["x"]) + 1, int(room["x"]) + int(room["w"]) - 2)
	for ty in range(int(room["y"]) + int(room["h"]) - 1, int(room["y"]), -1):
		var here: int = int(grid[_idx(tx, ty, w)])
		var below: int = int(grid[_idx(tx, ty + 1, w)])
		if here == TILE_EMPTY and (below == TILE_SOLID or below == TILE_PLATFORM):
			return Vector2(tx * 32 + 16, (ty + 1) * 32)
	return Vector2(tx * 32 + 16, (int(room["y"]) + int(room["h"])) * 32)

# can_double/can_dash — РЕАЛЬНЫЕ способности игрока на момент входа в уровень.
# Проверка достижимости должна совпадать с тем, что игрок умеет ПРЯМО СЕЙЧАС,
# а не угадываться по индексу биома: иначе в режиме истории «Внутренний двор»
# (biome 12) валидируется как поздний ярус с двойным прыжком, которого у героя
# ещё нет, и платформы оказываются слишком высокими для одиночного прыжка.
# difficulty 0..1 — прогресс похода: задаёт ВОЗРАСТАЮЩУЮ плотность врагов
# (старт редкий, дальше гуще). По умолчанию 0.4 — для смоук-тестов/прямых вызовов.
static func generate(seed_value: int, biome: int = 0, arena: bool = false, boss_kind: String = "",
		can_double: bool = false, can_dash: bool = false, difficulty: float = 0.4) -> Dictionary:
	if arena:
		return _generate_arena(biome, boss_kind)
	# перегенерация, пока уровень не пройдёт проверку достижимости
	for attempt in range(16):
		var level := _generate_level(seed_value + attempt * 7919, biome, difficulty)
		if _validate(level, can_double, can_dash):
			return level
	return _generate_level(seed_value, biome, difficulty)

# Проверка проходимости BFS-ом по модели прыжка. Вертикальный охват жёстко
# привязан к способностям героя: одиночный прыжок поднимает ~153px ≈ 4.7 тайла,
# поэтому без двойного прыжка base_up = 4 (5 тайлов = 160px уже недостижимы).
# Двойной прыжок добавляет высоты (base_up = 7), рывок в воздухе — дальности.
static func _validate(level: Dictionary, can_double: bool = false, can_dash: bool = false) -> bool:
	var w := int(level["w"])
	var h := int(level["h"])
	var grid: Array = level["grid"]
	var reach_x := 9 if (can_double and can_dash) else (8 if can_double else 6)
	var base_up := 7 if can_double else 4
	var fall_reach := 16 if can_double else 14

	var standable := func(x: int, y: int) -> bool:
		if x < 1 or y < 1 or x >= w - 1 or y >= h - 1:
			return false
		if int(grid[y * w + x]) == TILE_SOLID:
			return false
		var below := int(grid[(y + 1) * w + x])
		return below == TILE_SOLID or below == TILE_PLATFORM

	var clear_line := func(x0: int, y0: int, x1: int, y1: int) -> bool:
		var n: int = max(abs(x1 - x0), abs(y1 - y0))
		for i in range(1, n):
			var x := int(round(x0 + (x1 - x0) * float(i) / n))
			var y := int(round(y0 + (y1 - y0) * float(i) / n))
			if x >= 0 and y >= 0 and x < w and y < h and int(grid[y * w + x]) == TILE_SOLID:
				return false
		return true

	var spawn: Vector2 = level["spawn"]
	var sx := int(spawn.x / 32.0)
	var sy := int(spawn.y / 32.0) - 1
	while sy < h - 2 and not standable.call(sx, sy):
		sy += 1
	if not standable.call(sx, sy):
		return false

	var seen := PackedByteArray()
	seen.resize(w * h)
	var queue: Array[Vector2i] = [Vector2i(sx, sy)]
	seen[sy * w + sx] = 1
	while not queue.is_empty():
		var cur: Vector2i = queue.pop_back()
		for dx in range(-reach_x, reach_x + 1):
			var max_up: int = max(0, base_up - int(ceil(abs(dx) * 0.55)))
			for dy in range(-max_up, fall_reach + 1):
				var nx := cur.x + dx
				var ny := cur.y + dy
				if nx < 1 or ny < 1 or nx >= w - 1 or ny >= h - 1:
					continue
				if seen[ny * w + nx] == 1 or not standable.call(nx, ny):
					continue
				if not clear_line.call(cur.x, cur.y - 1, nx, ny - 1):
					continue
				seen[ny * w + nx] = 1
				queue.append(Vector2i(nx, ny))

	# цели: выход и свитки способностей (допуск 2 тайла)
	var targets: Array[Vector2] = [level["exit"]]
	for p in level["pickups"]:
		if str(p["type"]).begins_with("scroll") or str(p["type"]) == "shield":
			targets.append(p["position"])
	for target in targets:
		var tx := int(target.x / 32.0)
		var ty := int(target.y / 32.0)
		var ok := false
		for dy in range(-2, 3):
			for dx in range(-2, 3):
				var x := tx + dx
				var y := ty + dy
				if x >= 0 and y >= 0 and x < w and y < h and seen[y * w + x] == 1:
					ok = true
		if not ok:
			return false
	return true

# Классическая цепь комнат слева направо (big = большие залы)
static func _layout_chain(rng: RandomNumberGenerator, grid: Array, w: int, h: int,
		rooms: Array[Dictionary], corridors: Array[Dictionary], biome: int, big: bool) -> void:
	var x := 3
	var prev: Dictionary = {}
	var room_count := 7 if big else 10 + mini(biome, 3)
	for i in range(room_count):
		var rw := rng.randi_range(24, 32) if big else rng.randi_range(13, 22)
		var rh := rng.randi_range(15, 20) if big else rng.randi_range(9, 16)
		var base_y := int(h / 2) - 6 if prev.is_empty() else int(prev["y"]) + rng.randi_range(-9, 9)
		var ry := clampi(base_y, 3, h - 4 - rh)
		var room: Dictionary = { "x": x, "y": ry, "w": rw, "h": rh }
		_carve(grid, w, h, x, ry, rw, rh)
		rooms.append(room)

		if not prev.is_empty():
			var ay := int(prev["y"]) + int(prev["h"]) - 4
			var bx := int(room["x"]) + 1
			var by := int(room["y"]) + int(room["h"]) - 4
			var cx0 := int(prev["x"]) + int(prev["w"]) - 1
			_carve(grid, w, h, cx0, ay, bx + 4 - cx0, 4)
			corridors.append({ "x0": cx0, "x1": bx + 4, "y": ay })
			var top: int = min(ay, by)
			var bot: int = max(ay, by)
			_carve(grid, w, h, bx, top, 4, bot - top + 4)
			for yy in range(top + 3, bot, 3):
				for k in range(1, 4):
					_set_tile(grid, w, h, bx + k, yy, TILE_PLATFORM)

		prev = room
		x += rw + rng.randi_range(2, 5)
		if x > w - 26 and i < room_count - 1:
			break

# Вертикальная башня: комнаты снизу вверх, шахты с платформами
static func _layout_vertical(rng: RandomNumberGenerator, grid: Array, w: int, h: int,
		rooms: Array[Dictionary]) -> void:
	var y := h - 4
	var prev: Dictionary = {}
	for i in range(9):
		var rw := rng.randi_range(14, mini(26, w - 8))
		var rh := rng.randi_range(8, 12)
		var rx: int
		if prev.is_empty():
			rx = rng.randi_range(3, w - 4 - rw)
		else:
			# гарантируем горизонтальное перекрытие с предыдущей комнатой ≥ 6 тайлов
			var lo: int = maxi(3, int(prev["x"]) - (rw - 6))
			var hi: int = mini(w - 4 - rw, int(prev["x"]) + int(prev["w"]) - 6)
			rx = clampi(int(prev["x"]) + rng.randi_range(-9, 9), lo, maxi(lo, hi))
		var ry := y - rh
		if ry < 3:
			break
		var room: Dictionary = { "x": rx, "y": ry, "w": rw, "h": rh }
		_carve(grid, w, h, rx, ry, rw, rh)
		rooms.append(room)

		if not prev.is_empty():
			# шахта вниз к предыдущей (нижней) комнате
			var sx_lo: int = maxi(rx, int(prev["x"])) + 1
			var sx_hi: int = mini(rx + rw, int(prev["x"]) + int(prev["w"])) - 4
			var sx: int = rng.randi_range(sx_lo, maxi(sx_lo, sx_hi))
			var top := ry + rh - 1
			var bot := int(prev["y"]) + 1
			_carve(grid, w, h, sx, top, 3, bot - top + 2)
			# лестница из платформ — от шахты до самого пола нижней комнаты,
			# иначе до потолочного лаза не допрыгнуть
			var floor_row := int(prev["y"]) + int(prev["h"]) - 1
			var yy := top + 3
			while yy < floor_row:
				for k in range(3):
					_set_tile(grid, w, h, sx + k, yy, TILE_PLATFORM)
				yy += 3

		prev = room
		y = ry - rng.randi_range(2, 4)

static func _generate_level(seed_value: int, biome: int, difficulty: float = 0.4) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	# три стиля раскладки — уровни заметно различаются между собой
	var style := rng.randi_range(0, 2) # 0 цепь комнат, 1 вертикальная башня, 2 большие залы
	var w := 150 + mini(biome, 4) * 10
	var h := 46
	if style == 1:
		w = 78
		h = 112
	var grid: Array = []
	grid.resize(w * h)
	grid.fill(TILE_SOLID)

	var rooms: Array[Dictionary] = []
	var corridors: Array[Dictionary] = [] # горизонтальные тоннели — место для ловушек на пути
	if style == 1:
		_layout_vertical(rng, grid, w, h, rooms)
	else:
		_layout_chain(rng, grid, w, h, rooms, corridors, biome, style == 2)

	for room in rooms:
		var floor_row := int(room["y"]) + int(room["h"])
		var layers := int((int(room["h"]) - 4) / 4)
		for layer in range(1, layers + 1):
			var py := floor_row - 4 * layer - 1
			if py <= int(room["y"]) + 1:
				break
			var px := int(room["x"]) + rng.randi_range(2, max(2, int(room["w"]) - 7))
			for k in range(4):
				_set_tile(grid, w, h, px + k, py, TILE_PLATFORM)

	var branch_rooms: Array[Dictionary] = []
	var branch_candidates: Array[Dictionary] = []
	if style != 1: # в вертикальной башне боковых комнат нет
		branch_candidates.assign(rooms.slice(2, rooms.size() - 1))
	for i in range(mini(2, branch_candidates.size())):
		var parent: Dictionary = branch_candidates[rng.randi_range(0, branch_candidates.size() - 1)]
		if int(parent["y"]) <= 12:
			continue
		var bw := rng.randi_range(7, 11)
		var bh := rng.randi_range(5, 7)
		var bx := clampi(int(parent["x"]) + int(parent["w"] / 2) - int(bw / 2), 3, w - 4 - bw)
		var by := int(parent["y"]) - bh - 3
		if by < 3:
			continue
		var branch: Dictionary = { "x": bx, "y": by, "w": bw, "h": bh }
		_carve(grid, w, h, bx, by, bw, bh)
		var shaft_x := bx + int(bw / 2)
		_carve(grid, w, h, shaft_x - 1, by + bh, 3, int(parent["y"]) - (by + bh) + 1)
		for yy in range(by + bh + 2, int(parent["y"]) + 3, 3):
			for k in range(-1, 2):
				_set_tile(grid, w, h, shaft_x + k, yy, TILE_PLATFORM)
		branch_rooms.append(branch)

	var first: Dictionary = rooms[0]
	var last: Dictionary = rooms[rooms.size() - 1]
	var spawn := _floor_spot(grid, w, first, int(first["x"]) + 2)
	var exit := _floor_spot(grid, w, last, int(last["x"]) + int(last["w"]) - 3)

	for room in rooms:
		if room == first or room == last or int(room["w"]) < 15 or rng.randf() > 0.7:
			continue
		var strips := 1 + (1 if int(room["w"]) > 20 else 0)
		for s in range(strips):
			var sx := int(room["x"]) + rng.randi_range(3, int(room["w"]) - 7)
			var sy := int(room["y"]) + int(room["h"]) - 1
			for k in range(rng.randi_range(2, 4)):
				if int(grid[_idx(sx + k, sy, w)]) == TILE_SOLID and int(grid[_idx(sx + k, sy - 1, w)]) == TILE_EMPTY:
					_set_tile(grid, w, h, sx + k, sy - 1, TILE_SPIKE)

	# шипы на полу соединительных тоннелей — на гарантированном пути героя
	for c in corridors:
		if rng.randf() > 0.6:
			continue
		var trap_len := rng.randi_range(2, 3)
		var lo := int(c["x0"]) + 2
		var hi := int(c["x1"]) - 2 - trap_len
		if hi <= lo:
			continue
		var tx := rng.randi_range(lo, hi)
		var fy := int(c["y"]) + 3 # нижний ряд тоннеля
		for k in range(trap_len):
			if fy + 1 < h and int(grid[_idx(tx + k, fy + 1, w)]) == TILE_SOLID \
					and int(grid[_idx(tx + k, fy, w)]) == TILE_EMPTY:
				_set_tile(grid, w, h, tx + k, fy, TILE_SPIKE)

	var enemies: Array[Dictionary] = []
	var pool: Array = biome_data(biome)["enemy_pool"]
	# ВОЗРАСТАЮЩАЯ прогрессия: базовая плотность растёт с difficulty (0..1)
	var dens := 1 + int(round(difficulty * 3.0))
	for i in range(1, rooms.size()):
		var room: Dictionary = rooms[i]
		# на старте часть комнат пустые — «дыхание», без кучи врагов сразу
		if difficulty < 0.25 and rng.randf() < 0.45:
			continue
		var count := dens + rng.randi_range(0, 1) + (1 if int(room["w"]) > 18 and difficulty > 0.35 else 0)
		for j in range(count):
			# равномерно по ширине комнаты + джиттер — враги не сваливаются в кучу
			var frac := (float(j) + 0.5) / float(count)
			var tx := int(room["x"]) + 2 + int(frac * float(int(room["w"]) - 4)) + rng.randi_range(-1, 1)
			var spot := _floor_spot(grid, w, room, tx)
			if room == last and abs(spot.x - exit.x) < 96:
				continue
			enemies.append({ "type": pool[rng.randi_range(0, pool.size() - 1)], "position": spot, "elite": false, "biome": biome })
	# не оставлять уровень совсем пустым (на старте при редкой плотности)
	if enemies.is_empty() and rooms.size() > 1 and not pool.is_empty():
		var fr: Dictionary = rooms[rooms.size() - 1]
		enemies.append({ "type": pool[0], "biome": biome, "elite": false,
			"position": _floor_spot(grid, w, fr, int(fr["x"]) + int(fr["w"] / 2)) })
	# элиты — только во 2-й половине похода (ранние ярусы без них)
	if rooms.size() > 4 and difficulty > 0.3:
		for idx in [int(rooms.size() * 0.45), rooms.size() - 2]:
			var room: Dictionary = rooms[idx]
			var spot := _floor_spot(grid, w, room, int(room["x"]) + int(room["w"] / 2))
			var elite_pool: Array = pool.filter(func(t): return t != "imp" and t != "bomber")
			if elite_pool.is_empty():
				elite_pool = ["skel"]
			enemies.append({ "type": elite_pool[rng.randi_range(0, elite_pool.size() - 1)], "position": spot, "elite": true, "biome": biome })

	var pickups: Array[Dictionary] = []
	var scroll := ""
	if biome == 0:
		scroll = "scrollD"
	elif biome == 1:
		scroll = "scrollA"
	elif biome == 2:
		scroll = "scrollW"
	elif biome == 6:
		scroll = "shield" # щит-зеркало Персея — ключ к Горгоне
	if scroll != "":
		var room: Dictionary = rooms[int(rooms.size() / 2)]
		var spot := _floor_spot(grid, w, room, int(room["x"]) + int(room["w"] / 2))
		pickups.append({ "type": scroll, "position": spot + Vector2(0, -42) })
	for room in branch_rooms:
		var branch_spot := _floor_spot(grid, w, room, int(room["x"]) + int(room["w"] / 2))
		var kind: String = ["gold", "gold", "flask", "ammo"][rng.randi_range(0, 3)]
		pickups.append({ "type": kind, "position": branch_spot + Vector2(0, -28) })
	for room in rooms:
		if rng.randf() < 0.45:
			var spot := _floor_spot(grid, w, room, int(room["x"]) + rng.randi_range(2, int(room["w"]) - 3))
			pickups.append({ "type": "gold", "position": spot + Vector2(0, -26) })

	var candles: Array[Vector2] = []
	for room in rooms + branch_rooms:
		for tx in range(int(room["x"]) + 2, int(room["x"]) + int(room["w"]) - 2, 5):
			if rng.randf() < 0.65:
				candles.append(_floor_spot(grid, w, room, tx) + Vector2(0, -74))

	# --- пьедесталы выбора (Dead Cells): оружейная стойка + алтарь заклинаний ---
	var pedestals: Array[Dictionary] = []
	var WeaponDB = preload("res://scripts/WeaponDB.gd")
	var SpellDB = preload("res://scripts/SpellDB.gd")
	if rooms.size() >= 2:
		# два оружия на выбор в широкой ранней комнате
		var arm_room: Dictionary = rooms[1]
		var weapons := _rng_shuffle(WeaponDB.ORDER.duplicate(), rng)
		var cx := int(arm_room["x"]) + int(arm_room["w"] / 2)
		var p1 := _floor_spot(grid, w, arm_room, cx - 2)
		var p2 := _floor_spot(grid, w, arm_room, cx + 2)
		pedestals.append({ "kind": "weapon", "id": weapons[0], "position": p1 })
		pedestals.append({ "kind": "weapon", "id": weapons[1], "position": p2 })
	if rooms.size() >= 4:
		# одно заклинание на выбор ближе к выходу
		var spell_room: Dictionary = rooms[rooms.size() - 2]
		var spells_pool := _rng_shuffle(SpellDB.ORDER.filter(func(s): return s != "bolt"), rng)
		var sp := _floor_spot(grid, w, spell_room, int(spell_room["x"]) + int(spell_room["w"] / 2))
		pedestals.append({ "kind": "spell", "id": spells_pool[0], "position": sp })

	var logs: Array[Dictionary] = []
	var merchants: Array[Dictionary] = []
	if biome == 11:
		for idx in range(2, rooms.size() - 1, 2):
			var room: Dictionary = rooms[idx]
			var spot := _floor_spot(grid, w, room, int(room["x"]) + int(room["w"] / 2))
			logs.append({ "position": spot + Vector2(0, -250) })
		if rooms.size() > 2:
			var market_room: Dictionary = rooms[1]
			var market_spot := _floor_spot(grid, w, market_room, int(market_room["x"]) + int(market_room["w"] / 2))
			merchants.append({ "position": market_spot, "name": "Тит Фламин" })

	# --- Внутренний двор: торговец, старик-летописец, секретная комната (HK) ---
	var elder := {}
	if biome == BIOME_COURTYARD:
		if rooms.size() > 2:
			var mr: Dictionary = rooms[1]
			var ms := _floor_spot(grid, w, mr, int(mr["x"]) + int(mr["w"] / 2) + 3)
			merchants.append({ "position": ms, "name": "Маркус Негоциант" })
		if rooms.size() > 3:
			var er: Dictionary = rooms[mini(rooms.size() - 2, 4)]
			elder = { "position": _floor_spot(grid, w, er, int(er["x"]) + int(er["w"] / 2)), "name": "Старый Эльф-Узник" }
		# секрет HK: фейк-перегородка в комнате прячет награду за «стеной»
		# (фейк-стена проходима насквозь и не ломает проходимость уровня)
		if rooms.size() > 2:
			var sr: Dictionary = rooms[mini(2, rooms.size() - 1)]
			var wallx: int = int(sr["x"]) + int(sr["w"]) - 3
			for yy in range(int(sr["y"]) + 1, int(sr["y"]) + int(sr["h"])):
				_set_tile(grid, w, h, wallx, yy, TILE_FAKE)
			var tx: int = int(sr["x"]) + int(sr["w"]) - 2
			var fy_secret: int = (int(sr["y"]) + int(sr["h"])) * 32 - 8
			pickups.append({ "type": "flask", "position": Vector2(tx * 32 + 16, fy_secret) })
			pickups.append({ "type": "gold", "position": Vector2(tx * 32 + 16, fy_secret - 28) })
			pickups.append({ "type": "gold", "position": Vector2(tx * 32 + 2, fy_secret - 28) })

	return {
		"w": w, "h": h, "grid": grid, "spawn": spawn, "exit": exit,
		"enemies": enemies, "pickups": pickups, "candles": candles,
		"pedestals": pedestals, "logs": logs, "merchants": merchants, "elder": elder,
		"biome": biome, "is_arena": false, "boss": "", "floor_y": 0, "style": style,
		"rooms": rooms + branch_rooms # для карты уровня (MapManager)
	}

static func generate_tutorial() -> Dictionary:
	# Обучающий зал режима истории: безопасный коридор слева направо,
	# легионеры-наставники, ступени для прыжков, оружейный пьедестал, портал.
	var w := 84
	var h := 24
	var grid: Array = []
	grid.resize(w * h)
	grid.fill(TILE_SOLID)
	# внутренняя полость
	for y in range(3, h - 3):
		for x in range(2, w - 2):
			grid[_idx(x, y, w)] = TILE_EMPTY
	var floor_top := h - 4 # верхний ряд пола
	var fy := floor_top * 32

	# ступени-платформы для обучения прыжку (понизу всё равно можно пройти)
	for x in range(30, 35):
		grid[_idx(x, floor_top - 3, w)] = TILE_PLATFORM
	for x in range(37, 42):
		grid[_idx(x, floor_top - 6, w)] = TILE_PLATFORM
	for x in range(44, 49):
		grid[_idx(x, floor_top - 3, w)] = TILE_PLATFORM

	var allies: Array[Dictionary] = [
		{ "name": "Декан Корвус",
		  "tip": "Двигайся [A]/[D], прыгай [W]. Держи строй, легионер!",
		  "position": Vector2(9 * 32, fy) },
		{ "name": "Ветеран Гай",
		  "tip": "Впереди ступени — прыгай [W], в воздухе ещё раз для двойного прыжка.",
		  "position": Vector2(24 * 32, fy) },
		{ "name": "Центурион Марк",
		  "tip": "Перекат [K] спасает от удара — во время него ты неуязвим.",
		  "position": Vector2(53 * 32, fy) },
		{ "name": "Маг Легиона Сильвий",
		  "tip": "Призови «Молнию Минервы» — [L]. Целься вверх [W] или вниз [S] в прыжке.",
		  "position": Vector2(64 * 32, fy) }
	]
	allies.append({
		"name": "Хронос",
		"tip": "Время на твоей стороне, Максимус. Пройди заставу — у Башни оно начнет ломаться.",
		"position": Vector2(15 * 32, fy),
		"actor": "chronos"
	})

	var pedestals: Array[Dictionary] = [
		{ "kind": "weapon", "id": "spear", "position": Vector2(72 * 32, fy) }
	]

	var candles: Array[Vector2] = []
	for x in range(6, w - 6, 7):
		candles.append(Vector2(x * 32 + 16, fy - 74))

	return {
		"w": w, "h": h, "grid": grid,
		"spawn": Vector2(4 * 32, fy),
		"exit": Vector2((w - 5) * 32, fy),
		"enemies": [], "pickups": [], "candles": candles,
		"pedestals": pedestals, "allies": allies,
		"logs": [], "merchants": [],
		"biome": BIOME_COURTYARD, "is_arena": false, "boss": "", "floor_y": fy,
		"style": 0, "is_tutorial": true,
		"background_path": "res://assets/backgrounds/tutorial-roman-camp.png"
	}

static func generate_orc_sanctum() -> Dictionary:
	# Тайная пагода орочьего сёгуна (азиатский зал), куда старик телепортирует героя.
	# Здесь игрок в облике Орка с катаной; награда и портал к боссу двора.
	var w := 44
	var h := 18
	var grid: Array = []
	grid.resize(w * h)
	grid.fill(TILE_SOLID)
	for y in range(3, h - 3):
		for x in range(2, w - 2):
			grid[_idx(x, y, w)] = TILE_EMPTY
	var floor_top := h - 4
	var fy := floor_top * 32
	# пагодные уступы-платформы
	for x in range(12, 18):
		grid[_idx(x, floor_top - 3, w)] = TILE_PLATFORM
	for x in range(26, 32):
		grid[_idx(x, floor_top - 3, w)] = TILE_PLATFORM
	for x in range(19, 25):
		grid[_idx(x, floor_top - 6, w)] = TILE_PLATFORM

	var candles: Array[Vector2] = []
	for x in range(6, w - 6, 6):
		candles.append(Vector2(x * 32 + 16, fy - 74))

	var pickups: Array[Dictionary] = []
	for i in range(5):
		pickups.append({ "type": "gold", "position": Vector2((10 + i * 4) * 32, fy - 30) })
	pickups.append({ "type": "flask", "position": Vector2(int(w / 2) * 32, fy - 80) })
	# катаны орка — оружие-награда
	var pedestals: Array[Dictionary] = [
		{ "kind": "weapon", "id": "daggers", "position": Vector2((w - 9) * 32, fy) }
	]

	return {
		"w": w, "h": h, "grid": grid,
		"spawn": Vector2(4 * 32, fy),
		"exit": Vector2((w - 5) * 32, fy),
		"enemies": [], "pickups": pickups, "candles": candles,
		"pedestals": pedestals, "logs": [], "merchants": [], "elder": {},
		"biome": BIOME_ORC, "is_arena": false, "boss": "", "floor_y": fy,
		"style": 0, "is_orc_sanctum": true
	}

static func _generate_arena(biome: int, boss_kind: String) -> Dictionary:
	var w := 44
	var h := 26
	var grid: Array = []
	grid.resize(w * h)
	grid.fill(TILE_SOLID)
	for y in range(3, h - 3):
		for x in range(2, w - 2):
			grid[_idx(x, y, w)] = TILE_EMPTY

	var plat_row := h - 9
	if boss_kind == "gargoyle":
		for x in range(4, 11):
			grid[_idx(x, plat_row, w)] = TILE_PLATFORM
		for x in range(w - 11, w - 4):
			grid[_idx(x, plat_row, w)] = TILE_PLATFORM
	elif boss_kind == "reaper":
		for x in range(6, 12):
			grid[_idx(x, plat_row, w)] = TILE_PLATFORM
		for x in range(19, w - 19):
			grid[_idx(x, plat_row - 3, w)] = TILE_PLATFORM
		for x in range(w - 12, w - 6):
			grid[_idx(x, plat_row, w)] = TILE_PLATFORM
	elif boss_kind == "mantis":
		for y in range(h - 6, h - 3):
			for x in range(12, 15):
				grid[_idx(x, y, w)] = TILE_SOLID
			for x in range(w - 15, w - 12):
				grid[_idx(x, y, w)] = TILE_SOLID
	elif boss_kind == "gorgon":
		for x in range(8, 14):
			grid[_idx(x, plat_row, w)] = TILE_PLATFORM
		for x in range(w - 14, w - 8):
			grid[_idx(x, plat_row, w)] = TILE_PLATFORM
		for y in range(h - 5, h - 3):
			grid[_idx(21, y, w)] = TILE_SOLID
			grid[_idx(22, y, w)] = TILE_SOLID
	elif boss_kind == "soul":
		for x in range(7, 13):
			grid[_idx(x, plat_row, w)] = TILE_PLATFORM
		for x in range(w - 13, w - 7):
			grid[_idx(x, plat_row, w)] = TILE_PLATFORM
	elif boss_kind == "tentacle_legionary":
		for x in range(5, 12):
			grid[_idx(x, plat_row, w)] = TILE_PLATFORM
		for x in range(17, 27):
			grid[_idx(x, plat_row - 3, w)] = TILE_PLATFORM
		for x in range(w - 12, w - 5):
			grid[_idx(x, plat_row, w)] = TILE_PLATFORM
	else:
		for x in range(7, 14):
			grid[_idx(x, plat_row, w)] = TILE_PLATFORM
		for x in range(w - 14, w - 7):
			grid[_idx(x, plat_row, w)] = TILE_PLATFORM
		for x in range(18, w - 18):
			grid[_idx(x, plat_row - 4, w)] = TILE_PLATFORM

	return {
		"w": w, "h": h, "grid": grid,
		"spawn": Vector2(5 * 32, (h - 3) * 32),
		"exit": null,
		"enemies": [], "pickups": [], "candles": [],
		"pedestals": [], "allies": [], "logs": [], "merchants": [],
		"biome": biome, "is_arena": true, "boss": boss_kind,
		"boss_spawn": Vector2((w / 2.0) * 32, (h - 9) * 32),
		"floor_y": (h - 3) * 32
	}
