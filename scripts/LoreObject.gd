extends Node2D
class_name LoreObject

# LoreObject (Задача 4) — интерактивная табличка/реликвия с записью лора.
# Само рисует каменную плиту с мерцающей руной; проверку дистанции и [E]
# выполняет Main (_update_lore), как для пьедесталов/старика. По прочтении
# открывает запись в LoreJournal и тускнеет.

const LoreDB = preload("res://scripts/LoreDB.gd")

@export var lore_id: StringName = &"fallen_gods"
var used := false
var _t := 0.0

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func title() -> String:
	return str(LoreDB.get_entry(lore_id).get("title", "Реликвия"))

func body() -> String:
	return str(LoreDB.get_entry(lore_id).get("body", ""))

func _draw() -> void:
	var glow := 0.5 + 0.35 * sin(_t * 3.0)
	var frame := Color(0.6, 0.55, 0.4) if used else Color(0.86, 0.78, 0.5)
	draw_rect(Rect2(-13, -46, 26, 42), Color(0.18, 0.16, 0.14, 0.95), true) # плита
	draw_rect(Rect2(-13, -46, 26, 42), frame, false, 2.0)
	var rune := Color(0.7, 0.85, 1.0, 0.2 if used else glow)
	draw_circle(Vector2(0, -25), 6.0, rune) # светящаяся руна
	draw_line(Vector2(-6, -25), Vector2(6, -25), rune, 1.5)
