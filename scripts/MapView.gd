extends Control
class_name MapView

# Виджет карты уровня (Задача 1) в двух режимах:
#   • full=false — угловая мини-карта в HUD (посещённые комнаты + игрок);
#   • full=true  — полноэкранная карта (комнаты + метки + игрок + ручные пины).
# Данные берёт из MapManager. Это единый view вместо двух почти одинаковых сцен
# MiniMap/MapScreen — меньше кода, тот же результат.

const MapManager = preload("res://scripts/MapManager.gd")

var full := false
var player: Node2D

var _minx := 0.0
var _miny := 0.0
var _scale := 1.0
var _off := Vector2.ZERO

func setup(p: Node2D, is_full: bool) -> void:
	player = p
	full = is_full
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if MapManager.instance:
		MapManager.instance.map_changed.connect(queue_redraw)

func _process(_delta: float) -> void:
	if visible:
		queue_redraw() # точка игрока движется живо

func _t2p(tx: float, ty: float) -> Vector2:
	return _off + Vector2(tx - _minx, ty - _miny) * _scale

func _draw() -> void:
	var mm = MapManager.instance
	if mm == null or mm.rooms.is_empty():
		return

	var area: Rect2
	if full:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.02, 0.04, 0.84))
		area = Rect2(size * Vector2(0.1, 0.12), size * Vector2(0.8, 0.74))
		var title := "КАРТА ЯРУСА"
		draw_string(get_theme_default_font(), Vector2(area.position.x, area.position.y - 14),
			title, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.85, 0.8, 0.6))
	else:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.04, 0.07, 0.74))
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.55, 0.5, 0.34, 0.7), false, 1.5)
		area = Rect2(Vector2(7, 7), size - Vector2(14, 14))

	# границы по всем комнатам (в тайлах)
	var minx := INF
	var miny := INF
	var maxx := -INF
	var maxy := -INF
	for r in mm.rooms:
		minx = minf(minx, float(r["x"]))
		miny = minf(miny, float(r["y"]))
		maxx = maxf(maxx, float(r["x"]) + float(r["w"]))
		maxy = maxf(maxy, float(r["y"]) + float(r["h"]))
	var span := Vector2(maxf(1.0, maxx - minx), maxf(1.0, maxy - miny))
	_scale = minf(area.size.x / span.x, area.size.y / span.y)
	_minx = minx
	_miny = miny
	_off = area.position + (area.size - span * _scale) * 0.5

	# комнаты: посещённые — ярко-залиты, известные — тусклый контур, прочие скрыты
	for i in range(mm.rooms.size()):
		var r: Dictionary = mm.rooms[i]
		var vis: bool = mm.visited.has(i)
		var kn: bool = mm.known.has(i)
		if not vis and not kn:
			continue
		var rect := Rect2(_t2p(float(r["x"]), float(r["y"])),
			Vector2(float(r["w"]), float(r["h"])) * _scale)
		if vis:
			draw_rect(rect, Color(0.42, 0.5, 0.66, 0.85), true)
			draw_rect(rect, Color(0.8, 0.86, 1.0, 0.9), false, 1.5)
		else:
			draw_rect(rect, Color(0.45, 0.5, 0.62, 0.32), false, 1.5)

	# метки — только в открытых (посещённых/известных) комнатах
	for m in mm.markers:
		var rid: int = mm.room_at(m["pos"])
		if rid < 0 or not (mm.visited.has(rid) or mm.known.has(rid)):
			continue
		_draw_marker(int(m["type"]), _t2p(float(m["pos"].x) / MapManager.TILE, float(m["pos"].y) / MapManager.TILE))

	# ручные пины (всегда видны на полной карте)
	if full:
		for pin in mm.pins:
			_draw_marker(MapManager.MARK_CUSTOM, _t2p(float(pin.x) / MapManager.TILE, float(pin.y) / MapManager.TILE))

	# игрок — мигающая точка
	if is_instance_valid(player):
		var pp := _t2p(player.global_position.x / MapManager.TILE, player.global_position.y / MapManager.TILE)
		var pulse := 0.6 + 0.4 * sin(Time.get_ticks_msec() / 140.0)
		draw_circle(pp, (5.0 if full else 3.5), Color(1.0, 0.95, 0.4, pulse))

func _draw_marker(type: int, p: Vector2) -> void:
	var s := 5.0 if full else 3.0
	match type:
		MapManager.MARK_EXIT:
			draw_circle(p, s, Color(0.4, 1.0, 0.5))
		MapManager.MARK_PEDESTAL:
			draw_rect(Rect2(p - Vector2(s, s), Vector2(s, s) * 2), Color(1.0, 0.85, 0.3))
		MapManager.MARK_GATE:
			draw_rect(Rect2(p - Vector2(s, s), Vector2(s, s) * 2), Color(0.5, 0.95, 1.0), false, 2.0)
		MapManager.MARK_NPC:
			draw_circle(p, s, Color(0.5, 0.7, 1.0))
		MapManager.MARK_CUSTOM:
			draw_line(p - Vector2(s, s), p + Vector2(s, s), Color(1.0, 0.4, 0.9), 2.0)
			draw_line(p - Vector2(s, -s), p + Vector2(s, -s), Color(1.0, 0.4, 0.9), 2.0)
