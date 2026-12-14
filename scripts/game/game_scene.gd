extends Node2D

const BattlefieldScript = preload("res://scripts/game/battlefield.gd")
const OverlayScript = preload("res://scripts/game/battlefield_overlay.gd")
const RadialMenuScript = preload("res://scripts/game/radial_menu.gd")
const EffectsScript = preload("res://scripts/game/effects_layer.gd")
const ObstacleScript = preload("res://scripts/game/obstacle.gd")
const TowerScript = preload("res://scripts/game/tower.gd")
const EnemyScript = preload("res://scripts/game/enemy.gd")
const ProjectileScript = preload("res://scripts/game/projectile.gd")
const MineScript = preload("res://scripts/game/mine_entity.gd")
const WaveManagerScript = preload("res://scripts/game/wave_manager.gd")
const HudScript = preload("res://scripts/ui/game_hud.gd")
const TutorialScript = preload("res://scripts/ui/tutorial_overlay.gd")

const FIELD_ORIGIN := Vector2(0.0, 56.0)
const FIELD_RECT := Rect2(0.0, 56.0, 1024.0, 640.0)
const SPEED_OPTIONS: Array = [1.0, 2.0, 3.0]

# Scene containers
var _field_root: Node2D
var _battlefield: BattlefieldScript
var _obstacles_node: Node2D
var _mines_node: Node2D
var _towers_node: Node2D
var _enemies_node: Node2D
var _projectiles_node: Node2D
var _effects: EffectsScript
var _overlay: OverlayScript
var _radial_menu: RadialMenuScript
var _wave_manager: WaveManagerScript
var _hud: HudScript
var _tutorial: TutorialScript

# Mission runtime state
var _level: Dictionary = {}
var _diff_cfg: Dictionary = {}
var _world_paths: Array = []
var _road_tiles: Dictionary = {}
var _towers_by_grid: Dictionary = {}
var _obstacles_by_grid: Dictionary = {}
var _mines: Array = []
var _enemies: Array = []
var _projectiles: Array = []

var _gold: int = 160
var _bunker_hp: int = 20
var _bunker_max_hp: int = 20
var _kills: int = 0
var _obstacles_cleared: int = 0
var _game_over: bool = false
var _paused: bool = false
var _speed_index: int = 0

# Interaction state
var _build_tower_id: String = ""
var _active_ability_id: String = ""
var _selected_tower: TowerScript = null
var _selected_obstacle: ObstacleScript = null
var _targeted_obstacle: ObstacleScript = null
var _ability_cooldowns: Dictionary = {"mine": 0.0, "teleport": 0.0, "airstrike": 0.0}

# Screen shake
var _shake_time: float = 0.0
var _shake_intensity: float = 0.0
var _hud_sync_timer: float = 0.0


func _ready() -> void:
	_build_scene_tree()
	_start_level(GameData.selected_level_id, GameData.selected_difficulty)


func _build_scene_tree() -> void:
	_field_root = Node2D.new()
	_field_root.position = FIELD_ORIGIN
	add_child(_field_root)

	_battlefield = BattlefieldScript.new()
	_field_root.add_child(_battlefield)

	_obstacles_node = Node2D.new()
	_field_root.add_child(_obstacles_node)

	_mines_node = Node2D.new()
	_field_root.add_child(_mines_node)

	_towers_node = Node2D.new()
	_field_root.add_child(_towers_node)

	_enemies_node = Node2D.new()
	_field_root.add_child(_enemies_node)

	_projectiles_node = Node2D.new()
	_field_root.add_child(_projectiles_node)

	_effects = EffectsScript.new()
	_effects.camera_shake_requested.connect(_on_camera_shake)
	_field_root.add_child(_effects)

	_overlay = OverlayScript.new()
	_overlay.battlefield = _battlefield
	_field_root.add_child(_overlay)

	_radial_menu = RadialMenuScript.new()
	_radial_menu.build_chosen.connect(_on_radial_build_chosen)
	_radial_menu.upgrade_chosen.connect(_on_radial_upgrade_chosen)
	_radial_menu.sell_chosen.connect(_on_radial_sell_chosen)
	_radial_menu.priority_chosen.connect(_on_radial_priority_chosen)
	_field_root.add_child(_radial_menu)

	_wave_manager = WaveManagerScript.new()
	_wave_manager.spawn_enemy_requested.connect(_spawn_enemy)
	_wave_manager.wave_started.connect(_on_wave_started)
	_wave_manager.all_waves_finished.connect(_on_all_waves_finished)
	add_child(_wave_manager)

	var canvas := CanvasLayer.new()
	add_child(canvas)

	_hud = HudScript.new()
	_hud.tower_build_requested.connect(_select_build_tower)
	_hud.ability_requested.connect(_select_ability)
	_hud.upgrade_selected_requested.connect(_upgrade_selected_tower)
	_hud.sell_selected_requested.connect(_sell_selected_tower)
	_hud.priority_cycle_requested.connect(_cycle_selected_tower_priority)
	_hud.toggle_obstacle_target_requested.connect(_toggle_selected_obstacle_target)
	_hud.call_early_wave_requested.connect(_call_early_wave)
	_hud.speed_cycle_requested.connect(_cycle_speed)
	_hud.pause_toggle_requested.connect(_toggle_pause)
	_hud.restart_requested.connect(_restart_level)
	_hud.menu_requested.connect(_return_to_menu)
	_hud.next_level_requested.connect(_start_next_level)
	canvas.add_child(_hud)

	_tutorial = TutorialScript.new()
	canvas.add_child(_tutorial)


func _start_level(level_id: int, difficulty: String) -> void:
	_clear_entities()
	_level = LevelData.get_level(level_id)
	_diff_cfg = GameData.get_difficulty_config(difficulty)
	GameData.selected_level_id = level_id
	GameData.selected_difficulty = difficulty

	_bunker_max_hp = int(_diff_cfg["bunker_hp"])
	_bunker_hp = _bunker_max_hp
	_gold = int(round(float(_level["start_gold"]) * float(_diff_cfg["gold_mult"])))
	_kills = 0
	_obstacles_cleared = 0
	_game_over = false
	_paused = false
	_speed_index = 0
	_build_tower_id = ""
	_active_ability_id = ""
	_selected_tower = null
	_selected_obstacle = null
	_targeted_obstacle = null
	_ability_cooldowns = {"mine": 0.0, "teleport": 0.0, "airstrike": 0.0}
	_radial_menu.close()

	_road_tiles = LevelData.get_road_tile_set(_level)
	_world_paths.clear()
	for grid_path_val in _level["paths"]:
		var grid_path: Array = grid_path_val
		var wp: Array = []
		for tile_val in grid_path:
			var tile: Vector2i = tile_val
			wp.append(GameData.grid_to_world(tile))
		_world_paths.append(wp)

	_battlefield.setup(_level, _bunker_max_hp)
	_effects.clear_all()
	_hud.hide_result()
	_hud.set_level_header(_level, _diff_cfg)

	for obs_def_val in _level["obstacles"]:
		var obs_def: Dictionary = obs_def_val
		var pos: Vector2i = obs_def["pos"]
		if _road_tiles.has(pos):
			continue
		var obs: ObstacleScript = ObstacleScript.new()
		obs.setup(pos, str(obs_def["type"]))
		obs.destroyed.connect(_on_obstacle_destroyed)
		obs.damaged.connect(_on_obstacle_damaged)
		_obstacles_node.add_child(obs)
		_obstacles_by_grid[pos] = obs

	_wave_manager.setup(_level["waves"])
	_recompute_radar_buffs()
	_hud.set_status_message(Loc.pick(
		"Baue deine Startverteidigung (Klick auf freies Feld → Radial-Menü) und drücke [N] oder das Start-Symbol am Pfad!",
		"Build your starting defense (click open tile → Radial Menu) and press [N] or click the Launch Badge!"
	))

	# Mission 1 Interactive Tutorial OR New-Weapon Briefing Modal (Missions 2-7)
	if level_id == 1 and not SaveManager.is_tutorial_done():
		_tutorial.start_mission_1_tutorial()
	else:
		_tutorial.tutorial_active = false
		_tutorial.show_weapon_intro(level_id)

	_sync_hud()


func _clear_entities() -> void:
	for child in _obstacles_node.get_children():
		child.queue_free()
	for child in _mines_node.get_children():
		child.queue_free()
	for child in _towers_node.get_children():
		child.queue_free()
	for child in _enemies_node.get_children():
		child.queue_free()
	for child in _projectiles_node.get_children():
		child.queue_free()
	_towers_by_grid.clear()
	_obstacles_by_grid.clear()
	_mines.clear()
	_enemies.clear()
	_projectiles.clear()


func _process(delta: float) -> void:
	if _shake_time > 0.0:
		_shake_time = maxf(0.0, _shake_time - delta)
		var mag := _shake_intensity * (_shake_time / 0.28)
		_field_root.position = FIELD_ORIGIN + Vector2(randf_range(-mag, mag), randf_range(-mag, mag))
	else:
		_field_root.position = FIELD_ORIGIN

	_update_hover_state(delta)
	_battlefield.step_visuals(delta)
	_overlay.queue_redraw()
	for obs_val in _obstacles_by_grid.values():
		if not is_instance_valid(obs_val):
			continue
		var obs: ObstacleScript = obs_val as ObstacleScript
		if obs != null:
			obs.step(delta)

	if not _paused and not _game_over:
		var sim_delta: float = delta * float(SPEED_OPTIONS[_speed_index])

		for ab_id in _ability_cooldowns.keys():
			if float(_ability_cooldowns[ab_id]) > 0.0:
				_ability_cooldowns[ab_id] = maxf(0.0, float(_ability_cooldowns[ab_id]) - sim_delta)

		_wave_manager.step(sim_delta, _enemies.size())

		for i in range(_enemies.size() - 1, -1, -1):
			var e_raw: Variant = _enemies[i]
			if not is_instance_valid(e_raw):
				_enemies.remove_at(i)
				continue
			var e: EnemyScript = e_raw as EnemyScript
			if e == null or e.is_dead:
				_enemies.remove_at(i)
				continue
			e.step(sim_delta)

		for i in range(_mines.size() - 1, -1, -1):
			var m_raw: Variant = _mines[i]
			if not is_instance_valid(m_raw):
				_mines.remove_at(i)
				continue
			var m: MineScript = m_raw as MineScript
			if m == null or m.is_spent:
				_mines.remove_at(i)
				continue
			m.step(sim_delta, _enemies)

		# Towers only fire once battle has begun (prevents free map-clearing before Wave 1!)
		if _wave_manager.state != "ready":
			for tower_val in _towers_by_grid.values():
				if not is_instance_valid(tower_val):
					continue
				var tower: TowerScript = tower_val as TowerScript
				if tower != null:
					tower.step(sim_delta, _enemies, _targeted_obstacle)

		for i in range(_projectiles.size() - 1, -1, -1):
			var p_raw: Variant = _projectiles[i]
			if not is_instance_valid(p_raw):
				_projectiles.remove_at(i)
				continue
			var p: ProjectileScript = p_raw as ProjectileScript
			if p == null or p.is_done:
				_projectiles.remove_at(i)
				continue
			p.step(sim_delta)

		_effects.step(sim_delta, _on_airstrike_bomb_impact)

	_hud_sync_timer += delta
	if _hud_sync_timer >= 0.12:
		_hud_sync_timer = 0.0
		_sync_hud()


func _update_hover_state(delta: float) -> void:
	var mouse_pos := get_viewport().get_mouse_position()
	var local_pos := mouse_pos - FIELD_ORIGIN
	_radial_menu.step(delta, local_pos)

	if FIELD_RECT.has_point(mouse_pos):
		var g_pos := GameData.world_to_grid(local_pos)
		_battlefield.hover_grid = g_pos
		_battlefield.hover_world = local_pos
		_battlefield.build_tower_id = _build_tower_id
		_battlefield.build_can_place = _can_place_tower_at(g_pos, _build_tower_id) if _build_tower_id != "" else false
		_battlefield.active_ability_id = _active_ability_id
		_battlefield.ability_can_use = _can_use_ability_at(g_pos, _active_ability_id) if _active_ability_id != "" else false
		if _obstacles_by_grid.has(g_pos) and not _radial_menu.is_open() and _build_tower_id == "" and _active_ability_id == "":
			var raw_o: Variant = _obstacles_by_grid[g_pos]
			_battlefield.hovered_obstacle = raw_o as ObstacleScript if is_instance_valid(raw_o) else null
		else:
			_battlefield.hovered_obstacle = null
	else:
		_battlefield.hover_grid = Vector2i(-1, -1)
		_battlefield.hover_world = Vector2(-999, -999)
		_battlefield.build_tower_id = ""
		_battlefield.active_ability_id = ""
		_battlefield.hovered_obstacle = null

	_battlefield.selected_tower = _selected_tower
	_battlefield.targeted_obstacle = _targeted_obstacle
	_battlefield.radial_range_preview = _radial_menu.get_hovered_range_preview()
	_battlefield.wave_can_call = _wave_manager.can_call_early() and not _game_over
	_battlefield.wave_is_ready = (_wave_manager.state == "ready")
	_battlefield.wave_countdown_ratio = _wave_manager.get_countdown_ratio()
	_battlefield.wave_active_paths = _wave_manager.get_next_wave_active_paths()

	# Collect tower positions currently in range of targeted obstacle
	_battlefield.firing_obstacle_towers.clear()
	if is_instance_valid(_targeted_obstacle) and _targeted_obstacle.hp > 0.0:
		for tower_val in _towers_by_grid.values():
			if not is_instance_valid(tower_val):
				continue
			var t: TowerScript = tower_val as TowerScript
			if t != null and t.position.distance_to(_targeted_obstacle.position) <= t.get_range() + 24.0:
				_battlefield.firing_obstacle_towers.append(t.position)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key_event: InputEventKey = event
		if not key_event.pressed or key_event.echo:
			return
		if _tutorial.is_intro_open():
			if key_event.keycode == KEY_ESCAPE or key_event.keycode == KEY_SPACE or key_event.keycode == KEY_ENTER:
				_tutorial.dismiss_intro()
				get_viewport().set_input_as_handled()
			return
		if _hud.is_manual_open():
			if key_event.keycode == KEY_ESCAPE or key_event.keycode == KEY_H:
				_hud.close_manual()
				get_viewport().set_input_as_handled()
			return
		if _hud.is_settings_open():
			if key_event.keycode == KEY_ESCAPE:
				_hud.close_settings()
				get_viewport().set_input_as_handled()
			return

		match key_event.keycode:
			KEY_H:
				_hud.toggle_manual()
			KEY_ESCAPE:
				_cancel_modes()
			KEY_SPACE:
				if not _game_over:
					_toggle_pause()
			KEY_F:
				if not _game_over:
					_cycle_speed()
			KEY_N:
				if not _game_over:
					_call_early_wave()
			KEY_1:
				_select_build_tower("mg")
			KEY_2:
				_select_build_tower("cannon")
			KEY_3:
				_select_build_tower("sniper")
			KEY_4:
				_select_build_tower("slow")
			KEY_5:
				_select_build_tower("radar")
			KEY_Q:
				_select_ability("mine")
			KEY_W:
				_select_ability("teleport")
			KEY_E:
				_select_ability("airstrike")
			KEY_U:
				_upgrade_selected_tower()
			KEY_S, KEY_DELETE, KEY_BACKSPACE:
				_sell_selected_tower()
		return

	if event is InputEventMouseButton:
		var mb_event: InputEventMouseButton = event
		if not mb_event.pressed:
			return
		if _hud.is_manual_open() or _hud.is_settings_open() or _tutorial.is_intro_open() or _game_over:
			return
		var mouse_pos: Vector2 = mb_event.position
		if not FIELD_RECT.has_point(mouse_pos):
			return

		if mb_event.button_index == MOUSE_BUTTON_RIGHT:
			_cancel_modes()
			return

		if mb_event.button_index == MOUSE_BUTTON_LEFT:
			var local_pos := mouse_pos - FIELD_ORIGIN
			var g_pos := GameData.world_to_grid(local_pos)
			_handle_field_click(g_pos, local_pos)


func _handle_field_click(g_pos: Vector2i, local_pos: Vector2) -> void:
	if not GameData.is_in_grid(g_pos):
		return

	# 0. Active On-Map Radial Menu gets first priority on clicks!
	if _radial_menu.is_open():
		if _radial_menu.try_click(local_pos):
			return
		_radial_menu.close()

	# 1. Special ability targeting
	if _active_ability_id != "":
		if _can_use_ability_at(g_pos, _active_ability_id):
			_trigger_ability(_active_ability_id, g_pos, local_pos)
			_active_ability_id = ""
			_sync_hud()
		else:
			AudioManager.play_sfx("ui_click", 0.5, -0.2)
			_hud.set_status_message(Loc.pick(
				"Panzermine kann nur auf einer Straßen-Kachel platziert werden!",
				"Anti-tank mines can only be deployed on road tiles!"
			))
		return

	# 2. Hotkey/Sidebar Tower placement mode
	if _build_tower_id != "":
		var placing_id: String = _build_tower_id
		if _can_place_tower_at(g_pos, placing_id):
			_place_tower(placing_id, g_pos, false)
			if Input.is_key_pressed(KEY_SHIFT) and GameData.TOWERS.has(placing_id):
				var cost: int = int(GameData.TOWERS[placing_id]["levels"][0]["cost"])
				if _gold >= cost:
					_clear_selection()
					_build_tower_id = placing_id
			_sync_hud()
		else:
			AudioManager.play_sfx("ui_click", 0.5, -0.2)
			if _obstacles_by_grid.has(g_pos):
				_hud.set_status_message(Loc.pick(
					"Feld blockiert! Brich den Baumodus ab und klicke das Hindernis an, um es zu zerstören.",
					"Tile blocked! Cancel build mode and click the obstacle to blast it away."
				))
			else:
				_hud.set_status_message(Loc.pick(
					"Hier kann kein Turm gebaut werden (Straße, belegt oder zu wenig Geld).",
					"Cannot build a turret here (road, occupied, or insufficient funds)."
				))
		return

	# 3. Click active on-map Spawn Wave Badge -> start/call next wave!
	if _battlefield.hit_test_spawn_badge(local_pos):
		_call_early_wave()
		return

	# 4. Click existing tower -> select & open Tower Command Radial Menu!
	if _towers_by_grid.has(g_pos):
		var raw_tower: Variant = _towers_by_grid[g_pos]
		if is_instance_valid(raw_tower):
			var clicked_tower: TowerScript = raw_tower as TowerScript
			if clicked_tower != null:
				_select_tower(clicked_tower)
				_radial_menu.open_tower(clicked_tower, _gold)
				AudioManager.play_sfx("ui_click", 0.65, 0.0)
				_sync_hud()
				return

	# 5. Click obstacle -> toggle target priority directly + inspect!
	if _obstacles_by_grid.has(g_pos):
		var raw_obs: Variant = _obstacles_by_grid[g_pos]
		if is_instance_valid(raw_obs):
			var obs: ObstacleScript = raw_obs as ObstacleScript
			if obs != null:
				_select_obstacle(obs)
				_toggle_obstacle_target(obs)
				_sync_hud()
				return

	# 6. Click empty buildable ground -> open Tactical Build Radial Menu right on the tile!
	if not _road_tiles.has(g_pos):
		_clear_selection()
		_radial_menu.open_build(g_pos, _gold, int(_level["id"]))
		AudioManager.play_sfx("ui_click", 0.60, 0.06)
		_sync_hud()
		return

	# 7. Road click -> clear selection
	_clear_selection()
	_sync_hud()


func _on_radial_build_chosen(tower_id: String, g_pos: Vector2i) -> void:
	if _can_place_tower_at(g_pos, tower_id):
		_place_tower(tower_id, g_pos, false)
		_sync_hud()


func _on_radial_upgrade_chosen(tower_node: Node2D) -> void:
	if not is_instance_valid(tower_node):
		return
	var tower: TowerScript = tower_node as TowerScript
	if tower != null:
		_selected_tower = tower
		_upgrade_selected_tower()


func _on_radial_sell_chosen(tower_node: Node2D) -> void:
	if not is_instance_valid(tower_node):
		return
	var tower: TowerScript = tower_node as TowerScript
	if tower != null:
		_selected_tower = tower
		_sell_selected_tower()


func _on_radial_priority_chosen(tower_node: Node2D) -> void:
	if not is_instance_valid(tower_node):
		return
	var tower: TowerScript = tower_node as TowerScript
	if tower != null:
		_selected_tower = tower
		_cycle_selected_tower_priority()


func _can_place_tower_at(g_pos: Vector2i, t_id: String) -> bool:
	if t_id == "" or not GameData.TOWERS.has(t_id) or not GameData.is_in_grid(g_pos):
		return false
	if not GameData.is_tower_available_in_mission(t_id, int(_level["id"])):
		return false
	if _road_tiles.has(g_pos):
		return false
	if _towers_by_grid.has(g_pos):
		return false
	if _obstacles_by_grid.has(g_pos):
		return false
	var cost := int(GameData.TOWERS[t_id]["levels"][0]["cost"])
	return _gold >= cost


func _place_tower(t_id: String, g_pos: Vector2i, open_radial: bool = false) -> void:
	if not GameData.TOWERS.has(t_id):
		return
	var cost := int(GameData.TOWERS[t_id]["levels"][0]["cost"])
	if _gold < cost:
		return
	_gold -= cost
	var tower: TowerScript = TowerScript.new()
	tower.setup(t_id, g_pos)
	tower.fired_projectile.connect(_on_tower_fired_projectile)
	tower.fired_sniper.connect(_on_tower_fired_sniper)
	tower.fired_slow_pulse.connect(_on_tower_fired_slow_pulse)
	_towers_node.add_child(tower)
	_towers_by_grid[g_pos] = tower
	_recompute_radar_buffs()
	_select_tower(tower)
	if open_radial:
		_radial_menu.open_tower(tower, _gold)
	AudioManager.play_sfx("build", 0.85, 0.05)
	_effects.spawn_ring(tower.position, 38.0, Color(0.92, 0.80, 0.42, 0.85), 0.28, 2.2)
	_tutorial.advance_tutorial_if_step(0)
	if _towers_by_grid.size() >= 2:
		_tutorial.advance_tutorial_if_step(3)


func _recompute_radar_buffs() -> void:
	_battlefield.radar_links.clear()
	var radars: Array = []
	for t_val in _towers_by_grid.values():
		if not is_instance_valid(t_val):
			continue
		var t: TowerScript = t_val as TowerScript
		if t != null:
			t.set_radar_buff(0.0, 0.0)
			if t.tower_id == "radar":
				radars.append(t)

	for r_val in radars:
		var r: TowerScript = r_val as TowerScript
		var r_stats: Dictionary = r.get_level_stats()
		var r_range: float = float(r_stats["range"])
		var b_dmg: float = float(r_stats["buff_dmg"])
		var b_rng: float = float(r_stats["buff_rng"])
		for t_val in _towers_by_grid.values():
			if not is_instance_valid(t_val):
				continue
			var t: TowerScript = t_val as TowerScript
			if t == null or t.tower_id == "radar":
				continue
			if r.position.distance_to(t.position) <= r_range:
				t.set_radar_buff(maxf(t.radar_dmg_bonus, b_dmg), maxf(t.radar_rng_bonus, b_rng))
				_battlefield.radar_links.append([r.position, t.position])


func _can_use_ability_at(g_pos: Vector2i, ab_id: String) -> bool:
	if ab_id == "" or not GameData.is_in_grid(g_pos):
		return false
	if not GameData.is_ability_available_in_mission(ab_id, int(_level["id"])):
		return false
	if float(_ability_cooldowns.get(ab_id, 0.0)) > 0.0:
		return false
	if ab_id == "mine":
		if not _road_tiles.has(g_pos):
			return false
		if _mines.size() >= int(GameData.ABILITIES["mine"]["max_active"]):
			return false
		for m_val in _mines:
			if not is_instance_valid(m_val):
				continue
			var m: MineScript = m_val as MineScript
			if m != null and m.grid_pos == g_pos:
				return false
	return true


func _trigger_ability(ab_id: String, g_pos: Vector2i, local_pos: Vector2) -> void:
	if not GameData.ABILITIES.has(ab_id):
		return
	var cfg: Dictionary = GameData.get_effective_ability_stats(ab_id)
	var cd_mult := float(_diff_cfg.get("cooldown_mult", 1.0))
	_ability_cooldowns[ab_id] = float(cfg["cooldown"]) * cd_mult

	match ab_id:
		"mine":
			var mine: MineScript = MineScript.new()
			mine.setup(g_pos, cfg)
			mine.detonated.connect(_on_mine_detonated)
			_mines_node.add_child(mine)
			_mines.append(mine)
			AudioManager.play_sfx("mine_place", 0.85, 0.04)
			_effects.spawn_floating_text(mine.position + Vector2(0, -14), Loc.pick("MINE SCHARF", "MINE ARMED"), Color(0.95, 0.55, 0.28))

		"teleport":
			var radius := float(cfg["radius"])
			var warped := 0
			for e_val in _enemies:
				if not is_instance_valid(e_val):
					continue
				var e: EnemyScript = e_val as EnemyScript
				if e != null and not e.is_dead and local_pos.distance_to(e.position) <= radius + e.hit_radius:
					_effects.spawn_ring(e.position, 28.0, Color(0.42, 0.86, 0.98, 0.9), 0.35, 2.5)
					e.teleport_to_start()
					_effects.spawn_ring(e.position, 32.0, Color(0.42, 0.86, 0.98, 0.9), 0.42, 2.5)
					warped += 1
			AudioManager.play_sfx("teleport", 0.9, 0.03)
			_effects.spawn_ring(local_pos, radius, Color(0.38, 0.82, 0.98, 0.95), 0.48, 3.5)
			var msg: String = "TELEPORT (%d)!" % warped if warped > 0 else Loc.pick("KEIN ZIEL", "NO TARGET")
			_effects.spawn_floating_text(local_pos, msg, Color(0.45, 0.88, 1.0))

		"airstrike":
			var radius := float(cfg["radius"])
			var dmg := float(cfg["damage"])
			var bombs := int(cfg["bombs"])
			_effects.spawn_airstrike(local_pos, radius, dmg, bombs)
			_effects.spawn_ring(local_pos, radius, Color(0.95, 0.42, 0.22, 0.85), 0.8, 2.5)
			_effects.spawn_floating_text(local_pos, Loc.pick("LUFTSCHLAG!", "AIRSTRIKE!"), Color(1.0, 0.72, 0.28))


# --- Combat Callbacks ---

func _spawn_enemy(enemy_id: String, path_idx: int) -> void:
	var use_idx := clampi(path_idx, 0, _world_paths.size() - 1)
	var e: EnemyScript = EnemyScript.new()
	var lvl_hp_scale: float = float(_level.get("hp_scale", 1.0))
	e.setup(enemy_id, _world_paths[use_idx], float(_diff_cfg["hp_mult"]) * lvl_hp_scale)
	e.killed.connect(_on_enemy_killed)
	e.reached_bunker.connect(_on_enemy_reached_bunker)
	e.smoke_requested.connect(_on_entity_smoke)
	_enemies_node.add_child(e)
	_enemies.append(e)


func _on_entity_smoke(pos: Vector2) -> void:
	_effects.spawn_smoke(pos, 10.0, Color(0.22, 0.21, 0.20, 0.50), 0.65)


func _on_projectile_smoke(pos: Vector2) -> void:
	_effects.spawn_smoke(pos, 7.5, Color(0.68, 0.66, 0.60, 0.42), 0.35)


func _on_obstacle_damaged(pos: Vector2, debris_col: Color) -> void:
	_effects.spawn_debris(pos, 3, debris_col)


func _on_tower_fired_projectile(tower_node: Node2D, start_pos: Vector2, kind: String, damage: float, damage_type: String, splash: float, target: Node2D) -> void:
	var tower: TowerScript = tower_node as TowerScript if is_instance_valid(tower_node) else null
	var proj: ProjectileScript = ProjectileScript.new()
	proj.setup(start_pos, kind, damage, damage_type, splash, target)
	proj.impacted.connect(_on_projectile_impacted.bind(tower))
	if kind == "shell":
		proj.smoke_trail.connect(_on_projectile_smoke)
	_projectiles_node.add_child(proj)
	_projectiles.append(proj)
	if kind == "bullet":
		AudioManager.play_sfx("mg_shot", 0.36, 0.10)
	else:
		AudioManager.play_sfx("cannon_shot", 0.68, 0.08)
		_effects.spawn_smoke(start_pos, 9.5, Color(0.65, 0.62, 0.56, 0.50), 0.45)


func _on_projectile_impacted(proj_node: Node2D, hit_pos: Vector2, source_tower: TowerScript) -> void:
	if not is_instance_valid(proj_node):
		return
	var proj: ProjectileScript = proj_node as ProjectileScript
	if proj == null:
		return
	_projectiles.erase(proj)
	if proj.splash_radius > 0.0:
		_effects.spawn_explosion(hit_pos, proj.splash_radius * 0.84, false)
		_effects.add_crater(hit_pos, proj.splash_radius * 0.26, "crater", 2.2)
		_on_camera_shake(2.4, 0.09)
		AudioManager.play_sfx("explosion_small", 0.62, 0.12)
		for e_val in _enemies.duplicate():
			if not is_instance_valid(e_val):
				continue
			var e: EnemyScript = e_val as EnemyScript
			if e == null or e.is_dead:
				continue
			var d := hit_pos.distance_to(e.position)
			if d <= proj.splash_radius + e.hit_radius:
				var falloff := lerpf(1.0, 0.48, clampf(d / maxf(1.0, proj.splash_radius), 0.0, 1.0))
				var was_alive := not e.is_dead
				e.take_damage(proj.damage * falloff, proj.damage_type)
				if was_alive and e.is_dead and is_instance_valid(source_tower):
					source_tower.kills += 1
		if is_instance_valid(proj.target_obstacle):
			proj.target_obstacle.take_damage(proj.damage, proj.damage_type)
	else:
		_effects.spawn_hit_spark(hit_pos)
		if is_instance_valid(proj.target_enemy):
			var was_alive := not proj.target_enemy.is_dead
			proj.target_enemy.take_damage(proj.damage, proj.damage_type)
			if was_alive and proj.target_enemy.is_dead and is_instance_valid(source_tower):
				source_tower.kills += 1
		elif is_instance_valid(proj.target_obstacle):
			proj.target_obstacle.take_damage(proj.damage, proj.damage_type)
	proj.queue_free()


func _on_tower_fired_sniper(tower_node: Node2D, muzzle_pos: Vector2, target: Node2D, damage: float) -> void:
	if not is_instance_valid(target):
		return
	var tower: TowerScript = tower_node as TowerScript if is_instance_valid(tower_node) else null
	AudioManager.play_sfx("sniper_shot", 0.74, 0.06)
	_on_camera_shake(1.8, 0.07)
	_effects.spawn_beam(muzzle_pos, target.position, Color(0.84, 0.92, 0.98, 0.95), 0.18, 3.0)
	_effects.spawn_ring(target.position, 18.0, Color(1.0, 0.86, 0.45, 0.90), 0.18, 2.2)
	_effects.spawn_hit_spark(target.position, Color(1.0, 0.92, 0.58))
	_effects.spawn_smoke(muzzle_pos, 8.5, Color(0.72, 0.72, 0.70, 0.45), 0.4)

	var enemy_target: EnemyScript = target as EnemyScript
	if enemy_target != null:
		var was_alive := not enemy_target.is_dead
		enemy_target.take_damage(damage, "piercing")
		if was_alive and enemy_target.is_dead and is_instance_valid(tower):
			tower.kills += 1
	else:
		var obs_target: ObstacleScript = target as ObstacleScript
		if obs_target != null:
			obs_target.take_damage(damage, "piercing")


func _on_tower_fired_slow_pulse(tower_node: Node2D, damage: float, slow_factor: float, slow_dur: float, vuln: float, radius: float) -> void:
	if not is_instance_valid(tower_node):
		return
	var tower: TowerScript = tower_node as TowerScript
	if tower == null:
		return
	AudioManager.play_sfx("slow_pulse", 0.48, 0.08)
	_effects.spawn_ring(tower.position, radius, Color(0.38, 0.84, 0.96, 0.80), 0.38, 2.8)
	for e_val in _enemies.duplicate():
		if not is_instance_valid(e_val):
			continue
		var e: EnemyScript = e_val as EnemyScript
		if e == null or e.is_dead:
			continue
		if tower.position.distance_to(e.position) <= radius + e.hit_radius:
			e.apply_slow(slow_factor, slow_dur, vuln)
			_effects.spawn_electric_arc(tower.position, e.position)
			var was_alive := not e.is_dead
			e.take_damage(damage, "shock")
			if was_alive and e.is_dead:
				tower.kills += 1
	if is_instance_valid(_targeted_obstacle) and _targeted_obstacle.hp > 0.0:
		if tower.position.distance_to(_targeted_obstacle.position) <= radius + 24.0:
			_effects.spawn_electric_arc(tower.position, _targeted_obstacle.position)
			_targeted_obstacle.take_damage(damage, "shock")


func _on_mine_detonated(mine_node: Node2D) -> void:
	if not is_instance_valid(mine_node):
		return
	var mine: MineScript = mine_node as MineScript
	if mine == null:
		return
	_mines.erase(mine)
	AudioManager.play_sfx("explosion_big", 0.92, 0.08)
	_effects.spawn_explosion(mine.position, mine.blast_radius, true)
	for e_val in _enemies.duplicate():
		if not is_instance_valid(e_val):
			continue
		var e: EnemyScript = e_val as EnemyScript
		if e == null or e.is_dead:
			continue
		if mine.position.distance_to(e.position) <= mine.blast_radius + e.hit_radius:
			e.take_damage(mine.damage, "explosive")
	mine.queue_free()
	_sync_hud()


func _on_airstrike_bomb_impact(pos: Vector2, radius: float, damage: float) -> void:
	for e_val in _enemies.duplicate():
		if not is_instance_valid(e_val):
			continue
		var e: EnemyScript = e_val as EnemyScript
		if e == null or e.is_dead:
			continue
		if pos.distance_to(e.position) <= radius + e.hit_radius:
			e.take_damage(damage, "explosive")
	for obs_val in _obstacles_by_grid.values().duplicate():
		if not is_instance_valid(obs_val):
			continue
		var obs: ObstacleScript = obs_val as ObstacleScript
		if obs != null and obs.hp > 0.0 and pos.distance_to(obs.position) <= radius:
			obs.take_damage(damage * 0.85, "explosive")


func _on_enemy_killed(enemy_node: Node2D) -> void:
	if not is_instance_valid(enemy_node):
		return
	var enemy: EnemyScript = enemy_node as EnemyScript
	if enemy == null:
		return
	_enemies.erase(enemy)
	_kills += 1
	_gold += enemy.reward
	var is_big: bool = (enemy.enemy_id == "heavy_tank" or enemy.enemy_id == "boss_tank" or enemy.enemy_id == "medium_tank")
	_effects.spawn_explosion(enemy.position, 46.0 if is_big else 26.0, is_big)
	if enemy.is_vehicle():
		var wreck_scale := 1.45 if enemy.enemy_id == "boss_tank" else (1.15 if is_big else 0.85)
		_effects.spawn_wreck(enemy.position, enemy.facing_angle, wreck_scale)
	_effects.spawn_floating_text(enemy.position + Vector2(0, -10), "+$%d" % enemy.reward, Color(0.95, 0.84, 0.36))
	if is_big:
		AudioManager.play_sfx("explosion_big", 0.72, 0.10)
	else:
		AudioManager.play_sfx("explosion_small", 0.42, 0.14)
	enemy.queue_free()
	_sync_hud()


func _on_enemy_reached_bunker(enemy_node: Node2D) -> void:
	if not is_instance_valid(enemy_node):
		return
	var enemy: EnemyScript = enemy_node as EnemyScript
	if enemy == null:
		return
	_enemies.erase(enemy)
	var dmg: int = enemy.bunker_dmg
	_bunker_hp = maxi(0, _bunker_hp - dmg)
	_battlefield.trigger_bunker_hit(_bunker_hp)
	AudioManager.play_sfx("bunker_hit", 0.92, 0.04)
	_effects.spawn_explosion(enemy.position, 36.0, false)
	_effects.spawn_floating_text(enemy.position + Vector2(0, -14), Loc.pick("-%d KERN!", "-%d CORE!") % dmg, Color(0.98, 0.28, 0.22))
	_on_camera_shake(7.5, 0.28)
	enemy.queue_free()
	if _bunker_hp <= 0 and not _game_over:
		_trigger_defeat()
	_sync_hud()


func _on_obstacle_destroyed(obs_node: Node2D) -> void:
	if not is_instance_valid(obs_node):
		return
	var obs: ObstacleScript = obs_node as ObstacleScript
	if obs == null:
		return
	_obstacles_cleared += 1
	_gold += obs.reward
	_obstacles_by_grid.erase(obs.grid_pos)
	if _targeted_obstacle == obs:
		_targeted_obstacle = null
	if _selected_obstacle == obs:
		_selected_obstacle = null
	AudioManager.play_sfx("obstacle_destroy", 0.88, 0.08)
	_effects.add_crater(obs.position, 22.0, "rubble", 6.5)
	_effects.spawn_debris(obs.position, 14, obs.get_debris_color())
	_effects.spawn_explosion(obs.position, 34.0, false)
	_effects.spawn_floating_text(obs.position + Vector2(0, -12), Loc.pick("GERÄUMT +$%d", "CLEARED +$%d") % obs.reward, Color(0.55, 0.94, 0.48))
	obs.queue_free()
	_tutorial.advance_tutorial_if_step(2)
	_sync_hud()


func _on_wave_started(wave_idx: int, total_waves: int) -> void:
	_tutorial.advance_tutorial_if_step(1)
	_hud.set_status_message(Loc.pick("Welle %d / %d gestartet! Halte die Stellung.", "Wave %d / %d launched! Hold the line.") % [wave_idx, total_waves])
	_sync_hud()


func _on_all_waves_finished() -> void:
	if _game_over or _bunker_hp <= 0:
		return
	_trigger_victory()


func _trigger_victory() -> void:
	_game_over = true
	_cancel_modes()
	var hp_ratio := float(_bunker_hp) / float(maxi(1, _bunker_max_hp))
	var stars := 1
	if hp_ratio >= 0.90:
		stars = 3
	elif hp_ratio >= 0.50:
		stars = 2
	var earned_research: int = SaveManager.record_victory(int(_level["id"]), GameData.selected_difficulty, stars, _kills, _obstacles_cleared)
	AudioManager.play_sfx("victory", 0.9, 0.0)
	var lid := int(_level["id"])
	var stats: String = Loc.pick(
		"Mission %02d: %s (%s)\n\nDefense-Research-Prämie:  +$%d   (Konto: $%d)\n\nKern-HP: %d / %d\nVernichtete Feinde: %d  •  Geräumte Hindernisse: %d",
		"Mission %02d: %s (%s)\n\nDefense Research Reward:  +$%d   (Funds: $%d)\n\nCore HP: %d / %d\nEnemies Destroyed: %d  •  Obstacles Cleared: %d"
	) % [
		lid, Loc.level_name(lid), Loc.diff_name(GameData.selected_difficulty),
		earned_research, SaveManager.get_research_dollars(),
		_bunker_hp, _bunker_max_hp, _kills, _obstacles_cleared
	]
	_hud.show_result(true, stars, stats, lid < LevelData.get_level_count())
	_sync_hud()


func _trigger_defeat() -> void:
	_game_over = true
	_cancel_modes()
	AudioManager.play_sfx("defeat", 0.9, 0.0)
	var lid := int(_level["id"])
	var stats: String = Loc.pick(
		"Operation %02d: %s (%s)\n\nErreichte Welle: %d / %d\nVernichtete Feinde: %d\nGeräumte Hindernisse: %d\n\nTipp: Nutze Defense Research, räume zentrale Hindernisse frei & kombiniere Kryo + PaK + Radar!",
		"Operation %02d: %s (%s)\n\nWave Reached: %d / %d\nEnemies Destroyed: %d\nObstacles Cleared: %d\n\nTip: Upgrade in Defense Research, clear central obstacles & combine Cryo + Sniper + Radar!"
	) % [
		lid, Loc.level_name(lid), Loc.diff_name(GameData.selected_difficulty),
		_wave_manager.current_wave, _wave_manager.get_total_waves(), _kills, _obstacles_cleared
	]
	_hud.show_result(false, 0, stats, false)
	_sync_hud()


# --- UI / Hotkey Actions ---

func _select_build_tower(t_id: String) -> void:
	if _game_over or not GameData.TOWERS.has(t_id):
		return
	if not GameData.is_tower_available_in_mission(t_id, int(_level["id"])):
		return
	_radial_menu.close()
	var cost := int(GameData.TOWERS[t_id]["levels"][0]["cost"])
	if _gold < cost:
		AudioManager.play_sfx("ui_click", 0.5, -0.2)
		_hud.set_status_message(Loc.pick("Nicht genug Budget ($%d benötigt)!", "Insufficient funds ($%d required)!") % cost)
		return
	AudioManager.play_sfx("ui_click", 0.7, 0.0)
	if _build_tower_id == t_id:
		_build_tower_id = ""
	else:
		_clear_selection()
		_active_ability_id = ""
		_build_tower_id = t_id
	_sync_hud()


func _select_ability(ab_id: String) -> void:
	if _game_over or not GameData.is_ability_available_in_mission(ab_id, int(_level["id"])):
		return
	_radial_menu.close()
	if float(_ability_cooldowns.get(ab_id, 0.0)) > 0.0:
		return
	if ab_id == "mine" and _mines.size() >= int(GameData.ABILITIES["mine"]["max_active"]):
		return
	AudioManager.play_sfx("ui_click", 0.7, 0.0)
	if _active_ability_id == ab_id:
		_active_ability_id = ""
	else:
		_clear_selection()
		_build_tower_id = ""
		_active_ability_id = ab_id
	_sync_hud()


func _select_tower(tower: TowerScript) -> void:
	_clear_selection()
	_build_tower_id = ""
	_active_ability_id = ""
	_selected_tower = tower
	tower.set_selected(true)


func _select_obstacle(obs: ObstacleScript) -> void:
	_clear_selection()
	_build_tower_id = ""
	_active_ability_id = ""
	_selected_obstacle = obs
	obs.set_selected(true)


func _toggle_obstacle_target(obs: ObstacleScript) -> void:
	if not is_instance_valid(obs):
		return
	if _targeted_obstacle == obs:
		obs.set_targeted(false)
		_targeted_obstacle = null
		AudioManager.play_sfx("ui_click", 0.65, -0.05)
		_hud.set_status_message(Loc.pick("Zielmarkierung von %s aufgehoben.", "Target lock removed from %s.") % Loc.obstacle_name(obs.obstacle_type))
	else:
		if is_instance_valid(_targeted_obstacle):
			_targeted_obstacle.set_targeted(false)
		_targeted_obstacle = obs
		obs.set_targeted(true)
		AudioManager.play_sfx("ui_click", 0.75, 0.12)
		# Check if at least one tower is currently in range to give immediate helpful feedback!
		var in_range_cnt := 0
		for tower_val in _towers_by_grid.values():
			if not is_instance_valid(tower_val):
				continue
			var t: TowerScript = tower_val as TowerScript
			if t != null and t.position.distance_to(obs.position) <= t.get_range() + 24.0:
				in_range_cnt += 1
		if in_range_cnt == 0:
			_effects.spawn_floating_text(obs.position + Vector2(0, -18), Loc.pick("KEIN TURM IN REICHWEITE", "NO TURRET IN RANGE"), Color(0.98, 0.65, 0.30))
			_hud.set_status_message(Loc.pick("%s markiert – baue einen Turm in Reichweite, damit das Feuer eröffnet wird!", "%s locked – build a turret in range to open fire!") % Loc.obstacle_name(obs.obstacle_type))
		else:
			_hud.set_status_message(Loc.pick("%s als Ziel markiert! %d Turm/Türme eröffnen das Feuer.", "%s locked as target! %d turret(s) opening fire.") % [Loc.obstacle_name(obs.obstacle_type), in_range_cnt])
		_tutorial.advance_tutorial_if_step(2)


func _toggle_selected_obstacle_target() -> void:
	if is_instance_valid(_selected_obstacle):
		_toggle_obstacle_target(_selected_obstacle)
		_sync_hud()


func _clear_selection() -> void:
	if is_instance_valid(_selected_tower):
		_selected_tower.set_selected(false)
	_selected_tower = null
	if is_instance_valid(_selected_obstacle):
		_selected_obstacle.set_selected(false)
	_selected_obstacle = null


func _cancel_modes() -> void:
	_radial_menu.close()
	_build_tower_id = ""
	_active_ability_id = ""
	_clear_selection()
	_sync_hud()


func _upgrade_selected_tower() -> void:
	if not is_instance_valid(_selected_tower) or _game_over:
		return
	if not _selected_tower.can_upgrade():
		return
	var cost: int = _selected_tower.get_upgrade_cost()
	if _gold < cost:
		AudioManager.play_sfx("ui_click", 0.5, -0.2)
		return
	_gold -= cost
	_selected_tower.upgrade()
	_recompute_radar_buffs()
	AudioManager.play_sfx("upgrade", 0.85, 0.04)
	_effects.spawn_ring(_selected_tower.position, 46.0, Color(0.45, 0.94, 0.45, 0.92), 0.34, 2.6)
	_effects.spawn_floating_text(_selected_tower.position + Vector2(0, -16), Loc.pick("STUFE %d", "TIER %d") % _selected_tower.level, Color(0.55, 0.96, 0.52))
	_tutorial.advance_tutorial_if_step(3)
	_sync_hud()


func _sell_selected_tower() -> void:
	if not is_instance_valid(_selected_tower) or _game_over:
		return
	_radial_menu.close()
	var refund: int = _selected_tower.get_sell_value()
	var g_pos: Vector2i = _selected_tower.grid_pos
	var w_pos: Vector2 = _selected_tower.position
	_towers_by_grid.erase(g_pos)
	_selected_tower.queue_free()
	_selected_tower = null
	_recompute_radar_buffs()
	_gold += refund
	AudioManager.play_sfx("sell", 0.85, 0.05)
	_effects.spawn_floating_text(w_pos + Vector2(0, -10), "+$%d" % refund, Color(0.95, 0.84, 0.36))
	_sync_hud()


func _cycle_selected_tower_priority() -> void:
	if not is_instance_valid(_selected_tower) or _game_over:
		return
	_selected_tower.cycle_target_priority()
	AudioManager.play_sfx("ui_click", 0.7, 0.05)
	_sync_hud()


func _call_early_wave() -> void:
	if _game_over or not _wave_manager.can_call_early():
		return
	var bonus: int = _wave_manager.call_next_wave_early()
	if bonus > 0:
		_gold += bonus
		_effects.spawn_floating_text(Vector2(512, 48), Loc.pick("FRÜH-BONUS +$%d", "EARLY BONUS +$%d") % bonus, Color(0.52, 0.95, 0.48))
	if _paused:
		_paused = false
	_sync_hud()


func _cycle_speed() -> void:
	_speed_index = (_speed_index + 1) % SPEED_OPTIONS.size()
	AudioManager.play_sfx("ui_click", 0.7, 0.05)
	_sync_hud()


func _toggle_pause() -> void:
	_paused = not _paused
	AudioManager.play_sfx("ui_click", 0.7, 0.0)
	_sync_hud()


func _restart_level() -> void:
	AudioManager.play_sfx("ui_click", 0.7, 0.0)
	_start_level(int(_level["id"]), GameData.selected_difficulty)


func _start_next_level() -> void:
	AudioManager.play_sfx("ui_click", 0.7, 0.0)
	var next_id := mini(LevelData.get_level_count(), int(_level["id"]) + 1)
	_start_level(next_id, GameData.selected_difficulty)


func _return_to_menu() -> void:
	AudioManager.play_sfx("ui_click", 0.7, 0.0)
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _on_camera_shake(intensity: float, duration: float) -> void:
	_shake_intensity = maxf(_shake_intensity, intensity)
	_shake_time = maxf(_shake_time, duration)


func _sync_hud() -> void:
	_radial_menu.refresh_gold(_gold)
	_hud.update_hud({
		"mission_id": int(_level.get("id", 1)),
		"gold": _gold,
		"bunker_hp": _bunker_hp,
		"bunker_max_hp": _bunker_max_hp,
		"current_wave": _wave_manager.current_wave,
		"total_waves": _wave_manager.get_total_waves(),
		"wave_state": _wave_manager.state,
		"countdown": _wave_manager.countdown,
		"game_speed": SPEED_OPTIONS[_speed_index],
		"paused": _paused,
		"build_tower_id": _build_tower_id,
		"active_ability_id": _active_ability_id,
		"ability_cooldowns": _ability_cooldowns,
		"active_mines": _mines.size(),
		"next_wave_preview": _wave_manager.get_next_wave_preview(),
		"can_call_early": _wave_manager.can_call_early(),
		"early_bonus": _wave_manager.get_early_call_bonus(),
		"selected_tower": _selected_tower,
		"selected_obstacle": _selected_obstacle,
		"briefing": str(_level.get("briefing", "")),
	})
