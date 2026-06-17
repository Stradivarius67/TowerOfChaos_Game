extends RefCounted

static func load_image_texture(path: String) -> Texture2D:
	var imported := ResourceLoader.load(path, "Texture2D") as Texture2D
	if imported:
		return imported
	var image := Image.new()
	var error := image.load(path)
	if error != OK:
		push_warning("Could not load image texture: %s" % path)
		return null
	return ImageTexture.create_from_image(image)
