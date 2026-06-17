extends CanvasLayer

# Меню поверх игры: главный экран, пауза, настройки.
# Работает при поставленной на паузу сцене (PROCESS_MODE_ALWAYS).

signal start_run
signal start_story
signal continue_run
signal resume_game
signal settings_changed
signal upgrade_chosen(id: String)

const UPGRADES := [
	{ "id": "hp",    "name": "Кровь Легиона",     "desc": "+30 к максимуму здоровья" },
	{ "id": "dmg",   "name": "Гнев Марса",        "desc": "+20% к урону меча и магии" },
	{ "id": "flask", "name": "Фляга Целителя",    "desc": "+1 фляга лечения" },
	{ "id": "mana",  "name": "Дыхание Минервы",   "desc": "+35 к запасу маны" },
	{ "id": "spd",   "name": "Сандалии Меркурия", "desc": "+12% к скорости бега" },
	{ "id": "vamp",  "name": "Жажда Хаоса",       "desc": "8% вампиризма с ударов меча" }
]

# Усиления конца уровня для ОРУЖИЯ В РУКАХ героя. Название дополняется именем
# текущего оружия в Main._weapon_upgrade_option(), эффект применяет
# Player.upgrade_weapon(kind).
const WEAPON_UPGRADES := [
	{ "kind": "edge",  "name": "Заточка",       "desc": "+30% к урону этим оружием" },
	{ "kind": "swift", "name": "Лёгкая хватка", "desc": "−18% к времени взмаха" },
	{ "kind": "reach", "name": "Длинный хват",  "desc": "+22 к дальности удара" }
]

const Settings = preload("res://scripts/Settings.gd")
const TextureLoader = preload("res://scripts/TextureLoader.gd")
const SaveManager = preload("res://scripts/SaveManager.gd")
const LoreDB = preload("res://scripts/LoreDB.gd")
const LoreJournal = preload("res://scripts/LoreJournal.gd")
const PORTRAITS := {
	"Генерал Хронос": "res://assets/portraits/chronos-portrait.png",
	"Хронос": "res://assets/portraits/chronos-portrait.png"
}

signal dialog_done
signal choice_made(id: String)

var choice_menu: Control
var choice_options: Array = []

var main_menu: Control
var continue_btn: Button # «Продолжить поход» — видна при наличии сейва
var pause_menu: Control
var settings_menu: Control
var upgrade_menu: Control
var upgrade_options: Array = []
var dialog_menu: Control
var lore_menu: Control    # панель чтения лор-записи (Задача 4)
var journal_menu: Control # экран журнала лора
var dialog_pages: Array = []
var dialog_index := 0
var dialog_label: Label
var dialog_speaker: Label
var dialog_portrait: TextureRect
var settings_from := "main" # откуда открыты настройки
var state := "main"          # main | pause | settings | hidden | dialog

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	Settings.load_cfg()
	main_menu = _build_main_menu()
	pause_menu = _build_pause_menu()
	settings_menu = _build_settings_menu()
	add_child(main_menu)
	add_child(pause_menu)
	add_child(settings_menu)
	show_main()

# --- состояния ---------------------------------------------------------------
func show_main() -> void:
	state = "main"
	if continue_btn:
		continue_btn.visible = SaveManager.has_save() # обновить по факту наличия сейва
	main_menu.visible = true
	pause_menu.visible = false
	settings_menu.visible = false
	get_tree().paused = true

func show_pause() -> void:
	state = "pause"
	main_menu.visible = false
	pause_menu.visible = true
	settings_menu.visible = false
	get_tree().paused = true

func show_settings(from: String) -> void:
	settings_from = from
	state = "settings"
	main_menu.visible = false
	pause_menu.visible = false
	settings_menu.visible = true

func hide_all() -> void:
	state = "hidden"
	main_menu.visible = false
	pause_menu.visible = false
	settings_menu.visible = false
	get_tree().paused = false

func show_upgrades(options: Array) -> void:
	# выбор дара между стадиями — мир на паузе, пока герой не решит
	upgrade_options = options
	if upgrade_menu:
		upgrade_menu.queue_free()
	upgrade_menu = _build_upgrade_menu(options)
	add_child(upgrade_menu)
	state = "upgrades"
	main_menu.visible = false
	pause_menu.visible = false
	settings_menu.visible = false
	upgrade_menu.visible = true
	get_tree().paused = true

func _build_upgrade_menu(options: Array) -> Control:
	var parts := _panel("ДАРЫ ЛЕГИОНА")
	var box: VBoxContainer = parts[1]
	var sub := Label.new()
	sub.text = "Выбери одно благословение (1 / 2 / 3)"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_color_override("font_color", Color("#9a94b8"))
	box.add_child(sub)
	for i in range(options.size()):
		var u: Dictionary = options[i]
		var b := _button("[%d]  %s — %s" % [i + 1, u["name"], u["desc"]], box,
			func() -> void: _pick_upgrade(str(u["id"])))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	parts[0].visible = true
	return parts[0]

func _pick_upgrade(id: String) -> void:
	if upgrade_menu:
		upgrade_menu.queue_free()
		upgrade_menu = null
	hide_all()
	upgrade_chosen.emit(id)

func show_dialog(pages: Array) -> void:
	# сюжетный диалог; листается [E]/Enter/Space, мир на паузе
	dialog_pages = pages
	dialog_index = 0
	if dialog_menu:
		dialog_menu.queue_free()
	dialog_menu = _build_dialog_menu()
	add_child(dialog_menu)
	state = "dialog"
	main_menu.visible = false
	pause_menu.visible = false
	settings_menu.visible = false
	dialog_menu.visible = true
	get_tree().paused = true
	_refresh_dialog()

func _build_dialog_menu() -> Control:
	var parts := _panel("")
	var box: VBoxContainer = parts[1]
	dialog_speaker = Label.new()
	dialog_speaker.add_theme_font_size_override("font_size", 20)
	dialog_speaker.add_theme_color_override("font_color", Color("#caa24a"))
	box.add_child(dialog_speaker)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	dialog_portrait = TextureRect.new()
	dialog_portrait.custom_minimum_size = Vector2(170, 210)
	dialog_portrait.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	dialog_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(dialog_portrait)
	dialog_label = Label.new()
	dialog_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialog_label.custom_minimum_size = Vector2(520, 150)
	dialog_label.add_theme_font_size_override("font_size", 16)
	dialog_label.add_theme_color_override("font_color", Color("#e8e2d0"))
	row.add_child(dialog_label)
	var hint := Label.new()
	hint.text = "[E] / Enter — далее"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", Color("#8a84a8"))
	box.add_child(hint)
	parts[0].visible = true
	return parts[0]

func _refresh_dialog() -> void:
	if dialog_index >= dialog_pages.size():
		return
	var page: Dictionary = dialog_pages[dialog_index]
	if dialog_speaker:
		dialog_speaker.text = str(page.get("speaker", ""))
	if dialog_label:
		dialog_label.text = str(page.get("text", ""))
	if dialog_portrait:
		var speaker := str(page.get("speaker", ""))
		var path := str(PORTRAITS.get(speaker, ""))
		dialog_portrait.texture = TextureLoader.load_image_texture(path) if path != "" else null
		dialog_portrait.visible = path != ""

func _advance_dialog() -> void:
	dialog_index += 1
	if dialog_index >= dialog_pages.size():
		if dialog_menu:
			dialog_menu.queue_free()
			dialog_menu = null
		hide_all()
		dialog_done.emit()
	else:
		_refresh_dialog()

func show_choice(speaker: String, text: String, options: Array) -> void:
	# вопрос с вариантами (ДА/НЕТ); выбор шлёт сигнал choice_made(id)
	choice_options = options
	if choice_menu:
		choice_menu.queue_free()
	var parts := _panel(speaker)
	var box: VBoxContainer = parts[1]
	var q := Label.new()
	q.text = text
	q.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	q.custom_minimum_size = Vector2(560, 70)
	q.add_theme_font_size_override("font_size", 16)
	q.add_theme_color_override("font_color", Color("#e8e2d0"))
	box.add_child(q)
	for i in range(options.size()):
		var o: Dictionary = options[i]
		_button("[%d]  %s" % [i + 1, str(o["label"])], box,
			func() -> void: _pick_choice(str(o["id"])))
	choice_menu = parts[0]
	choice_menu.visible = true
	add_child(choice_menu)
	state = "choice"
	main_menu.visible = false
	pause_menu.visible = false
	settings_menu.visible = false
	get_tree().paused = true

func _pick_choice(id: String) -> void:
	if choice_menu:
		choice_menu.queue_free()
		choice_menu = null
	hide_all()
	choice_made.emit(id)

func show_lore(lore_title: String, body: String) -> void:
	# чтение лор-записи; текст с BBCode в RichTextLabel, мир на паузе
	if lore_menu:
		lore_menu.queue_free()
	var parts := _panel(lore_title)
	var box: VBoxContainer = parts[1]
	var rt := RichTextLabel.new()
	rt.bbcode_enabled = true
	rt.fit_content = true
	rt.custom_minimum_size = Vector2(520, 150)
	rt.add_theme_font_size_override("normal_font_size", 16)
	rt.text = body
	box.add_child(rt)
	var hint := Label.new()
	hint.text = "[E] / Esc — закрыть"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.add_theme_color_override("font_color", Color("#8a84a8"))
	box.add_child(hint)
	lore_menu = parts[0]
	add_child(lore_menu)
	state = "lore"
	main_menu.visible = false
	pause_menu.visible = false
	lore_menu.visible = true
	get_tree().paused = true

func _close_lore() -> void:
	if lore_menu:
		lore_menu.queue_free()
		lore_menu = null
	hide_all()

func show_journal() -> void:
	# журнал лора из паузы: записи по категориям, нераскрытые — «???»
	if journal_menu:
		journal_menu.queue_free()
	var parts := _panel("ЖУРНАЛ ЛОРА")
	var box: VBoxContainer = parts[1]
	for cat in LoreDB.CATEGORIES:
		var head := Label.new()
		head.text = "— %s —" % str(cat)
		head.add_theme_color_override("font_color", Color("#9a94b8"))
		box.add_child(head)
		for id in LoreDB.ENTRIES:
			if str(LoreDB.ENTRIES[id]["category"]) != str(cat):
				continue
			var l := Label.new()
			if LoreJournal.is_discovered(id):
				l.text = "  • " + str(LoreDB.ENTRIES[id]["title"])
				l.add_theme_color_override("font_color", Color("#e8e2d0"))
			else:
				l.text = "  • ???"
				l.add_theme_color_override("font_color", Color("#5a556e"))
			box.add_child(l)
	var hint := Label.new()
	hint.text = "Esc — назад"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.add_theme_color_override("font_color", Color("#8a84a8"))
	box.add_child(hint)
	journal_menu = parts[0]
	add_child(journal_menu)
	state = "journal"
	main_menu.visible = false
	pause_menu.visible = false
	journal_menu.visible = true
	get_tree().paused = true

func _close_journal() -> void:
	if journal_menu:
		journal_menu.queue_free()
		journal_menu = null
	show_pause()

func _unhandled_input(event: InputEvent) -> void:
	if state == "lore":
		var close := false
		if event is InputEventMouseButton and event.pressed:
			close = true
		elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_E, KEY_ENTER, KEY_SPACE, KEY_ESCAPE]:
			close = true
		if close:
			_close_lore()
			get_viewport().set_input_as_handled()
		return
	if state == "journal":
		if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_ESCAPE, KEY_E, KEY_ENTER]:
			_close_journal()
			get_viewport().set_input_as_handled()
		return
	if state == "choice":
		if event is InputEventKey and event.pressed and not event.echo:
			var idx := -1
			match event.physical_keycode:
				KEY_1: idx = 0
				KEY_2: idx = 1
				KEY_3: idx = 2
			if idx >= 0 and idx < choice_options.size():
				_pick_choice(str(choice_options[idx]["id"]))
				get_viewport().set_input_as_handled()
		return
	if state == "dialog":
		var go := false
		if event is InputEventKey and event.pressed and not event.echo:
			if event.physical_keycode in [KEY_E, KEY_ENTER, KEY_SPACE, KEY_J]:
				go = true
		elif event is InputEventMouseButton and event.pressed:
			go = true
		if go:
			_advance_dialog()
			get_viewport().set_input_as_handled()
		return
	if state == "upgrades":
		# выбор клавишами 1/2/3; Esc не выпускает — дар обязателен
		if event is InputEventKey and event.pressed and not event.echo:
			var idx := -1
			match event.physical_keycode:
				KEY_1: idx = 0
				KEY_2: idx = 1
				KEY_3: idx = 2
			if idx >= 0 and idx < upgrade_options.size():
				_pick_upgrade(str(upgrade_options[idx]["id"]))
		return
	if not event.is_action_pressed("pause"):
		return
	match state:
		"hidden":
			show_pause()
		"pause":
			hide_all()
			resume_game.emit()
		"settings":
			_close_settings()

func _close_settings() -> void:
	Settings.save_cfg()
	settings_changed.emit()
	if settings_from == "pause":
		show_pause()
	else:
		show_main()

# --- сборка UI ---------------------------------------------------------------
func _panel(title: String) -> Array:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.visible = false
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.01, 0.05, 0.78)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(460, 0)
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	var pad := MarginContainer.new()
	var title_label := Label.new()
	title_label.text = title
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.add_theme_font_size_override("font_size", 30)
	title_label.add_theme_color_override("font_color", Color("#caa24a"))
	box.add_child(title_label)
	return [root, box]

func _button(text: String, box: VBoxContainer, handler: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 44)
	b.pressed.connect(handler)
	box.add_child(b)
	return b

func _build_main_menu() -> Control:
	var parts := _panel("МАКСИМУС: БАШНЯ ХАОСА")
	var box: VBoxContainer = parts[1]
	var sub := Label.new()
	sub.text = "метроидвания • рогалик • легион против хаоса"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_color_override("font_color", Color("#9a94b8"))
	box.add_child(sub)
	continue_btn = _button("Продолжить поход", box, func() -> void:
		hide_all()
		continue_run.emit())
	continue_btn.visible = SaveManager.has_save()
	_button("Режим истории", box, func() -> void:
		hide_all()
		start_story.emit())
	_button("Режим спринта", box, func() -> void:
		hide_all()
		start_run.emit())
	_button("Настройки", box, func() -> void: show_settings("main"))
	_button("Выход", box, func() -> void: get_tree().quit())
	return parts[0]

func _build_pause_menu() -> Control:
	var parts := _panel("ПАУЗА")
	var box: VBoxContainer = parts[1]
	_button("Продолжить", box, func() -> void:
		hide_all()
		resume_game.emit())
	_button("Журнал лора", box, func() -> void: show_journal())
	_button("Настройки", box, func() -> void: show_settings("pause"))
	_button("В главное меню", box, func() -> void: show_main())
	return parts[0]

func _build_settings_menu() -> Control:
	var parts := _panel("НАСТРОЙКИ")
	var box: VBoxContainer = parts[1]

	# Громкость музыки
	box.add_child(_slider_row("Громкость музыки", 0.0, 1.0, 0.05, Settings.music_volume,
		func(v: float) -> void:
			Settings.music_volume = v
			settings_changed.emit()))

	# Громкость звуков
	box.add_child(_slider_row("Громкость звуков", 0.0, 1.0, 0.05, Settings.sfx_volume,
		func(v: float) -> void:
			Settings.sfx_volume = v
			settings_changed.emit()))

	# Сложность
	var diff_label := Label.new()
	diff_label.text = "Игровая сложность"
	box.add_child(diff_label)
	var diff := OptionButton.new()
	for i in range(Settings.DIFFICULTY_NAMES.size()):
		diff.add_item(Settings.DIFFICULTY_NAMES[i], i)
	diff.selected = Settings.difficulty
	diff.item_selected.connect(func(idx: int) -> void:
		Settings.difficulty = idx
		settings_changed.emit())
	box.add_child(diff)
	var diff_hint := Label.new()
	diff_hint.text = "Действует на врагов новых стадий"
	diff_hint.add_theme_font_size_override("font_size", 12)
	diff_hint.add_theme_color_override("font_color", Color("#8a84a8"))
	box.add_child(diff_hint)

	# FOV (зум камеры): меньше значение — шире обзор
	box.add_child(_slider_row("FOV (обзор камеры)", 1.05, 1.85, 0.05, Settings.fov,
		func(v: float) -> void:
			Settings.fov = v
			settings_changed.emit()))

	# Яркость
	box.add_child(_slider_row("Яркость", 0.6, 1.4, 0.05, Settings.brightness,
		func(v: float) -> void:
			Settings.brightness = v
			settings_changed.emit()))

	_button("Назад", box, _close_settings)
	return parts[0]

func _slider_row(title: String, minv: float, maxv: float, step: float, value: float, on_change: Callable) -> VBoxContainer:
	var row := VBoxContainer.new()
	var label := Label.new()
	label.text = title
	row.add_child(label)
	var slider := HSlider.new()
	slider.min_value = minv
	slider.max_value = maxv
	slider.step = step
	slider.value = value
	slider.custom_minimum_size = Vector2(420, 24)
	slider.value_changed.connect(on_change)
	row.add_child(slider)
	return row
