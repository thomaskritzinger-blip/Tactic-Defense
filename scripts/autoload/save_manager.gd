extends Node

const SAVE_PATH: String = "user://tactic_defense_save.json"

var data: Dictionary = {}


func _ready() -> void:
	load_save()


func _default_research() -> Dictionary:
	# Mirrors the exact original Hangar grid:
	# MG starts with Tier 1 & 2 bought; Cannon starts with Tier 1 bought;
	# Sniper (M3), Slow (M4), Radar (M6) auto-unlock Tier 1 when their mission is reached!
	return {
		"mg": {
			"tiers": [true, true, false],
			"damage": [false, false, false],
			"range": [false, false, false],
			"fire_rate": [false, false, false],
		},
		"cannon": {
			"tiers": [true, false, false],
			"damage": [false, false, false],
			"range": [false, false, false],
			"fire_rate": [false, false, false],
		},
		"sniper": {
			"tiers": [false, false, false],
			"damage": [false, false, false],
			"range": [false, false, false],
			"fire_rate": [false, false, false],
		},
		"slow": {
			"tiers": [false, false, false],
			"damage": [false, false, false],
			"range": [false, false, false],
			"fire_rate": [false, false, false],
		},
		"radar": {
			"tiers": [false, false, false],
			"damage": [false, false, false],
			"range": [false, false, false],
			"fire_rate": [false, false, false],
		},
		"abilities": {
			"mine": 0,
			"teleport": 0,
			"airstrike": 0,
		},
	}


func _default_data() -> Dictionary:
	return {
		"unlocked_level": 1,
		"stars": {},          # "level_id" -> {"recruit": 0, "tactician": 0, "hardcore": 0}
		"claimed_payout": {}, # "level_id_diff" -> max $ already awarded from best star run
		"research_dollars": 0,
		"research": _default_research(),
		"tutorial_done": false,
		"seen_intros": {},
		"sfx_volume": 0.80,
		"muted": false,
		"language": "de",
		"last_difficulty": "tactician",
		"total_kills": 0,
		"total_obstacles_cleared": 0,
	}


func load_save() -> void:
	data = _default_data()
	if not FileAccess.file_exists(SAVE_PATH):
		_sync_mission_auto_unlocks()
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		_sync_mission_auto_unlocks()
		return
	var text := file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) == TYPE_DICTIONARY:
		var parsed_dict: Dictionary = parsed
		for key in parsed_dict.keys():
			data[key] = parsed_dict[key]
	_ensure_research_schema()
	_sync_mission_auto_unlocks()
	GameData.selected_difficulty = str(data.get("last_difficulty", "tactician"))
	Loc.lang = get_language()


func _ensure_research_schema() -> void:
	var def_res := _default_research()
	if not data.has("research") or typeof(data["research"]) != TYPE_DICTIONARY:
		data["research"] = def_res
		return
	var res: Dictionary = data["research"]
	for k in def_res.keys():
		if not res.has(k) or typeof(res[k]) != TYPE_DICTIONARY:
			res[k] = def_res[k]
		elif k != "abilities":
			var t_dict: Dictionary = res[k]
			var d_dict: Dictionary = def_res[k]
			for sub in d_dict.keys():
				if not t_dict.has(sub) or typeof(t_dict[sub]) != TYPE_ARRAY:
					t_dict[sub] = d_dict[sub]
		else:
			var ab_dict: Dictionary = res["abilities"]
			for ab_k in ["mine", "teleport", "airstrike"]:
				if not ab_dict.has(ab_k):
					ab_dict[ab_k] = 0


func _sync_mission_auto_unlocks() -> void:
	var unlocked := get_unlocked_level()
	var res: Dictionary = data["research"]
	for t_id in GameData.TOWER_ORDER:
		var req := int(GameData.TOWER_UNLOCK_MISSION.get(t_id, 1))
		if unlocked >= req:
			var t_res: Dictionary = res[t_id]
			var tiers: Array = t_res["tiers"]
			tiers[0] = true
			if t_id == "mg":
				tiers[1] = true


func save_to_disk() -> void:
	data["last_difficulty"] = GameData.selected_difficulty
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(data, "\t"))
	file.close()


func get_unlocked_level() -> int:
	return clampi(int(data.get("unlocked_level", 1)), 1, 15)


func is_level_unlocked(level_id: int) -> bool:
	return level_id <= get_unlocked_level()


func get_research_dollars() -> int:
	return maxi(0, int(data.get("research_dollars", 0)))


func get_max_unlocked_tower_tier(tower_id: String, mission_id: int = -1) -> int:
	var use_mission := mission_id if mission_id > 0 else get_unlocked_level()
	var req := int(GameData.TOWER_UNLOCK_MISSION.get(tower_id, 1))
	if use_mission < req and get_unlocked_level() < req:
		return 0
	var res: Dictionary = data["research"]
	if not res.has(tower_id):
		return 0
	var t_res: Dictionary = res[tower_id]
	var tiers: Array = t_res["tiers"]
	var max_t := 0
	for i in range(tiers.size()):
		if bool(tiers[i]):
			max_t = i + 1
	return max_t


func is_tier_bought(tower_id: String, tier_idx: int) -> bool:
	var res: Dictionary = data["research"]
	if not res.has(tower_id):
		return false
	var t_dict: Dictionary = res[tower_id]
	var tiers: Array = t_dict["tiers"]
	if tier_idx < 0 or tier_idx >= tiers.size():
		return false
	return bool(tiers[tier_idx])


func is_stat_bought(tower_id: String, stat_key: String, tier_idx: int) -> bool:
	var res: Dictionary = data["research"]
	if not res.has(tower_id):
		return false
	var t_res: Dictionary = res[tower_id]
	if not t_res.has(stat_key):
		return false
	var arr: Array = t_res[stat_key]
	if tier_idx < 0 or tier_idx >= arr.size():
		return false
	return bool(arr[tier_idx])


func get_tower_stat_bonus(tower_id: String, stat_key: String) -> float:
	var total := 0.0
	var bonuses: Array = GameData.HANGAR_STAT_BONUSES.get(stat_key, [0.10, 0.14, 0.18])
	for i in range(3):
		if is_stat_bought(tower_id, stat_key, i):
			total += float(bonuses[i])
	return total


func can_buy_tier(tower_id: String, tier_idx: int) -> bool:
	if tier_idx < 0 or tier_idx > 2:
		return false
	if is_tier_bought(tower_id, tier_idx):
		return false
	var req_mission := int(GameData.TOWER_UNLOCK_MISSION.get(tower_id, 1))
	if get_unlocked_level() < req_mission:
		return false
	if tier_idx > 0 and not is_tier_bought(tower_id, tier_idx - 1):
		return false
	var costs: Array = GameData.TOWERS[tower_id]["hangar_tier_costs"]
	return get_research_dollars() >= int(costs[tier_idx])


func buy_tier(tower_id: String, tier_idx: int) -> bool:
	if not can_buy_tier(tower_id, tier_idx):
		return false
	var costs: Array = GameData.TOWERS[tower_id]["hangar_tier_costs"]
	var cost: int = int(costs[tier_idx])
	data["research_dollars"] = get_research_dollars() - cost
	var res: Dictionary = data["research"]
	var t_res: Dictionary = res[tower_id]
	var tiers: Array = t_res["tiers"]
	tiers[tier_idx] = true
	save_to_disk()
	return true


func can_buy_stat(tower_id: String, stat_key: String, tier_idx: int) -> bool:
	if tier_idx < 0 or tier_idx > 2:
		return false
	if is_stat_bought(tower_id, stat_key, tier_idx):
		return false
	if not is_tier_bought(tower_id, tier_idx):
		return false
	# Column flow from original Hangar: Tier -> Damage -> Range -> Fire Rate
	if stat_key == "range" and not is_stat_bought(tower_id, "damage", tier_idx):
		return false
	if stat_key == "fire_rate" and not is_stat_bought(tower_id, "range", tier_idx):
		return false
	var stat_costs: Dictionary = GameData.TOWERS[tower_id]["hangar_stat_costs"]
	var costs: Array = stat_costs[stat_key]
	return get_research_dollars() >= int(costs[tier_idx])


func buy_stat(tower_id: String, stat_key: String, tier_idx: int) -> bool:
	if not can_buy_stat(tower_id, stat_key, tier_idx):
		return false
	var stat_costs: Dictionary = GameData.TOWERS[tower_id]["hangar_stat_costs"]
	var costs: Array = stat_costs[stat_key]
	var cost: int = int(costs[tier_idx])
	data["research_dollars"] = get_research_dollars() - cost
	var res: Dictionary = data["research"]
	var t_res: Dictionary = res[tower_id]
	var arr: Array = t_res[stat_key]
	arr[tier_idx] = true
	save_to_disk()
	return true


func get_ability_research_level(ab_id: String) -> int:
	var res: Dictionary = data["research"]
	var ab_dict: Dictionary = res.get("abilities", {})
	return clampi(int(ab_dict.get(ab_id, 0)), 0, 3)


func can_buy_ability_level(ab_id: String, target_lvl: int) -> bool:
	var req := int(GameData.ABILITY_UNLOCK_MISSION.get(ab_id, 1))
	if get_unlocked_level() < req:
		return false
	var cur := get_ability_research_level(ab_id)
	if target_lvl != cur + 1 or target_lvl > 3:
		return false
	var costs: Array = GameData.ABILITY_HANGAR_COSTS[ab_id]
	return get_research_dollars() >= int(costs[target_lvl - 1])


func buy_ability_level(ab_id: String, target_lvl: int) -> bool:
	if not can_buy_ability_level(ab_id, target_lvl):
		return false
	var costs: Array = GameData.ABILITY_HANGAR_COSTS[ab_id]
	var cost: int = int(costs[target_lvl - 1])
	data["research_dollars"] = get_research_dollars() - cost
	var res: Dictionary = data["research"]
	var ab_dict: Dictionary = res["abilities"]
	ab_dict[ab_id] = target_lvl
	save_to_disk()
	return true


func is_tutorial_done() -> bool:
	return bool(data.get("tutorial_done", false))


func mark_tutorial_done() -> void:
	data["tutorial_done"] = true
	save_to_disk()


func has_seen_intro(mission_id: int) -> bool:
	var seen: Dictionary = data.get("seen_intros", {})
	return bool(seen.get(str(mission_id), false))


func mark_intro_seen(mission_id: int) -> void:
	if not data.has("seen_intros") or typeof(data["seen_intros"]) != TYPE_DICTIONARY:
		data["seen_intros"] = {}
	var seen: Dictionary = data["seen_intros"]
	seen[str(mission_id)] = true
	save_to_disk()


func get_stars(level_id: int, difficulty: String) -> int:
	var stars_dict: Dictionary = data.get("stars", {})
	var lvl_key := str(level_id)
	if not stars_dict.has(lvl_key):
		return 0
	var diff_val: Variant = stars_dict[lvl_key]
	if diff_val is Dictionary:
		var diff_dict: Dictionary = diff_val
		if diff_dict.has(difficulty):
			return clampi(int(diff_dict[difficulty]), 0, 3)
	return 0


func get_best_stars_any_difficulty(level_id: int) -> int:
	var best := 0
	for diff in GameData.DIFFICULTY_ORDER:
		best = maxi(best, get_stars(level_id, diff))
	return best


func get_total_stars(difficulty: String = "") -> int:
	var total := 0
	for lvl in range(1, 16):
		if difficulty == "":
			total += get_best_stars_any_difficulty(lvl)
		else:
			total += get_stars(lvl, difficulty)
	return total


func compute_mission_max_payout(level_id: int, difficulty: String) -> int:
	var diff_cfg: Dictionary = GameData.get_difficulty_config(difficulty)
	var base: float = 95.0 + float(level_id) * 28.0
	return int(round(base * float(diff_cfg.get("research_mult", 1.0))))


func record_victory(level_id: int, difficulty: String, stars_earned: int, kills: int, obstacles_cleared: int) -> int:
	# Returns Hangar research dollars ($) earned on this run!
	if not data.has("stars") or typeof(data["stars"]) != TYPE_DICTIONARY:
		data["stars"] = {}
	var stars_dict: Dictionary = data["stars"]
	var lvl_key := str(level_id)
	if not stars_dict.has(lvl_key) or typeof(stars_dict[lvl_key]) != TYPE_DICTIONARY:
		stars_dict[lvl_key] = {}
	var lvl_star_dict: Dictionary = stars_dict[lvl_key]
	var current_stars := int(lvl_star_dict.get(difficulty, 0))
	lvl_star_dict[difficulty] = maxi(current_stars, clampi(stars_earned, 1, 3))

	# Hangar $ payout: 1★ = 50%, 2★ = 80%, 3★ = 100% of mission max payout
	# Improving stars pays the full difference; replaying an already-3★ mission pays a 20% drill bonus!
	if not data.has("claimed_payout") or typeof(data["claimed_payout"]) != TYPE_DICTIONARY:
		data["claimed_payout"] = {}
	var claimed_dict: Dictionary = data["claimed_payout"]
	var claim_key: String = "%d_%s" % [level_id, difficulty]
	var prev_claimed: int = int(claimed_dict.get(claim_key, 0))

	var max_pay := compute_mission_max_payout(level_id, difficulty)
	var star_frac := 0.50 if stars_earned == 1 else (0.80 if stars_earned == 2 else 1.00)
	var target_pay := int(round(float(max_pay) * star_frac))
	var earned := 0
	if target_pay > prev_claimed:
		earned = target_pay - prev_claimed
		claimed_dict[claim_key] = target_pay
	else:
		earned = maxi(15, int(round(float(target_pay) * 0.22)))

	data["research_dollars"] = get_research_dollars() + earned

	var cur_unlocked := get_unlocked_level()
	if level_id >= cur_unlocked and level_id < 15:
		data["unlocked_level"] = level_id + 1
	_sync_mission_auto_unlocks()

	data["total_kills"] = int(data.get("total_kills", 0)) + kills
	data["total_obstacles_cleared"] = int(data.get("total_obstacles_cleared", 0)) + obstacles_cleared
	save_to_disk()
	return earned


func set_volume(vol: float) -> void:
	data["sfx_volume"] = clampf(vol, 0.0, 1.0)
	save_to_disk()


func get_volume() -> float:
	return clampf(float(data.get("sfx_volume", 0.80)), 0.0, 1.0)


func set_muted(muted: bool) -> void:
	data["muted"] = muted
	save_to_disk()


func is_muted() -> bool:
	return bool(data.get("muted", false))


func set_language(new_lang: String) -> void:
	data["language"] = "en" if new_lang == "en" else "de"
	save_to_disk()


func get_language() -> String:
	var v: String = str(data.get("language", "de"))
	return "en" if v == "en" else "de"


func reset_progress() -> void:
	var vol := get_volume()
	var muted := is_muted()
	var saved_lang := get_language()
	data = _default_data()
	data["sfx_volume"] = vol
	data["muted"] = muted
	data["language"] = saved_lang
	_sync_mission_auto_unlocks()
	save_to_disk()
