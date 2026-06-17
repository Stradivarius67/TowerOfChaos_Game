extends Control
class_name TowerHUD

const TextureLoader = preload("res://scripts/TextureLoader.gd")
const WeaponDB = preload("res://scripts/WeaponDB.gd")
const SpellDB = preload("res://scripts/SpellDB.gd")
const HUD_PATH := "res://assets/ui/hud-icons.png"
var player: Node
var boss: Node
var boss_name := ""
var stage_label := ""
var hud_tex: Texture2D
var message := ""
var message_t := 0.0
var prompt := "" # подсказка взаимодействия у пьедестала

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_tex = TextureLoader.load_image_texture(HUD_PATH)

func flash(text: String, seconds: float = 3.0) -> void:
	message = text
	message_t = seconds

func _process(_delta: float) -> void:
	if message_t > 0:
		message_t -= _delta
	# под CanvasLayer анкеры не растягивают Control — задаём размер явно
	var vp := get_viewport_rect().size
	if size != vp:
		size = vp
	queue_redraw()

func _draw() -> void:
	if not player:
		return
	var font := get_theme_default_font()
	# сердце + здоровье
	_draw_icon(0, 0, Vector2(20, 18), 28)
	draw_rect(Rect2(54, 20, 230, 24), Color(0.08, 0.03, 0.04, 0.88))
	var hp_col := Color("#3a9a30") if player.poison_t > 0 else Color("#c41e30")
	draw_rect(Rect2(58, 24, 222.0 * float(player.hp) / max(1.0, float(player.max_hp)), 16), hp_col)
	draw_rect(Rect2(54, 20, 230, 24), Color("#caa24a"), false, 2)
	draw_string(font, Vector2(134, 37), "%d / %d" % [player.hp, player.max_hp], HORIZONTAL_ALIGNMENT_CENTER, 120, 14, Color("#f0e6d0"))

	# кристалл + мана
	_draw_icon(0, 1, Vector2(24, 48), 20)
	draw_rect(Rect2(54, 52, 180, 12), Color(0.03, 0.05, 0.1, 0.88))
	draw_rect(Rect2(56, 54, 176.0 * player.mana / max(1.0, player.max_mana), 8), Color("#4a8ae8"))
	draw_rect(Rect2(54, 52, 180, 12), Color("#3a5a8a"), false, 1.5)
	draw_string(font, Vector2(240, 62), "[L]", HORIZONTAL_ALIGNMENT_LEFT, 40, 12, Color(0.55, 0.65, 0.85, 0.85))

	for i in range(player.max_flasks):
		_draw_icon(1 if i < player.flasks else 2, 0, Vector2(26 + i * 24, 70), 22, 1.0 if i < player.flasks else 0.4)
	draw_string(font, Vector2(28 + player.max_flasks * 24, 86), "[F]", HORIZONTAL_ALIGNMENT_LEFT, 40, 12, Color(0.75, 0.7, 0.55, 0.85))
	_draw_icon(4, 0, Vector2(size.x - 98, 22), 24)
	draw_string(font, Vector2(size.x - 66, 40), str(player.gold), HORIZONTAL_ALIGNMENT_LEFT, 64, 16, Color("#ffd24a"))
	# полученные способности
	var ax := 26.0
	if player.can_double:
		_draw_icon(1, 1, Vector2(ax, 98), 20); ax += 24
	if player.air_dash:
		_draw_icon(2, 1, Vector2(ax, 98), 20); ax += 24
	if player.wall_claw:
		_draw_icon(3, 1, Vector2(ax, 98), 20); ax += 24
	if player.has_mirror_shield:
		_draw_icon(4, 3, Vector2(ax, 98), 20)
	# активное оружие и заклинание
	var wd: Dictionary = WeaponDB.get_weapon(str(player.weapon_id))
	var sd: Dictionary = SpellDB.get_spell(str(player.spell_id))
	var wc: Color = wd["color"]
	var sc: Color = sd["color"]
	draw_string(font, Vector2(54, 132), "%s  [J]" % str(wd["name"]), HORIZONTAL_ALIGNMENT_LEFT, 240, 13, Color(wc.r, wc.g, wc.b))
	var spell_line: String = "%s  [L]" % str(sd["name"])
	if player.known_spells.size() > 1:
		spell_line += "  [Q] смена (%d)" % player.known_spells.size()
	draw_string(font, Vector2(54, 150), spell_line, HORIZONTAL_ALIGNMENT_LEFT, 320, 13, Color(sc.r, sc.g, sc.b))

	if stage_label != "":
		draw_string(font, Vector2(size.x - 380, 72), stage_label, HORIZONTAL_ALIGNMENT_RIGHT, 356, 15, Color("#f0e6d0"))
	if boss and is_instance_valid(boss) and boss.hp > 0:
		var bw := 440.0
		var bx := size.x * 0.5 - bw * 0.5
		var by := size.y - 44.0
		draw_rect(Rect2(bx, by, bw, 18), Color(0.08, 0.02, 0.07, 0.88))
		draw_rect(Rect2(bx + 3, by + 3, (bw - 6) * float(boss.hp) / max(1.0, float(boss.max_hp)), 12), Color("#c83af2"))
		draw_rect(Rect2(bx, by, bw, 18), Color("#caa24a"), false, 2)
		var label: String = boss_name if boss_name != "" else str(boss.kind).to_upper()
		draw_string(font, Vector2(bx, by - 6), label, HORIZONTAL_ALIGNMENT_CENTER, bw, 14, Color("#f0e6d0"))
	# подсказка взаимодействия у пьедестала — над головой по центру низа
	if prompt != "":
		var pw := 760.0
		draw_string(font, Vector2(size.x * 0.5 - pw * 0.5, size.y - 96), prompt,
			HORIZONTAL_ALIGNMENT_CENTER, pw, 16, Color(0.95, 0.95, 0.8, 0.95))
	_draw_message(font)

func _draw_message(font: Font) -> void:
	if message_t <= 0 or message == "":
		return
	var alpha: float = clampf(message_t, 0.0, 1.0)
	var w := 700.0
	draw_string(font, Vector2(size.x * 0.5 - w * 0.5 + 1, 141), message,
		HORIZONTAL_ALIGNMENT_CENTER, w, 18, Color(0, 0, 0, alpha * 0.8))
	draw_string(font, Vector2(size.x * 0.5 - w * 0.5, 140), message,
		HORIZONTAL_ALIGNMENT_CENTER, w, 18, Color(1.0, 0.88, 0.5, alpha))

func _draw_icon(col: int, row: int, pos: Vector2, sz: float, alpha: float = 1.0) -> void:
	if not hud_tex:
		return
	# атлас иконок: 5 колонок × 4 ряда
	var cell := Vector2(hud_tex.get_width() / 5.0, hud_tex.get_height() / 4.0)
	var src := Rect2(Vector2(col, row) * cell + Vector2(2, 2), cell - Vector2(4, 4))
	draw_texture_rect_region(hud_tex, Rect2(pos, Vector2(sz, sz)), src, Color(1, 1, 1, alpha))
