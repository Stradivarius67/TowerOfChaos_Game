extends Node2D

# Пьедестал выбора оружия/заклинания (как стойки Dead Cells).
# Несколько рядом = выбор. Взаимодействие [E] меняет предмет местами
# с тем, что у героя (своп) — можно передумать и вернуться.
# Дистанцию и ввод ведёт Main; пьедестал — это данные + отрисовка.

const WeaponDB = preload("res://scripts/WeaponDB.gd")
const SpellDB = preload("res://scripts/SpellDB.gd")
const TextureLoader = preload("res://scripts/TextureLoader.gd")
const WEAPON_ICONS_PATH := "res://assets/ui/weapon-icons.png"

var kind := "weapon" # weapon | spell
var item_id := "gladius"
var anim_t := 0.0
var weapon_icons: Texture2D

func _ready() -> void:
	weapon_icons = TextureLoader.load_image_texture(WEAPON_ICONS_PATH)

func setup(p_kind: String, p_id: String) -> void:
	kind = p_kind
	item_id = p_id

func _process(delta: float) -> void:
	anim_t += delta
	queue_redraw()

func item_name() -> String:
	if kind == "weapon":
		return str(WeaponDB.get_weapon(item_id)["name"])
	return str(SpellDB.get_spell(item_id)["name"])

func item_color() -> Color:
	if kind == "weapon":
		return WeaponDB.get_weapon(item_id)["color"]
	return SpellDB.get_spell(item_id)["color"]

func item_desc() -> String:
	if kind == "weapon":
		return str(WeaponDB.get_weapon(item_id)["desc"])
	return str(SpellDB.get_spell(item_id)["desc"])

func _draw() -> void:
	# каменная тумба
	draw_rect(Rect2(-16, -10, 32, 14), Color(0.16, 0.15, 0.2))
	draw_rect(Rect2(-20, 2, 40, 6), Color(0.1, 0.09, 0.13))
	draw_rect(Rect2(-18, -14, 36, 5), Color(0.22, 0.2, 0.27))
	# парящий светящийся символ предмета
	var c := item_color()
	var bob := sin(anim_t * 3.0) * 4.0
	var cy := -44.0 + bob
	var glow := 0.5 + sin(anim_t * 4.0) * 0.2
	draw_circle(Vector2(0, cy), 20, Color(c.r, c.g, c.b, 0.18 * glow))
	if kind == "weapon":
		if weapon_icons:
			var idx: int = maxi(0, WeaponDB.ORDER.find(item_id))
			var cell := Vector2(weapon_icons.get_width() / 4.0, weapon_icons.get_height())
			var src := Rect2(Vector2(idx * cell.x, 0), cell)
			draw_texture_rect_region(weapon_icons, Rect2(-31, cy - 31, 62, 62), src)
		else:
			draw_line(Vector2(0, cy + 14), Vector2(0, cy - 16), c, 4.0)
			draw_line(Vector2(-7, cy + 8), Vector2(7, cy + 8), c, 3.0)
			draw_circle(Vector2(0, cy + 14), 3.0, c)
	else:
		# руническая сфера
		draw_circle(Vector2(0, cy), 9.0, Color(c.r, c.g, c.b, 0.85))
		draw_circle(Vector2(-2, cy - 2), 3.5, Color(1, 1, 1, 0.9))
		for i in range(4):
			var a := anim_t * 2.0 + i * PI / 2.0
			draw_circle(Vector2(cos(a), sin(a)) * 14.0, 2.0, c)
	# луч-маяк, чтобы пьедестал было видно издалека
	draw_line(Vector2(0, cy - 18), Vector2(0, cy - 60), Color(c.r, c.g, c.b, 0.12 * glow), 6.0)
