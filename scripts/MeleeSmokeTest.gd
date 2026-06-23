extends SceneTree

# Smoke-тест уникальных мувсетов оружия (WeaponDB.style):
#  • гладиус   — серия 1→2→3, третий удар добивание (больше урона);
#  • копьё     — выпад с рывком вперёд + длинный хитбокс;
#  • двуручник — заряд масштабирует урон (полный > тычка);
#  • кинжалы   — множитель бэкстаба.
# Плюс end-to-end: удар реально ранит врага через активное окно в Main.
#
# Проверки явные (не assert): провал assert в headless оборвал бы корутину до
# quit() и SceneTree висел бы вечно. Здесь всегда доходим до quit(код=число фейлов).

var _fails := 0

func _init() -> void:
	call_deferred("_run")

func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout

func _check(cond: bool, label: String) -> void:
	if cond:
		print("  ok: ", label)
	else:
		_fails += 1
		print("  FAIL: ", label)

func _run() -> void:
	var main: Node2D = load("res://scenes/Main.tscn").instantiate()
	root.add_child(main)
	await _wait(0.5)
	main.menus.hide_all()
	main.start_new_run()
	await _wait(0.2)
	var player: CharacterBody2D = main.player

	# --- Гладиус: серия 1→2→3, третий — добивание ---
	player.set_weapon("gladius")
	player.begin_attack("combo", false, 0.0)
	_check(player.combo_step == 1 and not player._atk_finisher, "гладиус: первый удар обычный")
	var d1: int = player.weapon_damage()
	player.begin_attack("combo", false, 0.0)
	player.begin_attack("combo", false, 0.0)
	_check(player.combo_step == 3 and player._atk_finisher, "гладиус: третий удар — добивание")
	_check(player.weapon_damage() > d1, "добивание серии бьёт сильнее обычного")

	# --- Копьё: выпад вперёд + длинный хитбокс ---
	player.set_weapon("spear")
	player.begin_attack("thrust", false, 0.0)
	_check(player._atk_lunge > 0.0, "копьё: выпад толкает вперёд")
	_check(player.attack_rect().size.x >= 140.0, "копьё: длинный хитбокс")

	# --- Двуручник: заряд масштабирует урон ---
	player.set_weapon("greatsword")
	player.begin_attack("charge", false, 1.0)
	var d_full: int = player.weapon_damage()
	player.begin_attack("charge", false, 0.0)
	_check(d_full > player.weapon_damage(), "двуручник: полный заряд сильнее тычка")

	# --- Кинжалы: множитель бэкстаба ---
	player.set_weapon("daggers")
	player.begin_attack("flurry", false, 0.0)
	_check(player.attack_backstab_mul() > 1.0, "кинжалы: есть бэкстаб")

	# --- E2E: ближний удар ранит врага через активное окно (Main) ---
	Engine.time_scale = 1.0 # сбросить возможный хитстоп заряда
	for e in main.enemies.duplicate():
		if is_instance_valid(e):
			e.queue_free()
	main.enemies.clear()
	await process_frame
	player.set_weapon("gladius")
	main.spawn_enemy("skel", player.global_position + Vector2(40, 0), 0, false)
	await process_frame
	var foe: CharacterBody2D = main.enemies[0]
	foe.global_position = player.global_position + Vector2(40, 0)
	var hp_before: int = foe.hp
	player.begin_attack("combo", false, 0.0)
	await _wait(0.3)
	var damaged: bool = (not is_instance_valid(foe)) or foe.hp < hp_before or foe.dying
	_check(damaged, "ближний удар ранит врага (активное окно)")

	if _fails == 0:
		print("MELEE_SMOKE_OK")
	else:
		print("MELEE_SMOKE_FAIL ", _fails)
	quit(_fails)
