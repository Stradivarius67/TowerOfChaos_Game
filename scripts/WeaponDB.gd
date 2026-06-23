extends RefCounted

# Оружие ближнего боя — пресеты в духе Dead Cells.
# Базовый урон меча в игре — 18; у оружия свой множитель, длительность взмаха,
# дальность и высота дуги слэша. Игрок берёт оружие на пьедесталах в комнатах.

const WEAPONS := {
	"gladius": {
		"name": "Гладиус", "dmg": 18, "dur": 0.28, "reach": 70.0, "height": 58.0,
		"knockback": 200.0, "color": Color(1.0, 0.92, 0.7),
		"style": "combo", "combo_window": 0.6, "finisher_dmg": 1.55, "finisher_reach": 1.35, "finisher_kb": 1.8,
		"desc": "серия из 3 ударов; третий — мощное добивание"
	},
	"spear": {
		"name": "Пилум-копьё", "dmg": 15, "dur": 0.34, "reach": 150.0, "height": 40.0,
		"knockback": 150.0, "color": Color(0.85, 0.95, 1.0),
		"style": "thrust", "lunge": 250.0,
		"desc": "выпад с рывком вперёд — нанизывает врагов в линию"
	},
	"greatsword": {
		"name": "Спата-двуручник", "dmg": 38, "dur": 0.5, "reach": 86.0, "height": 78.0,
		"knockback": 360.0, "color": Color(1.0, 0.8, 0.5),
		"style": "charge", "charge_time": 0.7, "charge_dmg": 2.2, "charge_kb": 1.9, "charge_reach": 1.3,
		"desc": "зажми [J] — заряд; отпусти — разрубающий удар"
	},
	"daggers": {
		"name": "Парные кинжалы", "dmg": 6, "dur": 0.12, "reach": 54.0, "height": 50.0,
		"knockback": 120.0, "color": Color(0.8, 1.0, 0.85),
		"style": "flurry", "backstab": 1.6,
		"desc": "шквал из 2 ударов; со спины — бэкстаб +60%"
	}
}

const ORDER := ["gladius", "spear", "greatsword", "daggers"]

static func get_weapon(id: String) -> Dictionary:
	return WEAPONS.get(id, WEAPONS["gladius"])
