extends Control

const UITheme = preload("res://scripts/ui/ui_theme.gd")
const HangarScript = preload("res://scripts/ui/hangar_screen.gd")
const MinimapScript = preload("res://scripts/ui/mission_minimap.gd")
const WeaponIconScript = preload("res://scripts/ui/weapon_icon.gd")

var _radar_angle: float = 0.0
var _selected_level: int = 1
var _selected_diff: String = "tactician"
var _reset_confirm_pending: bool = false

var _stars_total_label: Label
var _hangar_button: Button
var _diff_buttons: Dictionary = {}
var _diff_desc_label: Label
var _level_buttons: Array = []
var _briefing_title: Label
var _briefing_desc: Label
var _briefing_meta: Label
var _footer_arsenal_box: HBoxContainer
var _start_button: Button
var _mute_button: Button
var _vol_slider: HSlider
var _reset_button: Button

# Modals
var _manual_overlay: PanelContainer
var _hangar_screen: HangarScript
var _mission_popup: PanelContainer
var _popup_title: Label
var _popup_minimap: MinimapScript
var _popup_arsenal_box: VBoxContainer
var _popup_briefing: Label
var _popup_payout: Label


func _ready() -> void:
	_selected_diff = GameData.selected_difficulty
	_selected_level = clampi(GameData.selected_level_id, 1, SaveManager.get_unlocked_level())
	_build_ui()
	_refresh_all()


func _process(delta: float) -> void:
	_radar_angle = fmod(_radar_angle + delta * 0.45, TAU)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.10, 0.11, 0.10))
	var step := 48.0
	var grid_col := Color(0.20, 0.22, 0.20, 0.32)
	var x := 0.0
	while x < size.x:
		draw_line(Vector2(x, 0), Vector2(x, size.y), grid_col, 1.0)
		x += step
	var y := 0.0
	while y < size.y:
		draw_line(Vector2(0, y), Vector2(size.x, y), grid_col, 1.0)
		y += step

	var center := Vector2(size.x * 0.5, size.y * 0.54)
	for r: float in [160.0, 290.0, 420.0]:
		draw_arc(center, r, 0.0, TAU, 64, Color(0.32, 0.38, 0.30, 0.16), 1.2)
	var sweep_end := center + Vector2(cos(_radar_angle), sin(_radar_angle)) * 430.0
	draw_line(center, sweep_end, Color(0.45, 0.65, 0.42, 0.20), 2.0)


func _build_ui() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	add_child(margin)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 12)
	margin.add_child(root_vbox)

	# 1. HEADER BAR
	var header_panel := PanelContainer.new()
	header_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_PANEL, UITheme.COL_BORDER, 6, 2, 12))
	root_vbox.add_child(header_panel)

	var header_hbox := HBoxContainer.new()
	header_hbox.add_theme_constant_override("separation", 12)
	header_panel.add_child(header_hbox)

	var title_vbox := VBoxContainer.new()
	title_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_hbox.add_child(title_vbox)

	var title_lbl := Label.new()
	title_lbl.text = "TACTICAL DEFENSE"
	title_lbl.add_theme_font_size_override("font_size", 28)
	title_lbl.add_theme_color_override("font_color", UITheme.COL_AMBER)
	title_vbox.add_child(title_lbl)

	var sub_lbl := Label.new()
	sub_lbl.text = "15 OPERATIONEN  •  HANGAR-FORSCHUNG  •  5 WAFFENTYPEN  •  ZERSTÖRBARES GELÄNDE"
	sub_lbl.add_theme_font_size_override("font_size", 11)
	sub_lbl.add_theme_color_override("font_color", UITheme.COL_TEXT_DIM)
	title_vbox.add_child(sub_lbl)

	var right_controls := HBoxContainer.new()
	right_controls.add_theme_constant_override("separation", 8)
	right_controls.alignment = BoxContainer.ALIGNMENT_END
	header_hbox.add_child(right_controls)

	_stars_total_label = Label.new()
	_stars_total_label.add_theme_font_size_override("font_size", 16)
	_stars_total_label.add_theme_color_override("font_color", UITheme.COL_AMBER)
	right_controls.add_child(_stars_total_label)

	_hangar_button = Button.new()
	_hangar_button.custom_minimum_size = Vector2(170, 38)
	_hangar_button.add_theme_font_size_override("font_size", 15)
	UITheme.style_button(_hangar_button, Color(0.54, 0.86, 0.42), Color(0.22, 0.30, 0.20))
	_hangar_button.pressed.connect(_open_hangar)
	right_controls.add_child(_hangar_button)

	_mute_button = Button.new()
	_mute_button.custom_minimum_size = Vector2(74, 34)
	UITheme.style_button(_mute_button)
	_mute_button.pressed.connect(_on_toggle_mute)
	right_controls.add_child(_mute_button)

	_vol_slider = HSlider.new()
	_vol_slider.min_value = 0.0
	_vol_slider.max_value = 1.0
	_vol_slider.step = 0.05
	_vol_slider.value = AudioManager.volume
	_vol_slider.custom_minimum_size = Vector2(78, 22)
	_vol_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_vol_slider.value_changed.connect(_on_volume_changed)
	right_controls.add_child(_vol_slider)

	var manual_btn := Button.new()
	manual_btn.text = "HANDBUCH"
	manual_btn.custom_minimum_size = Vector2(96, 34)
	UITheme.style_button(manual_btn, UITheme.COL_AMBER)
	manual_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click", 0.7, 0.0)
		_manual_overlay.visible = true
	)
	right_controls.add_child(manual_btn)

	_reset_button = Button.new()
	_reset_button.text = "RESET"
	_reset_button.custom_minimum_size = Vector2(68, 34)
	UITheme.style_button(_reset_button, Color(0.55, 0.30, 0.28))
	_reset_button.pressed.connect(_on_reset_pressed)
	right_controls.add_child(_reset_button)

	# 2. DIFFICULTY SELECTOR BAR
	var diff_panel := PanelContainer.new()
	diff_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_PANEL_ALT, UITheme.COL_BORDER, 5, 1, 8))
	root_vbox.add_child(diff_panel)

	var diff_hbox := HBoxContainer.new()
	diff_hbox.add_theme_constant_override("separation", 12)
	diff_panel.add_child(diff_hbox)

	var diff_lbl := Label.new()
	diff_lbl.text = "SCHWIERIGKEITSGRAD:"
	diff_lbl.add_theme_font_size_override("font_size", 13)
	diff_lbl.add_theme_color_override("font_color", UITheme.COL_TEXT_DIM)
	diff_hbox.add_child(diff_lbl)

	for diff_id_val in GameData.DIFFICULTY_ORDER:
		var diff_id: String = str(diff_id_val)
		var cfg: Dictionary = GameData.DIFFICULTIES[diff_id]
		var btn := Button.new()
		btn.text = str(cfg["name"]).to_upper()
		btn.custom_minimum_size = Vector2(118, 30)
		btn.pressed.connect(_on_select_difficulty.bind(diff_id))
		diff_hbox.add_child(btn)
		_diff_buttons[diff_id] = btn

	_diff_desc_label = Label.new()
	_diff_desc_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_diff_desc_label.add_theme_font_size_override("font_size", 13)
	_diff_desc_label.add_theme_color_override("font_color", UITheme.COL_TEXT)
	diff_hbox.add_child(_diff_desc_label)

	# 3. 15-LEVEL CAMPAIGN GRID (5 x 3)
	var grid_panel := PanelContainer.new()
	grid_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.13, 0.14, 0.13, 0.94), UITheme.COL_BORDER, 6, 1, 12))
	root_vbox.add_child(grid_panel)

	var grid := GridContainer.new()
	grid.columns = 5
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	grid_panel.add_child(grid)

	_level_buttons.clear()
	for i in range(1, 16):
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.add_theme_font_size_override("font_size", 13)
		btn.pressed.connect(_on_level_card_pressed.bind(i))
		grid.add_child(btn)
		_level_buttons.append(btn)

	# 4. MISSION FOOTER BAR
	var footer_panel := PanelContainer.new()
	footer_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_PANEL, UITheme.COL_BORDER_ACCENT, 6, 2, 12))
	root_vbox.add_child(footer_panel)

	var footer_hbox := HBoxContainer.new()
	footer_hbox.add_theme_constant_override("separation", 16)
	footer_panel.add_child(footer_hbox)

	var brief_vbox := VBoxContainer.new()
	brief_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brief_vbox.add_theme_constant_override("separation", 3)
	footer_hbox.add_child(brief_vbox)

	_briefing_title = Label.new()
	_briefing_title.add_theme_font_size_override("font_size", 19)
	_briefing_title.add_theme_color_override("font_color", UITheme.COL_AMBER)
	brief_vbox.add_child(_briefing_title)

	_briefing_desc = Label.new()
	_briefing_desc.add_theme_font_size_override("font_size", 13)
	_briefing_desc.add_theme_color_override("font_color", UITheme.COL_TEXT)
	brief_vbox.add_child(_briefing_desc)

	_briefing_meta = Label.new()
	_briefing_meta.add_theme_font_size_override("font_size", 12)
	_briefing_meta.add_theme_color_override("font_color", UITheme.COL_TEXT_DIM)
	brief_vbox.add_child(_briefing_meta)

	var arsenal_strip := VBoxContainer.new()
	arsenal_strip.alignment = BoxContainer.ALIGNMENT_CENTER
	arsenal_strip.add_theme_constant_override("separation", 4)
	footer_hbox.add_child(arsenal_strip)

	var strip_lbl := Label.new()
	strip_lbl.text = "VERFÜGBARE WAFFEN"
	strip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	strip_lbl.add_theme_font_size_override("font_size", 10)
	strip_lbl.add_theme_color_override("font_color", UITheme.COL_TEXT_DIM)
	arsenal_strip.add_child(strip_lbl)

	_footer_arsenal_box = HBoxContainer.new()
	_footer_arsenal_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_footer_arsenal_box.add_theme_constant_override("separation", 5)
	arsenal_strip.add_child(_footer_arsenal_box)

	_start_button = Button.new()
	_start_button.text = "MISSION ANSEHEN ▶"
	_start_button.custom_minimum_size = Vector2(235, 58)
	_start_button.add_theme_font_size_override("font_size", 17)
	UITheme.style_button(_start_button, UITheme.COL_AMBER, Color(0.28, 0.34, 0.24))
	_start_button.pressed.connect(_open_mission_popup)
	footer_hbox.add_child(_start_button)

	# 5. MISSION BRIEFING POPUP (Authentic Screenshot 2 Layout: Mini-Map + Verfügbares Arsenal + START!)
	_build_mission_popup()

	# 6. MANUAL MODAL
	_build_manual_modal()

	# 7. HANGAR FULL-SCREEN OVERLAY (Authentic Screenshot 1 Layout!)
	_hangar_screen = HangarScript.new()
	_hangar_screen.visible = false
	_hangar_screen.closed.connect(_on_hangar_closed)
	add_child(_hangar_screen)


func _build_mission_popup() -> void:
	_mission_popup = PanelContainer.new()
	_mission_popup.position = Vector2(180, 95)
	_mission_popup.size = Vector2(920, 530)
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color(0.89, 0.88, 0.82, 0.99)
	plate.border_color = Color(0.22, 0.24, 0.22)
	plate.set_border_width_all(6)
	plate.set_corner_radius_all(10)
	plate.content_margin_left = 22
	plate.content_margin_right = 22
	plate.content_margin_top = 18
	plate.content_margin_bottom = 18
	_mission_popup.add_theme_stylebox_override("panel", plate)
	_mission_popup.visible = false
	add_child(_mission_popup)

	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 12)
	_mission_popup.add_child(pv)

	var head := HBoxContainer.new()
	pv.add_child(head)

	_popup_title = Label.new()
	_popup_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_popup_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_popup_title.add_theme_font_size_override("font_size", 28)
	_popup_title.add_theme_color_override("font_color", Color(0.14, 0.15, 0.14))
	head.add_child(_popup_title)

	var close_x := Button.new()
	close_x.text = "✕"
	close_x.custom_minimum_size = Vector2(44, 42)
	close_x.add_theme_font_size_override("font_size", 20)
	UITheme.style_button(close_x, Color(0.75, 0.24, 0.20), Color(0.24, 0.22, 0.21))
	close_x.pressed.connect(func():
		AudioManager.play_sfx("ui_click", 0.65, 0.0)
		_mission_popup.visible = false
	)
	head.add_child(close_x)

	var mid := HBoxContainer.new()
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.add_theme_constant_override("separation", 22)
	pv.add_child(mid)

	# Left: Live Mini-Map preview of exact mission terrain, bunker, roads & dense forest!
	_popup_minimap = MinimapScript.new()
	_popup_minimap.custom_minimum_size = Vector2(540, 336)
	mid.add_child(_popup_minimap)

	# Right: VERFÜGBARES ARSENAL (5 towers x 3 green/grey LED squares!)
	var right_col := VBoxContainer.new()
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.add_theme_constant_override("separation", 10)
	mid.add_child(right_col)

	var ars_lbl := Label.new()
	ars_lbl.text = "VERFÜGBARES ARSENAL:"
	ars_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ars_lbl.add_theme_font_size_override("font_size", 16)
	ars_lbl.add_theme_color_override("font_color", Color(0.14, 0.15, 0.14))
	right_col.add_child(ars_lbl)

	_popup_arsenal_box = VBoxContainer.new()
	_popup_arsenal_box.add_theme_constant_override("separation", 8)
	right_col.add_child(_popup_arsenal_box)

	right_col.add_child(HSeparator.new())

	_popup_payout = Label.new()
	_popup_payout.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_popup_payout.add_theme_font_size_override("font_size", 13)
	_popup_payout.add_theme_color_override("font_color", Color(0.16, 0.34, 0.12))
	right_col.add_child(_popup_payout)

	_popup_briefing = Label.new()
	_popup_briefing.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_popup_briefing.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_popup_briefing.add_theme_font_size_override("font_size", 12)
	_popup_briefing.add_theme_color_override("font_color", Color(0.22, 0.23, 0.21))
	right_col.add_child(_popup_briefing)

	# Bottom action bar: [HANGAR]  [  START  ]
	var bot := HBoxContainer.new()
	bot.alignment = BoxContainer.ALIGNMENT_CENTER
	bot.add_theme_constant_override("separation", 18)
	pv.add_child(bot)

	var pop_hangar := Button.new()
	pop_hangar.text = "⚒ HANGAR"
	pop_hangar.custom_minimum_size = Vector2(180, 54)
	pop_hangar.add_theme_font_size_override("font_size", 18)
	UITheme.style_button(pop_hangar, Color(0.46, 0.78, 0.36), Color(0.20, 0.26, 0.20))
	pop_hangar.pressed.connect(func():
		_mission_popup.visible = false
		_open_hangar()
	)
	bot.add_child(pop_hangar)

	var pop_start := Button.new()
	pop_start.text = "START  ▶"
	pop_start.custom_minimum_size = Vector2(260, 54)
	pop_start.add_theme_font_size_override("font_size", 24)
	UITheme.style_button(pop_start, Color(0.88, 0.68, 0.22), Color(0.24, 0.34, 0.20))
	pop_start.pressed.connect(_launch_selected_level)
	bot.add_child(pop_start)


func _build_manual_modal() -> void:
	_manual_overlay = PanelContainer.new()
	_manual_overlay.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_manual_overlay.custom_minimum_size = Vector2(820, 560)
	_manual_overlay.offset_left = -410
	_manual_overlay.offset_right = 410
	_manual_overlay.offset_top = -280
	_manual_overlay.offset_bottom = 280
	_manual_overlay.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.12, 0.13, 0.12, 0.98), UITheme.COL_AMBER, 8, 2, 18))
	_manual_overlay.visible = false
	add_child(_manual_overlay)

	var man_vbox := VBoxContainer.new()
	man_vbox.add_theme_constant_override("separation", 10)
	_manual_overlay.add_child(man_vbox)

	var man_head := HBoxContainer.new()
	man_vbox.add_child(man_head)

	var man_title := Label.new()
	man_title.text = "FELDHANDBUCH – TAKTISCHE EINWEISUNG"
	man_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	man_title.add_theme_font_size_override("font_size", 19)
	man_title.add_theme_color_override("font_color", UITheme.COL_AMBER)
	man_head.add_child(man_title)

	var close_btn := Button.new()
	close_btn.text = "SCHLIESSEN [ESC]"
	UITheme.style_button(close_btn, UITheme.COL_AMBER)
	close_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click", 0.7, 0.0)
		_manual_overlay.visible = false
	)
	man_head.add_child(close_btn)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	man_vbox.add_child(scroll)

	var man_lbl := Label.new()
	man_lbl.text = UITheme.build_manual_text()
	man_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	man_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	man_lbl.add_theme_font_size_override("font_size", 13)
	man_lbl.add_theme_color_override("font_color", UITheme.COL_TEXT)
	scroll.add_child(man_lbl)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key_event: InputEventKey = event
		if key_event.pressed and not key_event.echo:
			if key_event.keycode == KEY_ESCAPE:
				if _hangar_screen.visible:
					_hangar_screen.visible = false
					_on_hangar_closed()
					get_viewport().set_input_as_handled()
				elif _mission_popup.visible:
					_mission_popup.visible = false
					get_viewport().set_input_as_handled()
				elif _manual_overlay.visible:
					_manual_overlay.visible = false
					get_viewport().set_input_as_handled()


func _refresh_all() -> void:
	_mute_button.text = "TON: AUS" if AudioManager.muted else "TON: AN"
	_hangar_button.text = "⚒ HANGAR  ($%d)" % SaveManager.get_research_dollars()

	var diff_stars := SaveManager.get_total_stars(_selected_diff)
	var diff_name := str(GameData.DIFFICULTIES[_selected_diff]["name"])
	_stars_total_label.text = "★ %d/45 (%s)" % [diff_stars, diff_name]

	for diff_id in GameData.DIFFICULTY_ORDER:
		var btn: Button = _diff_buttons[diff_id]
		var cfg: Dictionary = GameData.DIFFICULTIES[diff_id]
		var col: Color = cfg["color"]
		if diff_id == _selected_diff:
			UITheme.style_button(btn, col, col.darkened(0.65))
		else:
			UITheme.style_button(btn, UITheme.COL_BORDER, Color(0.18, 0.19, 0.18))
	_diff_desc_label.text = str(GameData.DIFFICULTIES[_selected_diff]["desc"])

	for i in range(15):
		var lvl_id := i + 1
		var lvl := LevelData.get_level(lvl_id)
		var btn: Button = _level_buttons[i]
		var unlocked := SaveManager.is_level_unlocked(lvl_id)
		var stars := SaveManager.get_stars(lvl_id, _selected_diff)
		var star_str := ""
		for s in range(3):
			star_str += "★" if s < stars else "☆"

		var paths_arr: Array = lvl["paths"]
		var waves_arr: Array = lvl["waves"]
		var path_cnt: int = paths_arr.size()
		var wave_cnt: int = waves_arr.size()
		var status_line := star_str if unlocked else "GESPERRT"
		btn.text = "%02d  %s\n%d Wellen • %d %s\n%s" % [
			lvl_id,
			str(lvl["name"]),
			wave_cnt,
			path_cnt,
			"Front" if path_cnt == 1 else "Fronten",
			status_line,
		]
		btn.disabled = not unlocked
		if lvl_id == _selected_level and unlocked:
			UITheme.style_button(btn, UITheme.COL_AMBER, Color(0.25, 0.28, 0.22))
		elif unlocked:
			var border_c := UITheme.COL_GREEN if stars > 0 else UITheme.COL_BORDER
			UITheme.style_button(btn, border_c, Color(0.18, 0.20, 0.18))
		else:
			UITheme.style_button(btn, Color(0.22, 0.23, 0.22), Color(0.13, 0.14, 0.13))

	var sel := LevelData.get_level(_selected_level)
	var diff_cfg: Dictionary = GameData.DIFFICULTIES[_selected_diff]
	var start_gold := int(round(float(sel["start_gold"]) * float(diff_cfg["gold_mult"])))
	var sel_paths: Array = sel["paths"]
	var sel_waves: Array = sel["waves"]
	var max_pay := SaveManager.compute_mission_max_payout(_selected_level, _selected_diff)

	_briefing_title.text = "MISSION %02d: %s" % [_selected_level, str(sel["name"]).to_upper()]
	_briefing_desc.text = str(sel["briefing"])
	_briefing_meta.text = "Wellen: %d   •   Fronten: %d   •   Startbudget: $%d   •   Bunker-HP: %d   •   Hangar-Prämie (3★): $%d" % [
		sel_waves.size(), sel_paths.size(), start_gold, int(diff_cfg["bunker_hp"]), max_pay
	]
	_refresh_footer_arsenal(_selected_level)
	_start_button.disabled = not SaveManager.is_level_unlocked(_selected_level)


func _refresh_footer_arsenal(mission_id: int) -> void:
	for c in _footer_arsenal_box.get_children():
		c.queue_free()

	for t_id in GameData.TOWER_ORDER:
		var avail := GameData.is_tower_available_in_mission(t_id, mission_id)
		var max_t := SaveManager.get_max_unlocked_tower_tier(t_id, mission_id) if avail else 1
		var ico := WeaponIconScript.new()
		ico.custom_minimum_size = Vector2(36, 36)
		ico.mouse_filter = Control.MOUSE_FILTER_STOP
		ico.configure("turret", t_id, maxi(1, max_t), not avail, true)
		var t_cfg: Dictionary = GameData.TOWERS[t_id]
		ico.tooltip_text = "%s (%s)" % [str(t_cfg["name"]), "Verfügbar" if avail else ("Ab Mission %d" % int(GameData.TOWER_UNLOCK_MISSION.get(t_id, 1)))]
		_footer_arsenal_box.add_child(ico)

	for ab_id in GameData.ABILITY_ORDER:
		var avail := GameData.is_ability_available_in_mission(ab_id, mission_id)
		var ico := WeaponIconScript.new()
		ico.custom_minimum_size = Vector2(34, 34)
		ico.mouse_filter = Control.MOUSE_FILTER_STOP
		ico.configure("symbol", ab_id, 1, not avail, true)
		var ab_cfg: Dictionary = GameData.ABILITIES[ab_id]
		ico.tooltip_text = "%s (%s)" % [str(ab_cfg["name"]), "Verfügbar" if avail else ("Ab Mission %d" % int(GameData.ABILITY_UNLOCK_MISSION.get(ab_id, 2)))]
		_footer_arsenal_box.add_child(ico)


func _open_mission_popup() -> void:
	if not SaveManager.is_level_unlocked(_selected_level):
		return
	AudioManager.play_sfx("ui_click", 0.7, 0.04)
	var lvl := LevelData.get_level(_selected_level)
	_popup_title.text = "MISSION %d – %s" % [_selected_level, str(lvl["name"]).to_upper()]
	_popup_minimap.set_level(lvl)

	# Build authentic 5x3 weapon-icon + green/grey LED arsenal indicator (Screenshot 2!)
	for c in _popup_arsenal_box.get_children():
		c.queue_free()

	for t_id in GameData.TOWER_ORDER:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		_popup_arsenal_box.add_child(row)

		var avail := GameData.is_tower_available_in_mission(t_id, _selected_level)
		var max_t := SaveManager.get_max_unlocked_tower_tier(t_id, _selected_level) if avail else 0

		var sym := WeaponIconScript.new()
		sym.custom_minimum_size = Vector2(28, 28)
		sym.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		sym.configure("symbol", t_id, 1, not avail, false)
		row.add_child(sym)

		var tur := WeaponIconScript.new()
		tur.custom_minimum_size = Vector2(30, 30)
		tur.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tur.configure("turret", t_id, maxi(1, max_t), not avail, true)
		row.add_child(tur)

		var name_lbl := Label.new()
		name_lbl.text = str(GameData.TOWERS[t_id]["short_name"]).to_upper()
		name_lbl.custom_minimum_size = Vector2(68, 0)
		name_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		name_lbl.add_theme_font_size_override("font_size", 13)
		name_lbl.add_theme_color_override("font_color", Color(0.14, 0.15, 0.14) if avail else Color(0.45, 0.46, 0.44))
		row.add_child(name_lbl)

		for tier in range(1, 4):
			var led := Panel.new()
			led.custom_minimum_size = Vector2(34, 24)
			led.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(0.46, 0.84, 0.28) if tier <= max_t else Color(0.68, 0.69, 0.66)
			sb.border_color = Color(0.20, 0.22, 0.20)
			sb.set_border_width_all(2)
			sb.set_corner_radius_all(4)
			led.add_theme_stylebox_override("panel", sb)
			row.add_child(led)

	# Special abilities compact row
	var ab_row := HBoxContainer.new()
	ab_row.add_theme_constant_override("separation", 8)
	_popup_arsenal_box.add_child(ab_row)

	var ab_lbl := Label.new()
	ab_lbl.text = "SPEZIAL:"
	ab_lbl.custom_minimum_size = Vector2(66, 0)
	ab_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ab_lbl.add_theme_font_size_override("font_size", 11)
	ab_lbl.add_theme_color_override("font_color", Color(0.24, 0.25, 0.23))
	ab_row.add_child(ab_lbl)

	for ab_id in GameData.ABILITY_ORDER:
		var ab_avail := GameData.is_ability_available_in_mission(ab_id, _selected_level)
		var ab_ico := WeaponIconScript.new()
		ab_ico.custom_minimum_size = Vector2(28, 28)
		ab_ico.configure("symbol", ab_id, 1, not ab_avail, true)
		ab_row.add_child(ab_ico)
		var ab_name := Label.new()
		ab_name.text = str(GameData.ABILITIES[ab_id]["name"]).left(4).to_upper()
		ab_name.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ab_name.add_theme_font_size_override("font_size", 10)
		ab_name.add_theme_color_override("font_color", Color(0.16, 0.18, 0.16) if ab_avail else Color(0.48, 0.49, 0.47))
		ab_row.add_child(ab_name)

	var max_pay := SaveManager.compute_mission_max_payout(_selected_level, _selected_diff)
	_popup_payout.text = "Hangar-Belohnung (bis zu 3★): $%d  •  Dein Konto: $%d" % [max_pay, SaveManager.get_research_dollars()]
	_popup_briefing.text = str(lvl["briefing"])
	_mission_popup.visible = true


func _open_hangar() -> void:
	AudioManager.play_sfx("ui_click", 0.7, 0.04)
	_hangar_screen.open_hangar()


func _on_hangar_closed() -> void:
	_refresh_all()


func _on_select_difficulty(diff_id: String) -> void:
	AudioManager.play_sfx("ui_click", 0.7, 0.0)
	_selected_diff = diff_id
	GameData.selected_difficulty = diff_id
	SaveManager.save_to_disk()
	_reset_confirm_pending = false
	_reset_button.text = "RESET"
	_refresh_all()


func _on_level_card_pressed(level_id: int) -> void:
	if not SaveManager.is_level_unlocked(level_id):
		return
	_selected_level = level_id
	_reset_confirm_pending = false
	_reset_button.text = "RESET"
	_refresh_all()
	_open_mission_popup()


func _launch_selected_level() -> void:
	AudioManager.play_sfx("wave_start", 0.7, 0.0)
	GameData.selected_level_id = _selected_level
	GameData.selected_difficulty = _selected_diff
	get_tree().change_scene_to_file("res://scenes/game.tscn")


func _on_toggle_mute() -> void:
	AudioManager.toggle_mute()
	_refresh_all()
	if not AudioManager.muted:
		AudioManager.play_sfx("ui_click", 0.7, 0.0)


func _on_volume_changed(val: float) -> void:
	AudioManager.set_volume(val)
	if AudioManager.muted and val > 0.0:
		AudioManager.set_muted(false)
	_mute_button.text = "TON: AUS" if AudioManager.muted else "TON: AN"


func _on_reset_pressed() -> void:
	if not _reset_confirm_pending:
		_reset_confirm_pending = true
		_reset_button.text = "SICHER?"
		AudioManager.play_sfx("ui_click", 0.7, 0.0)
		return
	_reset_confirm_pending = false
	_reset_button.text = "RESET"
	SaveManager.reset_progress()
	_selected_level = 1
	AudioManager.play_sfx("sell", 0.7, 0.0)
	_refresh_all()
