extends CharacterBody2D
class_name MaximusPlayer

signal died
signal stats_changed
signal cast_spell(origin: Vector2, dir: Vector2, spell_id: String)

const GRAVITY := 2300.0
const MAX_FALL := 1050.0
const SPEED := 335.0
const JUMP := -840.0
const DOUBLE_JUMP := -720.0
const WALL_JUMP := -780.0
const DASH_SPEED := 720.0
const POGO_BOUNCE := -640.0 # отскок при ударе вниз по врагу/ловушке
const TextureLoader = preload("res://scripts/TextureLoader.gd")
const SheetAnim = preload("res://scripts/SheetAnim.gd")
const SpriteDB = preload("res://scripts/SpriteDB.gd")
const Sfx = preload("res://scripts/Sfx.gd")
const CombatFX = preload("res://scripts/CombatFX.gd")
const WeaponDB = preload("res://scripts/WeaponDB.gd")
const SpellDB = preload("res://scripts/SpellDB.gd")
const VFX_PATH := "res://assets/sprites/vfx-atlas.png"

const MANA_REGEN := 11.0

var hp := 100
var max_hp := 100
var flasks := 2
var max_flasks := 2
var mana := 100.0
var max_mana := 100.0
var gold := 0
var cast_t := 0.0
var dmg_mul := 1.0   # дары Легиона: урон меча и магии
var spd_mul := 1.0   # скорость бега
var lifesteal := 0.0 # вампиризм с ударов меча
var has_mirror_shield := false # щит-зеркало Персея — отражает взгляд Горгоны
var petrify_t := 0.0           # окаменение: ввод заблокирован
var poison_t := 0.0            # яд: урон со временем
var poison_acc := 0.0
var facing := 1
var coyote := 0.0
var jump_buffer := 0.0
var attack_t := 0.0
var attack_started := false
var down_attack := false # удар вниз в воздухе (pogo) — хитбокс под героем, попадание даёт отскок
var inv_t := 0.0
var anim_t := 0.0
var can_double := false
var used_double := false
var double_jump_t := 0.0
var air_dash := false
var used_air_dash := false
var dash_air_anim := false
var wall_claw := false
var sliding := 0
var dash_t := 0.0
var dash_cd := 0.0
var dash_dir := 1
var _dash_ghost_t := 0.0 # тайминг спавна призраков-следа рывка
var drop_t := 0.0 # спрыгивание сквозь платформу
var weapon_id := "gladius" # оружие ближнего боя (WeaponDB)
# усиления оружия в конце уровня: weapon_id -> { dmg_mul, dur_mul, reach_add }.
# Привязаны к КОНКРЕТНОМУ оружию: заточил гладиус — копьё не усилится.
var weapon_mods: Dictionary = {}
var _weapon_cache: Dictionary = {} # кэш эффективных характеристик weapon()
var _weapon_cache_key := ""        # weapon_id, по которому собран кэш ("" — инвалидирован)
var spell_id := "bolt"     # активное заклинание (SpellDB)
var known_spells: Array = ["bolt"] # открытые заклинания, переключаются [Q]
var attack_dur := 0.28     # длительность взмаха текущего оружия

# --- мувсеты оружия (см. WeaponDB.style) ------------------------------------
# Ближний бой работает «активным окном»: хитбокс живёт часть взмаха, а Main бьёт
# по нему с дедупликацией попаданий (attack_id+pulse). begin_attack считает
# параметры конкретного взмаха один раз, attack_rect/weapon_damage их читают.
var attack_id := 0          # № взмаха — Main по нему дедуплицирует попадания
var combo_step := 0         # серия гладиуса: 1→2→3(добивание)→1
var combo_t := 0.0          # окно продолжения серии
var charge_t := 0.0         # накопленный заряд двуручника
var charging := false       # идёт зарядка (зажат [J])
var _atk_style := "combo"   # стиль текущего взмаха
var _atk_reach := 0.0       # хитбокс/множители ЭТОГО взмаха
var _atk_height := 0.0
var _atk_dmg_mul := 1.0
var _atk_kb_mul := 1.0
var _atk_lunge := 0.0       # горизонтальный выпад в начале взмаха
var _atk_finisher := false  # этот взмах — добивание серии (для VFX)

var run_anim := false  # гистерезис бег/покой — без мерцания на границе скорости
var air_anim := "fall" # гистерезис подъём/падение на пике прыжка
var sprite: SheetAnim
var hero_tex: Texture2D
var vfx_tex: Texture2D
var slash_sprite: SheetAnim

func _ready() -> void:
	name = "Maximus"
	set_collision_mask_value(2, true) # односторонние платформы (слой 2)
	var shape := CollisionShape2D.new()
	var capsule := CapsuleShape2D.new()
	capsule.radius = 12
	capsule.height = 46
	shape.shape = capsule
	shape.position = Vector2(0, -23)
	add_child(shape)

	vfx_tex = TextureLoader.load_image_texture(VFX_PATH)

	# вся графика описана в SpriteDB (см. godot/SPRITES.md)
	sprite = SpriteDB.make(_hero_actor_id())
	add_child(sprite)

	slash_sprite = SpriteDB.make("slash")
	slash_sprite.bottom_anchor = false
	slash_sprite.visible = false
	add_child(slash_sprite)

func _physics_process(delta: float) -> void:
	anim_t += delta
	attack_started = false
	if inv_t > 0:
		inv_t -= delta
	if attack_t > 0:
		attack_t -= delta
	if dash_cd > 0:
		dash_cd -= delta
	if double_jump_t > 0:
		double_jump_t -= delta
	if combo_t > 0:
		combo_t -= delta
		if combo_t <= 0:
			combo_step = 0 # серия гладиуса прервана паузой

	if cast_t > 0:
		cast_t -= delta
	# мана восстанавливается со временем
	if mana < max_mana:
		mana = minf(max_mana, mana + MANA_REGEN * delta)

	# яд: тикающий урон (не убивает — оставляет 1 hp)
	if poison_t > 0:
		poison_t -= delta
		poison_acc += delta
		if poison_acc >= 0.5:
			poison_acc = 0.0
			hp = maxi(1, hp - 2)
			stats_changed.emit()

	# окаменение от взгляда Горгоны: ввод заблокирован, только гравитация
	if petrify_t > 0:
		petrify_t -= delta
		attack_started = false
		charging = false
		velocity.x = 0
		velocity.y = min(MAX_FALL, velocity.y + GRAVITY * delta)
		move_and_slide()
		if sprite:
			sprite.play("idle")
			sprite.modulate = Color(0.55, 0.58, 0.62)
		return

	var move := Input.get_axis("move_left", "move_right")
	if move != 0 and attack_t <= 0:
		facing = sign(move)

	if is_on_floor():
		coyote = 0.1
		used_double = false
		used_air_dash = false
	else:
		coyote -= delta

	if Input.is_action_just_pressed("jump"):
		jump_buffer = 0.13
	else:
		jump_buffer -= delta

	sliding = 0
	if wall_claw and not is_on_floor() and velocity.y > 0 and move != 0 and is_on_wall():
		sliding = int(move)
		velocity.y = min(velocity.y, 140)
		used_double = false

	if Input.is_action_just_pressed("dash") and dash_cd <= 0 and dash_t <= 0 and (is_on_floor() or (air_dash and not used_air_dash)):
		dash_air_anim = not is_on_floor()
		charging = false # рывок сбивает заряд двуручника
		dash_t = 0.22
		dash_cd = 0.5
		dash_dir = int(move) if move != 0 else facing
		facing = dash_dir
		Sfx.play("dash")
		if not is_on_floor():
			used_air_dash = true

	if dash_t > 0:
		dash_t -= delta
		velocity.x = dash_dir * DASH_SPEED
		velocity.y = 0
		_dash_ghost_t -= delta
		if _dash_ghost_t <= 0.0: # остаточный след-«призрак» делает рывок «вкусным»
			_dash_ghost_t = 0.045
			_spawn_dash_ghost()
	else:
		velocity.x = move * SPEED * spd_mul * (0.55 if charging else 1.0) # заряд сковывает шаг
		velocity.y = min(MAX_FALL, velocity.y + GRAVITY * delta)
		if velocity.y < -240 and not Input.is_action_pressed("jump"):
			velocity.y = -240

	# окончание спрыгивания — вернуть коллизию с платформами
	if drop_t > 0:
		drop_t -= delta
		if drop_t <= 0:
			set_collision_mask_value(2, true)

	if jump_buffer > 0 and dash_t <= 0:
		if Input.is_action_pressed("move_down") and is_on_floor():
			# S+прыжок — спрыгнуть сквозь одностороннюю платформу
			drop_t = 0.25
			set_collision_mask_value(2, false)
			jump_buffer = 0
		elif coyote > 0:
			velocity.y = JUMP
			coyote = 0
			jump_buffer = 0
		elif sliding != 0:
			velocity.y = WALL_JUMP
			velocity.x = -sliding * 420
			facing = -sliding
			sliding = 0
			jump_buffer = 0
		elif can_double and not used_double:
			velocity.y = DOUBLE_JUMP
			used_double = true
			double_jump_t = 0.34
			jump_buffer = 0
			_double_jump_puff() # частицы взмаха крыльев

	# ближний бой: нажатие бьёт (двуручник копит заряд), отпускание выпускает заряд
	if Input.is_action_just_pressed("attack"):
		_attack_pressed()
	elif Input.is_action_just_released("attack") and charging:
		_release_charge()
	if charging:
		charge_t += delta
		if charge_t >= _charge_time(): # авто-выпуск на максимуме заряда
			_release_charge()

	# колдовство активным заклинанием (SpellDB)
	var spell := SpellDB.get_spell(spell_id)
	if Input.is_action_just_pressed("cast") and attack_t <= 0 and cast_t <= 0 and dash_t <= 0 and mana >= float(spell["cost"]):
		mana -= float(spell["cost"])
		cast_t = 0.3
		# направление: зажат W/↑ — вверх, S в воздухе — вниз, иначе по взгляду
		var aim := Vector2(facing, 0)
		if Input.is_action_pressed("move_down") and not is_on_floor():
			aim = Vector2.DOWN
		elif Input.is_action_pressed("look_up"):
			aim = Vector2.UP
		cast_spell.emit(global_position + Vector2(0, -42) + aim * 26, aim, spell_id)
		stats_changed.emit()
		Sfx.play("cast")

	if Input.is_action_just_pressed("heal") and flasks > 0 and hp < max_hp:
		flasks -= 1
		hp = min(max_hp, hp + 45)
		stats_changed.emit()

	# выпад копья / шаг добивания: толкаем героя вперёд в начале взмаха
	if attack_t > 0.0 and _atk_lunge > 0.0 and attack_t > attack_dur * 0.55:
		velocity.x = facing * _atk_lunge

	move_and_slide()
	_update_sprite(delta)

func _update_sprite(_delta: float) -> void:
	if not sprite:
		return
	# приоритет состояний; боевые анимации растягиваются ровно на свой таймер
	# (play_dur), поэтому не обрываются и не зависают на последнем кадре
	if attack_t > 0:
		sprite.play("attack", false, attack_dur)
	elif cast_t > 0:
		sprite.play("cast", false, 0.3)
	elif dash_t > 0:
		sprite.play("air_dash" if dash_air_anim else "roll", false, 0.22)
	elif double_jump_t > 0:
		sprite.play("double_jump", false, 0.34)
	elif not is_on_floor():
		# гистерезис rise/fall: на пике прыжка (|vy|<70) держим текущую,
		# чтобы анимация не мерцала туда-сюда
		if velocity.y < -70:
			air_anim = "rise"
		elif velocity.y > 70:
			air_anim = "fall"
		sprite.play(air_anim)
	else:
		# гистерезис бега: входим в run при vx>40, держим пока vx>12
		var move_axis := Input.get_axis("move_left", "move_right")
		if absf(move_axis) < 0.1:
			run_anim = false
		elif absf(velocity.x) > 40.0:
			run_anim = true
		elif absf(velocity.x) < 12.0:
			run_anim = false
		sprite.play("run" if run_anim else "idle")
	sprite.flip_h = facing < 0
	# лёгкий наклон в рывке вместо смены размера
	sprite.rotation = dash_dir * 0.1 if dash_t > 0 else 0.0
	if inv_t > 0 and int(anim_t * 18) % 2 == 0:
		sprite.modulate = Color(1, 1, 1, 0.45)
	elif charging:
		var ch := clampf(charge_t / _charge_time(), 0.0, 1.0) # телеграф нарастающего заряда
		sprite.modulate = Color(1.0 + ch * 0.8, 0.85 + ch * 0.4, 0.5)
	elif cast_t > 0:
		sprite.modulate = Color(0.78, 0.9, 1.35)
	elif poison_t > 0:
		sprite.modulate = Color(0.7, 1.15, 0.7)
	else:
		sprite.modulate = Color.WHITE
	_update_slash()

func _update_slash() -> void:
	if not slash_sprite:
		return
	if attack_t <= 0:
		slash_sprite.visible = false
		return
	if not slash_sprite.visible:
		slash_sprite.play("slash", true, attack_dur) # взмах укладывается ровно в удар
	var w := weapon()
	var progress: float = clampf(1.0 - attack_t / maxf(attack_dur, 0.01), 0.0, 1.0)
	var reach := _atk_reach
	slash_sprite.visible = true
	if down_attack:
		# взмах под героем, повёрнут вниз
		slash_sprite.position = Vector2(0, -8 + reach * 0.45)
		slash_sprite.rotation = PI * 0.5 + progress * 0.3
	else:
		slash_sprite.position = Vector2((reach * 0.6) * facing, -50)
		slash_sprite.rotation = facing * (-0.15 + progress * 0.35)
	slash_sprite.flip_h = facing < 0
	slash_sprite.scale = Vector2.ONE * (_atk_height / 58.0)
	var c: Color = w["color"]
	if _atk_finisher or (_atk_style == "charge" and _atk_dmg_mul > 1.4):
		c = c.lerp(Color(1.6, 1.3, 0.7), 0.5) # добивание/заряд — золотистая вспышка
	slash_sprite.modulate = Color(c.r, c.g, c.b, 1.0 - progress * 0.3)

# Нажата атака: двуручник копит заряд (зажми [J]), остальное бьёт сразу.
func _attack_pressed() -> void:
	if attack_t > 0.0 or cast_t > 0.0:
		return
	var style := str(weapon().get("style", "combo"))
	var down := not is_on_floor() and Input.is_action_pressed("move_down")
	if style == "charge" and not down:
		charging = true
		charge_t = 0.0
		Sfx.play("swing", -7.0) # тихий «занос» начала заряда
		return
	begin_attack(style, down, 0.0)

func _release_charge() -> void:
	if not charging:
		return
	charging = false
	begin_attack("charge", false, clampf(charge_t / _charge_time(), 0.0, 1.0))

func _charge_time() -> float:
	return float(weapon().get("charge_time", 0.7))

# Запуск взмаха: параметры стиля считаются ОДИН раз и кэшируются в _atk_*,
# чтобы attack_rect/weapon_damage за кадр читали их без пересчёта.
func begin_attack(style: String, down: bool, charge_frac: float = 0.0) -> void:
	var w := weapon()
	attack_dur = float(w["dur"])
	_atk_style = style
	_atk_reach = float(w["reach"])
	_atk_height = float(w["height"])
	_atk_dmg_mul = 1.0
	_atk_kb_mul = 1.0
	_atk_lunge = 0.0
	_atk_finisher = false
	down_attack = down
	match style:
		"combo":
			combo_step = (combo_step % 3) + 1 if combo_t > 0.0 else 1
			combo_t = float(w.get("combo_window", 0.6)) + attack_dur
			if combo_step >= 3: # каждый 3-й удар серии — добивание
				_atk_finisher = true
				_atk_dmg_mul = float(w.get("finisher_dmg", 1.5))
				_atk_kb_mul = float(w.get("finisher_kb", 1.8))
				_atk_reach *= float(w.get("finisher_reach", 1.3))
				_atk_height *= 1.2
				if not down:
					_atk_lunge = 180.0 # шаг вперёд на добивании
		"thrust":
			if not down:
				_atk_lunge = float(w.get("lunge", 240.0)) # рывок-выпад копья
		"charge":
			attack_dur = float(w["dur"]) * (1.0 + charge_frac * 0.3)
			_atk_dmg_mul = lerpf(1.0, float(w.get("charge_dmg", 2.2)), charge_frac)
			_atk_kb_mul = lerpf(1.0, float(w.get("charge_kb", 1.9)), charge_frac)
			_atk_reach *= lerpf(1.0, float(w.get("charge_reach", 1.3)), charge_frac)
			_atk_height *= lerpf(1.0, 1.35, charge_frac)
			if not down and charge_frac > 0.5:
				_atk_lunge = 120.0 * charge_frac
			if charge_frac > 0.6:
				CombatFX.impact(0.04, 4.0 + charge_frac * 4.0) # вес заряженного удара
		"flurry":
			pass # 2 пульса задаёт attack_pulse(); бэкстаб считает Main
	attack_t = attack_dur
	attack_started = true
	attack_id += 1
	Sfx.play("swing")

# Точка входа для тестов/отладки: взмах вперёд текущим оружием.
func dev_attack(charge_frac: float = 1.0) -> void:
	begin_attack(str(weapon().get("style", "combo")), false, charge_frac)

# Индекс активного «пульса» хитбокса в текущем взмахе (-1 — хитбокс не живёт).
# Шквал кинжалов бьёт двумя пульсами, остальные — одним размашистым окном.
func attack_pulse() -> int:
	if attack_t <= 0.0:
		return -1
	var prog := clampf(1.0 - attack_t / maxf(attack_dur, 0.01), 0.0, 1.0)
	if _atk_style == "flurry":
		if prog >= 0.08 and prog < 0.34:
			return 0
		if prog >= 0.46 and prog < 0.72:
			return 1
		return -1
	return 0 if prog >= 0.12 and prog < 0.62 else -1

# Множитель бэкстаба текущего взмаха (только кинжалы), иначе 1.0.
func attack_backstab_mul() -> float:
	return float(weapon().get("backstab", 1.0)) if _atk_style == "flurry" else 1.0

func attack_rect() -> Rect2:
	if attack_t <= 0:
		return Rect2()
	var reach := _atk_reach
	var height := _atk_height
	if down_attack:
		# удар вниз (pogo): хитбокс уходит под героя
		return Rect2(global_position.x - 28, global_position.y - 6, 56, reach * 0.6 + 30)
	var x: float = global_position.x + (8 if facing > 0 else -reach - 8)
	return Rect2(x, global_position.y - 28 - height, reach, height + 16)

# Отскок при ударе вниз по врагу/ловушке (Hollow Knight pogo): подбрасывает вверх
# и освежает воздушные опции, позволяя «прыгать» по врагам — бой + платформинг.
func pogo_bounce() -> void:
	velocity.y = POGO_BOUNCE
	used_double = false
	used_air_dash = false
	attack_t = minf(attack_t, 0.06) # можно сразу ударить снова — серия отскоков
	Sfx.play("dash", -6.0)

# Призрак-след рывка: копия текущего кадра героя, плавно гаснет (juice движения).
func _spawn_dash_ghost() -> void:
	if not sprite or not sprite.texture or not is_inside_tree():
		return
	var g := Sprite2D.new()
	g.texture = sprite.texture
	g.region_enabled = true
	g.region_rect = sprite.region_rect
	g.centered = sprite.centered
	g.flip_h = sprite.flip_h
	g.scale = sprite.scale
	g.global_position = sprite.global_position
	g.z_index = -1
	g.modulate = Color(0.55, 0.8, 1.5, 0.45)
	get_parent().add_child(g)
	var tw := g.create_tween()
	tw.tween_property(g, "modulate:a", 0.0, 0.26)
	tw.tween_callback(g.queue_free)

# Частицы при двойном прыжке — «взмах крыльев» под ногами.
func _double_jump_puff() -> void:
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = 12
	p.lifetime = 0.4
	p.position = Vector2(0, -6)
	p.direction = Vector2(0, 1)
	p.spread = 60.0
	p.initial_velocity_min = 70.0
	p.initial_velocity_max = 150.0
	p.gravity = Vector2(0, 320)
	p.scale_amount_min = 1.5
	p.scale_amount_max = 3.0
	p.color = Color(0.8, 0.9, 1.35, 0.9)
	add_child(p)
	p.emitting = true
	var tw := p.create_tween()
	tw.tween_interval(0.7)
	tw.tween_callback(p.queue_free)

# Эффективные характеристики ТЕКУЩЕГО оружия: база из WeaponDB + усиления конца
# уровня (weapon_mods). Через этот метод считаются урон, дальность и длительность
# взмаха — поэтому усиление «заточка/лёгкая хватка/длинный хват» работает везде.
func weapon() -> Dictionary:
	# кэш пересобирается только при смене оружия или его усилении: за кадр атаки
	# weapon() зовётся несколько раз (урон/отбрасывание/хитбокс/слэш) — без аллокаций
	if _weapon_cache_key == weapon_id and not _weapon_cache.is_empty():
		return _weapon_cache
	var base: Dictionary = WeaponDB.get_weapon(weapon_id).duplicate()
	var m: Dictionary = weapon_mods.get(weapon_id, {})
	base["dmg"] = float(base["dmg"]) * float(m.get("dmg_mul", 1.0))
	base["dur"] = float(base["dur"]) * float(m.get("dur_mul", 1.0))
	base["reach"] = float(base["reach"]) + float(m.get("reach_add", 0.0))
	_weapon_cache = base
	_weapon_cache_key = weapon_id
	return base

# Усилить ИМЕННО то оружие, что герой держит сейчас (выбор дара в конце уровня).
func upgrade_weapon(kind: String) -> void:
	var m: Dictionary = weapon_mods.get(weapon_id, {})
	match kind:
		"edge":  m["dmg_mul"] = float(m.get("dmg_mul", 1.0)) * 1.30
		"swift": m["dur_mul"] = float(m.get("dur_mul", 1.0)) * 0.82
		"reach": m["reach_add"] = float(m.get("reach_add", 0.0)) + 22.0
	weapon_mods[weapon_id] = m
	_weapon_cache_key = "" # усилили текущее оружие — кэш характеристик устарел

func weapon_damage() -> int:
	return int(round(float(weapon()["dmg"]) * dmg_mul * _atk_dmg_mul))

func weapon_knockback() -> float:
	return float(weapon()["knockback"]) * _atk_kb_mul

func set_weapon(id: String) -> void:
	weapon_id = id
	_apply_weapon_sprite()

var skin := "hero" # hero | orc — облик героя (орк после телепорта старика)

func set_skin(s: String) -> void:
	skin = s
	_apply_weapon_sprite()

func _hero_actor_id() -> String:
	if skin == "orc":
		return "orc_ronin" # единый орочий облик независимо от оружия
	return "hero_%s" % weapon_id

func _apply_weapon_sprite() -> void:
	if not is_inside_tree():
		return
	var old_flip := false
	var old_modulate := Color.WHITE
	if sprite:
		old_flip = sprite.flip_h
		old_modulate = sprite.modulate
		sprite.queue_free()
	sprite = SpriteDB.make(_hero_actor_id())
	sprite.flip_h = old_flip
	sprite.modulate = old_modulate
	add_child(sprite)
	move_child(sprite, 1)

func learn_spell(id: String) -> bool:
	# открыть заклинание и сделать активным; false — если уже было открыто
	var is_new := not known_spells.has(id)
	if is_new:
		known_spells.append(id)
	spell_id = id
	return is_new

func cycle_spell() -> void:
	# переключить активное заклинание среди открытых [Q]
	if known_spells.size() <= 1:
		return
	var i := known_spells.find(spell_id)
	spell_id = known_spells[(i + 1) % known_spells.size()]

func reset_run() -> void:
	# новый поход — рогалик начинается с чистого листа
	max_hp = 100
	hp = max_hp
	max_mana = 100.0
	mana = max_mana
	max_flasks = 2
	flasks = max_flasks
	gold = 0
	dmg_mul = 1.0
	spd_mul = 1.0
	lifesteal = 0.0
	can_double = false
	used_double = false
	double_jump_t = 0.0
	air_dash = false
	used_air_dash = false
	dash_air_anim = false
	wall_claw = false
	has_mirror_shield = false
	poison_t = 0.0
	petrify_t = 0.0
	weapon_id = "gladius"
	weapon_mods = {}
	_weapon_cache_key = ""
	combo_step = 0
	combo_t = 0.0
	charging = false
	charge_t = 0.0
	spell_id = "bolt"
	known_spells = ["bolt"]
	skin = "hero"
	_apply_weapon_sprite()
	stats_changed.emit()

# Ран-состояние героя для сейва похода (Задача 5).
func to_save_dict() -> Dictionary:
	return {
		"max_hp": max_hp, "hp": hp, "max_mana": max_mana, "mana": mana,
		"max_flasks": max_flasks, "flasks": flasks, "gold": gold,
		"dmg_mul": dmg_mul, "spd_mul": spd_mul, "lifesteal": lifesteal,
		"has_mirror_shield": has_mirror_shield,
		"weapon_id": weapon_id, "weapon_mods": weapon_mods.duplicate(true),
		"spell_id": spell_id, "known_spells": known_spells.duplicate(),
		"can_double": can_double, "air_dash": air_dash, "wall_claw": wall_claw,
		"skin": skin,
	}

func from_save_dict(d: Dictionary) -> void:
	max_hp = int(d.get("max_hp", max_hp))
	hp = int(d.get("hp", max_hp))
	max_mana = float(d.get("max_mana", max_mana))
	mana = float(d.get("mana", max_mana))
	max_flasks = int(d.get("max_flasks", max_flasks))
	flasks = int(d.get("flasks", max_flasks))
	gold = int(d.get("gold", 0))
	dmg_mul = float(d.get("dmg_mul", 1.0))
	spd_mul = float(d.get("spd_mul", 1.0))
	lifesteal = float(d.get("lifesteal", 0.0))
	has_mirror_shield = bool(d.get("has_mirror_shield", false))
	weapon_id = str(d.get("weapon_id", "gladius"))
	weapon_mods = (d.get("weapon_mods", {}) as Dictionary).duplicate(true)
	_weapon_cache_key = "" # загрузка похода — старый кэш характеристик недействителен
	spell_id = str(d.get("spell_id", "bolt"))
	known_spells = (d.get("known_spells", ["bolt"]) as Array).duplicate()
	can_double = bool(d.get("can_double", false))
	air_dash = bool(d.get("air_dash", false))
	wall_claw = bool(d.get("wall_claw", false))
	skin = str(d.get("skin", "hero"))
	_apply_weapon_sprite()
	stats_changed.emit()

func poison(duration: float) -> void:
	poison_t = maxf(poison_t, duration)

func petrify(duration: float) -> void:
	petrify_t = maxf(petrify_t, duration)
	cast_t = 0
	attack_t = 0
	dash_t = 0
	double_jump_t = 0.0

func hurt(amount: int, from_x: float) -> void:
	if inv_t > 0 or dash_t > 0: # перекат даёт кадры неуязвимости
		return
	charging = false # удар сбивает заряд двуручника
	hp -= amount
	inv_t = 0.9
	Sfx.play("player_hurt")
	CombatFX.impact(0.07, 6.0, 0.2) # получить урон — всегда весомо
	velocity.x = -260 if global_position.x < from_x else 260
	velocity.y = min(velocity.y, -300)
	stats_changed.emit()
	if hp <= 0:
		hp = 0
		died.emit()
