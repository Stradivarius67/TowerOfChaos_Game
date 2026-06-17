extends CharacterBody2D
class_name TowerBoss

signal died

const SpriteDB = preload("res://scripts/SpriteDB.gd")
const SheetAnim = preload("res://scripts/SheetAnim.gd")
const Settings = preload("res://scripts/Settings.gd")
const Sfx = preload("res://scripts/Sfx.gd")

var kind := "gargoyle"
var hp := 420
var max_hp := 420
var damage := 18
var facing := -1
var anim_t := 0.0
var flash_t := 0.0
var state_t := 1.2
var player: Node2D
var sprite: SheetAnim
var biome := 0
var floor_y := 0.0
var action_t := 0.0
var world: Node # Main — для снарядов и сообщений HUD

# --- Фазы боя по порогам HP (Задача 5): на 50% и 25% — заметный переход
# (краткая неуязвимость + вспышка + тряска) и рост агрессии/урона ---
const CombatFX = preload("res://scripts/CombatFX.gd")
const PHASE_THRESHOLDS := [0.5, 0.25]
var phase := 0
var phase_t := 0.0 # таймер неуязвимости-перехода

# --- Гаргулья ---
var gar_state := "chase" # chase | wind | slam | recover

# --- Богомол ---
var m_leap := false # чередуем рывок и прыжок

# --- Магистр Душ / Гекс ---
var shoot_t := 2.0
var charge_cd := 7.0
var charging_t := 0.0
var barrage_t := 0.0
var invuln := false

# --- Жнец Хаоса ---
var reaper_spike_cd := 2.8
var reaper_bolt_cd := 0.65

# --- Гекс ---
var hex_spike_cd := 2.2
var hex_summon_cd := 4.6

# --- Горгона ---
var gaze_t := 3.2       # таймер до взгляда
var gaze_charge := 0.0  # зарядка взгляда (телеграф)
var stun_t := 0.0       # оглушена отражённым взглядом — двойной урон
var spit_t := 1.6       # плевки ядом
var gaze_vis := 0.0     # отрисовка луча
var gaze_target := Vector2.ZERO

# --- Легионер с щупальцами ---
var tentacle_cd := 1.6
var tentacle_enrage := false

# --- Орк-самурай ---
var orc_state := "approach" # approach | charge_wind | charge_dash | leap | slam_spikes | recover
var orc_timer := 0.0
var parry_ready := true     # парирование дальней атаки готово
var parry_cd := 0.0         # перезарядка парирования (раз в минуту)
var parry_flash := 0.0

func setup(boss_kind: String, target: Node2D, stage_biome: int, arena_floor_y: float, main_world: Node = null) -> void:
	kind = boss_kind
	player = target
	biome = stage_biome
	floor_y = arena_floor_y
	world = main_world
	if kind == "reaper":
		max_hp = 520
		damage = 16
	elif kind == "mantis":
		max_hp = 560
		damage = 20
	elif kind == "gorgon":
		max_hp = 580
		damage = 14
	elif kind == "soul":
		max_hp = 620
		damage = 18
	elif kind == "hex":
		max_hp = 760
		damage = 22
	elif kind == "tentacle_legionary":
		max_hp = 540
		damage = 17
	elif kind == "orc_samurai":
		max_hp = 600
		damage = 19
	max_hp = int(round(max_hp * Settings.enemy_hp_mult()))
	hp = max_hp
	damage = int(round(damage * Settings.enemy_dmg_mult()))

func _ready() -> void:
	set_collision_mask_value(2, true) # односторонние платформы (слой 2)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(72, 88)
	shape.shape = rect
	shape.position = Vector2(0, -44)
	add_child(shape)

	# вся графика описана в SpriteDB (см. godot/SPRITES.md)
	sprite = SpriteDB.make("boss_" + kind)
	if kind == "tentacle_legionary":
		sprite.modulate = Color(0.95, 0.72, 0.92)
	add_child(sprite)

func _physics_process(delta: float) -> void:
	anim_t += delta
	state_t -= delta
	if flash_t > 0:
		flash_t -= delta
		if sprite:
			sprite.modulate = Color(1.7, 1.1, 1.2) if flash_t > 0 else Color.WHITE
	if phase_t > 0.0:
		phase_t -= delta
	if not player:
		_update_sprite(delta)
		return

	var dx := player.global_position.x - global_position.x
	var dy := player.global_position.y - global_position.y
	facing = 1 if dx > 0 else -1

	if kind == "gargoyle":
		_gargoyle_logic(delta, dx, dy)
	elif kind == "reaper":
		_reaper_logic(delta, dx, dy)
	elif kind == "soul":
		var wanted_y := clampf(player.global_position.y - 150, 160, floor_y - 130)
		velocity.x = lerpf(velocity.x, clampf(dx * 0.9, -180, 180), 2.0 * delta)
		velocity.y = lerpf(velocity.y, clampf(wanted_y - global_position.y, -150, 150), 2.0 * delta)
	elif kind == "mantis":
		if state_t <= 0:
			m_leap = not m_leap
			if m_leap:
				# высокий прыжок к игроку — через уступы и головы
				velocity.x = clampf(dx * 1.6, -520, 520)
				velocity.y = -980
				state_t = 1.2
			else:
				velocity.x = facing * 680
				velocity.y = -140
				state_t = 0.9
			Sfx.play("dash", -6.0)
		# упёрся в стену/уступ — подпрыгнуть, а не буксовать
		if is_on_wall():
			velocity.y = minf(velocity.y, -700.0)
		velocity.y = min(1050, velocity.y + 2300 * delta)
	elif kind == "gorgon":
		_gorgon_logic(delta, dx)
	elif kind == "tentacle_legionary":
		_tentacle_legionary_logic(delta, dx, dy)
	elif kind == "orc_samurai":
		_orc_samurai_logic(delta, dx, dy)
	else:
		if state_t <= 0:
			state_t = 1.4
			global_position.x = clampf(player.global_position.x + randf_range(-230, 230), 160, 44 * 32 - 160)
			global_position.y = clampf(player.global_position.y - randf_range(80, 180), 150, floor_y - 120)
		velocity.x = lerpf(velocity.x, clampf(dx * 0.7, -140, 140), 1.4 * delta)
		velocity.y = lerpf(velocity.y, clampf(dy * 0.25 - 60, -100, 100), 1.4 * delta)

	if kind == "soul":
		_caster_logic(delta, dx, dy)
	elif kind == "hex":
		_hex_logic(delta, dx, dy)

	move_and_slide()
	# летуны не покидают арену
	if kind != "mantis" and world and world.level.has("w"):
		var aw: float = float(world.level["w"]) * 32.0
		global_position.x = clampf(global_position.x, 80.0, aw - 80.0)
		global_position.y = maxf(global_position.y, 80.0)
	if floor_y > 0 and global_position.y > floor_y:
		global_position.y = floor_y
		velocity.y = 0
	_update_sprite(delta)

func _gargoyle_logic(delta: float, dx: float, dy: float) -> void:
	state_t -= delta
	match gar_state:
		"chase":
			# быстрая погоня
			velocity.x = lerpf(velocity.x, clampf(dx * 1.7, -360, 360), 3.2 * delta)
			velocity.y = lerpf(velocity.y, clampf(dy * 1.1 - 90, -260, 260), 2.8 * delta)
			if state_t <= 0:
				gar_state = "wind"
				state_t = 0.55
				Sfx.play("enemy_attack", -4.0)
		"wind":
			# зависает над игроком перед ударом
			velocity.x = lerpf(velocity.x, clampf(dx * 3.0, -420, 420), 6.0 * delta)
			velocity.y = lerpf(velocity.y, clampf((dy - 230.0) * 3.0, -300, 300), 5.0 * delta)
			if state_t <= 0:
				gar_state = "slam"
				velocity = Vector2(0, 1350)
				set_collision_mask_value(2, false) # каменная туша пробивает платформы
		"slam":
			velocity.x = 0
			velocity.y = 1350
			if is_on_floor() or global_position.y >= floor_y - 4:
				set_collision_mask_value(2, true)
				# приземление: урон по земле вокруг
				if player and absf(player.global_position.x - global_position.x) < 175 \
						and player.global_position.y > floor_y - 90:
					player.hurt(int(round(damage * 0.9)), global_position.x)
				if world:
					var ImpactVfx = load("res://scripts/ImpactVfx.gd")
					ImpactVfx.spawn(world, world.vfx_tex, 4, 2, global_position + Vector2(-60, -10), 0.45, 0.3)
					ImpactVfx.spawn(world, world.vfx_tex, 4, 2, global_position + Vector2(60, -10), 0.45, 0.3)
				Sfx.play("enemy_die", -5.0)
				gar_state = "recover"
				state_t = 0.7
				velocity = Vector2.ZERO
		"recover":
			velocity = velocity.lerp(Vector2.ZERO, 6 * delta)
			if state_t <= 0:
				gar_state = "chase"
				state_t = 3.0

func _reaper_logic(delta: float, dx: float, dy: float) -> void:
	var wanted_y := clampf(player.global_position.y - 145, 150, floor_y - 125)
	velocity.x = lerpf(velocity.x, clampf(dx * 0.95, -210, 210), 2.2 * delta)
	velocity.y = lerpf(velocity.y, clampf(wanted_y - global_position.y, -170, 170), 2.2 * delta)
	if not world:
		return
	reaper_bolt_cd -= delta
	if reaper_bolt_cd <= 0:
		reaper_bolt_cd = 0.72
		var aim := Vector2(dx, dy).normalized()
		world.spawn_bolt(global_position + Vector2(facing * 22, -72), aim * 430, Color(0.74, 0.34, 1.0))
		Sfx.play("cast", -8.0)
	reaper_spike_cd -= delta
	if reaper_spike_cd <= 0:
		reaper_spike_cd = 4.2
		action_t = 0.75
		world.spawn_ground_spikes(player.global_position.x, floor_y, 150.0, 17, Color(0.8, 0.25, 1.0))
		world.spawn_ground_spikes(player.global_position.x - 170.0, floor_y, 96.0, 13, Color(0.56, 0.18, 0.9))
		world.spawn_ground_spikes(player.global_position.x + 170.0, floor_y, 96.0, 13, Color(0.56, 0.18, 0.9))
		if world.hud:
			world.hud.flash("Жнец Хаоса поднимает шипы из земли!")
		Sfx.play("gaze", -6.0)

func _caster_logic(delta: float, dx: float, dy: float) -> void:
	if not world:
		return
	var tint := Color(0.45, 0.7, 1.0) if kind == "soul" else Color(0.8, 0.4, 1.0)
	if charging_t > 0:
		# шквал: босс неуязвим, завис на месте и поливает героя веерами
		charging_t -= delta
		velocity = velocity.lerp(Vector2.ZERO, 8 * delta)
		barrage_t -= delta
		if barrage_t <= 0:
			barrage_t = 0.34
			var base := Vector2(dx, dy).normalized()
			for i in range(-1, 2):
				world.spawn_bolt(global_position + Vector2(0, -70), base.rotated(i * 0.3) * 430, tint)
			Sfx.play("cast", -5.0)
		if charging_t <= 0:
			invuln = false
			charge_cd = 7.0 if kind == "soul" else 6.0
		return
	# одиночные выстрелы в игрока
	shoot_t -= delta
	if shoot_t <= 0:
		shoot_t = 2.0
		world.spawn_bolt(global_position + Vector2(facing * 16, -70),
			Vector2(dx, dy).normalized() * 390, tint)
		Sfx.play("cast", -7.0)
	# цикл заряжающего шквала
	charge_cd -= delta
	if charge_cd <= 0:
		invuln = true
		charging_t = 2.8
		barrage_t = 0.25
		if world.hud:
			world.hud.flash("%s неуязвим — заряжает шквал! Уворачивайся!" %
				("МАГИСТР ДУШ" if kind == "soul" else "ГЕКС"))
		Sfx.play("gaze", -3.0)

func _hex_logic(delta: float, dx: float, dy: float) -> void:
	if not world:
		return
	# Гекс больше не уходит в шквал: вместо этого давит арену шипами и призывами.
	shoot_t -= delta
	if shoot_t <= 0:
		shoot_t = 2.25
		world.spawn_bolt(global_position + Vector2(facing * 20, -72),
			Vector2(dx, dy).normalized() * 400, Color(0.82, 0.35, 1.0))
		Sfx.play("cast", -8.0)
	hex_spike_cd -= delta
	if hex_spike_cd <= 0:
		hex_spike_cd = 3.4
		action_t = 0.9
		var center := player.global_position.x
		for off in [-128.0, 0.0, 128.0]:
			world.spawn_ground_spikes(center + off, floor_y, 88.0, 15, Color(0.94, 0.2, 1.0))
		if world.hud:
			world.hud.flash("Гекс чертит шипы хаоса — ищи просвет!")
		Sfx.play("gaze", -5.0)
	hex_summon_cd -= delta
	if hex_summon_cd <= 0:
		hex_summon_cd = 6.0
		action_t = 0.9
		var existing := 0
		for enemy in world.enemies:
			if is_instance_valid(enemy) and enemy.enemy_type == "skel":
				existing += 1
		if existing < 4:
			for side in [-1, 1]:
				var x := clampf(global_position.x + side * randf_range(150.0, 240.0), 96.0, float(world.level["w"]) * 32.0 - 96.0)
				world.spawn_enemy("skel", Vector2(x, floor_y), biome, false)
			if world.hud:
				world.hud.flash("Гекс призывает павших легионеров!")
			Sfx.play("enemy_attack", -5.0)

func _gorgon_logic(delta: float, dx: float) -> void:
	if gaze_vis > 0:
		gaze_vis -= delta
		queue_redraw()
	if stun_t > 0:
		# оглушена отражённым взглядом — стоит и получает двойной урон
		stun_t -= delta
		velocity = velocity.lerp(Vector2.ZERO, 6 * delta)
		return
	# медленно надвигается, паря над землёй
	velocity.x = lerpf(velocity.x, clampf(dx * 0.55, -110, 110), 2.0 * delta)
	var want_y := floor_y - 76.0
	velocity.y = lerpf(velocity.y, clampf((want_y - global_position.y) * 2.0, -110, 110), 2.0 * delta)
	# плевок ядом
	spit_t -= delta
	if spit_t <= 0 and world:
		spit_t = 2.4
		world.spawn_venom(global_position + Vector2(facing * 22, -84),
			Vector2(clampf(dx * 1.4, -460, 460), -360))
	# взгляд: зарядка-телеграф, затем луч
	gaze_t -= delta
	if gaze_t <= 0:
		gaze_charge += delta
		if gaze_charge >= 0.9:
			gaze_charge = 0.0
			gaze_t = 3.6
			_fire_gaze()

func _tentacle_legionary_logic(delta: float, dx: float, dy: float) -> void:
	velocity.y = min(1050, velocity.y + 2200 * delta)
	if is_on_wall():
		velocity.y = minf(velocity.y, -620.0)
	var close := absf(dx) < 105.0 and absf(dy) < 100.0
	if close:
		velocity.x = 0
		action_t = 0.25
	else:
		velocity.x = lerpf(velocity.x, clampf(dx * 1.45, -235, 235), 3.4 * delta)
	tentacle_cd -= delta
	var hp_ratio := float(hp) / float(max_hp)
	if hp_ratio < 0.45 and not tentacle_enrage:
		tentacle_enrage = true
		tentacle_cd = 0.35
		if world and world.hud:
			world.hud.flash("Щупальца ярятся — обрубай их быстрее!")
	if tentacle_cd <= 0.0 and world:
		tentacle_cd = 1.75 if not tentacle_enrage else 1.15
		action_t = 0.6
		var aim := (player.global_position + Vector2(0, -36) - (global_position + Vector2(facing * 20, -76))).normalized()
		world.spawn_boss_tentacle(global_position + Vector2(facing * 24, -78), aim * (520.0 if not tentacle_enrage else 650.0), self)
		Sfx.play("enemy_attack", -5.0)

func tentacle_cut() -> void:
	var cut_damage := 48 if not tentacle_enrage else 62
	hurt(cut_damage, true)
	if world and world.hud:
		world.hud.flash("Щупальце обрублено! Босс теряет здоровье.")

func _fire_gaze() -> void:
	gaze_vis = 0.35
	Sfx.play("gaze")
	gaze_target = player.global_position + Vector2(0, -40)
	queue_redraw()
	if player.has_mirror_shield:
		# отражение: Горгона оглушает сама себя — окно для атаки
		stun_t = 2.8
		if world and world.hud:
			world.hud.flash("Щит-зеркало отразил взгляд Горгоны!")
	else:
		player.petrify(1.6)
		player.hurt(12, global_position.x)
		if world and world.hud:
			world.hud.flash("Максимус окаменел! Нужен зеркальный щит...")

func _draw() -> void:
	if kind != "gorgon" or gaze_vis <= 0:
		return
	var to := to_local(gaze_target)
	var from := Vector2(facing * 10, -96)
	draw_line(from, to, Color(0.55, 1.0, 0.45, gaze_vis * 2.4), 5.0)
	draw_line(from, to, Color(0.9, 1.0, 0.7, gaze_vis * 2.0), 2.0)

func _update_sprite(delta: float) -> void:
	if not sprite:
		return
	# «боевые» кадры включаются на время рывка/телепорта — по скорости движения
	var moving_fast := velocity.length() > 170.0
	if moving_fast or gaze_charge > 0:
		action_t = 0.45
	elif action_t > 0:
		action_t -= delta
	sprite.play("action" if action_t > 0 else "idle")
	sprite.flip_h = facing < 0
	# золотое свечение при неуязвимости (шквал Магистра/Гекса)
	if invuln:
		var pulse := 0.5 + absf(sin(anim_t * 9.0)) * 0.7
		sprite.modulate = Color(1.0 + pulse * 0.4, 0.9 + pulse * 0.3, 0.4 + pulse * 0.2)
		return
	# подсветки Горгоны: зарядка взгляда / оглушение
	if kind == "tentacle_legionary" and flash_t <= 0:
		sprite.modulate = Color(1.2, 0.62, 0.92) if tentacle_enrage else Color(0.95, 0.72, 0.92)
	elif kind == "gorgon" and flash_t <= 0:
		if stun_t > 0:
			sprite.modulate = Color(0.7, 0.8, 1.2) if int(anim_t * 8) % 2 == 0 else Color(0.6, 0.7, 1.0)
		elif gaze_charge > 0:
			sprite.modulate = Color(1.4, 1.4, 0.6)
		else:
			sprite.modulate = Color(0.55, 1.05, 0.55)
	elif kind == "orc_samurai" and flash_t <= 0:
		if parry_flash > 0:
			sprite.modulate = Color(1.6, 1.6, 0.7) # вспышка парирования
		elif orc_state == "charge_wind":
			# нарастающее жёлто-красное свечение заряда (5 сек)
			var ch := 0.6 + absf(sin(anim_t * 10.0)) * 0.8
			sprite.modulate = Color(1.5 + ch * 0.3, 0.5 + ch * 0.2, 0.3)
		else:
			sprite.modulate = Color(1.45, 0.45, 0.4) # проклятая красная кожа

func _orc_samurai_logic(delta: float, dx: float, dy: float) -> void:
	# перезарядка парирования (раз в минуту)
	if parry_cd > 0:
		parry_cd -= delta
		if parry_cd <= 0:
			parry_ready = true
	if parry_flash > 0:
		parry_flash -= delta
	# гравитация — орк наземный
	velocity.y = min(1050.0, velocity.y + 2300.0 * delta)
	orc_timer -= delta

	match orc_state:
		"approach":
			# сходится с героем
			if absf(dx) > 60:
				velocity.x = facing * 150.0
			else:
				velocity.x = 0
			if orc_timer <= 0:
				# выбор атаки: заряд-рывок или прыжок-слэм
				if randf() < 0.55:
					orc_state = "charge_wind"
					orc_timer = 5.0 # заряжает клинок 5 секунд
					Sfx.play("enemy_attack", -3.0)
				else:
					orc_state = "leap"
					velocity.y = -920.0
					velocity.x = clampf(dx * 1.4, -360, 360)
					Sfx.play("dash", -4.0)
		"charge_wind":
			# стоит и копит ярость (телеграф); затем горизонтальный рывок
			velocity.x = 0
			if orc_timer <= 0:
				orc_state = "charge_dash"
				orc_timer = 0.6
				velocity.x = facing * 940.0
				Sfx.play("dash", 0.0)
		"charge_dash":
			# стремительный рывок клинком через арену
			velocity.x = facing * 940.0
			if orc_timer <= 0 or is_on_wall():
				orc_state = "recover"
				orc_timer = 0.8
				velocity.x = 0
		"leap":
			# в прыжке; при касании земли — слэм с красными шипами
			velocity.x = lerpf(velocity.x, clampf(dx * 1.2, -300, 300), 2.0 * delta)
			if is_on_floor() or global_position.y >= floor_y - 4:
				orc_state = "slam_spikes"
				orc_timer = 0.0
		"slam_spikes":
			velocity.x = 0
			if world:
				# красные проклятые шипы перед орком
				world.spawn_ground_spikes(global_position.x + facing * 70.0, floor_y, 150.0, damage, Color(0.95, 0.2, 0.2))
				world.spawn_ground_spikes(global_position.x + facing * 150.0, floor_y, 96.0, int(damage * 0.8), Color(0.8, 0.15, 0.15))
				var ImpactVfx = load("res://scripts/ImpactVfx.gd")
				ImpactVfx.spawn(world, world.vfx_tex, 3, 3, global_position + Vector2(facing * 60, -10), 0.4, 0.34, Color(1.0, 0.3, 0.3))
			Sfx.play("enemy_die", -4.0)
			G_shake()
			orc_state = "recover"
			orc_timer = 0.9
		"recover":
			velocity.x = lerpf(velocity.x, 0.0, 6 * delta)
			if orc_timer <= 0:
				orc_state = "approach"
				orc_timer = 1.2

func G_shake() -> void:
	if world and world.has_method("shake"):
		world.shake(8.0)

func try_parry() -> bool:
	# отбить дальнюю атаку игрока (раз в минуту); снаряд гасится без урона
	if kind != "orc_samurai" or not parry_ready:
		return false
	parry_ready = false
	parry_cd = 60.0
	parry_flash = 0.4
	flash_t = 0.12
	Sfx.play("enemy_hit", 2.0)
	if world and world.hud:
		world.hud.flash("Орк-самурай отбил твою атаку!")
	return true

func hurt(amount: int, from_tentacle: bool = false) -> bool:
	if invuln or phase_t > 0.0: # переход фазы тоже даёт неуязвимость
		flash_t = 0.04 # урон не проходит — лёгкая искра
		return false
	if kind == "gorgon" and stun_t > 0:
		amount *= 2 # оглушённая отражением Горгона уязвима вдвойне
	if kind == "tentacle_legionary" and not from_tentacle:
		amount = maxi(1, int(ceil(amount * 0.25)))
	hp -= amount
	flash_t = 0.12
	Sfx.play("enemy_hit", -2.0)
	if hp <= 0:
		hp = 0
		Sfx.play("enemy_die", 0.0)
		died.emit()
		return true
	_check_phase()
	return false

# Переход фазы при пересечении порога HP: заметный «щелчок» + рост агрессии.
func _check_phase() -> void:
	var ratio := float(hp) / float(maxi(1, max_hp))
	while phase < PHASE_THRESHOLDS.size() and ratio <= float(PHASE_THRESHOLDS[phase]):
		phase += 1
		phase_t = 0.7              # краткая неуязвимость-переход
		flash_t = 0.4
		damage = int(round(damage * 1.22)) # становится опаснее
		# подстегнуть следующие атаки (общие таймеры-кулдауны разных боссов)
		shoot_t = minf(shoot_t, 0.5)
		charge_cd = minf(charge_cd, 1.2)
		state_t = minf(state_t, 0.5)
		CombatFX.shake(6.5, 0.45)
		if is_instance_valid(world) and world.hud:
			var title: String = str(world.hud.boss_name) if str(world.hud.boss_name) != "" else "Босс"
			world.hud.flash("%s в ярости! Фаза %d" % [title, phase + 1])

func body_rect() -> Rect2:
	return Rect2(global_position.x - 48, global_position.y - 104, 96, 104)
