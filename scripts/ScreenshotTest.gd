extends SceneTree

# Снимает кадр игры для визуальной проверки графики.
# SHOT_STAGE — номер стадии, SHOT_CAST=1 — кастануть заклинание перед снимком.
# Запускать БЕЗ --headless (нужен настоящий рендер).

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var stage := 0
	var env_stage := OS.get_environment("SHOT_STAGE")
	if env_stage != "":
		stage = int(env_stage)

	var main: Node2D = load("res://scenes/Main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	if stage >= 0:
		main.menus.hide_all()
		main.start_new_run()
		if stage > 0:
			main._load_stage(stage, true)
	elif OS.get_environment("SHOT_SETTINGS") == "1":
		main.menus.show_settings("main")
	for i in range(40):
		await process_frame

	if OS.get_environment("SHOT_UPGRADES") == "1":
		main._offer_upgrades()
		for i in range(10):
			await process_frame

	if OS.get_environment("SHOT_STORY") == "1":
		main.start_story_mode()
		for i in range(20):
			await process_frame
		if OS.get_environment("SHOT_STORY_DIALOG") != "1":
			# закрыть вступление и подойти к наставнику движения
			for i in range(8):
				main.menus._advance_dialog()
			await process_frame
			if main.allies.size() > 0:
				main.player.global_position = main.allies[0].global_position + Vector2(40, 0)
				main.player.velocity = Vector2.ZERO
			for i in range(30):
				await process_frame

	if OS.get_environment("SHOT_CASTANIM") == "1":
		var hsp = main.player.sprite
		hsp.play("cast", true, 0.3)
		hsp.anim_time = 0.27  # ближе к концу — кадр, который раньше был пустым
		hsp._apply()
		for i in range(2):
			await process_frame

	var story_stage := OS.get_environment("SHOT_STORYSTAGE")
	if story_stage != "":
		main.start_story_mode()
		for i in range(6):
			await process_frame
		while main.menus.state == "dialog":
			main.menus._advance_dialog()
			await process_frame
		main._load_stage(int(story_stage), true)
		for i in range(36):
			await process_frame
		if OS.get_environment("SHOT_ORC") == "1":
			main._enter_orc_sanctum()
			for i in range(30):
				await process_frame
		if main.boss != null and OS.get_environment("SHOT_CHARGE") == "1":
			main.boss.orc_state = "charge_wind"
			main.boss.orc_timer = 5.0
			for i in range(20):
				await process_frame

	if OS.get_environment("SHOT_PEDESTAL") == "1" and main.pedestals.size() > 0:
		main.player.global_position = main.pedestals[0].global_position + Vector2(-10, 0)
		main.player.velocity = Vector2.ZERO
		for i in range(30):
			await process_frame

	if OS.get_environment("SHOT_BARRAGE") == "1" and main.boss != null:
		main.boss.charge_cd = 0.0
		for i in range(50):
			await process_frame

	if OS.get_environment("SHOT_CAST") == "1":
		main.player.cast_spell.emit(main.player.global_position + Vector2(40, -42), Vector2.RIGHT, main.player.spell_id)
		main.player.attack_t = 0.28
		for i in range(6):
			await process_frame

	# SHOT_MELEE=<weapon> — кадр середины взмаха заданным оружием (проверка мувсет-арта)
	var melee_w := OS.get_environment("SHOT_MELEE")
	if melee_w != "":
		main.player.set_weapon(melee_w)
		main.player.begin_attack(str(main.player.weapon().get("style", "combo")), false, 1.0)
		var hsp = main.player.sprite
		hsp.play("attack", true, main.player.attack_dur)
		hsp.anim_time = main.player.attack_dur * 0.5 # середина взмаха
		main.player.attack_t = main.player.attack_dur * 0.5
		main.player._update_sprite(0.0)
		await process_frame

	var img: Image = root.get_viewport().get_texture().get_image()
	var out := ProjectSettings.globalize_path("res://") + "../shot_stage%d.png" % stage
	img.save_png(out.replace("stage-1", "menu"))
	print("SHOT_SAVED ", out)
	quit()
