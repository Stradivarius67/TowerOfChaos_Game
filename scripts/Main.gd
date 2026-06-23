extends Node2D

const LevelView = preload("res://scripts/LevelView.gd")
const LevelGenerator = preload("res://scripts/LevelGenerator.gd")
const Player = preload("res://scripts/Player.gd")
const Enemy = preload("res://scripts/Enemy.gd")
const Boss = preload("res://scripts/Boss.gd")
const HUD = preload("res://scripts/HUD.gd")
const Pickup = preload("res://scripts/Pickup.gd")
const Portal = preload("res://scripts/Portal.gd")
const Spell = preload("res://scripts/Spell.gd")
const SpellDB = preload("res://scripts/SpellDB.gd")
const WeaponDB = preload("res://scripts/WeaponDB.gd")
const Pedestal = preload("res://scripts/Pedestal.gd")
const BossSpike = preload("res://scripts/BossSpike.gd")
const BossTentacle = preload("res://scripts/BossTentacle.gd")
const TextureLoader = preload("res://scripts/TextureLoader.gd")
const ImpactVfx = preload("res://scripts/ImpactVfx.gd")
const Venom = preload("res://scripts/Venom.gd")
const MenuLayer = preload("res://scripts/MenuLayer.gd")
const Settings = preload("res://scripts/Settings.gd")
const Sfx = preload("res://scripts/Sfx.gd")
const CombatFX = preload("res://scripts/CombatFX.gd")
const AbilityManager = preload("res://scripts/AbilityManager.gd")
const MapManager = preload("res://scripts/MapManager.gd")
const MapView = preload("res://scripts/MapView.gd")
const SaveManager = preload("res://scripts/SaveManager.gd")
const TileDB = preload("res://scripts/TileDB.gd")
const ParallaxBackdrop = preload("res://scripts/ParallaxBackdrop.gd")
const VIGNETTE_SHADER = preload("res://assets/shaders/vignette.gdshader")
const LoreDB = preload("res://scripts/LoreDB.gd")
const LoreJournal = preload("res://scripts/LoreJournal.gd")
const LoreObject = preload("res://scripts/LoreObject.gd")
const WanderingNPC = preload("res://scripts/WanderingNPC.gd")
const FallingLog = preload("res://scripts/FallingLog.gd")
const Merchant = preload("res://scripts/Merchant.gd")
const Elder = preload("res://scripts/Elder.gd")
const VFX_PATH := "res://assets/sprites/vfx-atlas.png"

const BOSS_NAMES := {
	"gargoyle": "СТРАЖ КАТАКОМБ",
	"reaper": "ЖНЕЦ ХАОСА",
	"mantis": "БОГОМОЛ-ПРЕТОРИАНЕЦ",
	"gorgon": "ГОРГОНА — МАТЬ ЗМЕЙ",
	"soul": "МАГИСТР ДУШ",
	"hex": "ГЕКС — ПРИЗЫВАТЕЛЬ ХАОСА",
	"tentacle_legionary": "ЛЕГИОНЕР С ЩУПАЛЬЦАМИ",
	"orc_samurai": "ПРОКЛЯТЫЙ ОРК-САМУРАЙ"
}

const MUSIC := {
	"catacombs": "res://assets/music/catacombs.ogg",
	"barracks": "res://assets/music/barracks.ogg",
	"sanctum": "res://assets/music/sanctum.ogg",
	"menu": "res://assets/music/menu.ogg",
	"forest": "res://assets/music/forest.ogg"
}

const Ally = preload("res://scripts/Ally.gd")

# Вступление режима истории — сюжетный плот
const STORY_INTRO := [
	{ "speaker": "Хроника Легиона",
	  "text": "Пали Забытые Боги. Их троны опустели, и мир дрогнул без древних опор." },
	{ "speaker": "Генерал Хронос",
	  "text": "Гекс, мой собственный волшебник, чародей Бога Хроноса, предал Легион сразу после Падения." },
	{ "speaker": "Генерал Хронос",
	  "text": "Он погрузился в Хаос и воздвиг Башню, что разъедает само время. Максимус — остановить его должен ты." },
	{ "speaker": "Генерал Хронос",
	  "text": "Поднимись по Башне, сокруши его прислужников и узнай, ПОЧЕМУ Гекс предал нас. Но сперва — вспомни выучку. Вперёд, на заставу." }
]

const ELDER_LORE := [
	{ "speaker": "Старый Эльф-Узник",
	  "text": "Когда-то это место строили орки для своего сёгуна — и держали башню не только как пометку новых земель, но и как пыточную и тюрьму для эльфов." },
	{ "speaker": "Старый Эльф-Узник",
	  "text": "Я провёл здесь в цепях полвека... Максимус, хочешь ли ты больше узнать об орках?" }
]

const STORY_OUTRO := [
	{ "speaker": "Маг Легиона Сильвий",
	  "text": "Ты готов, легионер. За этим порталом — предместье Черной башни. Там уже пропадают патрули." },
	{ "speaker": "Генерал Хронос",
	  "text": "Иди, Максимус. Пробейся через улицы, найди вход в Башню и добудь правду. Аве, Легион!" }
]

const STAGES := [
	{ "kind": "level", "biome": 11, "title": "Предместье Черной башни" },
	{ "kind": "arena", "boss": "tentacle_legionary", "biome": 11, "title": "Сломанные ворота" },
	{ "kind": "level", "biome": 0, "title": "Катакомбы Башни" },
	{ "kind": "arena", "boss": "gargoyle", "biome": 0, "title": "Логово Стража" },
	{ "kind": "level", "biome": 1, "title": "Казармы Легиона" },
	{ "kind": "arena", "boss": "reaper", "biome": 1, "title": "Зал Жнеца" },
	{ "kind": "level", "biome": 2, "title": "Затопленные Сады" },
	{ "kind": "arena", "boss": "mantis", "biome": 2, "title": "Сад Богомола" },
	{ "kind": "level", "biome": 6, "title": "Лес Горгоны" },
	{ "kind": "arena", "boss": "gorgon", "biome": 6, "title": "Логово Горгоны" },
	{ "kind": "level", "biome": 3, "title": "Обсерватория Душ" },
	{ "kind": "arena", "boss": "soul", "biome": 3, "title": "Купол Душ" },
	{ "kind": "level", "biome": 7, "title": "Крипта Эха" },
	{ "kind": "level", "biome": 8, "title": "Лунный Акведук" },
	{ "kind": "level", "biome": 9, "title": "Кузня Титанов" },
	{ "kind": "level", "biome": 10, "title": "Библиотека Забвения" },
	{ "kind": "level", "biome": 4, "title": "Святилище Хаоса" },
	{ "kind": "arena", "boss": "hex", "biome": 5, "title": "Тронный Зал Гекса" }
]

var level: Dictionary = {}
var level_view: Node2D
var player: CharacterBody2D
var enemies: Array[CharacterBody2D] = []
var pickups: Array[Area2D] = []
var portal: Area2D
var boss: CharacterBody2D
var hud: Control
var music: AudioStreamPlayer
var ui_layer: CanvasLayer
var minimap: Control    # угловая мини-карта (Задача 1)
var map_screen: Control # полноэкранная карта по [TAB]/[M]
var parallax: Node      # нарисованные parallax-задники (B.7)
var stage_index := 0
var spells: Array = [] # нетипизированный: erase обязан работать и для убитых снарядов
var venoms: Array = []
var hazards: Array = []
var pedestals: Array = []
var allies: Array = []
var merchants: Array = []
var lore_objects: Array = [] # таблички лора (Задача 4)
var wanderer: Node2D = null  # бродячий NPC
var vfx_tex: Texture2D
var menus: CanvasLayer
var canvas_mod: CanvasModulate
var game_mode := "sprint"
var current_stages: Array = STAGES # активный маршрут (спринт или история)
var outro_shown := false
var pending_stage := -1 # стадия для загрузки после сюжетного диалога
var elder_node: Node2D = null
var pending_elder_choice := false
var in_special := false  # внутри спец-локации (орочья пагода) вне current_stages
var run_active := false  # идёт поход (для авто-сейва между стадиями, Задача 5)
var defeated_bosses: Dictionary = {} # kind -> true, переживает сейв
# Ближний бой бьёт «активным окном» взмаха: дедупликация попаданий по
# (attack_id+pulse), чтобы цель получала удар раз за пульс (а не каждый кадр).
var _melee_token := -1          # attack_id*8+pulse текущей зоны попаданий
var _melee_hit: Dictionary = {} # instance_id целей, уже задетых этим пульсом
var _melee_pogo_id := -1        # № взмаха, в котором уже сработал отскок (pogo)

func _ready() -> void:
	Settings.load_cfg()
	vfx_tex = TextureLoader.load_image_texture(VFX_PATH)
	_ensure_input()
	_setup_player_and_ui()
	_load_stage(0, true)
	# главное меню поверх мира; мир на паузе до «В поход»
	menus = MenuLayer.new()
	add_child(menus)
	menus.start_run.connect(start_new_run)
	menus.start_story.connect(start_story_mode)
	menus.continue_run.connect(_continue_run)
	menus.resume_game.connect(func() -> void: pass)
	menus.settings_changed.connect(apply_settings)
	menus.upgrade_chosen.connect(_on_upgrade_chosen)
	menus.dialog_done.connect(_on_dialog_done)
	menus.choice_made.connect(_on_choice_made)
	_play_music("menu")
	apply_settings()

func start_new_run() -> void:
	game_mode = "sprint"
	current_stages = STAGES
	run_active = true
	defeated_bosses = {}
	player.reset_run() # рогалик: дары и свитки нового похода — с нуля
	AbilityManager.reset()
	LoreJournal.reset()
	_load_stage(0, true)

func start_story_mode() -> void:
	game_mode = "story"
	outro_shown = false
	in_special = false
	run_active = true
	defeated_bosses = {}
	current_stages = _story_stages()
	player.reset_run()
	AbilityManager.reset()
	LoreJournal.reset()
	_load_stage(0, true)
	# вступительный сюжет поверх обучающего уровня
	menus.show_dialog(STORY_INTRO)

# Маршрут истории: застава → Внутренний двор → Проклятый орк-самурай → полный поход.
func _story_stages() -> Array:
	return [
		{ "kind": "tutorial", "biome": 1, "title": "Застава Легиона" },
		{ "kind": "level", "biome": LevelGenerator.BIOME_COURTYARD, "title": "Внутренний двор Башни" },
		{ "kind": "arena", "boss": "orc_samurai", "biome": LevelGenerator.BIOME_COURTYARD, "title": "Двор: Проклятый Орк-Самурай" }
	] + STAGES.duplicate()

# Сейв похода на переходе между стадиями (Задача 5). Только активный поход и не
# во время спец-локации (орочья пагода вне current_stages).
func _save_run() -> void:
	if not run_active or in_special:
		return
	SaveManager.save_run({
		"mode": game_mode,
		"stage_index": stage_index,
		"defeated_bosses": defeated_bosses.duplicate(),
		"player": player.to_save_dict(),
		"abilities": AbilityManager.to_save_dict(),
		"lore": LoreJournal.to_save_dict(),
	})

# Продолжить сохранённый поход из главного меню.
func _continue_run() -> void:
	var d := SaveManager.load_run()
	if d.is_empty():
		start_new_run()
		return
	game_mode = str(d.get("mode", "sprint"))
	run_active = true
	in_special = false
	outro_shown = true
	current_stages = _story_stages() if game_mode == "story" else STAGES
	defeated_bosses = (d.get("defeated_bosses", {}) as Dictionary).duplicate()
	AbilityManager.from_save_dict(d.get("abilities", {}))
	LoreJournal.from_save_dict(d.get("lore", {}))
	player.from_save_dict(d.get("player", {})) # вернуть умения ДО генерации уровня
	var si: int = clampi(int(d.get("stage_index", 0)), 0, current_stages.size() - 1)
	_load_stage(si, false)
	menus.hide_all()
	hud.flash("Поход продолжен.")

func _on_dialog_done() -> void:
	# рассказ старика закончился — спросить, идти ли к оркам
	if pending_elder_choice:
		pending_elder_choice = false
		menus.show_choice("Старый Эльф-Узник",
			"Открыть тебе путь в тайную пагоду орков?",
			[{ "label": "ДА — веди меня к оркам", "id": "orc_yes" },
			 { "label": "НЕТ — у меня есть дела важнее", "id": "orc_no" }])
		return
	# после напутствия — переход на отложенную стадию (первый ярус Башни)
	if pending_stage >= 0:
		var s := pending_stage
		pending_stage = -1
		_load_stage(s, false)

func _on_choice_made(id: String) -> void:
	if id == "orc_yes":
		_enter_orc_sanctum()
	elif id == "orc_no":
		hud.flash("Старик кивает: «Как пожелаешь, легионер. Башня ждёт.»")

func _enter_orc_sanctum() -> void:
	# старик телепортирует героя в орочью пагоду; облик меняется на Орка-ронина
	if is_instance_valid(elder_node):
		elder_node.used = true
	in_special = true
	player.set_skin("orc")
	_load_special(LevelGenerator.generate_orc_sanctum(), "Чертоги Орочьего Сёгуна")
	hud.flash("Мир завертелся... Ты обрёл облик Орка-ронина с катаной! [Q]")

func _load_special(special_level: Dictionary, title: String) -> void:
	# загрузка локации вне current_stages (stage_index сохраняется для возврата)
	_clear_stage()
	level = special_level
	level_view = LevelView.new()
	add_child(level_view)
	level_view.setup(level)
	level_view.rebuild_collision()
	move_child(level_view, 0)
	MapManager.instance.load_level(level)
	player.position = level["spawn"]
	player.velocity = Vector2.ZERO
	player.attack_t = 0
	player.inv_t = 0.4
	var cam := player.get_node("Camera") as Camera2D
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = int(level["w"]) * 32
	cam.limit_bottom = int(level["h"]) * 32
	for pd in level.get("pedestals", []):
		var ped: Node2D = Pedestal.new()
		ped.setup(str(pd["kind"]), str(pd["id"]))
		ped.position = pd["position"]
		add_child(ped)
		pedestals.append(ped)
	for p in level.get("pickups", []):
		_spawn_pickup(str(p["type"]), p["position"])
	_spawn_portal(level["exit"] + Vector2(0, -38))
	hud.stage_label = title
	_play_music("sanctum")

func apply_settings() -> void:
	if music:
		music.volume_db = linear_to_db(clampf(Settings.music_volume, 0.001, 1.0)) - 4.0
	var cam := player.get_node_or_null("Camera") as Camera2D
	if cam:
		cam.zoom = Vector2(Settings.fov, Settings.fov)
	_apply_ambient()

# Амбиент-свет (CanvasModulate) по биому × яркость: тёмно-холодно в подземельях,
# светло днём во дворе. Реальный свет факелов/героя добавляется поверх.
func _apply_ambient() -> void:
	if not canvas_mod:
		return
	var b := Settings.brightness
	if level.is_empty():
		canvas_mod.color = Color(b, b, b)
		return
	var amb := TileDB.ambient(int(level.get("biome", 0)))
	canvas_mod.color = Color(amb.r * b, amb.g * b, amb.b * b)

func _kill_enemy(enemy: CharacterBody2D) -> void:
	enemies.erase(enemy)
	player.gold += 1
	# облако пыли (vfx 6×5: ряд 2, колонка 4) + труп с затуханием
	ImpactVfx.spawn(self, vfx_tex, 4, 2, enemy.global_position + Vector2(0, -24), 0.45, 0.26, Color(1, 1, 1, 0.85))
	CombatFX.impact(0.05, 3.0) # лёгкий «крунч» смерти врага
	enemy.die()

func _ensure_input() -> void:
	var keys := {
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"move_down": [KEY_S, KEY_DOWN],
		"jump": [KEY_SPACE, KEY_W, KEY_UP],
		"look_up": [KEY_W, KEY_UP],
		"attack": [KEY_J, KEY_X],
		"cast": [KEY_L, KEY_V],
		"dash": [KEY_K, KEY_C, KEY_SHIFT],
		"heal": [KEY_F, KEY_H],
		"interact": [KEY_E],
		"swap_spell": [KEY_Q],
		"map": [KEY_TAB, KEY_M],
		"pause": [KEY_ESCAPE]
	}
	for action in keys.keys():
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for keycode in keys[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = keycode
			if not InputMap.action_has_event(action, ev):
				InputMap.action_add_event(action, ev)

func _setup_player_and_ui() -> void:
	player = Player.new()
	add_child(player)
	player.died.connect(_on_player_died)
	player.cast_spell.connect(_on_cast_spell)

	var cam := Camera2D.new()
	cam.name = "Camera"
	cam.zoom = Vector2(Settings.fov, Settings.fov)
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 7
	player.add_child(cam)
	cam.make_current()

	# мягкий свет на герое — читаемость в тёмных биомах + единая модель света
	var hero_light := PointLight2D.new()
	hero_light.texture = LevelView._light_texture()
	hero_light.color = Color(1.0, 0.96, 0.86)
	hero_light.energy = 0.95
	hero_light.texture_scale = 1.6
	hero_light.blend_mode = Light2D.BLEND_MODE_ADD
	hero_light.position = Vector2(0, -24)
	player.add_child(hero_light)

	# централизованные хитстоп/тряска — узел-синглтон, тряску вешаем на камеру
	add_child(CombatFX.new())
	CombatFX.set_camera(cam)
	add_child(AbilityManager.new()) # реестр способностей (сигнал ability_granted)
	add_child(MapManager.new())     # карта текущего уровня (Задача 1)
	add_child(LoreJournal.new())    # журнал лора + флаги истории (Задача 4)

	parallax = ParallaxBackdrop.new() # фоновые parallax-задники (B.7), свои CanvasLayer -5/-4
	add_child(parallax)

	ui_layer = CanvasLayer.new()
	add_child(ui_layer)

	# виньетка: поверх мира, под HUD — собирает кадр (Задача графики A.7)
	var vignette := ColorRect.new()
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vmat := ShaderMaterial.new()
	vmat.shader = VIGNETTE_SHADER
	vignette.material = vmat
	ui_layer.add_child(vignette)

	hud = HUD.new()
	hud.player = player
	ui_layer.add_child(hud)

	# карта уровня: угловая мини-карта + полноэкранная по [TAB]/[M]
	minimap = MapView.new()
	minimap.anchor_left = 1.0
	minimap.anchor_top = 1.0
	minimap.anchor_right = 1.0
	minimap.anchor_bottom = 1.0
	minimap.offset_left = -222
	minimap.offset_top = -144
	minimap.offset_right = -12
	minimap.offset_bottom = -12
	ui_layer.add_child(minimap)
	minimap.setup(player, false)

	map_screen = MapView.new()
	map_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	map_screen.visible = false
	ui_layer.add_child(map_screen)
	map_screen.setup(player, true)

	canvas_mod = CanvasModulate.new()
	add_child(canvas_mod)

	add_child(Sfx.new())

	music = AudioStreamPlayer.new()
	music.volume_db = -10
	add_child(music)

func _clear_stage() -> void:
	for enemy in enemies:
		if is_instance_valid(enemy):
			enemy.queue_free()
	enemies.clear()
	for spell in spells:
		if is_instance_valid(spell):
			spell.queue_free()
	spells.clear()
	for venom in venoms:
		if is_instance_valid(venom):
			venom.queue_free()
	venoms.clear()
	for hazard in hazards:
		if is_instance_valid(hazard):
			hazard.queue_free()
	hazards.clear()
	for ped in pedestals:
		if is_instance_valid(ped):
			ped.queue_free()
	pedestals.clear()
	for ally in allies:
		if is_instance_valid(ally):
			ally.queue_free()
	allies.clear()
	for merchant in merchants:
		if is_instance_valid(merchant):
			merchant.queue_free()
	merchants.clear()
	if is_instance_valid(elder_node):
		elder_node.queue_free()
	elder_node = null
	for lo in lore_objects:
		if is_instance_valid(lo):
			lo.queue_free()
	lore_objects.clear()
	if is_instance_valid(wanderer):
		wanderer.queue_free()
	wanderer = null
	for pickup in pickups:
		if is_instance_valid(pickup):
			pickup.queue_free()
	pickups.clear()
	if is_instance_valid(portal):
		portal.queue_free()
	portal = null
	if is_instance_valid(boss):
		boss.queue_free()
	boss = null
	if is_instance_valid(level_view):
		level_view.queue_free()
	level_view = null
	if hud:
		hud.boss = null

func _load_stage(index: int, reset_player: bool = false) -> void:
	if index >= current_stages.size():
		index = 0
		reset_player = true
	stage_index = index
	_clear_stage()

	var stage: Dictionary = current_stages[stage_index]
	var kind: String = str(stage["kind"])
	var is_arena: bool = kind == "arena"
	var is_tutorial: bool = kind == "tutorial"
	var biome := int(stage["biome"])
	var boss_kind := str(stage.get("boss", ""))
	# достижимость проверяется по тому, что герой умеет ПРЯМО СЕЙЧАС: до свитка
	# двойного прыжка платформы не должны требовать его (баг «двора» в истории)
	# difficulty 0..1 по прогрессу похода — ВОЗРАСТАЮЩАЯ плотность врагов (старт редкий)
	var difficulty := clampf(float(stage_index) / maxf(1.0, float(current_stages.size()) - 2.0), 0.0, 1.0)
	level = LevelGenerator.generate_tutorial() if is_tutorial else LevelGenerator.generate(
		randi(), biome, is_arena, boss_kind, player.can_double, player.air_dash, difficulty)

	level_view = LevelView.new()
	add_child(level_view)
	level_view.setup(level)
	level_view.rebuild_collision()
	move_child(level_view, 0)
	MapManager.instance.load_level(level) # карта нового яруса (Задача 1)

	if reset_player:
		player.hp = player.max_hp
		player.flasks = player.max_flasks
		player.mana = player.max_mana
	player.position = level["spawn"]
	player.velocity = Vector2.ZERO
	player.attack_t = 0
	player.inv_t = 0.4

	var cam := player.get_node("Camera") as Camera2D
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = int(level["w"]) * 32
	cam.limit_bottom = int(level["h"]) * 32

	for e in level["enemies"]:
		var enemy: CharacterBody2D = Enemy.new()
		enemy.setup(e["type"], player, int(e.get("biome", biome)), bool(e.get("elite", false)))
		enemy.world = self
		enemy.position = e["position"]
		add_child(enemy)
		enemies.append(enemy)

	for p in level.get("pickups", []):
		_spawn_pickup(str(p["type"]), p["position"])

	for pd in level.get("pedestals", []):
		var ped: Node2D = Pedestal.new()
		ped.setup(str(pd["kind"]), str(pd["id"]))
		ped.position = pd["position"]
		add_child(ped)
		pedestals.append(ped)

	for al in level.get("allies", []):
		var ally: Node2D = Ally.new()
		ally.setup(str(al["name"]), str(al["tip"]), str(al.get("actor", "legion_instructor")))
		ally.position = al["position"]
		add_child(ally)
		allies.append(ally)

	for log_data in level.get("logs", []):
		var log: Node2D = FallingLog.new()
		log.world = self
		log.position = log_data["position"]
		add_child(log)
		hazards.append(log)

	for md in level.get("merchants", []):
		var merchant: Node2D = Merchant.new()
		merchant.setup(str(md.get("name", "Торговец")))
		merchant.position = md["position"]
		add_child(merchant)
		merchants.append(merchant)

	var elder_data: Dictionary = level.get("elder", {})
	if not elder_data.is_empty():
		elder_node = Elder.new()
		elder_node.setup(str(elder_data.get("name", "Старый Эльф-Узник")))
		elder_node.position = elder_data["position"]
		add_child(elder_node)

	if is_arena:
		boss = Boss.new()
		boss.setup(boss_kind, player, biome, float(level["floor_y"]), self)
		boss.position = level["boss_spawn"]
		add_child(boss)
		boss.died.connect(_on_boss_died)
		hud.boss = boss
		hud.boss_name = str(BOSS_NAMES.get(boss_kind, boss_kind.to_upper()))
		if boss_kind == "gorgon" and not player.has_mirror_shield:
			hud.flash("Без зеркального щита взгляд Горгоны обращает в камень!")
	else:
		_spawn_portal(level["exit"] + Vector2(0, -38))

	LoreJournal.set_flag("stage", stage_index) # для реплик бродячего NPC
	if not is_tutorial and not is_arena:
		_spawn_lore_and_npc()

	var biome_data := LevelGenerator.biome_data(int(level.get("biome", biome)))
	hud.stage_label = "%d/%d  %s" % [stage_index + 1, current_stages.size(), stage["title"]]
	# на аренах боссов — драматичный трек (смена на входе), на след. стадии вернётся биомный
	_play_music("sanctum" if is_arena else str(biome_data["song"]))
	_apply_ambient() # амбиент-свет под биом (тёмный/дневной)
	if parallax:
		if str(level.get("background_path", "")) != "":
			parallax.set_shown(false) # туториал — со своим фоном
		else:
			parallax.set_shown(true)
			parallax.set_biome(int(level.get("biome", 0)))
	_save_run() # авто-сейв похода на входе в стадию

# Лор-таблички в комнатах + иногда бродячий NPC (Задача 4). Метки идут на карту.
func _spawn_lore_and_npc() -> void:
	var rooms: Array = level.get("rooms", [])
	if rooms.size() < 2:
		return
	var ids: Array = LoreDB.ENTRIES.keys()
	var count := 1 + (stage_index % 2)
	for i in range(count):
		var ri := 1 + ((stage_index + i) % (rooms.size() - 1)) # не у спавна (комната 0)
		var room: Dictionary = rooms[ri]
		var lo: Node2D = LoreObject.new()
		lo.lore_id = ids[(stage_index + i) % ids.size()]
		lo.position = Vector2((int(room["x"]) + int(room["w"]) / 2) * 32, (int(room["y"]) + int(room["h"])) * 32)
		add_child(lo)
		lore_objects.append(lo)
		MapManager.instance.add_marker(MapManager.MARK_NPC, lo.position)
	if stage_index % 2 == 1:
		var nroom: Dictionary = rooms[rooms.size() - 2]
		wanderer = WanderingNPC.new()
		wanderer.position = Vector2((int(nroom["x"]) + int(nroom["w"]) / 2) * 32, (int(nroom["y"]) + int(nroom["h"])) * 32)
		add_child(wanderer)
		MapManager.instance.add_marker(MapManager.MARK_NPC, wanderer.position)

func _update_lore() -> void:
	# ближайшая непрочитанная табличка в зоне — подсказка + [E] открывает запись
	var near: Node2D = null
	var best := 56.0
	for lo in lore_objects:
		if not is_instance_valid(lo) or lo.used:
			continue
		var d: float = lo.global_position.distance_to(player.global_position)
		if d < best:
			best = d
			near = lo
	if near == null:
		return
	hud.prompt = "[E] прочитать: %s" % near.title()
	if Input.is_action_just_pressed("interact"):
		near.used = true
		LoreJournal.discover(near.lore_id)
		menus.show_lore(near.title(), near.body())

func _update_wanderer() -> void:
	if not is_instance_valid(wanderer):
		return
	if wanderer.global_position.distance_to(player.global_position) > 72.0:
		return
	wanderer.face_to(player.global_position.x)
	hud.prompt = "[E] поговорить: %s" % wanderer.npc_name
	if Input.is_action_just_pressed("interact"):
		menus.show_dialog(wanderer.lines())

func _spawn_pickup(kind: String, position: Vector2) -> void:
	var pickup: Area2D = Pickup.new()
	pickup.setup(kind)
	pickup.position = position
	add_child(pickup)
	pickup.picked.connect(_on_pickup_picked)
	pickups.append(pickup)

func _spawn_portal(position: Vector2) -> void:
	portal = Portal.new()
	portal.position = position
	add_child(portal)
	portal.entered.connect(_on_portal_entered)

func _play_music(song: String) -> void:
	# ResourceLoader вместо load_from_file — работает и в экспортированной сборке
	var path := str(MUSIC.get(song, MUSIC["catacombs"]))
	var stream := ResourceLoader.load(path) as AudioStream
	if not stream:
		stream = ResourceLoader.load(MUSIC["catacombs"]) as AudioStream
	music.stop()
	music.stream = stream
	if stream:
		music.play()

func _on_cast_spell(origin: Vector2, dir: Vector2, spell_id: String) -> void:
	var def := SpellDB.get_spell(spell_id)
	var spell: Node2D = Spell.new()
	spell.position = origin
	spell.velocity = dir.normalized() * float(def["speed"])
	spell.damage = int(round(float(def["damage"]) * player.dmg_mul))
	spell.pierce = int(def["pierce"])
	spell.behavior = str(def["behavior"])
	spell.color = def["color"]
	spell.radius = float(def["radius"])
	spell.slow = float(def["slow"])
	spell.life = float(def["life"])
	add_child(spell)
	spells.append(spell)

func spawn_venom(origin: Vector2, vel: Vector2) -> void:
	var v: Node2D = Venom.new()
	v.position = origin
	v.velocity = vel
	v.damage = int(round(9 * Settings.enemy_dmg_mult()))
	add_child(v)
	venoms.append(v)

func spawn_bolt(origin: Vector2, vel: Vector2, tint: Color) -> void:
	var b: Node2D = Venom.new()
	b.kind = "bolt"
	b.color = tint
	b.position = origin
	b.velocity = vel
	b.damage = int(round(10 * Settings.enemy_dmg_mult()))
	b.life = 3.0
	add_child(b)
	venoms.append(b)

func spawn_ground_spikes(x: float, ground_y: float, width: float = 128.0, damage: int = 16,
		tint: Color = Color(0.82, 0.22, 0.9)) -> void:
	var h: Node2D = BossSpike.new()
	h.position = Vector2(clampf(x, 64.0, float(level["w"]) * 32.0 - 64.0), ground_y)
	h.setup(width, int(round(damage * Settings.enemy_dmg_mult())), tint)
	add_child(h)
	hazards.append(h)

func spawn_boss_tentacle(origin: Vector2, vel: Vector2, owner_boss: Node) -> void:
	var t: Node2D = BossTentacle.new()
	t.position = origin
	t.setup(owner_boss, self, vel)
	add_child(t)
	hazards.append(t)

func spawn_enemy(enemy_type: String, position: Vector2, stage_biome: int = -1, elite: bool = false) -> void:
	var enemy: CharacterBody2D = Enemy.new()
	enemy.setup(enemy_type, player, int(level.get("biome", 0)) if stage_biome < 0 else stage_biome, elite)
	enemy.world = self
	enemy.position = position
	add_child(enemy)
	enemies.append(enemy)

func _explode_spell(spell: Node2D) -> void:
	spells.erase(spell)
	# золотая вспышка удара (vfx 6×5: ряд 3, колонка 3)
	ImpactVfx.spawn(self, vfx_tex, 3, 3, spell.global_position, 0.3, 0.3, spell.color)
	spell.explode()

func _spell_apply(spell: Node2D, target: Node) -> void:
	# ледяное заклинание замедляет цель
	if spell.behavior == "frost" and spell.slow > 0.0 and target.has_method("apply_slow"):
		target.apply_slow(spell.slow)

func _spell_blast(spell: Node2D) -> void:
	# огненный взрыв: урон по всем в радиусе вокруг точки попадания
	var center: Vector2 = spell.global_position
	var r2: float = spell.radius * spell.radius
	for enemy in enemies.duplicate():
		if not is_instance_valid(enemy):
			continue
		if enemy.global_position.distance_squared_to(center) <= r2:
			if enemy.hurt(spell.damage) and is_instance_valid(enemy):
				_kill_enemy(enemy)
	if is_instance_valid(boss) and boss.global_position.distance_squared_to(center) <= r2:
		boss.hurt(spell.damage)
	ImpactVfx.spawn(self, vfx_tex, 3, 3, center, 0.5, spell.radius / 90.0, spell.color)
	Sfx.play("enemy_die", -4.0)
	spells.erase(spell)
	spell.explode()

func _physics_process(_delta: float) -> void:
	if not player or level.is_empty():
		return
	var melee_pulse: int = player.attack_pulse()
	if melee_pulse >= 0:
		var token: int = player.attack_id * 8 + melee_pulse
		if token != _melee_token: # новый пульс взмаха — обнуляем список задетых целей
			_melee_token = token
			_melee_hit.clear()
		var hit: Rect2 = player.attack_rect()
		var sword_dmg: int = player.weapon_damage()
		var kb: float = player.weapon_knockback()
		var backstab: float = player.attack_backstab_mul()
		var landed := false
		for enemy in enemies.duplicate():
			if not is_instance_valid(enemy):
				continue
			var eid: int = enemy.get_instance_id()
			if _melee_hit.has(eid) or not hit.intersects(enemy.body_rect()):
				continue
			_melee_hit[eid] = true
			landed = true
			# бэкстаб кинжалов: удар «в спину» — враг смотрит туда же, куда бьёт герой
			var dmg := int(round(sword_dmg * backstab)) if backstab > 1.0 and enemy.facing == player.facing else sword_dmg
			if enemy.has_method("knock"):
				enemy.knock(player.facing * kb)
			if enemy.hurt(dmg) and is_instance_valid(enemy):
				_kill_enemy(enemy)
		for hazard in hazards.duplicate():
			if not is_instance_valid(hazard) or not hazard.has_method("hurt") or not hazard.has_method("rect"):
				continue
			var hid: int = hazard.get_instance_id()
			if _melee_hit.has(hid) or not hit.intersects(hazard.rect()):
				continue
			_melee_hit[hid] = true
			landed = true
			hazard.hurt(sword_dmg)
		if is_instance_valid(boss) and not _melee_hit.has(boss.get_instance_id()) and hit.intersects(boss.body_rect()):
			_melee_hit[boss.get_instance_id()] = true
			boss.hurt(sword_dmg)
			landed = true
		if landed:
			# хитстоп масштабируем уроном: кинжалы остаются «снаппи», двуручник — весомым
			CombatFX.impact(clampf(sword_dmg * 0.0016, 0.02, 0.08), 3.5 + kb * 0.008)
			if player.down_attack and _melee_pogo_id != player.attack_id: # отскок раз за взмах
				_melee_pogo_id = player.attack_id
				player.pogo_bounce()
			if player.lifesteal > 0:
				player.hp = mini(player.max_hp, player.hp + int(ceil(sword_dmg * player.lifesteal)))

	# полёт заклинаний: стены, враги, босс
	for spell in spells.duplicate():
		if not is_instance_valid(spell) or spell.dead:
			spells.erase(spell)
			if is_instance_valid(spell):
				spell.queue_free()
			continue
		if _solid_at(spell.global_position):
			if spell.radius > 0.0:
				_spell_blast(spell)
			else:
				_explode_spell(spell)
			continue
		var srect: Rect2 = spell.rect()
		for enemy in enemies.duplicate():
			if not is_instance_valid(enemy) or not srect.intersects(enemy.body_rect()):
				continue
			_spell_apply(spell, enemy)
			if enemy.hurt(spell.damage) and is_instance_valid(enemy):
				_kill_enemy(enemy)
			if spell.radius > 0.0:
				_spell_blast(spell)
				break
			spell.pierce -= 1
			if spell.pierce < 0:
				_explode_spell(spell)
				break
		for hazard in hazards.duplicate():
			if not is_instance_valid(spell) or spell.dead:
				break
			if not is_instance_valid(hazard) or not hazard.has_method("hurt") or not hazard.has_method("rect"):
				continue
			if srect.intersects(hazard.rect()):
				hazard.hurt(spell.damage)
				if spell.radius > 0.0:
					_spell_blast(spell)
				else:
					_explode_spell(spell)
				break
		if is_instance_valid(spell) and not spell.dead and is_instance_valid(boss) and srect.intersects(boss.body_rect()):
			# орк-самурай может отбить дальнюю атаку (раз в минуту)
			if boss.has_method("try_parry") and boss.try_parry():
				_explode_spell(spell)
			else:
				_spell_apply(spell, boss)
				boss.hurt(spell.damage)
				if spell.radius > 0.0:
					_spell_blast(spell)
				else:
					_explode_spell(spell)

	for enemy in enemies:
		if is_instance_valid(enemy) and enemy.body_rect().intersects(_player_rect()):
			player.hurt(enemy.damage, enemy.global_position.x)
			if enemy.poisonous:
				player.poison(3.0)

	# плевки яда: стены, пол, игрок
	for venom in venoms.duplicate():
		if not is_instance_valid(venom) or venom.dead:
			venoms.erase(venom)
			if is_instance_valid(venom):
				venom.queue_free()
			continue
		if _solid_at(venom.global_position):
			venoms.erase(venom)
			ImpactVfx.spawn(self, vfx_tex, 4, 2, venom.global_position, 0.3, 0.2, Color(0.5, 1.0, 0.4))
			venom.queue_free()
			continue
		if venom.rect().intersects(_player_rect()):
			venoms.erase(venom)
			player.hurt(venom.damage, venom.global_position.x)
			if venom.kind == "venom":
				player.poison(venom.poison_duration)
			venom.queue_free()

	for hazard in hazards.duplicate():
		if not is_instance_valid(hazard):
			hazards.erase(hazard)
			continue
		if hazard.active() and not hazard.hit_done and hazard.rect().intersects(_player_rect()):
			hazard.hit_done = true
			player.hurt(hazard.damage, hazard.global_position.x)

	if is_instance_valid(boss) and boss.body_rect().intersects(_player_rect()):
		player.hurt(boss.damage, boss.global_position.x)

	if _player_touches_spike():
		player.hurt(18, player.global_position.x)
		player.velocity.y = -520

	if player.global_position.y > int(level["h"]) * 32 + 200:
		_on_player_died()

	# карта уровня: отметить позицию героя; [TAB]/[M] — полноэкранная карта,
	# на ней [E] ставит/снимает пин в текущем месте
	if MapManager.instance:
		MapManager.instance.update_player(player.global_position)
	if Input.is_action_just_pressed("map") and map_screen:
		map_screen.visible = not map_screen.visible
	if map_screen and map_screen.visible and Input.is_action_just_pressed("interact"):
		MapManager.instance.toggle_pin(player.global_position)

	_update_pedestals()
	if not (map_screen and map_screen.visible):
		_update_lore()
		_update_wanderer()
	# переключение активного заклинания среди открытых [Q]
	if Input.is_action_just_pressed("swap_spell"):
		var before: String = str(player.spell_id)
		player.cycle_spell()
		if player.spell_id != before:
			var sd := SpellDB.get_spell(player.spell_id)
			hud.flash("Заклинание: %s — %s" % [str(sd["name"]), str(sd["desc"])])
			player.stats_changed.emit()

func _update_pedestals() -> void:
	# ближайший пьедестал в зоне досягаемости — подсказка + взаимодействие [E]
	var near: Node2D = null
	var best := 56.0
	for ped in pedestals:
		if not is_instance_valid(ped):
			continue
		var d: float = ped.global_position.distance_to(player.global_position)
		if d < best:
			best = d
			near = ped
	if near == null:
		_update_merchants()
		return
	var verb := "Взять" if near.kind == "weapon" else "Изучить"
	hud.prompt = "[E] %s: %s — %s" % [verb, near.item_name(), near.item_desc()]
	if Input.is_action_just_pressed("interact"):
		_take_pedestal(near)

func _update_merchants() -> void:
	var near: Node2D = null
	var best := 92.0
	for merchant in merchants:
		if not is_instance_valid(merchant):
			continue
		var d: float = merchant.global_position.distance_to(player.global_position)
		if d < best:
			best = d
			near = merchant
	if near == null:
		_update_elder()
		return
	hud.prompt = "%s: [E] купить %s" % [near.merchant_name, near.offer_label()]
	if Input.is_action_just_pressed("interact"):
		_buy_from_merchant(near)

func _update_elder() -> void:
	# старик рядом — подсказка; по [E] начинает рассказ про орков
	if not is_instance_valid(elder_node):
		_update_allies()
		return
	var d: float = elder_node.global_position.distance_to(player.global_position)
	if d > 76.0:
		_update_allies()
		return
	elder_node.face_to(player.global_position.x)
	if elder_node.used:
		hud.prompt = "%s: путь к оркам уже открыт." % elder_node.elder_name
		return
	hud.prompt = "%s: [E] выслушать рассказ" % elder_node.elder_name
	if Input.is_action_just_pressed("interact"):
		pending_elder_choice = true
		menus.show_dialog(ELDER_LORE)

func _buy_from_merchant(merchant: Node2D) -> void:
	var offer: Dictionary = merchant.current_offer()
	var price := int(offer["price"])
	if player.gold < price:
		hud.flash("Не хватает золота: нужно %d." % price)
		return
	player.gold -= price
	match str(offer["kind"]):
		"flask":
			player.flasks = min(player.max_flasks, player.flasks + 1)
			hud.flash("Куплена фляга лечения.")
		"weapon":
			player.set_weapon(str(offer["id"]))
			var wd := WeaponDB.get_weapon(player.weapon_id)
			hud.flash("Куплено оружие: %s." % str(wd["name"]))
		"spell":
			var was_new: bool = player.learn_spell(str(offer["id"]))
			var sd := SpellDB.get_spell(player.spell_id)
			hud.flash("Изучено: %s." % str(sd["name"]) if was_new else "Мана восстановлена.")
			if not was_new:
				player.mana = minf(player.max_mana, player.mana + 50.0)
		"upgrade":
			player.dmg_mul *= 1.1
			hud.flash("Торговец заточил клинок: урон +10%.")
	merchant.advance_offer()
	player.stats_changed.emit()
	Sfx.play("pickup")

func _update_allies() -> void:
	# наставник рядом — показываем его реплику; разворачиваем к герою
	var near: Node2D = null
	var best := 96.0
	for ally in allies:
		if not is_instance_valid(ally):
			continue
		var d: float = ally.global_position.distance_to(player.global_position)
		if d < best:
			best = d
			near = ally
	if near == null:
		hud.prompt = ""
		return
	near.face_to(player.global_position.x)
	hud.prompt = "%s: %s" % [near.ally_name, near.tip]

func _take_pedestal(ped: Node2D) -> void:
	Sfx.play("pickup")
	if ped.kind == "weapon":
		# своп: кладём текущее оружие на пьедестал, берём его предмет
		var old: String = player.weapon_id
		player.set_weapon(ped.item_id)
		ped.setup("weapon", old)
		var wd := WeaponDB.get_weapon(player.weapon_id)
		hud.flash("Оружие: %s — %s. [J] удар" % [str(wd["name"]), str(wd["desc"])])
	else:
		# заклинание открывается и становится активным; переключай [Q]
		var was_new: bool = player.learn_spell(ped.item_id)
		var sd := SpellDB.get_spell(ped.item_id)
		if was_new:
			hud.flash("Изучено: %s — %s. [L] каст, [Q] смена" % [str(sd["name"]), str(sd["desc"])])
		else:
			player.mana = minf(player.max_mana, player.mana + 40)
			hud.flash("%s уже изучено — +40 маны" % str(sd["name"]))
	player.stats_changed.emit()

func _player_rect() -> Rect2:
	return Rect2(player.global_position.x - 12, player.global_position.y - 50, 24, 50)

func _solid_at(point: Vector2) -> bool:
	var x := int(floor(point.x / 32.0))
	var y := int(floor(point.y / 32.0))
	if x < 0 or y < 0 or x >= int(level["w"]) or y >= int(level["h"]):
		return true
	return int(level["grid"][y * int(level["w"]) + x]) == LevelGenerator.TILE_SOLID

func _player_touches_spike() -> bool:
	if player.inv_t > 0:
		return false
	var r := _player_rect()
	var x0 := int(floor(r.position.x / 32.0))
	var x1 := int(floor((r.position.x + r.size.x) / 32.0))
	var y0 := int(floor(r.position.y / 32.0))
	var y1 := int(floor((r.position.y + r.size.y) / 32.0))
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			if x >= 0 and y >= 0 and x < int(level["w"]) and y < int(level["h"]):
				if int(level["grid"][y * int(level["w"]) + x]) == LevelGenerator.TILE_SPIKE:
					# ранит только нижняя часть тайла с остриями — прыжок над шипами безопасен
					var spike_rect := Rect2(x * 32 + 4, y * 32 + 14, 24, 18)
					if r.intersects(spike_rect):
						return true
	return false

func _on_player_died() -> void:
	call_deferred("_reload_current_stage")

func _reload_current_stage() -> void:
	player.hp = player.max_hp
	player.flasks = max(player.flasks, min(player.max_flasks, 2))
	_load_stage(stage_index, false)

func _grant_scroll_ability(scroll: String) -> void:
	# единый путь выдачи: реестр AbilityManager (для гейтов/сейвов) + включение механики в Player
	var aid := AbilityManager.ability_for_scroll(scroll)
	if aid == &"":
		return
	AbilityManager.grant(aid)
	player.set(str(AbilityManager.ABILITIES[aid]["player_flag"]), true)

func _on_pickup_picked(kind: String) -> void:
	if not player:
		return
	Sfx.play("pickup")
	if kind == "flask":
		player.flasks = min(player.max_flasks, player.flasks + 1)
		hud.flash("Фляга лечения +1 — пей по клавише [F]")
	elif kind == "ammo":
		player.mana = minf(player.max_mana, player.mana + 40) # кристалл маны
		hud.flash("Кристалл маны +40 — «Молния Минервы» по клавише [L]")
	elif kind == "scrollD":
		_grant_scroll_ability(kind)
		player.gold += 5
		hud.flash("Свиток Крыльев Меркурия: двойной прыжок — [W] в воздухе")
	elif kind == "scrollA":
		_grant_scroll_ability(kind)
		player.gold += 5
		hud.flash("Свиток Шага Хаоса: рывок в воздухе — [K]")
	elif kind == "scrollW":
		_grant_scroll_ability(kind)
		player.gold += 5
		hud.flash("Свиток Когтя: прижмись к стене в воздухе и прыгай — [W]")
	elif kind == "shield":
		player.has_mirror_shield = true
		hud.flash("Зеркальный Щит Персея! Взгляд Горгоны отразится сам — просто стой смело.")
	else:
		player.gold += 3
	player.stats_changed.emit()

func _on_boss_died() -> void:
	if not is_instance_valid(boss):
		return
	var boss_pos := boss.global_position
	defeated_bosses[str(boss.kind)] = true # победа над боссом фиксируется (в сейве)
	CombatFX.impact(0.12, 9.0, 0.5) # смерть босса — длинный весомый удар по экрану
	if boss.kind == "hex":
		hud.flash("ПОБЕДА! Гекс пал — Легион не забудет. АВЕ, МАКСИМУС!")
		run_active = false
		SaveManager.clear() # поход завершён — сейв больше не нужен
		menus.show_main()
		_load_stage(0, true)
		return
	hud.boss = null
	boss.queue_free()
	boss = null
	_spawn_pickup("flask", boss_pos + Vector2(-32, -24))
	_spawn_pickup("gold", boss_pos + Vector2(0, -24))
	_spawn_pickup("gold", boss_pos + Vector2(32, -24))
	_spawn_portal(Vector2(int(level["w"]) * 16, float(level["floor_y"]) - 38))

func _on_portal_entered() -> void:
	# из обучающего зала — напутствие генерала, затем первый ярус Башни (без даров)
	if level.get("is_tutorial", false) and not outro_shown:
		outro_shown = true
		pending_stage = stage_index + 1
		menus.show_dialog(STORY_OUTRO)
		return
	# из орочьей пагоды — возврат в поход на следующую стадию (бой с орком-боссом)
	if in_special:
		in_special = false
		hud.flash("Сила орков с тобой. Впереди — Проклятый Орк-Самурай.")
		call_deferred("_offer_upgrades")
		return
	call_deferred("_offer_upgrades")

func _offer_upgrades() -> void:
	# Выбор перед следующей стадией: 2 «Дара Легиона» + усиление ОРУЖИЯ В РУКАХ.
	# Усиление оружия предлагается каждый уровень и привязано к текущему оружию.
	var pool: Array = MenuLayer.UPGRADES.duplicate()
	pool.shuffle()
	var options: Array = pool.slice(0, 2)
	options.append(_weapon_upgrade_option())
	options.shuffle()
	menus.show_upgrades(options)

func _weapon_upgrade_option() -> Dictionary:
	# случайное усиление для текущего оружия героя, с его именем в названии дара
	var wd: Dictionary = WeaponDB.get_weapon(player.weapon_id)
	var tmpl: Array = MenuLayer.WEAPON_UPGRADES.duplicate()
	tmpl.shuffle()
	var t: Dictionary = tmpl[0]
	return {
		"id": "w_" + str(t["kind"]),
		"name": "%s: %s" % [str(t["name"]), str(wd["name"])],
		"desc": str(t["desc"])
	}

func _on_upgrade_chosen(id: String) -> void:
	_apply_upgrade(id)
	_load_stage(stage_index + 1, false)

func _apply_upgrade(id: String) -> void:
	if id.begins_with("w_"):
		# усиление текущего оружия героя (заточка / лёгкая хватка / длинный хват)
		player.upgrade_weapon(id.substr(2))
		player.stats_changed.emit()
		var wd: Dictionary = WeaponDB.get_weapon(player.weapon_id)
		hud.flash("Оружие усилено: %s" % str(wd["name"]))
		return
	match id:
		"hp":
			player.max_hp += 30
			player.hp += 30
		"dmg":
			player.dmg_mul *= 1.2
		"flask":
			player.max_flasks += 1
			player.flasks += 1
		"mana":
			player.max_mana += 35.0
			player.mana += 35.0
		"spd":
			player.spd_mul *= 1.12
		"vamp":
			player.lifesteal += 0.08
	player.stats_changed.emit()
	var chosen: Array = MenuLayer.UPGRADES.filter(func(u): return str(u["id"]) == id)
	if not chosen.is_empty():
		hud.flash("Дар принят: %s" % str(chosen[0]["name"]))
