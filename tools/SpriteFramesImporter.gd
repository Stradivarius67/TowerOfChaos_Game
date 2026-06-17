@tool
extends EditorScript

# Rebuilds SpriteFrames resources from PNG+JSON sidecars produced by
# tools/sprite_pipeline_assets.py. Run from the Godot script editor.

const SPRITES_DIR := "res://assets/sprites"

func _run() -> void:
	var dir := DirAccess.open(SPRITES_DIR)
	if dir == null:
		push_error("SpriteFramesImporter: cannot open %s" % SPRITES_DIR)
		return
	dir.list_dir_begin()
	var file_name := dir.get_next()
	while file_name != "":
		if file_name.ends_with(".json"):
			_import_sidecar(SPRITES_DIR + "/" + file_name)
		file_name = dir.get_next()
	dir.list_dir_end()

func _import_sidecar(meta_path: String) -> void:
	var parsed := JSON.parse_string(FileAccess.get_file_as_string(meta_path))
	if typeof(parsed) != TYPE_DICTIONARY:
		push_warning("SpriteFramesImporter: bad JSON %s" % meta_path)
		return
	var meta: Dictionary = parsed
	var texture_path := meta_path.get_base_dir() + "/" + str(meta["image"])
	var texture := load(texture_path) as Texture2D
	if texture == null:
		push_warning("SpriteFramesImporter: missing texture %s" % texture_path)
		return

	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	var cell_w := int(meta["cell_w"])
	var cell_h := int(meta["cell_h"])
	var animations: Dictionary = meta.get("animations", {})
	for anim_name in animations.keys():
		var anim: Dictionary = animations[anim_name]
		frames.add_animation(anim_name)
		frames.set_animation_speed(anim_name, float(anim.get("fps", 8.0)))
		frames.set_animation_loop(anim_name, bool(anim.get("loop", true)))
		var row := int(anim.get("row", 0))
		for col in range(int(anim.get("from", 0)), int(anim.get("to", 0)) + 1):
			var atlas := AtlasTexture.new()
			atlas.atlas = texture
			atlas.region = Rect2(col * cell_w, row * cell_h, cell_w, cell_h)
			frames.add_frame(anim_name, atlas)

	var out_path := meta_path.trim_suffix(".json") + ".spriteframes.tres"
	var err := ResourceSaver.save(frames, out_path)
	if err == OK:
		print("SpriteFramesImporter: wrote ", out_path)
	else:
		push_warning("SpriteFramesImporter: failed to save %s" % out_path)
