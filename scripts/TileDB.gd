extends RefCounted

# ============================================================================
# TileDB — ЕДИНСТВЕННОЕ место, где описана графика ОКРУЖЕНИЯ: земля, стены,
# платформы, шипы, факелы, фоновый декор. Это аналог SpriteDB, только для
# тайлов: LevelView не хранит «магических» координат атласа — он спрашивает
# регион у TileDB.
#
# Зачем (беклог): чтобы обновлять графику тайлов и держать ВСЕ локации в одном
# стиле, достаточно править манифест ниже.
#   • PROPS  — запасные универсальные элементы стиля (факел, шип, карниз, декор).
#     Тема может переопределить их для конкретной локации.
#   • THEMES — наборы земли/стен/платформ. Биом ссылается на тему, поэтому
#     несколько локаций делят один стиль (правишь тему — меняются все сразу).
#   • BIOME_STYLE — биом → тема + индивидуальный тинт-палитра.
#
# Каждая запись атласа — это [col, row, variants]: ячейка (col,row) в сетке
# ATLAS_CELL, а variants задаёт, сколько соседних колонок-вариаций брать (для
# ненавязчивого разнообразия по координате тайла). Нарисовал новый тайл —
# поменял координату здесь, и облик обновился во всех локациях темы.
# ============================================================================

const ATLAS_PATH := "res://assets/tiles/roman-gothic-tileset.png"
const ATLAS_CELL := 128.0

# --- Универсальные пропсы (единый стиль для всех локаций) --------------------
const PROPS := {
	"torch":     [4, 4, 3], # факел/свеча у стен
	"decor":     [4, 4, 3], # фоновый декор пустых клеток
	"spike":     [9, 2, 3], # шипы-ловушки
	"wall_trim": [6, 0, 4], # карниз поверх открытой стены
}

# --- Темы окружения: земля/стены/платформы ----------------------------------
# wall_top — верхний (открытый сверху) ряд стены, wall_body — тело стены.
const THEMES := {
	"catacomb":    { "wall_top": [0, 0, 3], "wall_body": [0, 1, 4], "platform": [6, 1, 2] },
	"outskirts":   { "wall_top": [0, 0, 3], "wall_body": [0, 1, 4], "platform": [8, 1, 2] },
	"barracks":    { "wall_top": [2, 0, 2], "wall_body": [2, 1, 2], "platform": [8, 1, 2] },
	"gardens":     { "wall_top": [4, 3, 2], "wall_body": [4, 3, 2], "platform": [9, 1, 2] },
	"observatory": { "wall_top": [6, 3, 2], "wall_body": [6, 3, 2], "platform": [10, 1, 1] },
	"sanctum":     { "wall_top": [7, 0, 2], "wall_body": [7, 3, 2], "platform": [11, 1, 1] },
	"crypt":       { "wall_top": [4, 3, 2], "wall_body": [4, 3, 2], "platform": [8, 1, 1] },
	"aqueduct":    { "wall_top": [10, 1, 2], "wall_body": [10, 1, 2], "platform": [10, 1, 1] },
	"forge":       { "wall_top": [8, 0, 2], "wall_body": [8, 0, 2], "platform": [8, 1, 2] },
	"courtyard": {
		"wall_top": [0, 5, 4], "wall_body": [4, 5, 4], "platform": [8, 5, 3],
		"props": { "torch": [0, 7, 2], "decor": [8, 7, 2], "spike": [4, 7, 2], "wall_trim": [11, 5, 1] }
	},
	"orc_palace": {
		"wall_top": [0, 6, 4], "wall_body": [4, 6, 4], "platform": [8, 6, 3],
		"props": { "torch": [2, 7, 2], "decor": [10, 7, 2], "spike": [6, 7, 2], "wall_trim": [11, 6, 1] }
	},
}

# --- Биом → тема + тинт-палитра ----------------------------------------------
const BIOME_STYLE := {
	0:  { "theme": "catacomb",    "tint": Color(0.9, 0.86, 1.0) },
	1:  { "theme": "barracks",    "tint": Color(1.12, 0.9, 0.68) },
	2:  { "theme": "gardens",     "tint": Color(0.64, 1.05, 0.66) },
	3:  { "theme": "observatory", "tint": Color(0.64, 0.84, 1.22) },
	4:  { "theme": "sanctum",     "tint": Color(1.08, 0.58, 1.0) },
	5:  { "theme": "sanctum",     "tint": Color(1.0, 0.52, 1.18) },
	6:  { "theme": "gardens",     "tint": Color(0.55, 1.18, 0.48) },
	7:  { "theme": "crypt",       "tint": Color(0.54, 1.18, 1.08) },
	8:  { "theme": "aqueduct",    "tint": Color(0.58, 0.78, 1.28) },
	9:  { "theme": "forge",       "tint": Color(1.28, 0.58, 0.28) },
	10: { "theme": "sanctum",     "tint": Color(1.0, 0.58, 1.24) },
	11: { "theme": "outskirts",   "tint": Color(1.08, 0.9, 0.68) },
	12: { "theme": "courtyard",   "tint": Color(1.0, 1.0, 1.0) }, # двор — светлый тёплый камень
	13: { "theme": "orc_palace",  "tint": Color(1.0, 1.0, 1.0) }, # орочьи чертоги — красный лак
}

const DEFAULT_STYLE := { "theme": "catacomb", "tint": Color(0.9, 0.86, 1.0) }

# --- API --------------------------------------------------------------------
static func _h(x: int, y: int, salt: int) -> int:
	var v := x * 73856093 ^ y * 19349663 ^ salt * 83492791
	return absi(v)

static func cell(col: int, row: int, cols: int = 1, rows: int = 1) -> Rect2:
	return Rect2(col * ATLAS_CELL, row * ATLAS_CELL, cols * ATLAS_CELL, rows * ATLAS_CELL)

# Регион для роли-спецификации [col, row, variants] с вариацией по координате.
static func _spec_region(spec: Array, x: int, y: int, salt: int) -> Rect2:
	var col := int(spec[0]) + (_h(x, y, salt) % maxi(1, int(spec[2])))
	return cell(col, int(spec[1]))

static func style_for(biome_id: int) -> Dictionary:
	return BIOME_STYLE.get(biome_id, DEFAULT_STYLE)

static func theme_for(biome_id: int) -> Dictionary:
	return THEMES[str(style_for(biome_id)["theme"])]

static func tint(biome_id: int, alpha: float = 1.0) -> Color:
	var c: Color = style_for(biome_id)["tint"]
	return Color(c.r, c.g, c.b, alpha)

static func wall_region(biome_id: int, x: int, y: int, open_up: bool) -> Rect2:
	var theme := theme_for(biome_id)
	return _spec_region(theme["wall_top"] if open_up else theme["wall_body"], x, y, 101 if open_up else 202)

static func platform_region(biome_id: int, x: int, y: int) -> Rect2:
	return _spec_region(theme_for(biome_id)["platform"], x, y, 303)

# Универсальный пропс по имени (torch / decor / spike / wall_trim).
static func prop_region(name: String, x: int, y: int, biome_id: int = -1) -> Rect2:
	var spec: Array = PROPS[name]
	if biome_id >= 0:
		var theme := theme_for(biome_id)
		var props: Dictionary = theme.get("props", {})
		spec = props.get(name, spec)
	return _spec_region(spec, x, y, 400 + name.hash())

# ============================================================================
# Рантайм-связка стиля (A): палитра-грейд тайлов + единое освещение.
# Грейд-рампа и тинт-ambient выводятся из биом-тинта выше, чтобы не дублировать
# цветовые намерения. Числа подобраны под мягкую унификацию (mid ≈ исходный).
# ============================================================================

# Сила грейда по биому: сильнее на «переиспользуемом» камне, мягче там, где
# уже есть выделенный арт (двор/орки) — иначе грейд приглушит их детали.
const GRADE_STRENGTH := { 11: 0.46, 12: 0.28, 13: 0.30 }
const GRADE_STRENGTH_DEFAULT := 0.55

# Цвет «амбиента» для CanvasModulate: тёмно-холодный в подземельях, светлый днём.
const AMBIENT := {
	9:  Color(0.62, 0.5, 0.42),   # Кузня — тёплый сумрак
	11: Color(0.66, 0.6, 0.6),    # Предместье — сумерки
	12: Color(0.95, 0.93, 0.86),  # Двор — солнечный день
	13: Color(0.7, 0.52, 0.52),   # Орочьи чертоги — красноватый зал
}
const AMBIENT_DEFAULT := Color(0.55, 0.57, 0.66)

static func grade_strength(biome_id: int) -> float:
	return float(GRADE_STRENGTH.get(biome_id, GRADE_STRENGTH_DEFAULT))

static func ambient(biome_id: int) -> Color:
	return AMBIENT.get(biome_id, AMBIENT_DEFAULT)

# 3-стоп рампа грейда из биом-тинта: mid — биом-каст на средней яркости,
# тень уведена в холод, света — в тепло (hue-shift).
static func grade_ramp(biome_id: int) -> Dictionary:
	var c: Color = style_for(biome_id)["tint"]
	var base := Color(clampf(c.r, 0.05, 1.0), clampf(c.g, 0.05, 1.0), clampf(c.b, 0.05, 1.0))
	var lum := maxf(0.001, base.r * 0.299 + base.g * 0.587 + base.b * 0.114)
	var mid := (base * (0.52 / lum)).clamp()
	var cool := Color(0.13, 0.15, 0.27) # общий холодный амбиент теней
	var warm := Color(1.0, 0.94, 0.8)   # общий тёплый свет
	var shadow := (mid * 0.42).lerp(cool, 0.55)
	var high := (mid * 1.7).clamp().lerp(warm, 0.45)
	return { "shadow": shadow, "mid": mid, "high": high }
