extends Node2D

# Изолированная проверка боссов-вех (Задача 5): запускает поход и сразу прыгает
# на арену босса. Видно фазовые переходы по порогам HP (50%/25% — неуязвимость-
# вспышка + тряска + сообщение «в ярости! Фаза N») и драматичный трек арены.
# Сейв пишется на входе в стадию (см. user://savegame.cfg) — это адаптация под
# роглайт вместо save-anywhere скамеек.
# Запуск: открыть test/BossArenaTest.tscn (F6) или
#   HOME=... Godot --path . res://test/BossArenaTest.tscn

const MAIN_SCENE := "res://scenes/Main.tscn"

func _ready() -> void:
	var main: Node2D = load(MAIN_SCENE).instantiate()
	add_child(main)
	await get_tree().process_frame
	main.menus.hide_all()
	main.start_new_run()
	await get_tree().process_frame
	main._load_stage(1, true) # спринт STAGES[1] — арена босса-легионера со щупальцами
	print("BOSS_ARENA_TEST_OK boss=%s" % (str(main.boss.kind) if is_instance_valid(main.boss) else "none"))
