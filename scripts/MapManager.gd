extends Node

# ============================================================================
# MapManager (Задача 1, адаптация под роглайт) — карта ТЕКУЩЕГО уровня.
#
# Уровни в проекте процедурные и одноразовые, персистентной географии нет —
# поэтому карта поуровневая: открывается по мере исследования и сбрасывается на
# каждой стадии. Синглтон в стиле Sfx/CombatFX (узел добавляет Main).
#
# Хранит комнаты текущего уровня (из level["rooms"]), какие ПОСЕЩЕНЫ и какие
# просто ИЗВЕСТНЫ (соседние), а также метки (выход/пьедесталы/гейты/NPC) и
# пользовательские пины. Виджеты MiniMap/MapScreen рисуют это.
# ============================================================================

signal room_discovered(room_id: int)
signal map_changed

enum { MARK_EXIT, MARK_PEDESTAL, MARK_GATE, MARK_NPC, MARK_CUSTOM }

const TILE := 32

static var instance: Node = null

var rooms: Array = []        # [{x,y,w,h}] в тайлах
var visited: Dictionary = {} # room_id -> true (физически зашёл)
var known: Dictionary = {}   # room_id -> true (виден как сосед, ещё не посещён)
var markers: Array = []      # [{type:int, pos:Vector2(world)}]
var pins: Array = []         # Vector2(world) — ручные метки игрока
var cur_room := -1
var level_w := 0
var level_h := 0

func _ready() -> void:
	instance = self

func _exit_tree() -> void:
	if instance == self:
		instance = null

# Загрузить карту нового уровня (вызывает Main при смене стадии).
func load_level(level: Dictionary) -> void:
	level_w = int(level.get("w", 0))
	level_h = int(level.get("h", 0))
	rooms = []
	for r in level.get("rooms", []):
		rooms.append({ "x": int(r["x"]), "y": int(r["y"]), "w": int(r["w"]), "h": int(r["h"]) })
	if rooms.is_empty():
		# спец-уровни (туториал/арена/пагода) — одна комната по границам
		rooms.append({ "x": 1, "y": 1, "w": maxi(2, level_w - 2), "h": maxi(2, level_h - 2) })
	visited = {}
	known = {}
	markers = []
	pins = []
	cur_room = -1
	var ex = level.get("exit", null)
	if ex is Vector2:
		add_marker(MARK_EXIT, ex)
	for p in level.get("pedestals", []):
		add_marker(MARK_PEDESTAL, p["position"])
	for m in level.get("merchants", []):
		add_marker(MARK_NPC, m["position"])
	var elder = level.get("elder", {})
	if elder is Dictionary and elder.has("position"):
		add_marker(MARK_NPC, elder["position"])
	map_changed.emit()

func room_at(world: Vector2) -> int:
	var tx := int(world.x / TILE)
	var ty := int(world.y / TILE)
	for i in range(rooms.size()):
		var r: Dictionary = rooms[i]
		if tx >= int(r["x"]) and tx < int(r["x"]) + int(r["w"]) and ty >= int(r["y"]) and ty < int(r["y"]) + int(r["h"]):
			return i
	return -1

# Игрок сменил комнату — пометить посещённой, соседей сделать известными.
func update_player(world: Vector2) -> void:
	# стопы героя лежат на нижней границе комнаты — сэмплируем точку в теле
	var rid := room_at(world + Vector2(0, -20))
	if rid == cur_room:
		return
	cur_room = rid
	if rid >= 0 and not visited.has(rid):
		visited[rid] = true
		_reveal_neighbors(rid)
		room_discovered.emit(rid)
		map_changed.emit()

func _reveal_neighbors(rid: int) -> void:
	var a: Dictionary = rooms[rid]
	for i in range(rooms.size()):
		if i == rid:
			continue
		if known.has(i) or visited.has(i):
			continue
		var b: Dictionary = rooms[i]
		# соседи = боксы, пересекающиеся при расширении на ~8 тайлов (зазор-коридор)
		if int(a["x"]) - 8 < int(b["x"]) + int(b["w"]) and int(b["x"]) - 8 < int(a["x"]) + int(a["w"]) \
				and int(a["y"]) - 8 < int(b["y"]) + int(b["h"]) and int(b["y"]) - 8 < int(a["y"]) + int(a["h"]):
			known[i] = true

func add_marker(type: int, world: Vector2) -> void:
	markers.append({ "type": type, "pos": world })

func toggle_pin(world: Vector2) -> void:
	for i in range(pins.size()):
		if (pins[i] as Vector2).distance_to(world) < TILE * 4:
			pins.remove_at(i)
			map_changed.emit()
			return
	pins.append(world)
	map_changed.emit()

func reset() -> void:
	rooms = []
	visited = {}
	known = {}
	markers = []
	pins = []
	cur_room = -1

# Карта поуровневая — между стадиями не переносится (для SaveManager, Задача 5).
func to_save_dict() -> Dictionary:
	return {}

func from_save_dict(_d: Dictionary) -> void:
	pass
