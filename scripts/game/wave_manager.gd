extends Node

signal spawn_enemy_requested(enemy_id: String, path_idx: int)
signal wave_started(wave_index: int, total_waves: int)
signal all_waves_finished()

const INTER_WAVE_TIME: float = 11.0

var waves: Array = []
var current_wave: int = 0 # 0 = before first wave, 1..N = active/completed wave number
var state: String = "ready" # "ready" (waits for player!), "spawning", "waiting_clear", "between", "done"
var countdown: float = 0.0

var _spawn_queue: Array = [] # [{time, enemy, path}]
var _wave_elapsed: float = 0.0


func setup(level_waves: Array) -> void:
	waves = level_waves.duplicate(true)
	current_wave = 0
	state = "ready"
	countdown = 0.0
	_spawn_queue.clear()
	_wave_elapsed = 0.0


func get_total_waves() -> int:
	return waves.size()


func can_call_early() -> bool:
	return (state == "ready" or state == "between") and current_wave < waves.size()


func get_early_call_bonus() -> int:
	if state == "ready":
		return 0
	if state == "between":
		return maxi(5, int(round(countdown * 1.8)))
	return 0


func call_next_wave_early() -> int:
	if not can_call_early():
		return 0
	var bonus := get_early_call_bonus()
	_start_next_wave()
	return bonus


func get_countdown_ratio() -> float:
	if state == "between":
		return clampf(countdown / INTER_WAVE_TIME, 0.0, 1.0)
	return 0.0


func get_next_wave_active_paths() -> Array:
	var next_idx := current_wave
	if next_idx >= waves.size():
		return []
	var seen: Dictionary = {}
	var out: Array = []
	for grp_val in waves[next_idx]:
		var grp: Dictionary = grp_val
		var p_idx: int = int(grp.get("path", 0))
		if not seen.has(p_idx):
			seen[p_idx] = true
			out.append(p_idx)
	return out


func get_next_wave_preview() -> Array:
	var next_idx := current_wave
	if next_idx >= waves.size():
		return []
	var counts: Dictionary = {}
	var order: Array = []
	for grp_val in waves[next_idx]:
		var grp: Dictionary = grp_val
		var e_id: String = str(grp["enemy"])
		if not counts.has(e_id):
			counts[e_id] = 0
			order.append(e_id)
		counts[e_id] += int(grp["count"])
	var result: Array = []
	for e_id_val in order:
		var e_id: String = str(e_id_val)
		var cfg: Dictionary = GameData.ENEMIES.get(e_id, {})
		result.append({
			"enemy_id": e_id,
			"name": str(cfg.get("name", e_id)),
			"count": int(counts[e_id]),
		})
	return result


func step(sim_delta: float, active_enemies_count: int) -> void:
	match state:
		"ready":
			# Wait calmly for player to press Start / click Spawn Badge / press [N]
			pass
		"between":
			countdown -= sim_delta
			if countdown <= 0.0:
				_start_next_wave()
		"spawning":
			_wave_elapsed += sim_delta
			while not _spawn_queue.is_empty() and float(_spawn_queue[0]["time"]) <= _wave_elapsed:
				var item: Dictionary = _spawn_queue.pop_front()
				spawn_enemy_requested.emit(str(item["enemy"]), int(item["path"]))
			if _spawn_queue.is_empty():
				state = "waiting_clear"
		"waiting_clear":
			if active_enemies_count == 0:
				if current_wave >= waves.size():
					state = "done"
					all_waves_finished.emit()
				else:
					state = "between"
					countdown = INTER_WAVE_TIME


func _start_next_wave() -> void:
	if current_wave >= waves.size():
		state = "done"
		all_waves_finished.emit()
		return

	var wave_groups: Array = waves[current_wave]
	current_wave += 1
	_wave_elapsed = 0.0
	_spawn_queue.clear()

	for grp_val in wave_groups:
		var grp: Dictionary = grp_val
		var e_id: String = str(grp["enemy"])
		var cnt: int = int(grp["count"])
		var iv: float = maxf(0.28, float(grp["interval"]) * 0.85)
		var p_idx: int = int(grp.get("path", 0))
		var delay: float = float(grp.get("delay", 0.0)) * 0.85
		for i in range(cnt):
			_spawn_queue.append({
				"time": delay + float(i) * iv,
				"enemy": e_id,
				"path": p_idx,
			})

	_spawn_queue.sort_custom(func(a, b): return float(a["time"]) < float(b["time"]))
	state = "spawning"
	AudioManager.play_sfx("wave_start", 0.78, 0.02)
	wave_started.emit(current_wave, waves.size())
