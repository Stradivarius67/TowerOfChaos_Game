extends Node2D

# Изолированная арена для ручной проверки боевой сочности (Задача 3):
#   • хитстоп + тряска экрана при попаданиях;
#   • видимый телеграф атак (стрелок/налётчик/скелет замахиваются перед ударом);
#   • pogo-отскок: в прыжке [S]+[J] (удар вниз) по врагу подбрасывает героя.
# Запуск: открыть эту сцену в редакторе и нажать F6, либо
#   HOME=... Godot --path . res://test/CombatTest.tscn
# Переиспользует scenes/Main.tscn целиком — без дублирования боевой логики.

const MAIN_SCENE := "res://scenes/Main.tscn"

func _ready() -> void:
	var main: Node2D = load(MAIN_SCENE).instantiate()
	add_child(main)
	await get_tree().process_frame
	main.menus.hide_all()
	main.start_new_run()
	await get_tree().process_frame
	# три архетипа с телеграфом рядом с героем: ближник, стрелок, налётчик
	var p: Vector2 = main.player.global_position
	main.spawn_enemy("skel", p + Vector2(190, 0))
	main.spawn_enemy("archer", p + Vector2(360, 0))
	main.spawn_enemy("guard", p + Vector2(-230, 0))
