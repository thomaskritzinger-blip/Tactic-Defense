extends Node

const POOL_SIZE: int = 16

const SOUND_FILES: Dictionary = {
	"mg_shot": "res://assets/audio/mg_shot.wav",
	"cannon_shot": "res://assets/audio/cannon_shot.wav",
	"sniper_shot": "res://assets/audio/sniper_shot.wav",
	"slow_pulse": "res://assets/audio/slow_pulse.wav",
	"explosion_small": "res://assets/audio/explosion_small.wav",
	"explosion_big": "res://assets/audio/explosion_big.wav",
	"obstacle_destroy": "res://assets/audio/obstacle_destroy.wav",
	"mine_place": "res://assets/audio/mine_place.wav",
	"teleport": "res://assets/audio/teleport.wav",
	"airstrike_whistle": "res://assets/audio/airstrike_whistle.wav",
	"build": "res://assets/audio/build.wav",
	"upgrade": "res://assets/audio/upgrade.wav",
	"sell": "res://assets/audio/sell.wav",
	"bunker_hit": "res://assets/audio/bunker_hit.wav",
	"wave_start": "res://assets/audio/wave_start.wav",
	"victory": "res://assets/audio/victory.wav",
	"defeat": "res://assets/audio/defeat.wav",
	"ui_click": "res://assets/audio/ui_click.wav",
}

const MIN_INTERVAL_MS: Dictionary = {
	"mg_shot": 55,
	"cannon_shot": 90,
	"sniper_shot": 90,
	"slow_pulse": 180,
	"explosion_small": 65,
	"explosion_big": 90,
}

var _streams: Dictionary = {}
var _players: Array = []
var _next_player: int = 0
var _last_played_ms: Dictionary = {}

var volume: float = 0.80
var muted: bool = false


func _ready() -> void:
	volume = SaveManager.get_volume()
	muted = SaveManager.is_muted()

	for key in SOUND_FILES.keys():
		var path: String = SOUND_FILES[key]
		if ResourceLoader.exists(path):
			var stream: Resource = load(path)
			if stream is AudioStream:
				_streams[key] = stream

	for i in range(POOL_SIZE):
		var player := AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)


func set_volume(new_vol: float) -> void:
	volume = clampf(new_vol, 0.0, 1.0)
	SaveManager.set_volume(volume)


func set_muted(new_muted: bool) -> void:
	muted = new_muted
	SaveManager.set_muted(muted)


func toggle_mute() -> bool:
	set_muted(not muted)
	return muted


func play_sfx(sound_name: String, volume_scale: float = 1.0, pitch_jitter: float = 0.06) -> void:
	if muted or volume <= 0.001:
		return
	if not _streams.has(sound_name):
		return

	var now_ms := Time.get_ticks_msec()
	if MIN_INTERVAL_MS.has(sound_name):
		var last := int(_last_played_ms.get(sound_name, 0))
		if now_ms - last < int(MIN_INTERVAL_MS[sound_name]):
			return
	_last_played_ms[sound_name] = now_ms

	var player: AudioStreamPlayer = _players[_next_player]
	_next_player = (_next_player + 1) % POOL_SIZE
	var stream: AudioStream = _streams[sound_name]
	player.stream = stream
	var linear := clampf(volume * volume_scale, 0.0001, 1.0)
	player.volume_db = linear_to_db(linear)
	if pitch_jitter > 0.0:
		player.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	elif pitch_jitter < 0.0:
		player.pitch_scale = clampf(1.0 + pitch_jitter, 0.5, 1.8)
	else:
		player.pitch_scale = 1.0
	player.play()
