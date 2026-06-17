extends RefCounted

# Заклинания героя. behavior:
#  "bolt"  — прямой пронзающий снаряд (Молния Минервы);
#  "blast" — летит и взрывается по площади при попадании (Огонь Вулкана);
#  "frost" — медленный снаряд, замедляет врага (Лёд Борея);
#  "arc"   — быстрый слабый залп, малая стоимость (Искра Юпитера).

const SPELLS := {
	"bolt": {
		"name": "Молния Минервы", "behavior": "bolt", "cost": 35.0,
		"damage": 30, "speed": 760.0, "pierce": 1, "radius": 0.0, "life": 1.4,
		"color": Color(0.55, 0.75, 1.0), "slow": 0.0,
		"desc": "пронзает врага насквозь"
	},
	"fireball": {
		"name": "Огонь Вулкана", "behavior": "blast", "cost": 48.0,
		"damage": 26, "speed": 520.0, "pierce": 0, "radius": 78.0, "life": 2.0,
		"color": Color(1.0, 0.55, 0.25), "slow": 0.0,
		"desc": "взрыв по площади при ударе"
	},
	"frost": {
		"name": "Лёд Борея", "behavior": "frost", "cost": 32.0,
		"damage": 18, "speed": 470.0, "pierce": 1, "radius": 0.0, "life": 1.8,
		"color": Color(0.6, 0.9, 1.0), "slow": 2.2,
		"desc": "замедляет поражённого врага"
	},
	"arc": {
		"name": "Искра Юпитера", "behavior": "arc", "cost": 18.0,
		"damage": 14, "speed": 920.0, "pierce": 0, "radius": 0.0, "life": 0.9,
		"color": Color(1.0, 0.95, 0.5), "slow": 0.0,
		"desc": "дешёвый быстрый залп"
	}
}

const ORDER := ["bolt", "fireball", "frost", "arc"]

static func get_spell(id: String) -> Dictionary:
	return SPELLS.get(id, SPELLS["bolt"])
