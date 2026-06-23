extends RefCounted

# ============================================================================
# SpriteDB — ЕДИНСТВЕННОЕ место, где описана вся игровая графика.
#
# Художнику/разработчику (codex): чтобы добавить или заменить спрайты,
# достаточно положить PNG в assets/sprites/ и поправить манифест ниже.
# Кода трогать не нужно. Подробная спека — в godot/SPRITES.md.
#
# Если PNG ещё не нарисован, SpriteDB автоматически подставит fallback
# (другой актёр с перекраской) или плейсхолдер — игра не сломается.
# ============================================================================

const TextureLoader = preload("res://scripts/TextureLoader.gd")
const SheetAnim = preload("res://scripts/SheetAnim.gd")

# Кэш метаданных листов (png_path -> сырой JSON или {}). Читаем файл один раз,
# а не на каждый спавн: иначе каждый враг делал лишний file_exists-syscall.
static var _meta_cache: Dictionary = {}

# --- Листы: путь + сетка ----------------------------------------------------
const SHEETS := {
	"hero":    { "path": "res://assets/sprites/hero-spritesheet.png",    "cols": 8, "rows": 8 },
	"hero_gladius": { "path": "res://assets/sprites/hero-gladius-spritesheet.png", "cols": 8, "rows": 8 },
	"hero_spear": { "path": "res://assets/sprites/hero-spear-spritesheet.png", "cols": 8, "rows": 8 },
	"hero_greatsword": { "path": "res://assets/sprites/hero-greatsword-spritesheet.png", "cols": 8, "rows": 8 },
	"hero_daggers": { "path": "res://assets/sprites/hero-daggers-spritesheet.png", "cols": 8, "rows": 8 },
	"enemies": { "path": "res://assets/sprites/enemies-spritesheet.png", "cols": 6, "rows": 10 },
	"bosses":  { "path": "res://assets/sprites/bosses-spritesheet.png",  "cols": 4, "rows": 5 },
	"vfx":     { "path": "res://assets/sprites/vfx-atlas.png",           "cols": 6, "rows": 5 },
	"gorgon":  { "path": "res://assets/sprites/gorgon-spritesheet.png",  "cols": 4, "rows": 2 },
	"instructors": { "path": "res://assets/sprites/legion-instructors-spritesheet.png", "cols": 4, "rows": 1 },
	"chronos": { "path": "res://assets/sprites/chronos-spritesheet.png", "cols": 4, "rows": 1 },
	"story_npcs": { "path": "res://assets/sprites/story-npcs-spritesheet.png", "cols": 4, "rows": 2 },
	"tentacle_legionary": { "path": "res://assets/sprites/tentacle-legionary-spritesheet.png", "cols": 4, "rows": 2 },
	"orc_samurai": { "path": "res://assets/sprites/orc-samurai-spritesheet.png", "cols": 4, "rows": 2 },
	"orc_ronin": { "path": "res://assets/sprites/hero-orc-ronin-spritesheet.png", "cols": 8, "rows": 8 }
}

# --- Актёры: лист + высота в мире + анимации --------------------------------
# Анимация: { "row": ряд листа, "frames": кадры-колонки, "fps": скорость, "loop": цикл }
const ACTORS := {
	"hero": { "sheet": "hero", "height": 92.0, "inset": 3.0, "anims": {
		"idle":   { "row": 0, "frames": [0, 1, 2, 3, 4, 5], "fps": 6.0,  "loop": true },
		"run":    { "row": 1, "frames": [0, 1, 2, 3, 4, 5], "fps": 13.0, "loop": true },
		"rise":   { "row": 2, "frames": [0, 1, 2],          "fps": 12.0, "loop": false },
		"fall":   { "row": 2, "frames": [3, 4],             "fps": 8.0,  "loop": false },
		"attack": { "row": 3, "frames": [0, 1, 2, 3, 4, 5], "fps": 21.0, "loop": false },
		# хвостовые кадры (7-й) у части оружий прозрачные — обрезаны, чтобы
		# действие не мигало «в пустоту» в конце
		"cast":   { "row": 4, "frames": [0, 1, 2, 3, 4, 5, 6], "fps": 22.0, "loop": false },
		"roll":   { "row": 5, "frames": [0, 1, 2, 3, 4, 5, 6], "fps": 24.0, "loop": false },
		"double_jump": { "row": 6, "frames": [0, 1, 2, 3, 4, 5, 6], "fps": 18.0, "loop": false },
		"air_dash": { "row": 7, "frames": [0, 1, 2, 3, 4, 5, 6], "fps": 24.0, "loop": false },
		"dash":   { "row": 7, "frames": [0, 1, 2, 3, 4, 5, 6], "fps": 24.0, "loop": false }
	} },

	"slash": { "sheet": "vfx", "height": 76.0, "inset": 2.0, "additive": true, "anims": {
		"slash": { "row": 0, "frames": [0, 1, 2, 3, 4, 5], "fps": 21.0, "loop": false }
	} },

	"legion_instructor": { "sheet": "instructors", "height": 102.0, "inset": 4.0, "anims": {
		"idle": { "row": 0, "frames": [0, 1, 2, 3], "fps": 1.1, "loop": true }
	} },
	"chronos": { "sheet": "chronos", "height": 132.0, "inset": 4.0, "anims": {
		"idle": { "row": 0, "frames": [0, 1, 2, 3], "fps": 1.35, "loop": true }
	} },
	"merchant": { "sheet": "story_npcs", "height": 106.0, "inset": 4.0, "anims": {
		"idle": { "row": 0, "frames": [0, 1, 2, 3], "fps": 1.4, "loop": true }
	} },
	"elder_chronicler": { "sheet": "story_npcs", "height": 108.0, "inset": 4.0, "anims": {
		"idle": { "row": 1, "frames": [0, 1, 2, 3], "fps": 1.25, "loop": true }
	} },

	# Враги: кадры 0-2 — ходьба, 3-4 — атака, 5 — труп
	"skel": { "sheet": "enemies", "height": 84.0, "inset": 3.0, "anims": {
		"walk":   { "row": 0, "frames": [0, 1, 2, 1], "fps": 6.0, "loop": true },
		"attack": { "row": 0, "frames": [3, 4],       "fps": 7.0, "loop": true },
		"death":  { "row": 0, "frames": [5],          "fps": 1.0, "loop": false }
	} },
	"imp": { "sheet": "enemies", "height": 60.0, "inset": 3.0, "anims": {
		"walk":   { "row": 1, "frames": [0, 1, 2, 1], "fps": 9.0, "loop": true },
		"attack": { "row": 1, "frames": [3, 4],       "fps": 7.0, "loop": true },
		"death":  { "row": 1, "frames": [5],          "fps": 1.0, "loop": false }
	} },
	"cult": { "sheet": "enemies", "height": 84.0, "inset": 3.0, "anims": {
		"walk":   { "row": 2, "frames": [0, 1, 2, 1], "fps": 6.0, "loop": true },
		"attack": { "row": 2, "frames": [3, 4],       "fps": 7.0, "loop": true },
		"death":  { "row": 2, "frames": [5],          "fps": 1.0, "loop": false }
	} },

	"archer": { "sheet": "enemies", "height": 84.0, "inset": 3.0, "anims": {
		"walk":   { "row": 3, "frames": [0, 1, 2, 1], "fps": 6.0, "loop": true },
		"attack": { "row": 3, "frames": [3, 4],       "fps": 7.0, "loop": true },
		"death":  { "row": 3, "frames": [5],          "fps": 1.0, "loop": false }
	} },
	"bomber": { "sheet": "enemies", "height": 66.0, "inset": 3.0, "anims": {
		"walk":   { "row": 4, "frames": [0, 1, 2, 1], "fps": 11.0, "loop": true },
		"attack": { "row": 4, "frames": [3, 4],       "fps": 9.0,  "loop": true },
		"death":  { "row": 4, "frames": [5],          "fps": 1.0,  "loop": false }
	} },
	"guard": { "sheet": "enemies", "height": 92.0, "inset": 3.0, "anims": {
		"walk":   { "row": 5, "frames": [0, 1, 2, 1], "fps": 6.0, "loop": true },
		"attack": { "row": 5, "frames": [3, 4],       "fps": 8.0, "loop": true },
		"death":  { "row": 5, "frames": [5],          "fps": 1.0, "loop": false }
	} },
	"harpy": { "sheet": "enemies", "height": 76.0, "inset": 3.0, "anims": {
		"walk":   { "row": 6, "frames": [0, 1, 2, 1], "fps": 9.0, "loop": true },
		"attack": { "row": 6, "frames": [3, 4],       "fps": 9.0, "loop": true },
		"death":  { "row": 6, "frames": [5],          "fps": 1.0, "loop": false }
	} },
	"wraith": { "sheet": "enemies", "height": 86.0, "inset": 3.0, "anims": {
		"walk":   { "row": 7, "frames": [0, 1, 2, 1], "fps": 7.0, "loop": true },
		"attack": { "row": 7, "frames": [3, 4],       "fps": 8.0, "loop": true },
		"death":  { "row": 7, "frames": [5],          "fps": 1.0, "loop": false }
	} },
	"lamia": { "sheet": "enemies", "height": 88.0, "inset": 3.0, "anims": {
		"walk":   { "row": 8, "frames": [0, 1, 2, 1], "fps": 7.0, "loop": true },
		"attack": { "row": 8, "frames": [3, 4],       "fps": 8.0, "loop": true },
		"death":  { "row": 8, "frames": [5],          "fps": 1.0, "loop": false }
	} },
	"sentinel": { "sheet": "enemies", "height": 70.0, "inset": 3.0, "anims": {
		"walk":   { "row": 9, "frames": [0, 1, 2, 1], "fps": 6.0, "loop": true },
		"attack": { "row": 9, "frames": [3, 4],       "fps": 9.0, "loop": true },
		"death":  { "row": 9, "frames": [5],          "fps": 1.0, "loop": false }
	} },

	# Боссы: кадры 0-1 — покой, 2-3 — полёт/атака/особая форма
	"boss_gargoyle": { "sheet": "bosses", "height": 150.0, "inset": 3.0, "anims": {
		"idle":   { "row": 0, "frames": [0, 1], "fps": 2.6, "loop": true },
		"action": { "row": 0, "frames": [2, 3], "fps": 5.0, "loop": true }
	} },
	"boss_reaper": { "sheet": "bosses", "height": 165.0, "inset": 3.0, "anims": {
		"idle":   { "row": 1, "frames": [0, 1], "fps": 2.6, "loop": true },
		"action": { "row": 1, "frames": [2, 3], "fps": 5.0, "loop": true }
	} },
	"boss_mantis": { "sheet": "bosses", "height": 150.0, "inset": 3.0, "anims": {
		"idle":   { "row": 2, "frames": [0, 1], "fps": 2.6, "loop": true },
		"action": { "row": 2, "frames": [2, 3], "fps": 5.0, "loop": true }
	} },
	"boss_soul": { "sheet": "bosses", "height": 160.0, "inset": 3.0, "anims": {
		"idle":   { "row": 3, "frames": [0, 1], "fps": 2.6, "loop": true },
		"action": { "row": 3, "frames": [2, 3], "fps": 5.0, "loop": true }
	} },
	"boss_hex": { "sheet": "bosses", "height": 175.0, "inset": 3.0, "anims": {
		"idle":   { "row": 4, "frames": [0, 1], "fps": 2.6, "loop": true },
		"action": { "row": 4, "frames": [2, 3], "fps": 5.0, "loop": true }
	} },

	"boss_gorgon": { "sheet": "gorgon", "height": 165.0, "inset": 3.0, "anims": {
		"idle":   { "row": 0, "frames": [0, 1, 2, 3], "fps": 4.0, "loop": true },
		"action": { "row": 1, "frames": [0, 1, 2, 3], "fps": 6.0, "loop": true }
	}, "fallback_actor": "boss_soul", "fallback_tint": Color(0.55, 1.05, 0.55) },
	"boss_tentacle_legionary": { "sheet": "tentacle_legionary", "height": 168.0, "inset": 4.0, "anims": {
		"idle":   { "row": 0, "frames": [0, 1, 2, 3], "fps": 2.4, "loop": true },
		"action": { "row": 1, "frames": [0, 1, 2, 3], "fps": 5.0, "loop": true }
	} },
	"boss_orc_samurai": { "sheet": "orc_samurai", "height": 162.0, "inset": 3.0, "anims": {
		"idle":   { "row": 0, "frames": [0, 1, 2, 3], "fps": 3.0, "loop": true },
		"action": { "row": 1, "frames": [0, 1, 2, 3], "fps": 7.0, "loop": true }
	}, "fallback_actor": "boss_mantis", "fallback_tint": Color(1.5, 0.42, 0.36) },
	"orc_ronin": { "sheet": "orc_ronin", "height": 96.0, "inset": 3.0, "anims": {
		"idle":   { "row": 0, "frames": [0, 1, 2, 3, 4, 5], "fps": 6.0,  "loop": true },
		"run":    { "row": 1, "frames": [0, 1, 2, 3, 4, 5], "fps": 13.0, "loop": true },
		"rise":   { "row": 2, "frames": [0, 1, 2],          "fps": 12.0, "loop": false },
		"fall":   { "row": 2, "frames": [3, 4],             "fps": 8.0,  "loop": false },
		"attack": { "row": 3, "frames": [0, 1, 2, 3, 4, 5], "fps": 21.0, "loop": false },
		"cast":   { "row": 4, "frames": [0, 1, 2, 3, 4, 5, 6], "fps": 22.0, "loop": false },
		"roll":   { "row": 5, "frames": [0, 1, 2, 3, 4, 5, 6], "fps": 24.0, "loop": false },
		"double_jump": { "row": 6, "frames": [0, 1, 2, 3, 4, 5, 6], "fps": 18.0, "loop": false },
		"air_dash": { "row": 7, "frames": [0, 1, 2, 3, 4, 5, 6], "fps": 24.0, "loop": false },
		"dash":   { "row": 7, "frames": [0, 1, 2, 3, 4, 5, 6], "fps": 24.0, "loop": false }
	}, "fallback_actor": "hero_daggers", "fallback_tint": Color(0.62, 1.05, 0.55) }
}

# --- Фабрика ----------------------------------------------------------------
static func make(actor_id: String, height_mult := 1.0) -> Sprite2D:
	var actor: Dictionary
	if ACTORS.has(actor_id):
		actor = ACTORS[actor_id]
	elif actor_id.begins_with("hero_") and SHEETS.has(actor_id):
		actor = ACTORS["hero"].duplicate(true)
		actor["sheet"] = actor_id
	else:
		assert(false, "SpriteDB: неизвестный актёр '%s'" % actor_id)
		actor = ACTORS["hero"]
	var sheet: Dictionary = SHEETS[actor["sheet"]]
	sheet = _merge_sheet_metadata(sheet)
	var tex: Texture2D = TextureLoader.load_image_texture(str(sheet["path"]))

	if tex == null and actor.has("fallback_actor"):
		# лист не нарисован — используем запасного актёра с перекраской
		var sub: Sprite2D = make(str(actor["fallback_actor"]), 1.0)
		sub.target_h = float(actor["height"]) * height_mult
		sub.modulate = actor.get("fallback_tint", Color.WHITE)
		return sub

	var anim: Sprite2D = SheetAnim.new()
	anim.inset = float(actor.get("inset", 3.0))
	if tex == null:
		# совсем нечего показать — заметный плейсхолдер вместо краша
		tex = _placeholder()
		anim.setup(tex, 1, 1, { "idle": { "row": 0, "frames": [0], "fps": 1.0, "loop": true } },
			float(actor["height"]) * height_mult)
		return anim
	anim.setup(tex, int(sheet["cols"]), int(sheet["rows"]), actor["anims"],
		float(actor["height"]) * height_mult, sheet.get("anchor", Vector2.ZERO))
	if actor.get("additive", false):
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		anim.material = mat
	return anim

static func _merge_sheet_metadata(sheet: Dictionary) -> Dictionary:
	var png_path := str(sheet["path"])
	if not _meta_cache.has(png_path):
		_meta_cache[png_path] = _load_sheet_metadata(png_path)
	var meta: Dictionary = _meta_cache[png_path]
	if meta.is_empty():
		return sheet # метаданных нет — лист отдаётся как есть (make() его только читает)
	var out := sheet.duplicate(true)
	out["cols"] = int(meta.get("cols", out["cols"]))
	out["rows"] = int(meta.get("rows", out["rows"]))
	var anchor_meta: Dictionary = meta.get("anchor", {})
	out["anchor"] = Vector2(float(anchor_meta.get("x", 0.0)), float(anchor_meta.get("y", 0.0)))
	return out

static func _load_sheet_metadata(png_path: String) -> Dictionary:
	var meta_path := png_path.substr(0, png_path.rfind(".")) + ".json"
	if not FileAccess.file_exists(meta_path):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(meta_path))
	if typeof(parsed) != TYPE_DICTIONARY:
		push_warning("SpriteDB: bad sprite metadata %s" % meta_path)
		return {}
	return parsed

static func _placeholder() -> Texture2D:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in range(64):
		for x in range(64):
			var checker := (x / 8 + y / 8) % 2 == 0
			img.set_pixel(x, y, Color(1, 0, 0.6) if checker else Color(0.1, 0, 0.12))
	return ImageTexture.create_from_image(img)
