extends Sprite2D

# Единый аниматор спрайтшитов.
# Чинит типовые артефакты:
#  - кадры режутся по точной сетке с отступом от краёв (нет подтекания соседей);
#  - анимация перезапускается при смене состояния (нет «дёрганья» с середины цикла);
#  - постоянная мировая высота спрайта (размер не скачет между состояниями);
#  - якорь по низу: ноги персонажа всегда в origin узла-родителя.

var cols := 1
var rows := 1
var inset := 2.0
var target_h := 96.0
var anims: Dictionary = {} # имя -> {row:int, frames:Array[int], fps:float, loop:bool}
var anchor := Vector2.ZERO
var current := ""
var anim_time := 0.0
var _applied_col := -1 # кэш последней показанной ячейки — пропускаем лишний пересчёт кадра
var _applied_row := -1
var bottom_anchor := true
var play_dur := 0.0 # >0 — растянуть все кадры ровно на эту длительность (боевые действия)

func setup(tex: Texture2D, sheet_cols: int, sheet_rows: int, animations: Dictionary, height: float, sheet_anchor := Vector2.ZERO) -> void:
	texture = tex
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	cols = maxi(1, sheet_cols)
	rows = maxi(1, sheet_rows)
	anims = animations
	target_h = height
	anchor = sheet_anchor
	region_enabled = true
	centered = true
	if not anims.is_empty():
		play(anims.keys()[0], true)

func play(anim_name: String, restart: bool = false, dur: float = 0.0) -> void:
	if anim_name == current and not restart:
		play_dur = dur # длительность могла измениться (например, у другого оружия)
		return
	current = anim_name
	anim_time = 0.0
	play_dur = dur
	_applied_col = -1 # смена состояния — форсируем применение нового кадра
	_applied_row = -1
	_apply()

func is_finished() -> bool:
	var a: Dictionary = anims.get(current, {})
	if a.is_empty() or bool(a.get("loop", true)):
		return false
	return anim_time * float(a.get("fps", 8)) >= a["frames"].size()

func _process(delta: float) -> void:
	anim_time += delta
	_apply()

func _cell_rect(col: int, row: int) -> Rect2:
	var cw := float(texture.get_width()) / float(cols)
	var ch := float(texture.get_height()) / float(rows)
	return Rect2(
		roundf(col * cw) + inset, roundf(row * ch) + inset,
		floorf(cw) - inset * 2.0, floorf(ch) - inset * 2.0)

func _apply() -> void:
	if not texture or current == "" or not anims.has(current):
		return
	var a: Dictionary = anims[current]
	var frames: Array = a["frames"]
	var idx: int
	if play_dur > 0.0:
		# растянуть все кадры ровно на длительность действия — без обрыва и зависания
		var prog := clampf(anim_time / play_dur, 0.0, 1.0)
		idx = mini(int(prog * frames.size()), frames.size() - 1)
	else:
		var fps := float(a.get("fps", 8))
		var step := int(anim_time * fps)
		idx = step % frames.size() if bool(a.get("loop", true)) else mini(step, frames.size() - 1)
	# кадр не сменился — регион/масштаб/якорь уже верны; пропускаем пересчёт и
	# лишнюю перезапись region_rect (она зря дёргает перерисовку каждый кадр)
	var col := int(frames[idx])
	var row := int(a["row"])
	if col == _applied_col and row == _applied_row:
		return
	_applied_col = col
	_applied_row = row
	var rect := _cell_rect(col, row)
	region_rect = rect
	var s := target_h / rect.size.y
	scale = Vector2(s, s)
	if bottom_anchor:
		var ax := anchor.x if anchor.x > 0.0 else inset + rect.size.x * 0.5
		var ay := anchor.y if anchor.y > 0.0 else inset + rect.size.y
		var anchor_in_region := Vector2(ax - inset, ay - inset)
		offset = rect.size * 0.5 - anchor_in_region
		position = Vector2.ZERO
