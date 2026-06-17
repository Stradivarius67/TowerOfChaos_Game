extends Node2D

# Песочница способностей и гейтов (Задача 2). Ставит три гейта — по одному на
# способность — и выдаёт способности по очереди: видно, как нужный гейт
# растворяется (а остальные стоят). Доказывает «каждый гейт снимается ровно
# своей способностью».
# Запуск: открыть test/AbilityGymTest.tscn (F6) или
#   HOME=... Godot --path . res://test/AbilityGymTest.tscn
# Переиспользует scenes/Main.tscn — без дублирования логики.

const MAIN_SCENE := "res://scenes/Main.tscn"
const AbilityGate := preload("res://scripts/AbilityGate.gd")
const AbilityManager := preload("res://scripts/AbilityManager.gd")

func _ready() -> void:
	var main: Node2D = load(MAIN_SCENE).instantiate()
	add_child(main)
	await get_tree().process_frame
	main.menus.hide_all()
	main.start_new_run()
	await get_tree().process_frame

	var base: Vector2 = main.player.global_position + Vector2(0, -64)
	var i := 0
	for aid in AbilityManager.ABILITIES.keys():
		var gate := AbilityGate.new()
		gate.required_ability = aid
		gate.position = base + Vector2(150 + i * 120, 0)
		gate.gate_opened.connect(func(g): print("GATE_OPENED ", g.required_ability))
		main.add_child(gate)
		i += 1

	# выдаём способности по очереди — соответствующие гейты гаснут один за другим
	for aid in AbilityManager.ABILITIES.keys():
		await get_tree().create_timer(1.5).timeout
		AbilityManager.grant(aid)
		main.player.set(str(AbilityManager.ABILITIES[aid]["player_flag"]), true)
		main.hud.flash("Получено: %s" % str(AbilityManager.ABILITIES[aid]["name"]))
