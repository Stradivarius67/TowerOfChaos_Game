extends Node2D

# Изолированная проверка карты (Задача 1): фейковый уровень из 6 комнат, три из
# них «исследованы» (посещены), остальные — известны/скрыты. Показывает
# полноэкранную карту с метками выхода/пьедестала и точкой «игрока».
# Запуск: открыть test/MapTest.tscn (F6) или
#   HOME=... Godot --path . res://test/MapTest.tscn

const MapManager := preload("res://scripts/MapManager.gd")
const MapView := preload("res://scripts/MapView.gd")

func _ready() -> void:
	var mm: Node = MapManager.new()
	add_child(mm)

	var rooms: Array = []
	for i in range(6):
		rooms.append({ "x": 4 + i * 22, "y": 10 + (i % 2) * 6, "w": 16, "h": 10 })
	var level := {
		"w": 150, "h": 46, "rooms": rooms,
		"exit": Vector2((4 + 5 * 22 + 8) * 32, 14 * 32),
		"pedestals": [{ "position": Vector2((4 + 1 * 22 + 8) * 32, 18 * 32) }],
		"merchants": [], "elder": {}
	}
	mm.load_level(level)

	# «исследуем» первые три комнаты
	for i in range(3):
		var r: Dictionary = rooms[i]
		mm.update_player(Vector2((int(r["x"]) + 2) * 32, (int(r["y"]) + int(r["h"]) - 2) * 32))

	# точка «игрока» в третьей комнате
	var dummy := Node2D.new()
	var r2: Dictionary = rooms[2]
	dummy.position = Vector2((int(r2["x"]) + 4) * 32, (int(r2["y"]) + 5) * 32)
	add_child(dummy)

	var layer := CanvasLayer.new()
	add_child(layer)
	var view: Control = MapView.new()
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(view)
	view.setup(dummy, true)
	print("MAP_TEST_OK rooms=%d visited=%d markers=%d" % [mm.rooms.size(), mm.visited.size(), mm.markers.size()])
