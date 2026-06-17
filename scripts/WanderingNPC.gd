extends Node2D
class_name WanderingNPC

# WanderingNPC (Задача 4) — бродячий NPC (паттерн Корнифера): встречается на
# разных ярусах, реплики меняются по флагу прогресса LoreJournal "stage".
# Рисуется спрайтом торговца с холодным тинтом; дистанцию и [E] ведёт Main.

const SpriteDB = preload("res://scripts/SpriteDB.gd")
const LoreJournal = preload("res://scripts/LoreJournal.gd")

@export var npc_name := "Странник Корвин"
var sprite: Node2D

func _ready() -> void:
	sprite = SpriteDB.make("merchant")
	sprite.modulate = Color(0.74, 0.86, 1.12) # отличается от дворового торговца
	add_child(sprite)

func face_to(x: float) -> void:
	if sprite:
		sprite.flip_h = x < global_position.x

# Реплики (страницы-словари {speaker,text} для MenuLayer.show_dialog) по стадии похода.
func lines() -> Array:
	var stage := int(LoreJournal.get_flag("stage", 0))
	var text: String
	if stage <= 2:
		text = "Ты лишь у подножия, легионер. Башня смеётся над новичками — но время теперь на её стороне."
	elif stage <= 6:
		text = "Выше — Сады и Лес Горгоны. Не смотри ей в глаза без зеркала Персея. Каждый ярус помнит своих мертвецов."
	else:
		text = "Так высоко доходят немногие. На вершине ждёт Гекс — тот, кто сломал время. Ступай, Максимус."
	return [{ "speaker": npc_name, "text": text }]
