extends SceneTree

# Снимок произвольной сцены для визуальной проверки (без --headless):
#   SCENE=res://test/AbilityGymTest.tscn [DELAY=0.6] Godot --path . --script res://test/SceneShot.gd
# Сохраняет кадр в корень репозитория (../shot_scene.png).

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var path := OS.get_environment("SCENE")
	if path == "":
		path = "res://scenes/Main.tscn"
	var delay := 0.6
	if OS.get_environment("DELAY") != "":
		delay = float(OS.get_environment("DELAY"))
	var node: Node = load(path).instantiate()
	root.add_child(node)
	await create_timer(delay).timeout
	var img: Image = root.get_viewport().get_texture().get_image()
	var out := ProjectSettings.globalize_path("res://") + "../shot_scene.png"
	img.save_png(out)
	print("SHOT_SAVED ", out)
	quit()
