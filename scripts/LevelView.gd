extends Node2D
class_name TowerLevelView

const LevelGenerator = preload("res://scripts/LevelGenerator.gd")
const TextureLoader = preload("res://scripts/TextureLoader.gd")
# Вся графика тайлов/пропсов описана в манифесте TileDB (см. godot/TILES.md).
const TileDB = preload("res://scripts/TileDB.gd")
const TILE := 32
const TILE_EMPTY := LevelGenerator.TILE_EMPTY
const TILE_SOLID := LevelGenerator.TILE_SOLID
const TILE_PLATFORM := LevelGenerator.TILE_PLATFORM
const TILE_SPIKE := LevelGenerator.TILE_SPIKE
const TILE_FAKE := LevelGenerator.TILE_FAKE

var level: Dictionary = {}
var solid_body: StaticBody2D
var platform_body: StaticBody2D
var tiles_tex: Texture2D
var background_tex: Texture2D

func setup(data: Dictionary) -> void:
	level = data
	_ensure_tiles()
	background_tex = null
	var bg_path := str(level.get("background_path", ""))
	if bg_path != "":
		background_tex = TextureLoader.load_image_texture(bg_path)
	queue_redraw()

func _ready() -> void:
	_ensure_tiles()

func _tile_at(x: int, y: int) -> int:
	if level.is_empty() or x < 0 or y < 0 or x >= level["w"] or y >= level["h"]:
		return TILE_SOLID
	return int(level["grid"][y * level["w"] + x])

func _ensure_tiles() -> void:
	if tiles_tex == null:
		tiles_tex = TextureLoader.load_image_texture(TileDB.ATLAS_PATH)

func _hash(x: int, y: int, salt: int = 0) -> int:
	var v := x * 73856093 ^ y * 19349663 ^ salt * 83492791
	return abs(v)

func _draw_tile_region(region: Rect2, dst: Rect2, tint: Color = Color.WHITE) -> void:
	if tiles_tex:
		draw_texture_rect_region(tiles_tex, dst, region, tint)
	else:
		draw_rect(dst, tint)

func rebuild_collision() -> void:
	if solid_body:
		solid_body.queue_free()
	if platform_body:
		platform_body.queue_free()
	# стены — слой 1; односторонние платформы — слой 2,
	# чтобы игрок мог отключить их маской и спрыгнуть вниз (S+прыжок)
	solid_body = StaticBody2D.new()
	solid_body.name = "SolidCollision"
	solid_body.collision_layer = 1
	add_child(solid_body)
	platform_body = StaticBody2D.new()
	platform_body.name = "PlatformCollision"
	platform_body.collision_layer = 2
	add_child(platform_body)

	for y in range(level["h"]):
		for x in range(level["w"]):
			var tile := _tile_at(x, y)
			if tile != TILE_SOLID and tile != TILE_PLATFORM:
				continue
			var shape := CollisionShape2D.new()
			var rect := RectangleShape2D.new()
			if tile == TILE_PLATFORM:
				rect.size = Vector2(TILE, 8)
				shape.position = Vector2(x * TILE + TILE / 2, y * TILE + 4)
				shape.one_way_collision = true
				shape.one_way_collision_margin = 12
				shape.shape = rect
				platform_body.add_child(shape)
			else:
				rect.size = Vector2(TILE, TILE)
				shape.position = Vector2(x * TILE + TILE / 2, y * TILE + TILE / 2)
				shape.shape = rect
				solid_body.add_child(shape)

func _draw() -> void:
	if level.is_empty():
		return
	_ensure_tiles()
	var biome := LevelGenerator.biome_data(int(level.get("biome", 0)))
	var biome_id := int(level.get("biome", 0))
	var inner := Color(biome["inner"])
	var edge := Color(biome["edge"])
	var w_px := int(level["w"]) * TILE
	var h_px := int(level["h"]) * TILE

	if background_tex:
		draw_texture_rect(background_tex, Rect2(0, 0, w_px, h_px), false, Color(1, 1, 1, 0.92))
		draw_rect(Rect2(0, 0, w_px, h_px), Color(1.0, 0.82, 0.46, 0.08))
	else:
		draw_rect(Rect2(0, 0, w_px, h_px), inner)
		for y_bg in range(0, int(level["h"]), 4):
			var band_col := inner.lerp(edge, 0.12 if y_bg % 8 == 0 else 0.06)
			draw_rect(Rect2(0, y_bg * TILE, w_px, TILE * 4), Color(band_col.r, band_col.g, band_col.b, 0.2))
		if biome_id == 11:
			_draw_outskirts_backdrop(w_px, h_px)
		elif biome_id == 12:
			_draw_courtyard_backdrop(w_px, h_px)

	for y in range(level["h"]):
		for x in range(level["w"]):
			var tile := _tile_at(x, y)
			var r := Rect2(x * TILE, y * TILE, TILE, TILE)
			if tile == TILE_EMPTY:
				if tiles_tex and _hash(x, y, 41) % 34 == 0:
					_draw_tile_region(TileDB.prop_region("decor", x, y, biome_id), r.grow(18), TileDB.tint(biome_id, 0.18))
				elif _hash(x, y, 43) % 9 == 0:
					draw_line(r.position + Vector2(0, TILE - 1), r.position + Vector2(TILE, TILE - 1),
						Color(edge.r, edge.g, edge.b, 0.08), 1)
			elif tile == TILE_SOLID:
				var open_up := _tile_at(x, y - 1) != TILE_SOLID
				_draw_tile_region(TileDB.wall_region(biome_id, x, y, open_up), r, TileDB.tint(biome_id, 0.96))
				if _tile_at(x, y - 1) == TILE_EMPTY:
					_draw_tile_region(TileDB.prop_region("wall_trim", x, y, biome_id), Rect2(r.position.x, r.position.y - 5, TILE, 12),
						TileDB.tint(biome_id, 1.0))
				if open_up:
					draw_line(r.position + Vector2(1, 1), r.position + Vector2(TILE - 1, 1),
						Color(1, 0.92, 0.72, 0.18), 2)
			elif tile == TILE_PLATFORM:
				_draw_tile_region(TileDB.platform_region(biome_id, x, y), Rect2(r.position.x, r.position.y - 6, TILE, 20),
					TileDB.tint(biome_id, 0.98))
				draw_line(r.position + Vector2(0, 1), r.position + Vector2(TILE, 1),
					Color(1, 0.95, 0.78, 0.18), 1)
			elif tile == TILE_FAKE:
				# секретная фейк-стена: выглядит как обычная стена (неотличима),
				# но проходима насквозь — игрок обнаруживает проход телом
				var open_up_f := _tile_at(x, y - 1) != TILE_SOLID and _tile_at(x, y - 1) != TILE_FAKE
				_draw_tile_region(TileDB.wall_region(biome_id, x, y, open_up_f), r, TileDB.tint(biome_id, 0.96))
			elif tile == TILE_SPIKE:
				_draw_tile_region(TileDB.prop_region("spike", x, y, biome_id), r.grow_individual(0, -2, 0, 2),
					TileDB.tint(biome_id, 0.95))

	for candle in level["candles"]:
		var candle_rect := Rect2(candle.x - 16, candle.y - 30, 32, 34)
		_draw_tile_region(TileDB.prop_region("torch", int(candle.x), int(candle.y), biome_id), candle_rect)
		draw_circle(candle + Vector2(0, -19), 16, Color(1.0, 0.55, 0.16, 0.1))
		draw_circle(candle + Vector2(0, -21), 6, Color(1.0, 0.72, 0.22, 0.32))
	# портал рисует узел Portal — здесь не дублируем

func _draw_courtyard_backdrop(w_px: int, h_px: int) -> void:
	# светлый дневной двор: бледное небо, солнечные колоннады, мраморные арки
	draw_rect(Rect2(0, 0, w_px, h_px), Color("#d9cfb4"))
	draw_rect(Rect2(0, 0, w_px, int(h_px * 0.55)), Color("#efe6c9", 0.6)) # верхний свет
	# дальние колонны-галереи
	for i in range(0, w_px, 220):
		var cx := float(i + (_hash(i, 0, 91) % 60))
		var col_h := 240.0 + float(_hash(i, 0, 92) % 60)
		var ground := h_px - 150.0
		draw_rect(Rect2(cx, ground - col_h, 40, col_h), Color("#cdbf9c", 0.7))
		draw_rect(Rect2(cx - 6, ground - col_h - 14, 52, 16), Color("#e3d6b2", 0.7)) # капитель
		draw_rect(Rect2(cx - 6, ground - 14, 52, 16), Color("#bdae89", 0.7))         # база
	# арочный фриз сверху
	for i in range(0, w_px, 160):
		draw_arc(Vector2(i + 80, int(h_px * 0.28)), 70, PI, TAU, 18, Color("#c7b88f", 0.5), 4)
	# тёплая солнечная дымка
	draw_rect(Rect2(0, 0, w_px, h_px), Color(1.0, 0.95, 0.78, 0.12))

func _draw_outskirts_backdrop(w_px: int, h_px: int) -> void:
	var sky := Color("#3b2d34")
	var ruin := Color("#19131b")
	var farm := Color("#594735")
	draw_rect(Rect2(0, 0, w_px, h_px), Color("#2d2527"))
	for i in range(0, w_px, 420):
		var base_x := float(i + (_hash(i, 0, 81) % 120))
		var roof_h := 30.0 + float(_hash(i, 0, 82) % 22)
		var house_h := 85.0 + float(_hash(i, 0, 83) % 42)
		var ground := h_px - 126.0 - float(_hash(i, 0, 84) % 40)
		draw_rect(Rect2(base_x, ground - house_h, 145, house_h), farm)
		draw_polygon([
			Vector2(base_x - 12, ground - house_h),
			Vector2(base_x + 72, ground - house_h - roof_h),
			Vector2(base_x + 157, ground - house_h)
		], [Color("#7a5438")])
		draw_rect(Rect2(base_x + 24, ground - 48, 28, 48), Color("#23191b"))
		draw_rect(Rect2(base_x + 86, ground - 72, 26, 30), Color("#f0b65a", 0.25))
	for i in range(260, w_px, 620):
		var x := float(i)
		draw_rect(Rect2(x, h_px - 330, 34, 205), ruin)
		draw_rect(Rect2(x + 24, h_px - 390, 48, 265), ruin)
		draw_line(Vector2(x - 18, h_px - 326), Vector2(x + 106, h_px - 432), Color("#5e5064", 0.65), 4)
	for i in range(110, w_px, 300):
		draw_line(Vector2(i, h_px - 94), Vector2(i + 170, h_px - 122), Color("#46351f", 0.55), 5)
	draw_rect(Rect2(0, 0, w_px, h_px), Color(sky.r, sky.g, sky.b, 0.18))
