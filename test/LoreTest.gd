extends Node2D

# Изолированная проверка лора (Задача 4): рядом с героем — две таблички-реликвии
# и бродячий NPC. Подойди и нажми [E]: табличка открывает запись (BBCode-панель)
# и попадает в журнал (меню паузы → «Журнал лора»); NPC говорит реплику по стадии.
# Запуск: открыть test/LoreTest.tscn (F6) или
#   HOME=... Godot --path . res://test/LoreTest.tscn

const MAIN_SCENE := "res://scenes/Main.tscn"
const LoreObject := preload("res://scripts/LoreObject.gd")
const WanderingNPC := preload("res://scripts/WanderingNPC.gd")

func _ready() -> void:
	var main: Node2D = load(MAIN_SCENE).instantiate()
	add_child(main)
	await get_tree().process_frame
	main.menus.hide_all()
	main.start_new_run()
	await get_tree().process_frame
	var p: Vector2 = main.player.global_position
	var ids: Array[StringName] = [&"fallen_gods", &"hex_betrayal"]
	for i in range(2):
		var t: Node2D = LoreObject.new()
		t.lore_id = ids[i]
		t.position = p + Vector2(120 + i * 90, 0)
		main.add_child(t)
		main.lore_objects.append(t)
	var npc: Node2D = WanderingNPC.new()
	npc.position = p + Vector2(-160, 0)
	main.add_child(npc)
	main.wanderer = npc
	print("LORE_TEST_OK tablets=%d" % main.lore_objects.size())
