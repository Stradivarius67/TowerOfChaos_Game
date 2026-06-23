extends CharacterBody2D
class_name TowerEnemy

const GRAVITY := 1800.0
const FLYERS := ["imp", "bomber", "harpy", "wraith", "sentinel"] # парят, не падают на пол
const SpriteDB = preload("res://scripts/SpriteDB.gd")
const SheetAnim = preload("res://scripts/SheetAnim.gd")
const Settings = preload("res://scripts/Settings.gd")
const Sfx = preload("res://scripts/Sfx.gd")

var enemy_type := "skel"
var is_flyer := false
var biome := 0
var elite := false
var hp := 36
var max_hp := 36
var damage := 12
var facing := -1
var active := false
var anim_t := 0.0
var flash_t := 0.0
var dying := false
var die_t := 0.0
var poisonous := false # ядовитые твари Леса Горгоны
var was_attacking := false
var drop_t := 0.0 # спуск сквозь платформу к игроку
var shoot_t := 1.5 # стрелки: лучник/культист
var fuse_t := 0.0  # бомбер: фитиль перед взрывом
var special_t := 0.0
var dash_t := 0.0
@export var telegraph_time := 0.34 # длина «замаха» перед атакой — видимое окно реакции
var telegraph_t := 0.0   # идёт замах
var _charging := false   # внутреннее: замах начат, ждём его конца
var lunge_t := 0.0       # рывок ближника после замаха
var slow_t := 0.0    # лёд Борея: замедление
var knock_t := 0.0   # отлёт от удара тяжёлого оружия
var knock_vx := 0.0
var world: Node    # Main — для снарядов и вспышек
var base_tint := Color.WHITE
var player: Node2D
var sprite: SheetAnim

func setup(kind: String, target: Node2D, stage_biome: int = 0, is_elite: bool = false) -> void:
	enemy_type = kind
	is_flyer = kind in FLYERS
	player = target
	biome = stage_biome
	elite = is_elite
	if kind == "imp":
		hp = 24
		max_hp = 24
		damage = 10
	elif kind == "cult":
		hp = 32
		max_hp = 32
		damage = 13
	elif kind == "archer":
		hp = 26
		max_hp = 26
		damage = 8
	elif kind == "bomber":
		hp = 18
		max_hp = 18
		damage = 10
	elif kind == "guard":
		hp = 54
		max_hp = 54
		damage = 15
	elif kind == "harpy":
		hp = 30
		max_hp = 30
		damage = 12
	elif kind == "wraith":
		hp = 34
		max_hp = 34
		damage = 11
	elif kind == "lamia":
		hp = 42
		max_hp = 42
		damage = 14
	elif kind == "sentinel":
		hp = 38
		max_hp = 38
		damage = 12
	poisonous = stage_biome == 6 # Лес Горгоны
	var tier := 1.0 + mini(biome, 4) * 0.35
	var elite_scale := 2.4 if elite else 1.0
	max_hp = int(round(max_hp * tier * elite_scale * Settings.enemy_hp_mult()))
	hp = max_hp
	damage = int(round(damage * tier * (1.35 if elite else 1.0) * Settings.enemy_dmg_mult()))

func _ready() -> void:
	set_collision_mask_value(2, true) # односторонние платформы (слой 2)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(30, 30 if enemy_type in ["imp", "harpy", "sentinel"] else (52 if enemy_type == "guard" else 42))
	shape.shape = rect
	shape.position = Vector2(0, -rect.size.y / 2)
	add_child(shape)

	# вся графика описана в SpriteDB (см. godot/SPRITES.md)
	sprite = SpriteDB.make(enemy_type, 1.25 if elite else 1.0)
	if enemy_type == "archer":
		base_tint = Color(0.72, 0.88, 1.25) # холодная сталь
	elif enemy_type == "bomber":
		base_tint = Color(1.35, 0.68, 0.5)  # перегретый и злой
	elif enemy_type == "guard":
		base_tint = Color(1.08, 0.92, 0.75)
	elif enemy_type == "harpy":
		base_tint = Color(0.82, 0.9, 1.08)
	elif enemy_type == "wraith":
		base_tint = Color(1.05, 0.7, 1.3)
	elif enemy_type == "lamia":
		base_tint = Color(0.7, 1.12, 0.78)
	elif enemy_type == "sentinel":
		base_tint = Color(1.2, 0.82, 0.55)
	if poisonous:
		base_tint *= Color(0.62, 1.15, 0.62) # ядовито-зелёная перекраска
	sprite.modulate = base_tint
	add_child(sprite)

func _physics_process(delta: float) -> void:
	anim_t += delta
	if dying:
		# труп: лёгкое затухание, потом удаление
		die_t -= delta
		sprite.modulate = Color(base_tint.r, base_tint.g, base_tint.b, clampf(die_t / 0.5, 0.0, 1.0))
		if die_t <= 0:
			queue_free()
		return
	if flash_t > 0:
		flash_t -= delta
		if sprite:
			sprite.modulate = Color(1.8, 1.2, 1.2) if flash_t > 0 else base_tint
	if not player:
		return

	# отлёт от удара тяжёлого оружия — на короткое время перехватывает управление
	if knock_t > 0:
		knock_t -= delta
		velocity.x = knock_vx
		velocity.y = min(950, velocity.y + GRAVITY * delta)
		knock_vx = lerpf(knock_vx, 0.0, 7.0 * delta)
		move_and_slide()
		if sprite:
			sprite.modulate = Color(1.8, 1.2, 1.2) if flash_t > 0 else base_tint
		return

	# лёд Борея: замедляем «время» врага — движение, падение и таймеры атак
	if slow_t > 0:
		slow_t -= delta
		delta *= 0.42
		if sprite:
			sprite.modulate = base_tint * Color(0.6, 0.85, 1.3)

	var dx := player.global_position.x - global_position.x
	var dy := player.global_position.y - global_position.y
	active = active or abs(dx) < 520
	if not active:
		sprite.play("walk")
		return

	if telegraph_t > 0.0:
		telegraph_t -= delta
	if lunge_t > 0.0:
		lunge_t -= delta

	# --- бомбер: летит на героя и взрывается ---
	if enemy_type == "bomber":
		_bomber_logic(delta, dx, dy)
		return
	if enemy_type == "guard":
		_guard_logic(delta, dx, dy)
		return
	if enemy_type == "harpy":
		_harpy_logic(delta, dx, dy)
		return
	if enemy_type == "wraith":
		_wraith_logic(delta, dx, dy)
		return
	if enemy_type == "lamia":
		_lamia_logic(delta, dx, dy)
		return
	if enemy_type == "sentinel":
		_sentinel_logic(delta, dx, dy)
		return

	var attacking := absf(dx) < 70 and absf(dy) < 90
	# --- лучник: держит дистанцию, замахивается, потом стреляет ---
	if enemy_type == "archer":
		shoot_t -= delta
		var in_range := absf(dx) < 480 and absf(dy) < 90
		attacking = in_range and absf(dx) > 140
		if attacking and shoot_t <= 0 and world and not player.get("dead"):
			facing = 1 if dx > 0 else -1
			if not _windup(): # стреляет в кадр окончания замаха
				shoot_t = 2.2
				world.spawn_bolt(global_position + Vector2(facing * 18, -40),
					Vector2(facing * 540, 0), Color(0.95, 0.78, 0.4))
				Sfx.play("enemy_attack", -8.0)
	# --- культист: замахивается и колдует ---
	elif enemy_type == "cult":
		shoot_t -= delta
		if shoot_t <= 0 and absf(dx) < 400 and absf(dy) < 220 and world:
			if not _windup():
				shoot_t = 2.6
				world.spawn_bolt(global_position + Vector2(facing * 14, -52),
					Vector2(dx, dy).normalized() * 340, Color(0.78, 0.4, 1.0))
				Sfx.play("cast", -9.0)
	# --- скелет-ближник: замах, затем рывок-выпад на героя ---
	elif enemy_type == "skel":
		special_t -= delta
		var lunge_range := absf(dx) > 24 and absf(dx) < 155 and absf(dy) < 70
		if lunge_range and special_t <= 0 and lunge_t <= 0:
			facing = 1 if dx > 0 else -1
			if not _windup():
				special_t = 1.5
				lunge_t = 0.24
	if attacking and not was_attacking:
		Sfx.play("enemy_attack", -6.0)
	was_attacking = attacking

	# игрок заметно ниже — спускаемся сквозь платформу, чтобы не застревать
	if drop_t > 0:
		drop_t -= delta
		if drop_t <= 0:
			set_collision_mask_value(2, true)
	elif not fly() and is_on_floor() and dy > 70 and absf(dx) < 300:
		drop_t = 0.3
		set_collision_mask_value(2, false)
	if enemy_type == "imp":
		facing = 1 if dx > 0 else -1
		velocity.x = lerpf(velocity.x, clampf(dx * 2.2, -160, 160), 4 * delta)
		velocity.y = lerpf(velocity.y, clampf(dy * 1.8 - 90, -130, 130), 4 * delta)
	else:
		velocity.y = min(950, velocity.y + GRAVITY * delta)
		if telegraph_t > 0.0:
			velocity.x = 0 # на замахе враг замирает — читаемый «тычок» перед ударом
		elif lunge_t > 0.0:
			velocity.x = facing * 300 # выпад скелета после замаха
		elif enemy_type == "archer" and absf(dx) < 140 and absf(dy) < 90:
			facing = -1 if dx > 0 else 1 # пятится от героя
			velocity.x = facing * 120
		elif attacking:
			velocity.x = 0
		elif abs(dx) < 360 and abs(dy) < 120:
			facing = 1 if dx > 0 else -1
			velocity.x = facing * (105 if enemy_type == "skel" else 70)
		else:
			velocity.x = facing * 45
	move_and_slide()
	sprite.play("attack" if attacking or lunge_t > 0.0 or telegraph_t > 0.0 else "walk")
	sprite.flip_h = facing < 0
	if telegraph_t > 0.0 and flash_t <= 0:
		sprite.modulate = _telegraph_color() # видимая вспышка замаха

func hurt(amount: int) -> bool:
	if dying:
		return false
	if enemy_type == "guard" and player:
		var front_hit: bool = int(sign(player.global_position.x - global_position.x)) == facing
		if front_hit and absf(player.global_position.y - global_position.y) < 80:
			amount = int(ceil(amount * 0.45))
	hp -= amount
	flash_t = 0.08
	Sfx.play("enemy_hit", -4.0)
	return hp <= 0

func die() -> void:
	if enemy_type == "bomber":
		# убитый бомбер всё равно взрывается — короткий фитиль, откатывайся!
		if fuse_t <= 0:
			fuse_t = 0.45
			dying = false
		return
	# кадр трупа из листа вместо мгновенного исчезновения
	dying = true
	die_t = 1.1
	Sfx.play("enemy_die", -3.0)
	velocity = Vector2.ZERO
	sprite.play("death", true)
	sprite.modulate = base_tint
	for child in get_children():
		if child is CollisionShape2D:
			child.set_deferred("disabled", true)

func _bomber_logic(delta: float, dx: float, dy: float) -> void:
	facing = 1 if dx > 0 else -1
	if fuse_t > 0:
		# фитиль подожжён: мигает и замирает
		fuse_t -= delta
		velocity = velocity.lerp(Vector2.ZERO, 5 * delta)
		sprite.modulate = Color(2.2, 0.6, 0.4) if int(anim_t * 16) % 2 == 0 else base_tint
		if fuse_t <= 0:
			_explode()
			return
	else:
		# несётся прямо на героя
		velocity.x = lerpf(velocity.x, clampf(dx * 3.0, -240, 240), 5 * delta)
		velocity.y = lerpf(velocity.y, clampf(dy * 2.6, -220, 220), 5 * delta)
		var d2 := dx * dx + dy * dy
		if d2 < 64 * 64:
			fuse_t = 0.7
			Sfx.play("enemy_attack", -2.0)
	move_and_slide()
	sprite.play("attack" if fuse_t > 0 else "walk")
	sprite.flip_h = facing < 0

func _explode() -> void:
	if world:
		var ImpactVfx = load("res://scripts/ImpactVfx.gd")
		ImpactVfx.spawn(world, world.vfx_tex, 3, 3, global_position + Vector2(0, -24), 0.5, 0.5, Color(1.6, 0.8, 0.4))
		var pdx: float = player.global_position.x - global_position.x
		var pdy: float = player.global_position.y - global_position.y
		if pdx * pdx + pdy * pdy < 115 * 115:
			player.hurt(int(round(18 * Settings.enemy_dmg_mult())), global_position.x)
	Sfx.play("enemy_die", 2.0)
	queue_free()

func _guard_logic(delta: float, dx: float, dy: float) -> void:
	facing = 1 if dx > 0 else -1
	var attacking := absf(dx) < 76 and absf(dy) < 86
	if dash_t > 0:
		dash_t -= delta
		velocity.x = facing * 230
	elif telegraph_t > 0.0:
		velocity.x = 0 # замах перед рывком — налётчик замирает, успеешь уйти
	elif absf(dx) > 155 and absf(dx) < 360 and absf(dy) < 100:
		special_t -= delta
		if special_t <= 0 and not _windup(): # рывок в кадр окончания замаха
			special_t = 2.4
			dash_t = 0.45
			Sfx.play("dash", -7.0)
		velocity.x = facing * 68
	elif attacking:
		velocity.x = 0
	else:
		velocity.x = facing * 48
	velocity.y = min(950, velocity.y + GRAVITY * delta)
	move_and_slide()
	sprite.play("attack" if attacking or dash_t > 0 or telegraph_t > 0.0 else "walk")
	sprite.flip_h = facing < 0
	if telegraph_t > 0.0 and flash_t <= 0:
		sprite.modulate = _telegraph_color() # видимая вспышка замаха

func _harpy_logic(delta: float, dx: float, dy: float) -> void:
	facing = 1 if dx > 0 else -1
	special_t -= delta
	if special_t <= 0 and absf(dx) < 420:
		special_t = 2.1
		velocity = Vector2(clampf(dx * 2.2, -340, 340), clampf(dy * 2.0, -260, 260))
		Sfx.play("dash", -8.0)
	else:
		var hover := player.global_position + Vector2(-facing * 95, -95 + sin(anim_t * 4.0) * 28)
		velocity = velocity.lerp((hover - global_position).limit_length(180), 3.0 * delta)
	move_and_slide()
	sprite.play("attack" if special_t > 1.55 else "walk")
	sprite.flip_h = facing < 0

func _wraith_logic(delta: float, dx: float, dy: float) -> void:
	facing = 1 if dx > 0 else -1
	shoot_t -= delta
	special_t -= delta
	var wanted := player.global_position + Vector2(-facing * 185, -110)
	velocity = velocity.lerp((wanted - global_position).limit_length(150), 2.4 * delta)
	if special_t <= 0 and absf(dx) < 240:
		special_t = 3.2
		global_position = player.global_position + Vector2(-facing * randf_range(180, 260), -randf_range(75, 135))
		Sfx.play("gaze", -10.0)
	if shoot_t <= 0 and world:
		shoot_t = 1.85
		world.spawn_bolt(global_position + Vector2(facing * 18, -42),
			Vector2(dx, dy).normalized() * 360, Color(0.86, 0.35, 1.0))
		Sfx.play("cast", -9.0)
	move_and_slide()
	sprite.play("attack" if shoot_t > 1.45 else "walk")
	sprite.flip_h = facing < 0
	sprite.modulate = Color(base_tint.r, base_tint.g, base_tint.b, 0.72 + sin(anim_t * 8.0) * 0.16)

func _lamia_logic(delta: float, dx: float, dy: float) -> void:
	facing = 1 if dx > 0 else -1
	var attacking := absf(dx) < 105 and absf(dy) < 80
	special_t -= delta
	if attacking and special_t <= 0 and world:
		special_t = 1.8
		world.spawn_venom(global_position + Vector2(facing * 28, -38), Vector2(facing * 360, -130))
		Sfx.play("enemy_attack", -7.0)
	if attacking:
		velocity.x = 0
	elif absf(dx) < 430:
		velocity.x = facing * 135
	else:
		velocity.x = facing * 55
	velocity.y = min(950, velocity.y + GRAVITY * delta)
	move_and_slide()
	sprite.play("attack" if attacking else "walk")
	sprite.flip_h = facing < 0

func _sentinel_logic(delta: float, dx: float, dy: float) -> void:
	facing = 1 if dx > 0 else -1
	var anchor := player.global_position + Vector2(-facing * 230, -125 + sin(anim_t * 2.4) * 22)
	velocity = velocity.lerp((anchor - global_position).limit_length(120), 2.2 * delta)
	shoot_t -= delta
	var attacking := absf(dx) < 560 and absf(dy) < 180
	if attacking and shoot_t <= 0 and world:
		shoot_t = 1.45
		world.spawn_bolt(global_position + Vector2(facing * 18, -20),
			Vector2(dx, dy).normalized() * 450, Color(1.0, 0.38, 0.22))
		Sfx.play("enemy_attack", -9.0)
	move_and_slide()
	sprite.play("attack" if attacking and shoot_t > 1.1 else "walk")
	sprite.flip_h = facing < 0

func knock(force: float) -> void:
	# толчок от удара; летающих толкаем слабее
	knock_vx = force * (0.5 if fly() else 1.0)
	knock_t = 0.16

func apply_slow(duration: float) -> void:
	slow_t = maxf(slow_t, duration)

# Замах перед атакой. Первый вызов запускает телеграф и возвращает true; пока
# идёт замах — true; в кадр его окончания — один раз false (тогда вызывающий бьёт).
func _windup() -> bool:
	if telegraph_t > 0.0:
		return true
	if _charging:
		_charging = false
		return false
	telegraph_t = telegraph_time
	_charging = true
	Sfx.play("enemy_attack", -9.0) # звук замаха — слышимый сигнал вместе с визуальным
	return true

# Тревожная пульсация во время замаха — видимый сигнал «сейчас будет удар».
func _telegraph_color() -> Color:
	var p := clampf(1.0 - telegraph_t / maxf(telegraph_time, 0.01), 0.0, 1.0)
	return base_tint.lerp(Color(2.6, 1.6, 0.5), 0.45 + 0.45 * sin(p * 20.0))

func fly() -> bool:
	return is_flyer

func body_rect() -> Rect2:
	return Rect2(global_position.x - 18, global_position.y - 52, 36, 54)
