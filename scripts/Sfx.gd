extends Node

# Менеджер звуковых эффектов: пул плееров, статический вызов Sfx.play("имя").
# Если узел не создан (CLI-тесты) — вызовы тихо игнорируются.

const Settings = preload("res://scripts/Settings.gd")

const SOUNDS := {
	"swing":        "res://assets/sfx/swing.wav",
	"cast":         "res://assets/sfx/cast.wav",
	"dash":         "res://assets/sfx/dash.wav",
	"player_hurt":  "res://assets/sfx/player_hurt.wav",
	"enemy_hit":    "res://assets/sfx/enemy_hit.wav",
	"enemy_die":    "res://assets/sfx/enemy_die.wav",
	"enemy_attack": "res://assets/sfx/enemy_attack.wav",
	"pickup":       "res://assets/sfx/pickup.wav",
	"gaze":         "res://assets/sfx/gaze.wav"
}
const POOL_SIZE := 10

static var instance: Node = null

var streams := {}
var pool: Array[AudioStreamPlayer] = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for key in SOUNDS:
		var stream := ResourceLoader.load(str(SOUNDS[key])) as AudioStream
		if stream:
			streams[key] = stream
	for i in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		add_child(p)
		pool.append(p)
	instance = self

func _exit_tree() -> void:
	if instance == self:
		instance = null

static func play(sound: String, volume_db := 0.0, pitch_jitter := 0.07) -> void:
	if instance:
		instance._play(sound, volume_db, pitch_jitter)

func _play(sound: String, volume_db: float, pitch_jitter: float) -> void:
	if not streams.has(sound):
		return
	for p in pool:
		if p.playing:
			continue
		p.stream = streams[sound]
		p.volume_db = volume_db + linear_to_db(clampf(Settings.sfx_volume, 0.001, 1.0))
		p.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
		p.play()
		return
