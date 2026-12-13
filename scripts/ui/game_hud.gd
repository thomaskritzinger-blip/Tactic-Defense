extends Control

const UITheme = preload("res://scripts/ui/ui_theme.gd")
const TowerScript = preload("res://scripts/game/tower.gd")
const ObstacleScript = preload("res://scripts/game/obstacle.gd")
const WeaponIconScript = preload("res://scripts/ui/weapon_icon.gd")

signal tower_build_requested(tower_id: String)
signal ability_requested(ability_id: String)
signal upgrade_selected_requested()
signal sell_selected_requested()
signal priority_cycle_requested()
signal toggle_obstacle_target_requested()
signal call_early_wave_requested()
signal speed_cycle_requested()
signal pause_toggle_requested()
signal restart_requested()
signal menu_requested()
signal next_level_requested()

# Top bar widgets
var _lvl_label: Label
var _diff_label: Label
var _wave_label: Label
var _hp_label: Label
var _gold_label: Label
var _speed_btn: Button
var _pause_btn: Button
var _mute_btn: Button
var _vol_slider: HSlider

# Sidebar widgets
var _tower_btns: Dictionary = {}
var _tower_icons: Dictionary = {}
var _tower_labels: Dictionary = {}
var _ability_btns: Dictionary = {}
var _ability_icons: Dictionary = {}
var _ability_labels: Dictionary = {}
var _wave_preview_label: Label
var _early_wave_btn: Button
var _inspector_icon: WeaponIconScript
var _inspector_title: Label
var _inspector_body: Label
var _inspector_actions: VBoxContainer
var _upgrade_btn: Button
var _priority_btn: Button
var _sell_btn: Button
var _obs_target_btn: Button

# Bottom status ticker
var _status_label: Label

# Overlays
var _pause_banner: PanelContainer
var _result_overlay: PanelContainer
var _result_title: Label
var _result_stars: Label
var _result_stats: Label
var _result_next_btn: Button
var _manual_overlay: PanelContainer


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_top_bar()
	_build_sidebar()
	_build_bottom_bar()
	_build_overlays()


func _build_top_bar() -> void:
	var bar := PanelContainer.new()
	bar.position = Vector2(0, 0)
	bar.size = Vector2(1280, 56)
	bar.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_PANEL, UITheme.COL_BORDER, 0, 1, 8))
	add_child(bar)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 12)
	bar.add_child(hbox)

	_lvl_label = Label.new()
	_lvl_label.add_theme_font_size_override("font_size", 16)
	_lvl_label.add_theme_color_override("font_color", UITheme.COL_AMBER)
	hbox.add_child(_lvl_label)

	_diff_label = Label.new()
	_diff_label.add_theme_font_size_override("font_size", 12)
	hbox.add_child(_diff_label)

	hbox.add_child(VSeparator.new())

	_wave_label = Label.new()
	_wave_label.custom_minimum_size = Vector2(165, 0)
	_wave_label.add_theme_font_size_override("font_size", 15)
	_wave_label.add_theme_color_override("font_color", UITheme.COL_TEXT)
	hbox.add_child(_wave_label)

	_hp_label = Label.new()
	_hp_label.custom_minimum_size = Vector2(125, 0)
	_hp_label.add_theme_font_size_override("font_size", 15)
	_hp_label.add_theme_color_override("font_color", UITheme.COL_GREEN)
	hbox.add_child(_hp_label)

	_gold_label = Label.new()
	_gold_label.custom_minimum_size = Vector2(115, 0)
	_gold_label.add_theme_font_size_override("font_size", 16)
	_gold_label.add_theme_color_override("font_color", UITheme.COL_AMBER)
	hbox.add_child(_gold_label)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(spacer)

	_speed_btn = Button.new()
	_speed_btn.text = "1x [F]"
	_speed_btn.custom_minimum_size = Vector2(68, 34)
	UITheme.style_button(_speed_btn)
	_speed_btn.pressed.connect(func(): speed_cycle_requested.emit())
	hbox.add_child(_speed_btn)

	_pause_btn = Button.new()
	_pause_btn.text = "PAUSE"
	_pause_btn.custom_minimum_size = Vector2(78, 34)
	UITheme.style_button(_pause_btn)
	_pause_btn.pressed.connect(func(): pause_toggle_requested.emit())
	hbox.add_child(_pause_btn)

	_mute_btn = Button.new()
	_mute_btn.custom_minimum_size = Vector2(56, 34)
	UITheme.style_button(_mute_btn)
	_mute_btn.pressed.connect(_on_toggle_mute)
	hbox.add_child(_mute_btn)

	_vol_slider = HSlider.new()
	_vol_slider.min_value = 0.0
	_vol_slider.max_value = 1.0
	_vol_slider.step = 0.05
	_vol_slider.value = AudioManager.volume
	_vol_slider.custom_minimum_size = Vector2(68, 22)
	_vol_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_vol_slider.value_changed.connect(_on_volume_changed)
	hbox.add_child(_vol_slider)

	var help_btn := Button.new()
	help_btn.text = "?"
	help_btn.tooltip_text = "Handbuch [H]"
	help_btn.custom_minimum_size = Vector2(34, 34)
	UITheme.style_button(help_btn, UITheme.COL_AMBER)
	help_btn.pressed.connect(toggle_manual)
	hbox.add_child(help_btn)

	var restart_btn := Button.new()
	restart_btn.text = "NEU"
	restart_btn.tooltip_text = "Level neu starten"
	restart_btn.custom_minimum_size = Vector2(54, 34)
	UITheme.style_button(restart_btn)
	restart_btn.pressed.connect(func(): restart_requested.emit())
	hbox.add_child(restart_btn)

	var menu_btn := Button.new()
	menu_btn.text = "KARTE"
	menu_btn.tooltip_text = "Zur Kampagnenkarte"
	menu_btn.custom_minimum_size = Vector2(68, 34)
	UITheme.style_button(menu_btn, Color(0.55, 0.36, 0.30))
	menu_btn.pressed.connect(func(): menu_requested.emit())
	hbox.add_child(menu_btn)

	_refresh_audio_ui()


func _build_sidebar() -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(1024, 56)
	panel.size = Vector2(256, 664)
	panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_PANEL, UITheme.COL_BORDER, 0, 1, 8))
	add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 5)
	panel.add_child(vbox)

	# Section 1: Towers
	var sec1 := Label.new()
	sec1.text = "VERTEIDIGUNGSTÜRME"
	sec1.add_theme_font_size_override("font_size", 12)
	sec1.add_theme_color_override("font_color", UITheme.COL_AMBER)
	vbox.add_child(sec1)

	for t_id_val in GameData.TOWER_ORDER:
		var t_id: String = str(t_id_val)
		var cfg: Dictionary = GameData.TOWERS[t_id]
		var cost := int(cfg["levels"][0]["cost"])
		var btn := Button.new()
		btn.text = ""
		btn.custom_minimum_size = Vector2(0, 34)
		UITheme.style_button(btn, cfg["accent"])
		btn.pressed.connect(func(): tower_build_requested.emit(t_id))
		vbox.add_child(btn)

		var row := HBoxContainer.new()
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row.offset_left = 6
		row.offset_right = -6
		row.offset_top = 2
		row.offset_bottom = -2
		row.add_theme_constant_override("separation", 7)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(row)

		var ico := WeaponIconScript.new()
		ico.custom_minimum_size = Vector2(26, 26)
		ico.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ico.configure("turret", t_id, 1, false, true)
		row.add_child(ico)

		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.add_theme_color_override("font_color", UITheme.COL_TEXT)
		lbl.text = "[%s] %s – $%d" % [str(cfg["hotkey"]), str(cfg["short_name"]), cost]
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(lbl)

		_tower_btns[t_id] = btn
		_tower_icons[t_id] = ico
		_tower_labels[t_id] = lbl

	vbox.add_child(HSeparator.new())

	# Section 2: Special Abilities
	var sec2 := Label.new()
	sec2.text = "SPEZIALFÄHIGKEITEN"
	sec2.add_theme_font_size_override("font_size", 12)
	sec2.add_theme_color_override("font_color", UITheme.COL_AMBER)
	vbox.add_child(sec2)

	var ab_hbox := HBoxContainer.new()
	ab_hbox.add_theme_constant_override("separation", 5)
	vbox.add_child(ab_hbox)

	for ab_id_val in GameData.ABILITY_ORDER:
		var ab_id: String = str(ab_id_val)
		var cfg: Dictionary = GameData.ABILITIES[ab_id]
		var btn := Button.new()
		btn.text = ""
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 50)
		btn.tooltip_text = str(cfg["desc"])
		UITheme.style_button(btn, cfg["accent"])
		btn.pressed.connect(func(): ability_requested.emit(ab_id))
		ab_hbox.add_child(btn)

		var av := VBoxContainer.new()
		av.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		av.offset_left = 2
		av.offset_right = -2
		av.offset_top = 2
		av.offset_bottom = -2
		av.alignment = BoxContainer.ALIGNMENT_CENTER
		av.add_theme_constant_override("separation", 1)
		av.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(av)

		var a_ico := WeaponIconScript.new()
		a_ico.custom_minimum_size = Vector2(22, 22)
		a_ico.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		a_ico.configure("symbol", ab_id, 1, false, false)
		av.add_child(a_ico)

		var a_lbl := Label.new()
		a_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		a_lbl.add_theme_font_size_override("font_size", 10)
		a_lbl.add_theme_color_override("font_color", UITheme.COL_TEXT)
		a_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		av.add_child(a_lbl)

		_ability_btns[ab_id] = btn
		_ability_icons[ab_id] = a_ico
		_ability_labels[ab_id] = a_lbl

	vbox.add_child(HSeparator.new())

	# Section 3: Next Wave & Early Call
	var sec3 := Label.new()
	sec3.text = "NÄCHSTE WELLE"
	sec3.add_theme_font_size_override("font_size", 12)
	sec3.add_theme_color_override("font_color", UITheme.COL_AMBER)
	vbox.add_child(sec3)

	_wave_preview_label = Label.new()
	_wave_preview_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_wave_preview_label.custom_minimum_size = Vector2(0, 28)
	_wave_preview_label.add_theme_font_size_override("font_size", 11)
	_wave_preview_label.add_theme_color_override("font_color", UITheme.COL_TEXT)
	vbox.add_child(_wave_preview_label)

	_early_wave_btn = Button.new()
	_early_wave_btn.custom_minimum_size = Vector2(0, 30)
	_early_wave_btn.add_theme_font_size_override("font_size", 12)
	UITheme.style_button(_early_wave_btn, UITheme.COL_GREEN, Color(0.20, 0.28, 0.20))
	_early_wave_btn.pressed.connect(func(): call_early_wave_requested.emit())
	vbox.add_child(_early_wave_btn)

	vbox.add_child(HSeparator.new())

	# Section 4: Context Inspector
	var insp_panel := PanelContainer.new()
	insp_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	insp_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_PANEL_ALT, UITheme.COL_BORDER, 4, 1, 8))
	vbox.add_child(insp_panel)

	var insp_vbox := VBoxContainer.new()
	insp_vbox.add_theme_constant_override("separation", 6)
	insp_panel.add_child(insp_vbox)

	var insp_head := HBoxContainer.new()
	insp_head.add_theme_constant_override("separation", 8)
	insp_vbox.add_child(insp_head)

	_inspector_icon = WeaponIconScript.new()
	_inspector_icon.custom_minimum_size = Vector2(30, 30)
	_inspector_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_inspector_icon.visible = false
	insp_head.add_child(_inspector_icon)

	_inspector_title = Label.new()
	_inspector_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_inspector_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_inspector_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_inspector_title.add_theme_font_size_override("font_size", 13)
	_inspector_title.add_theme_color_override("font_color", UITheme.COL_AMBER)
	insp_head.add_child(_inspector_title)

	_inspector_body = Label.new()
	_inspector_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_inspector_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_inspector_body.add_theme_font_size_override("font_size", 11)
	_inspector_body.add_theme_color_override("font_color", UITheme.COL_TEXT)
	insp_vbox.add_child(_inspector_body)

	_inspector_actions = VBoxContainer.new()
	_inspector_actions.add_theme_constant_override("separation", 5)
	insp_vbox.add_child(_inspector_actions)

	_upgrade_btn = Button.new()
	_upgrade_btn.add_theme_font_size_override("font_size", 12)
	UITheme.style_button(_upgrade_btn, UITheme.COL_GREEN, Color(0.20, 0.28, 0.20))
	_upgrade_btn.pressed.connect(func(): upgrade_selected_requested.emit())
	_inspector_actions.add_child(_upgrade_btn)

	_priority_btn = Button.new()
	_priority_btn.add_theme_font_size_override("font_size", 11)
	UITheme.style_button(_priority_btn, UITheme.COL_CYAN)
	_priority_btn.pressed.connect(func(): priority_cycle_requested.emit())
	_inspector_actions.add_child(_priority_btn)

	_sell_btn = Button.new()
	_sell_btn.add_theme_font_size_override("font_size", 11)
	UITheme.style_button(_sell_btn, UITheme.COL_RED, Color(0.28, 0.18, 0.17))
	_sell_btn.pressed.connect(func(): sell_selected_requested.emit())
	_inspector_actions.add_child(_sell_btn)

	_obs_target_btn = Button.new()
	_obs_target_btn.add_theme_font_size_override("font_size", 12)
	UITheme.style_button(_obs_target_btn, UITheme.COL_RED, Color(0.30, 0.18, 0.16))
	_obs_target_btn.pressed.connect(func(): toggle_obstacle_target_requested.emit())
	_inspector_actions.add_child(_obs_target_btn)


func _build_bottom_bar() -> void:
	var bar := PanelContainer.new()
	bar.position = Vector2(0, 696)
	bar.size = Vector2(1024, 24)
	bar.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.11, 0.12, 0.11, 0.98), UITheme.COL_BORDER, 0, 1, 3))
	add_child(bar)

	_status_label = Label.new()
	_status_label.text = "Klicke auf freie Felder/Türme fürs Radial-Menü  •  Klicke auf Hindernisse zum Zerstören  •  [1-4] Turm  •  [Q/W/E] Fähigkeiten  •  [N] Welle  •  [Leertaste] Pause"
	_status_label.add_theme_font_size_override("font_size", 11)
	_status_label.add_theme_color_override("font_color", UITheme.COL_TEXT_DIM)
	bar.add_child(_status_label)


func _build_overlays() -> void:
	# Non-blocking Pause ribbon at top center of playfield (allows building while paused!)
	_pause_banner = PanelContainer.new()
	_pause_banner.position = Vector2(332, 64)
	_pause_banner.size = Vector2(360, 34)
	_pause_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pause_banner.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.16, 0.15, 0.11, 0.90), UITheme.COL_AMBER, 4, 2, 5))
	_pause_banner.visible = false
	add_child(_pause_banner)

	var p_lbl := Label.new()
	p_lbl.text = "⏸  PAUSIERT  –  Bauen & Upgraden aktiv"
	p_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p_lbl.add_theme_font_size_override("font_size", 13)
	p_lbl.add_theme_color_override("font_color", UITheme.COL_AMBER)
	_pause_banner.add_child(p_lbl)

	# Victory / Defeat modal
	_result_overlay = PanelContainer.new()
	_result_overlay.position = Vector2(282, 170)
	_result_overlay.size = Vector2(460, 350)
	_result_overlay.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.12, 0.13, 0.12, 0.98), UITheme.COL_AMBER, 8, 2, 22))
	_result_overlay.visible = false
	add_child(_result_overlay)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 12)
	_result_overlay.add_child(rv)

	_result_title = Label.new()
	_result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_title.add_theme_font_size_override("font_size", 28)
	rv.add_child(_result_title)

	_result_stars = Label.new()
	_result_stars.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_stars.add_theme_font_size_override("font_size", 34)
	_result_stars.add_theme_color_override("font_color", UITheme.COL_AMBER)
	rv.add_child(_result_stars)

	_result_stats = Label.new()
	_result_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result_stats.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_result_stats.add_theme_font_size_override("font_size", 14)
	_result_stats.add_theme_color_override("font_color", UITheme.COL_TEXT)
	rv.add_child(_result_stats)

	var r_btns := HBoxContainer.new()
	r_btns.alignment = BoxContainer.ALIGNMENT_CENTER
	r_btns.add_theme_constant_override("separation", 10)
	rv.add_child(r_btns)

	_result_next_btn = Button.new()
	_result_next_btn.text = "NÄCHSTE MISSION ▶"
	_result_next_btn.custom_minimum_size = Vector2(165, 42)
	UITheme.style_button(_result_next_btn, UITheme.COL_GREEN, Color(0.22, 0.32, 0.22))
	_result_next_btn.pressed.connect(func(): next_level_requested.emit())
	r_btns.add_child(_result_next_btn)

	var r_retry := Button.new()
	r_retry.text = "WIEDERHOLEN"
	r_retry.custom_minimum_size = Vector2(125, 42)
	UITheme.style_button(r_retry, UITheme.COL_AMBER)
	r_retry.pressed.connect(func(): restart_requested.emit())
	r_btns.add_child(r_retry)

	var r_menu := Button.new()
	r_menu.text = "KARTE / HANGAR"
	r_menu.custom_minimum_size = Vector2(138, 42)
	UITheme.style_button(r_menu, UITheme.COL_AMBER)
	r_menu.pressed.connect(func(): menu_requested.emit())
	r_btns.add_child(r_menu)

	# Manual / Handbuch modal
	_manual_overlay = PanelContainer.new()
	_manual_overlay.position = Vector2(160, 80)
	_manual_overlay.size = Vector2(780, 560)
	_manual_overlay.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.12, 0.13, 0.12, 0.98), UITheme.COL_AMBER, 8, 2, 18))
	_manual_overlay.visible = false
	add_child(_manual_overlay)

	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", 10)
	_manual_overlay.add_child(mv)

	var mh := HBoxContainer.new()
	mv.add_child(mh)

	var mt := Label.new()
	mt.text = "FELDHANDBUCH – STEUERUNG & TAKTIK"
	mt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mt.add_theme_font_size_override("font_size", 18)
	mt.add_theme_color_override("font_color", UITheme.COL_AMBER)
	mh.add_child(mt)

	var mc := Button.new()
	mc.text = "SCHLIESSEN [H / ESC]"
	UITheme.style_button(mc, UITheme.COL_AMBER)
	mc.pressed.connect(toggle_manual)
	mh.add_child(mc)

	var mscroll := ScrollContainer.new()
	mscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mv.add_child(mscroll)

	var ml := Label.new()
	ml.text = UITheme.build_manual_text()
	ml.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ml.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ml.add_theme_font_size_override("font_size", 13)
	ml.add_theme_color_override("font_color", UITheme.COL_TEXT)
	mscroll.add_child(ml)


func toggle_manual() -> void:
	AudioManager.play_sfx("ui_click", 0.7, 0.0)
	_manual_overlay.visible = not _manual_overlay.visible


func is_manual_open() -> bool:
	return _manual_overlay.visible


func close_manual() -> void:
	_manual_overlay.visible = false


func set_level_header(level: Dictionary, diff_cfg: Dictionary) -> void:
	_lvl_label.text = "OP %02d: %s" % [int(level["id"]), str(level["name"]).to_upper()]
	_diff_label.text = "[%s]" % str(diff_cfg["name"]).to_upper()
	_diff_label.add_theme_color_override("font_color", diff_cfg["color"])


func update_hud(state: Dictionary) -> void:
	var gold: int = int(state["gold"])
	var hp: int = int(state["bunker_hp"])
	var max_hp: int = int(state["bunker_max_hp"])
	var cur_wave: int = int(state["current_wave"])
	var tot_waves: int = int(state["total_waves"])
	var wave_state: String = str(state["wave_state"])
	var countdown: float = float(state["countdown"])
	var speed: float = float(state["game_speed"])
	var paused: bool = bool(state["paused"])
	var build_id: String = str(state["build_tower_id"])
	var active_ab: String = str(state["active_ability_id"])
	var ab_cds: Dictionary = state["ability_cooldowns"]
	var active_mines: int = int(state["active_mines"])

	# Top bar counters
	if wave_state == "ready":
		_wave_label.text = "Bereit: 0 / %d" % tot_waves
	elif wave_state == "between":
		_wave_label.text = "Welle %d/%d  (%ds)" % [cur_wave, tot_waves, int(ceil(countdown))]
	else:
		_wave_label.text = "Welle %d / %d" % [cur_wave, tot_waves]

	_hp_label.text = "BUNKER: %d/%d" % [hp, max_hp]
	var hp_ratio := float(hp) / float(maxi(1, max_hp))
	_hp_label.add_theme_color_override("font_color", UITheme.COL_GREEN if hp_ratio > 0.5 else (UITheme.COL_AMBER if hp_ratio > 0.25 else UITheme.COL_RED))
	_gold_label.text = "BUDGET: $%d" % gold

	_speed_btn.text = "%dx [F]" % int(round(speed))
	_pause_btn.text = "WEITER" if paused else "PAUSE"
	_pause_banner.visible = paused and not _result_overlay.visible

	# Tower build buttons (gated by mission unlock!)
	var mission_id: int = int(state.get("mission_id", 1))
	for t_id in GameData.TOWER_ORDER:
		var btn: Button = _tower_btns[t_id]
		var ico: WeaponIconScript = _tower_icons[t_id]
		var lbl: Label = _tower_labels[t_id]
		var cfg: Dictionary = GameData.TOWERS[t_id]
		var avail := GameData.is_tower_available_in_mission(t_id, mission_id)
		var cost := int(cfg["levels"][0]["cost"])
		ico.configure("turret", t_id, 1, not avail, true)
		if not avail:
			var req_m: int = int(GameData.TOWER_UNLOCK_MISSION.get(t_id, 1))
			lbl.text = "[%s] %s  (Ab M%d)" % [str(cfg["hotkey"]), str(cfg["short_name"]), req_m]
			lbl.add_theme_color_override("font_color", Color(0.55, 0.56, 0.53))
			btn.disabled = true
			UITheme.style_button(btn, Color(0.28, 0.29, 0.27), Color(0.14, 0.15, 0.14))
		else:
			lbl.text = "[%s] %s – $%d" % [str(cfg["hotkey"]), str(cfg["short_name"]), cost]
			lbl.add_theme_color_override("font_color", UITheme.COL_TEXT if gold >= cost else Color(0.62, 0.60, 0.56))
			btn.disabled = gold < cost
			if build_id == t_id:
				UITheme.style_button(btn, UITheme.COL_AMBER, Color(0.28, 0.30, 0.20))
			else:
				UITheme.style_button(btn, cfg["accent"], Color(0.20, 0.22, 0.20))

	# Abilities (gated by mission unlock!)
	for ab_id in GameData.ABILITY_ORDER:
		var btn: Button = _ability_btns[ab_id]
		var a_ico: WeaponIconScript = _ability_icons[ab_id]
		var a_lbl: Label = _ability_labels[ab_id]
		var cfg: Dictionary = GameData.get_effective_ability_stats(ab_id)
		var avail := GameData.is_ability_available_in_mission(ab_id, mission_id)
		var cd := float(ab_cds.get(ab_id, 0.0))
		var at_mine_cap: bool = (ab_id == "mine" and active_mines >= int(cfg.get("max_active", 6)))
		a_ico.configure("symbol", ab_id, 1, not avail, false)
		if not avail:
			var req_m: int = int(GameData.ABILITY_UNLOCK_MISSION.get(ab_id, 2))
			a_lbl.text = "[%s] Ab M%d" % [str(cfg["hotkey"]), req_m]
			a_lbl.add_theme_color_override("font_color", Color(0.54, 0.55, 0.52))
			btn.disabled = true
			UITheme.style_button(btn, Color(0.26, 0.27, 0.26), Color(0.14, 0.15, 0.14))
			continue
		if cd > 0.05:
			a_lbl.text = "[%s] %ds" % [str(cfg["hotkey"]), int(ceil(cd))]
			a_lbl.add_theme_color_override("font_color", Color(0.64, 0.64, 0.60))
			btn.disabled = true
		elif at_mine_cap:
			a_lbl.text = "[%s] MAX" % str(cfg["hotkey"])
			a_lbl.add_theme_color_override("font_color", Color(0.76, 0.64, 0.36))
			btn.disabled = true
		else:
			var extra: String = " %d/6" % active_mines if ab_id == "mine" else ""
			a_lbl.text = "[%s] %s%s" % [str(cfg["hotkey"]), str(cfg["name"]).left(4), extra]
			a_lbl.add_theme_color_override("font_color", UITheme.COL_TEXT)
			btn.disabled = false

		if active_ab == ab_id:
			UITheme.style_button(btn, UITheme.COL_AMBER, Color(0.32, 0.28, 0.16))
		else:
			UITheme.style_button(btn, cfg["accent"], Color(0.19, 0.21, 0.20))

	# Next wave preview & early call button
	var preview: Array = state["next_wave_preview"]
	if preview.is_empty():
		_wave_preview_label.text = "Letzte Welle läuft – halte die Linie!"
	else:
		var parts: Array = []
		for item in preview:
			parts.append("%dx %s" % [int(item["count"]), str(item["name"])])
		_wave_preview_label.text = ", ".join(parts)

	var can_early: bool = bool(state["can_call_early"])
	var early_bonus: int = int(state["early_bonus"])
	if can_early:
		_early_wave_btn.disabled = false
		if wave_state == "ready":
			_early_wave_btn.text = "ANGRIFF STARTEN [N] ▶"
		else:
			_early_wave_btn.text = "WELLE STARTEN [N] (+$%d)" % early_bonus
	elif wave_state == "done":
		_early_wave_btn.disabled = true
		_early_wave_btn.text = "ALLE WELLEN ABGEWEHRT"
	else:
		_early_wave_btn.disabled = true
		_early_wave_btn.text = "WELLE AKTIV..."

	# Context Inspector
	_update_inspector(state)


func _update_inspector(state: Dictionary) -> void:
	var gold: int = int(state["gold"])
	var sel_tower_raw: Variant = state["selected_tower"]
	var sel_obs_raw: Variant = state["selected_obstacle"]
	var sel_tower: TowerScript = sel_tower_raw as TowerScript if is_instance_valid(sel_tower_raw) else null
	var sel_obs: ObstacleScript = sel_obs_raw as ObstacleScript if is_instance_valid(sel_obs_raw) else null
	var build_id: String = str(state["build_tower_id"])
	var active_ab: String = str(state["active_ability_id"])

	_upgrade_btn.visible = false
	_priority_btn.visible = false
	_sell_btn.visible = false
	_obs_target_btn.visible = false

	if is_instance_valid(sel_tower):
		var cfg: Dictionary = sel_tower.get_config()
		var cur: Dictionary = sel_tower.get_level_stats()
		_inspector_icon.visible = true
		_inspector_icon.configure("turret", sel_tower.tower_id, sel_tower.level, false, true)
		_inspector_title.text = "%s (Stufe %d/3)" % [str(cfg["short_name"]), int(sel_tower.level)]

		if sel_tower.tower_id == "radar":
			_inspector_body.text = "Passives Taktik-Radar\nSchadens-Aura: +%d%%\nReichweiten-Aura: +%d%%\nWirkungsradius: %d px" % [
				int(round(float(cur["buff_dmg"]) * 100.0)),
				int(round(float(cur["buff_rng"]) * 100.0)),
				int(cur["range"]),
			]
		else:
			var dmg_line: String = "Schaden: %d (%s)" % [int(cur["damage"]), str(GameData.DAMAGE_TYPE_NAMES.get(cfg["damage_type"], ""))]
			var rate_line: String = "Rate: %.2f/s  •  Reichw.: %d" % [float(cur["fire_rate"]), int(cur["range"])]
			var extra_line := ""
			if sel_tower.tower_id == "cannon":
				extra_line = "Flächenradius: %d px\n" % int(cur["splash"])
			elif sel_tower.tower_id == "slow":
				extra_line = "Tempo: -%d%%  •  +%d%% Schd.\n" % [
					int(round((1.0 - float(cur["slow_factor"])) * 100.0)),
					int(round(float(cur.get("vuln", 0.15)) * 100.0)),
				]
			var buff_str: String = " (+%d%% Radar)" % int(round(sel_tower.radar_dmg_bonus * 100.0)) if sel_tower.radar_dmg_bonus > 0.001 else ""
			_inspector_body.text = "%s%s\n%s\n%sAbschüsse: %d" % [dmg_line, buff_str, rate_line, extra_line, int(sel_tower.kills)]

		_upgrade_btn.visible = true
		if sel_tower.can_upgrade():
			var u_cost: int = sel_tower.get_upgrade_cost()
			_upgrade_btn.text = "UPGRADE ST.%d [U]  ($%d)" % [sel_tower.level + 1, u_cost]
			_upgrade_btn.disabled = gold < u_cost
		elif sel_tower.is_next_tier_locked_in_hangar():
			_upgrade_btn.text = "STUFE %d IM HANGAR KAUFEN" % (sel_tower.level + 1)
			_upgrade_btn.disabled = true
		else:
			_upgrade_btn.text = "MAX-STUFE (3/3) ERREICHT"
			_upgrade_btn.disabled = true

		if sel_tower.tower_id != "slow" and sel_tower.tower_id != "radar":
			_priority_btn.visible = true
			_priority_btn.text = "Ziel: %s" % str(GameData.TARGET_PRIORITY_NAMES.get(sel_tower.target_priority, "Erster"))

		_sell_btn.visible = true
		_sell_btn.text = "VERKAUFEN [S]  (+$%d)" % sel_tower.get_sell_value()

	elif is_instance_valid(sel_obs) and sel_obs.hp > 0.0:
		_inspector_icon.visible = false
		_inspector_title.text = "HINDERNIS: %s" % str(sel_obs.display_name).to_upper()
		_inspector_body.text = "Struktur-HP: %d / %d\nRäumungs-Bonus: +$%d\n\nMarkiere das Hindernis, damit nahe Türme es beschießen und den Bauplatz freiräumen." % [
			int(ceil(sel_obs.hp)), int(sel_obs.max_hp), int(sel_obs.reward)
		]
		_obs_target_btn.visible = true
		if sel_obs.is_targeted:
			_obs_target_btn.text = "ZIELMARKIERUNG AUFHEBEN"
			UITheme.style_button(_obs_target_btn, UITheme.COL_AMBER, Color(0.28, 0.25, 0.16))
		else:
			_obs_target_btn.text = "ALS ZIEL MARKIEREN"
			UITheme.style_button(_obs_target_btn, UITheme.COL_RED, Color(0.32, 0.17, 0.15))

	elif build_id != "" and GameData.TOWERS.has(build_id):
		var cfg: Dictionary = GameData.TOWERS[build_id]
		var lv1: Dictionary = cfg["levels"][0]
		_inspector_icon.visible = true
		_inspector_icon.configure("turret", build_id, 1, false, true)
		_inspector_title.text = "BAUEN: %s" % str(cfg["name"]).to_upper()
		_inspector_body.text = "Kosten: $%d\nSchaden: %d  •  Rate: %.2f/s\nReichweite: %d px\nRolle: %s\n\nLinksklick auf freies Feld zum Platzieren.\nShift+Klick für Mehrfachbau  •  Rechtsklick/Esc: Abbruch." % [
			int(lv1["cost"]), int(lv1["damage"]), float(lv1["fire_rate"]), int(lv1["range"]), str(cfg["role"])
		]

	elif active_ab != "" and GameData.ABILITIES.has(active_ab):
		var cfg: Dictionary = GameData.ABILITIES[active_ab]
		_inspector_icon.visible = true
		_inspector_icon.configure("symbol", active_ab, 1, false, true)
		_inspector_title.text = "FÄHIGKEIT: %s" % str(cfg["name"]).to_upper()
		_inspector_body.text = "%s\n\nWirkungsradius: %d px\nCooldown: %ds\n\nLinksklick auf Spielfeld zum Auslösen.\nRechtsklick / Esc zum Abbrechen." % [
			str(cfg["desc"]), int(cfg["radius"]), int(cfg["cooldown"])
		]

	else:
		_inspector_icon.visible = false
		_inspector_title.text = "KOMMANDO-INFO"
		_inspector_body.text = "%s\n\n• Klick auf freies Feld → Radial-Baumenü\n• MG: +35%% Infanterie, schwach vs. Panzer\n• Kanone: Flächenschaden & +50%% Hindernisse\n• PaK: +75%% vs. Schwere Panzer\n• Radar: Verlangsamt & +15–30%% Schaden" % str(state["briefing"])


func show_result(victory: bool, stars: int, stats_text: String, has_next_level: bool) -> void:
	_pause_banner.visible = false
	_result_overlay.visible = true
	if victory:
		_result_title.text = "OPERATION ERFOLGREICH!"
		_result_title.add_theme_color_override("font_color", UITheme.COL_GREEN)
		var s_str := ""
		for i in range(3):
			s_str += "★ " if i < stars else "☆ "
		_result_stars.text = s_str.strip_edges()
		_result_next_btn.visible = has_next_level
	else:
		_result_title.text = "BUNKER GEFALLEN!"
		_result_title.add_theme_color_override("font_color", UITheme.COL_RED)
		_result_stars.text = "✕  ✕  ✕"
		_result_next_btn.visible = false
	_result_stats.text = stats_text


func hide_result() -> void:
	_result_overlay.visible = false


func set_status_message(msg: String) -> void:
	_status_label.text = msg


func _on_toggle_mute() -> void:
	AudioManager.toggle_mute()
	_refresh_audio_ui()
	if not AudioManager.muted:
		AudioManager.play_sfx("ui_click", 0.7, 0.0)


func _on_volume_changed(val: float) -> void:
	AudioManager.set_volume(val)
	if AudioManager.muted and val > 0.0:
		AudioManager.set_muted(false)
	_refresh_audio_ui()


func _refresh_audio_ui() -> void:
	_mute_btn.text = "AUS" if AudioManager.muted else "TON"
