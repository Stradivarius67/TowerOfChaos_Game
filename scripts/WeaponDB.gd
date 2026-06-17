extends RefCounted

# Оружие ближнего боя — пресеты в духе Dead Cells.
# Базовый урон меча в игре — 18; у оружия свой множитель, длительность взмаха,
# дальность и высота дуги слэша. Игрок берёт оружие на пьедесталах в комнатах.

const WEAPONS := {
	"gladius": {
		"name": "Гладиус", "dmg": 18, "dur": 0.28, "reach": 70.0, "height": 58.0,
		"knockback": 200.0, "color": Color(1.0, 0.92, 0.7),
		"desc": "сбалансированный римский меч"
	},
	"spear": {
		"name": "Пилум-копьё", "dmg": 15, "dur": 0.34, "reach": 150.0, "height": 40.0,
		"knockback": 150.0, "color": Color(0.85, 0.95, 1.0),
		"desc": "самый длинный выпад — бьёт врага, не подпуская к себе"
	},
	"greatsword": {
		"name": "Спата-двуручник", "dmg": 38, "dur": 0.5, "reach": 86.0, "height": 78.0,
		"knockback": 360.0, "color": Color(1.0, 0.8, 0.5),
		"desc": "медленный, мощный, широкий замах"
	},
	"daggers": {
		"name": "Парные кинжалы", "dmg": 10, "dur": 0.12, "reach": 54.0, "height": 50.0,
		"knockback": 120.0, "color": Color(0.8, 1.0, 0.85),
		"desc": "молниеносная серия ударов вплотную"
	}
}

const ORDER := ["gladius", "spear", "greatsword", "daggers"]

static func get_weapon(id: String) -> Dictionary:
	return WEAPONS.get(id, WEAPONS["gladius"])
