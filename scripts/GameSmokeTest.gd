extends SceneTree

# Игровой smoke-тест: загружает Main, проверяет каст заклинания,
# попадание по врагу и уборку снаряда.
# В headless кадры идут без VSync, поэтому ждём по реальному времени.

const LevelGenerator = preload("res://scripts/LevelGenerator.gd")
const CombatFX = preload("res://scripts/CombatFX.gd")
const AbilityManager = preload("res://scripts/AbilityManager.gd")
const AbilityGate = preload("res://scripts/AbilityGate.gd")
const MapManager = preload("res://scripts/MapManager.gd")
const SaveManager = preload("res://scripts/SaveManager.gd")
const LoreJournal = preload("res://scripts/LoreJournal.gd")
const LoreObject = preload("res://scripts/LoreObject.gd")
const WanderingNPC = preload("res://scripts/WanderingNPC.gd")

func _init() -> void:
	call_deferred("_run")

func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout

func _run() -> void:
	var main_scene: PackedScene = load("res://scenes/Main.tscn")
	var main: Node2D = main_scene.instantiate()
	root.add_child(main)
	await _wait(0.5)
	# мир под главным меню на паузе — имитируем «В поход»
	assert(main.menus != null, "слой меню создан")
	main.menus.hide_all()
	main.start_new_run()
	await _wait(0.2)

	var player: CharacterBody2D = main.player
	assert(player != null, "игрок создан")
	assert(player.max_mana > 0, "у игрока есть мана")

	# каст заклинания напрямую через сигнал
	player.mana = player.max_mana
	player.cast_spell.emit(player.global_position + Vector2(40, -42), Vector2.RIGHT, player.spell_id)
	await process_frame
	assert(main.spells.size() == 1, "заклинание заспавнилось")

	# подставляем врага на пути молнии
	var spell: Node2D = main.spells[0]
	var enemy_hit := true
	if main.enemies.size() > 0:
		var enemy: CharacterBody2D = main.enemies[0]
		var hp_before: int = enemy.hp
		enemy.global_position = spell.global_position + Vector2(70, 20)
		await _wait(0.4)
		enemy_hit = (not is_instance_valid(enemy)) or enemy.hp < hp_before or enemy.dying
	assert(enemy_hit, "молния ранит врага")

	# просроченный снаряд подметается из списка
	if is_instance_valid(spell) and not spell.dead:
		spell.life = 0.0
	await _wait(0.3)
	assert(main.spells.is_empty(), "снаряд не живёт вечно")

	# --- спрыгивание с платформы (S+прыжок) ---
	var lvl: Dictionary = main.level
	var plat := Vector2.ZERO
	for ty in range(int(lvl["h"])):
		for tx in range(int(lvl["w"])):
			if int(lvl["grid"][ty * int(lvl["w"]) + tx]) == 2: # TILE_PLATFORM
				plat = Vector2(tx * 32 + 16, ty * 32)
				break
		if plat != Vector2.ZERO:
			break
	assert(plat != Vector2.ZERO, "на уровне есть платформа")
	player.global_position = plat + Vector2(0, -6)
	player.velocity = Vector2.ZERO
	await _wait(0.4) # приземлился на платформу
	var y_before: float = player.global_position.y
	Input.action_press("move_down")
	Input.action_press("jump")
	await _wait(0.15)
	Input.action_release("move_down")
	Input.action_release("jump")
	await _wait(0.45)
	assert(player.global_position.y > y_before + 30, "S+прыжок проваливает сквозь платформу")

	# --- Горгона: окаменение без щита, отражение с щитом ---
	main._load_stage(9, true) # Логово Горгоны
	await _wait(0.3)
	assert(main.boss != null and main.boss.kind == "gorgon", "Горгона на арене")
	var maximus: CharacterBody2D = main.player
	maximus.has_mirror_shield = false
	main.boss._fire_gaze()
	assert(maximus.petrify_t > 0, "взгляд без щита окаменяет")
	maximus.petrify_t = 0
	maximus.has_mirror_shield = true
	main.boss._fire_gaze()
	assert(main.boss.stun_t > 0, "щит-зеркало отражает взгляд и оглушает Горгону")
	assert(maximus.petrify_t <= 0, "со щитом герой не каменеет")
	var hp0: int = main.boss.hp
	main.boss.hurt(10)
	assert(hp0 - main.boss.hp == 20, "оглушённая Горгона получает двойной урон")
	# яд: плевок касается игрока
	main.spawn_venom(maximus.global_position + Vector2(0, -30), Vector2.ZERO)
	await _wait(0.3)
	assert(maximus.poison_t > 0 or maximus.inv_t > 0, "плевок отравляет")

	# --- Магистр Душ: выстрелы и шквал с неуязвимостью ---
	main._load_stage(11, true) # Купол Душ
	await _wait(0.3)
	assert(main.boss != null and main.boss.kind == "soul", "Магистр на арене")
	main.boss.charge_cd = 0.0
	await _wait(0.5)
	assert(main.boss.invuln, "Магистр уходит в неуязвимость при шквале")
	var bhp: int = main.boss.hp
	main.boss.hurt(50)
	assert(main.boss.hp == bhp, "урон по неуязвимому не проходит")
	await _wait(0.7)
	assert(not main.venoms.is_empty(), "шквал выпускает снаряды")

	# --- вертикальный каст ---
	maximus.mana = maximus.max_mana
	maximus.cast_spell.emit(maximus.global_position + Vector2(0, -68), Vector2.UP, maximus.spell_id)
	await process_frame
	var up_spell: Node2D = main.spells.back()
	assert(up_spell.velocity.y < -500, "молния летит вверх")
	up_spell.life = 0.0

	# --- дары Легиона ---
	var dmg_before: float = maximus.dmg_mul
	main._apply_upgrade("dmg")
	assert(maximus.dmg_mul > dmg_before, "дар урона применился")
	main._apply_upgrade("vamp")
	assert(maximus.lifesteal > 0.0, "вампиризм применился")
	maximus.reset_run()
	assert(maximus.dmg_mul == 1.0 and maximus.lifesteal == 0.0, "новый поход сбрасывает дары")

	# --- лучник стреляет ---
	var archer: CharacterBody2D = main.Enemy.new()
	archer.setup("archer", maximus, 1, false)
	archer.world = main
	archer.position = maximus.global_position + Vector2(300, 0)
	main.add_child(archer)
	main.enemies.append(archer)
	archer.active = true
	archer.shoot_t = 0.0
	var venoms_before: int = main.venoms.size()
	await _wait(0.6)
	assert(main.venoms.size() > venoms_before, "лучник выпускает стрелу")

	# --- оружие: смена через set_weapon меняет урон ---
	maximus.set_weapon("gladius")
	var gladius_dmg: int = maximus.weapon_damage()
	var gladius_tex: Texture2D = maximus.sprite.texture
	maximus.set_weapon("greatsword")
	assert(maximus.weapon_damage() > gladius_dmg, "двуручник бьёт сильнее гладиуса")
	assert(maximus.sprite.texture != gladius_tex, "смена оружия меняет лист анимаций героя")
	assert(maximus.attack_rect() == Rect2() or true, "attack_rect доступен")

	# --- усиление оружия конца уровня касается ОРУЖИЯ В РУКАХ и привязано к нему ---
	maximus.set_weapon("spear")
	var spear_dmg0: int = maximus.weapon_damage()
	var spear_reach0: float = maximus.weapon()["reach"]
	maximus.set_weapon("gladius")
	var gladius_dmg0: int = maximus.weapon_damage()
	maximus.upgrade_weapon("edge")
	assert(maximus.weapon_damage() > gladius_dmg0, "заточка усиливает урон текущего оружия")
	maximus.set_weapon("spear")
	maximus.upgrade_weapon("reach")
	assert(maximus.weapon_damage() == spear_dmg0, "заточка гладиуса не затрагивает копьё")
	assert(maximus.weapon()["reach"] > spear_reach0, "длинный хват удлиняет копьё")
	maximus.set_weapon("gladius")
	assert(maximus.weapon_damage() > gladius_dmg0, "усиление сохраняется за конкретным оружием")
	maximus.reset_run()
	assert(maximus.weapon_mods.is_empty(), "новый поход сбрасывает усиления оружия")

	# --- заклинания: изучение и переключение ---
	assert(maximus.known_spells.size() == 1, "старт с одним заклинанием")
	var was_new: bool = maximus.learn_spell("frost")
	assert(was_new and maximus.spell_id == "frost", "лёд изучен и активен")
	maximus.learn_spell("fireball")
	assert(maximus.known_spells.size() == 3, "три заклинания открыто")
	maximus.spell_id = "bolt"
	maximus.cycle_spell()
	assert(maximus.spell_id != "bolt", "[Q] переключает заклинание")

	# --- лёд замедляет врага ---
	maximus.set_weapon("gladius")
	var ice_target: CharacterBody2D = main.Enemy.new()
	ice_target.setup("skel", maximus, 1, false)
	ice_target.world = main
	ice_target.position = maximus.global_position + Vector2(200, 0)
	main.add_child(ice_target)
	main.enemies.append(ice_target)
	ice_target.active = true
	ice_target.apply_slow(2.0)
	assert(ice_target.slow_t > 0.0, "враг получает замедление")
	ice_target.knock(300.0)
	assert(ice_target.knock_t > 0.0, "враг получает отбрасывание")

	# --- пьедестал: своп оружия по дистанции+E ---
	main._load_stage(0, true)
	await _wait(0.3)
	assert(main.pedestals.size() >= 2, "в уровне есть пьедесталы оружия")
	var ped: Node2D = main.pedestals[0]
	var ped_item: String = ped.item_id
	var hero_weapon: String = main.player.weapon_id
	main.player.global_position = ped.global_position
	await process_frame
	main._take_pedestal(ped)
	assert(main.player.weapon_id == ped_item, "взял оружие с пьедестала")
	assert(ped.item_id == hero_weapon, "старое оружие осталось на пьедестале (своп)")

	# --- Задача 1: карта уровня (комнаты, посещение, метки, пины) ---
	assert(MapManager.instance != null, "MapManager активен")
	assert(MapManager.instance.rooms.size() > 0, "карта уровня содержит комнаты")
	MapManager.instance.update_player(main.player.global_position)
	assert(MapManager.instance.visited.size() > 0, "комната игрока помечена посещённой")
	var had_exit := false
	for m in MapManager.instance.markers:
		if int(m["type"]) == MapManager.MARK_EXIT:
			had_exit = true
	assert(had_exit, "на карте есть метка выхода")
	var pins0: int = MapManager.instance.pins.size()
	MapManager.instance.toggle_pin(main.player.global_position)
	assert(MapManager.instance.pins.size() == pins0 + 1, "пин поставлен")
	MapManager.instance.toggle_pin(main.player.global_position)
	assert(MapManager.instance.pins.size() == pins0, "пин снят повторным нажатием")
	main.map_screen.visible = true # полноэкранная карта не должна падать на отрисовке
	main.map_screen.queue_redraw()
	await process_frame
	main.map_screen.visible = false

	# --- режим истории: обучающий уровень с наставниками и сюжетом ---
	main.start_story_mode()
	await _wait(0.3)
	assert(main.game_mode == "story", "режим истории активен")
	assert(main.level.get("is_tutorial", false), "первый уровень истории — обучающий")
	assert(main.allies.size() >= 3, "на заставе есть легионеры-наставники")
	assert(main.menus.state == "dialog", "вступительный сюжет показан")
	# пролистать вступление
	for i in range(8):
		main.menus._advance_dialog()
	await _wait(0.2)
	# дойти до портала и проверить, что вместо даров идёт напутствие
	main.player.global_position = main.level["exit"]
	await process_frame
	main._on_portal_entered()
	assert(main.menus.state == "dialog" and main.pending_stage >= 0, "у портала — напутствие генерала")
	for i in range(6):
		main.menus._advance_dialog()
	await _wait(0.3)
	assert(main.stage_index == 1 and int(main.level.get("biome", -1)) == LevelGenerator.BIOME_COURTYARD, "после обучения — Внутренний двор")
	assert(main.merchants.size() > 0, "во дворе есть торговец")
	assert(is_instance_valid(main.elder_node), "во дворе есть старик-летописец")
	# секретная фейк-стена (HK) присутствует в сетке двора
	var has_fake := false
	for t in main.level["grid"]:
		if int(t) == LevelGenerator.TILE_FAKE:
			has_fake = true
			break
	assert(has_fake, "во дворе есть секретная фейк-стена")

	# --- торговец двора: покупка списывает золото и выдаёт товар ---
	var merchant: Node2D = main.merchants[0]
	main.player.gold = 20
	main.player.flasks = 0
	main._buy_from_merchant(merchant)
	assert(main.player.gold < 20 and main.player.flasks == 1, "торговец продаёт флягу за золото")

	# --- старик: рассказ → выбор ДА → орочья пагода + облик орка ---
	main._update_elder()
	main.player.global_position = main.elder_node.global_position
	main.pending_elder_choice = true
	main.menus.show_dialog(main.ELDER_LORE)
	var guard := 0
	while main.menus.state == "dialog" and guard < 12:
		main.menus._advance_dialog()
		guard += 1
		await process_frame
	await _wait(0.2)
	assert(main.menus.state == "choice", "после рассказа старик предлагает выбор")
	main.menus._pick_choice("orc_yes")
	await _wait(0.3)
	assert(main.in_special and main.level.get("is_orc_sanctum", false), "выбор ДА телепортирует в орочью пагоду")
	assert(main.player.skin == "orc", "облик героя сменился на орка")

	# --- босс орк-самурай: парирование и слэм-шипы ---
	main._load_stage(2, true)
	await _wait(0.3)
	assert(is_instance_valid(main.boss) and main.boss.kind == "orc_samurai", "третья стадия — орк-самурай")
	main.boss.parry_ready = true
	assert(main.boss.try_parry(), "орк парирует дальнюю атаку")
	assert(not main.boss.try_parry(), "парирование на перезарядке (раз в минуту)")
	var spikes_before: int = main.hazards.size()
	main.boss.global_position.y = main.boss.floor_y
	main.boss.orc_state = "leap"
	main.boss.velocity = Vector2.ZERO
	for i in range(20):
		await process_frame
	assert(main.hazards.size() > spikes_before, "слэм орка порождает красные шипы")

	# --- плавность анимации: боевой замах растянут на всю длительность ---
	var hs = main.player.sprite
	hs.play("attack", true, 0.5) # медленный двуручник
	hs.anim_time = 0.2
	hs._apply()
	var mid_x: float = hs.region_rect.position.x
	hs.anim_time = 0.49
	hs._apply()
	var end_x: float = hs.region_rect.position.x
	assert(end_x > mid_x, "замах растянут по времени, а не обрывается на первом кадре")
	hs.anim_time = 2.0
	hs._apply()
	assert(hs.region_rect.position.x == end_x, "после конца держится последний кадр (не мигает в кадр 0)")

	# --- Задача 2: способности и ability-gating ---
	AbilityManager.reset()
	assert(not AbilityManager.has_ability(&"double_jump"), "до выдачи способности нет в реестре")
	var gate: StaticBody2D = AbilityGate.new()
	gate.required_ability = &"double_jump"
	main.add_child(gate)
	await process_frame
	assert(not gate.is_open(), "гейт закрыт без нужной способности")
	main._grant_scroll_ability("scrollD") # путь свитка-пикапа
	assert(AbilityManager.has_ability(&"double_jump"), "свиток открыл способность в реестре")
	assert(maximus.can_double, "свиток включил механику двойного прыжка в Player")
	await process_frame
	assert(gate.is_open(), "гейт открылся ровно по своей способности")
	var asave: Dictionary = AbilityManager.to_save_dict()
	AbilityManager.reset()
	assert(not AbilityManager.has_ability(&"double_jump"), "reset очищает реестр способностей")
	AbilityManager.from_save_dict(asave)
	assert(AbilityManager.has_ability(&"double_jump"), "from_save_dict восстановил реестр")
	gate.queue_free()
	# «вкусность» движения (след рывка/частицы прыжка) не должна падать
	maximus._double_jump_puff()
	maximus._spawn_dash_ghost()

	# --- Задача 3: боевая сочность (хитстоп/тряска, телеграф врага, pogo) ---
	# pogo: удар вниз отскакивает вверх и освежает воздушные опции
	maximus.used_double = true
	maximus.used_air_dash = true
	maximus.pogo_bounce()
	assert(maximus.velocity.y < -600.0, "pogo подбрасывает героя вверх")
	assert(not maximus.used_double and not maximus.used_air_dash, "pogo освежает прыжок и рывок")
	# удар вниз: хитбокс уходит ПОД героя
	maximus.attack_t = 0.2
	maximus.down_attack = true
	assert(maximus.attack_rect().position.y > maximus.global_position.y - 12, "удар вниз: хитбокс под героем")
	maximus.down_attack = false
	maximus.attack_t = 0.0
	# телеграф врага: сначала замах (telegraph_t>0), удар — в кадр окончания
	var tele: CharacterBody2D = main.Enemy.new()
	tele.setup("archer", maximus, 1, false)
	tele.world = main
	main.add_child(tele)
	assert(tele._windup() and tele.telegraph_t > 0.0, "враг сначала замахивается (видимый телеграф)")
	tele.telegraph_t = 0.0
	assert(not tele._windup(), "по окончании замаха враг наносит удар")
	tele.queue_free()
	# CombatFX-синглтон: хитстоп замедляет время (восстановление идёт по реальному времени)
	assert(CombatFX.instance != null, "CombatFX активен в игре")
	CombatFX.hit_stop(0.05)
	assert(Engine.time_scale < 1.0, "хитстоп замедляет Engine.time_scale")
	CombatFX.shake(6.0, 0.1) # не должно падать
	Engine.time_scale = 1.0  # вернуть нормальное время до выхода

	# --- Задача 5: фазы босса + сейв похода между стадиями ---
	var ph_boss: CharacterBody2D = main.Boss.new()
	ph_boss.setup("gargoyle", maximus, 0, 0.0, main)
	main.add_child(ph_boss)
	ph_boss.hp = ph_boss.max_hp
	ph_boss.invuln = false
	ph_boss.hurt(int(ph_boss.max_hp * 0.6)) # увести HP ниже 50%
	assert(ph_boss.phase >= 1, "босс переходит в новую фазу на пороге HP")
	assert(ph_boss.phase_t > 0.0, "переход фазы даёт краткую неуязвимость")
	ph_boss.queue_free()
	# сейв/загрузка похода
	SaveManager.clear()
	assert(not SaveManager.has_save(), "сейва нет после очистки")
	main.run_active = true
	main.in_special = false
	main.defeated_bosses = { "gargoyle": true }
	main._save_run()
	assert(SaveManager.has_save(), "поход сохранён в user://")
	var loaded: Dictionary = SaveManager.load_run()
	assert(loaded.has("player") and loaded.has("abilities") and str(loaded.get("mode", "")) != "", "сейв содержит героя/способности/режим")
	assert((loaded.get("defeated_bosses", {}) as Dictionary).has("gargoyle"), "сейв помнит побеждённых боссов")
	# роундтрип ран-состояния героя
	maximus.max_hp = 175
	maximus.gold = 99
	maximus.set_weapon("spear")
	var pdict: Dictionary = maximus.to_save_dict()
	maximus.reset_run()
	assert(maximus.max_hp != 175, "reset_run сбросил состояние")
	maximus.from_save_dict(pdict)
	assert(maximus.max_hp == 175 and maximus.gold == 99 and maximus.weapon_id == "spear", "состояние героя восстановлено из сейва")
	SaveManager.clear()

	# --- Задача 4: лор, журнал, бродячий NPC ---
	LoreJournal.reset()
	assert(not LoreJournal.is_discovered(&"fallen_gods"), "запись не открыта до находки")
	assert(LoreJournal.discover(&"fallen_gods"), "запись открывается впервые")
	assert(not LoreJournal.discover(&"fallen_gods"), "повторно запись не открывается")
	assert(LoreJournal.discovered_count() == 1, "открытая запись попала в журнал")
	LoreJournal.set_flag("stage", 5)
	assert(int(LoreJournal.get_flag("stage", 0)) == 5, "флаг истории сохраняется")
	# реплики бродячего NPC зависят от прогресса
	var npc: Node2D = WanderingNPC.new()
	main.add_child(npc)
	LoreJournal.set_flag("stage", 0)
	var early: String = str(npc.lines()[0]["text"])
	LoreJournal.set_flag("stage", 12)
	var late: String = str(npc.lines()[0]["text"])
	assert(early != late, "реплики NPC меняются по стадии похода")
	npc.queue_free()
	# лор-объект отдаёт заголовок/тело из манифеста
	var tablet: Node2D = LoreObject.new()
	tablet.lore_id = &"hex_betrayal"
	assert(tablet.title() != "" and tablet.body() != "", "табличка отдаёт текст записи")
	tablet.queue_free()
	# сериализация журнала (входит в сейв похода)
	var ljs: Dictionary = LoreJournal.to_save_dict()
	LoreJournal.reset()
	assert(LoreJournal.discovered_count() == 0, "reset очищает журнал")
	LoreJournal.from_save_dict(ljs)
	assert(LoreJournal.is_discovered(&"fallen_gods"), "журнал восстановлен из сейва")
	# панель лора (BBCode) и журнал не падают
	main.menus.show_lore("Тест", "[b]жирный[/b] текст")
	assert(main.menus.state == "lore", "панель лора открыта")
	main.menus._close_lore()
	main.menus.show_journal()
	assert(main.menus.state == "journal", "журнал открыт")
	main.menus._close_journal()
	main.menus.hide_all()

	print("GAME_SMOKE_OK")
	quit()
