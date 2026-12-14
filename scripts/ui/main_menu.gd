extends Control

const UITheme = preload("res://scripts/ui/ui_theme.gd")
const HangarScript = preload("res://scripts/ui/hangar_screen.gd")
const MinimapScript = preload("res://scripts/ui/mission_minimap.gd")
const WeaponIconScript = preload("res://scripts/ui/weapon_icon.gd")

var _radar_angle: float = 0.0
var _selected_level: int = 1
var _selected_diff: String = "tactician"
var _reset_confirm_pending: bool = false

var _title_lbl: Label
var _sub_lbl: Label
var _stars_total_label: Label
var _hangar_button: Button
var _manual_button: Button
var _settings_button: Button
var _diff_header_lbl: Label
var _diff_buttons: Dictionary = {}
var _diff_desc_label: Label
var _level_buttons: Array = []
var _briefing_title: Label
var _briefing_desc: Label
var _briefing_meta: Label
var _strip_lbl: Label
var _footer_arsenal_box: HBoxContainer
var _start_button: Button

# Mission Briefing Popup
var _mission_popup: PanelContainer
var _popup_tag: Label
var _popup_title: Label
var _popup_minimap: MinimapScript
var _popup_arsenal_lbl: Label
var _popup_arsenal_box: VBoxContainer
var _popup_briefing: Label
var _popup_payout: Label
var _popup_hangar_btn: Button
var _popup_start_btn: Button

# Manual Modal
var _manual_overlay: PanelContainer
var _manual_title_lbl: Label
var _manual_close_btn: Button
var _manual_body_lbl: Label

# Settings Modal (Language DE/EN + Audio + Reset)
var _settings_overlay: PanelContainer
var _settings_title_lbl: Label
var _settings_close_btn: Button
var _lang_section_lbl: Label
var _lang_de_btn: Button
var _lang_en_btn: Button
var _audio_section_lbl: Label
var _mute_button: Button
var _vol_slider: HSlider
var _vol_value_lbl: Label
var _save_section_lbl: Label
var _reset_button: Button

# Defense Research Full-Screen Overlay
var _hangar_screen: HangarScript


func _ready() -> void:
	_selected_diff = GameData.selected_difficulty
	_selected_level = clampi(GameData.selected_level_id, 1, SaveManager.get_unlocked_level())
	_build_ui()
	Loc.language_changed.connect(_on_language_changed)
	_refresh_all()


func _process(delta: float) -> void:
	_radar_angle = fmod(_radar_angle + delta * 0.45, TAU)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.06, 0.08))
	var step := 42.0
	var x := 0.0
	var ix := 0
	while x < size.x:
		var col := Color(0.16, 0.56, 0.66, 0.22 if ix % 3 == 0 else 0.10)
		draw_line(Vector2(x, 0), Vector2(x, size.y), col, 1.0)
		x += step
		ix += 1
	var y := 0.0
	var iy := 0
	while y < size.y:
		var col := Color(0.16, 0.56, 0.66, 0.22 if iy % 3 == 0 else 0.10)
		draw_line(Vector2(0, y), Vector2(size.x, y), col, 1.0)
		y += step
		iy += 1

	var center := Vector2(size.x * 0.5, size.y * 0.54)
	for r: float in [160.0, 290.0, 420.0]:
		draw_arc(center, r, 0.0, TAU, 64, Color(0.20, 0.72, 0.84, 0.14), 1.3)
	var sweep_end := center + Vector2(cos(_radar_angle), sin(_radar_angle)) * 430.0
	var sweep_trail := center + Vector2(cos(_radar_angle - 0.26), sin(_radar_angle - 0.26)) * 430.0
	draw_colored_polygon(PackedVector2Array([center, sweep_end, sweep_trail]), Color(0.18, 0.84, 0.96, 0.06))
	draw_line(center, sweep_end, Color(0.26, 0.92, 0.98, 0.28), 2.0)

	# Outer armored command bezel
	draw_rect(Rect2(6.0, 6.0, size.x - 12.0, size.y - 12.0), Color(0.18, 0.34, 0.40, 0.65), false, 2.0)


func _build_ui() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	add_child(margin)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 10)
	margin.add_child(root_vbox)

	# 1. HEADER BAR (strictly fits within 1208px — zero right overflow!)
	var header_panel := PanelContainer.new()
	header_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_PANEL, UITheme.COL_BORDER, 6, 2, 12))
	root_vbox.add_child(header_panel)

	var header_hbox := HBoxContainer.new()
	header_hbox.add_theme_constant_override("separation", 12)
	header_panel.add_child(header_hbox)

	var title_vbox := VBoxContainer.new()
	title_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_vbox.clip_contents = true
	header_hbox.add_child(title_vbox)

	_title_lbl = Label.new()
	_title_lbl.text = "▸ TACTICAL DEFENSE"
	_title_lbl.clip_text = true
	_title_lbl.add_theme_font_size_override("font_size", 25)
	_title_lbl.add_theme_color_override("font_color", UITheme.COL_CYAN)
	title_vbox.add_child(_title_lbl)

	_sub_lbl = Label.new()
	_sub_lbl.clip_text = true
	_sub_lbl.add_theme_font_size_override("font_size", 11)
	_sub_lbl.add_theme_color_override("font_color", UITheme.COL_TEXT_DIM)
	title_vbox.add_child(_sub_lbl)

	var right_controls := HBoxContainer.new()
	right_controls.add_theme_constant_override("separation", 8)
	right_controls.alignment = BoxContainer.ALIGNMENT_END
	header_hbox.add_child(right_controls)

	_stars_total_label = Label.new()
	_stars_total_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_stars_total_label.add_theme_font_size_override("font_size", 14)
	_stars_total_label.add_theme_color_override("font_color", UITheme.COL_AMBER)
	right_controls.add_child(_stars_total_label)

	_hangar_button = Button.new()
	_hangar_button.custom_minimum_size = Vector2(215, 38)
	_hangar_button.add_theme_font_size_override("font_size", 13)
	UITheme.style_button(_hangar_button, UITheme.COL_GREEN, Color(0.09, 0.22, 0.16))
	_hangar_button.pressed.connect(_open_hangar)
	right_controls.add_child(_hangar_button)

	_manual_button = Button.new()
	_manual_button.custom_minimum_size = Vector2(96, 38)
	_manual_button.add_theme_font_size_override("font_size", 13)
	UITheme.style_button(_manual_button, UITheme.COL_AMBER)
	_manual_button.pressed.connect(func():
		AudioManager.play_sfx("ui_click", 0.7, 0.0)
		_manual_body_lbl.text = UITheme.build_manual_text()
		_manual_overlay.visible = true
	)
	right_controls.add_child(_manual_button)

	_settings_button = Button.new()
	_settings_button.custom_minimum_size = Vector2(142, 38)
	_settings_button.add_theme_font_size_override("font_size", 13)
	UITheme.style_button(_settings_button, UITheme.COL_CYAN)
	_settings_button.pressed.connect(_open_settings)
	right_controls.add_child(_settings_button)

	# 2. DIFFICULTY SELECTOR BAR
	var diff_panel := PanelContainer.new()
	diff_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_PANEL_ALT, UITheme.COL_BORDER, 5, 1, 8))
	root_vbox.add_child(diff_panel)

	var diff_hbox := HBoxContainer.new()
	diff_hbox.add_theme_constant_override("separation", 10)
	diff_panel.add_child(diff_hbox)

	_diff_header_lbl = Label.new()
	_diff_header_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_diff_header_lbl.add_theme_font_size_override("font_size", 12)
	_diff_header_lbl.add_theme_color_override("font_color", UITheme.COL_TEXT_DIM)
	diff_hbox.add_child(_diff_header_lbl)

	for diff_id_val in GameData.DIFFICULTY_ORDER:
		var diff_id: String = str(diff_id_val)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(108, 30)
		btn.add_theme_font_size_override("font_size", 12)
		btn.pressed.connect(_on_select_difficulty.bind(diff_id))
		diff_hbox.add_child(btn)
		_diff_buttons[diff_id] = btn

	_diff_desc_label = Label.new()
	_diff_desc_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_diff_desc_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_diff_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_diff_desc_label.add_theme_font_size_override("font_size", 12)
	_diff_desc_label.add_theme_color_override("font_color", UITheme.COL_TEXT)
	diff_hbox.add_child(_diff_desc_label)

	# 3. 15-LEVEL CAMPAIGN GRID (5 x 3)
	var grid_panel := PanelContainer.new()
	grid_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.06, 0.09, 0.11, 0.92), UITheme.COL_BORDER, 6, 2, 12))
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
		btn.clip_text = true
		btn.add_theme_font_size_override("font_size", 13)
		btn.pressed.connect(_on_level_card_pressed.bind(i))
		grid.add_child(btn)
		_level_buttons.append(btn)

	# 4. MISSION FOOTER BAR (autowrap prevents any right overflow!)
	var footer_panel := PanelContainer.new()
	footer_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_PANEL, UITheme.COL_BORDER_ACCENT, 6, 2, 12))
	root_vbox.add_child(footer_panel)

	var footer_hbox := HBoxContainer.new()
	footer_hbox.add_theme_constant_override("separation", 14)
	footer_panel.add_child(footer_hbox)

	var brief_vbox := VBoxContainer.new()
	brief_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brief_vbox.custom_minimum_size = Vector2(200, 0)
	brief_vbox.add_theme_constant_override("separation", 3)
	footer_hbox.add_child(brief_vbox)

	_briefing_title = Label.new()
	_briefing_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_briefing_title.add_theme_font_size_override("font_size", 18)
	_briefing_title.add_theme_color_override("font_color", UITheme.COL_AMBER)
	brief_vbox.add_child(_briefing_title)

	_briefing_desc = Label.new()
	_briefing_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_briefing_desc.add_theme_font_size_override("font_size", 12)
	_briefing_desc.add_theme_color_override("font_color", UITheme.COL_TEXT)
	brief_vbox.add_child(_briefing_desc)

	_briefing_meta = Label.new()
	_briefing_meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_briefing_meta.add_theme_font_size_override("font_size", 11)
	_briefing_meta.add_theme_color_override("font_color", UITheme.COL_TEXT_DIM)
	brief_vbox.add_child(_briefing_meta)

	var arsenal_strip := VBoxContainer.new()
	arsenal_strip.alignment = BoxContainer.ALIGNMENT_CENTER
	arsenal_strip.add_theme_constant_override("separation", 4)
	footer_hbox.add_child(arsenal_strip)

	_strip_lbl = Label.new()
	_strip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_strip_lbl.add_theme_font_size_override("font_size", 10)
	_strip_lbl.add_theme_color_override("font_color", UITheme.COL_TEXT_DIM)
	arsenal_strip.add_child(_strip_lbl)

	_footer_arsenal_box = HBoxContainer.new()
	_footer_arsenal_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_footer_arsenal_box.add_theme_constant_override("separation", 4)
	arsenal_strip.add_child(_footer_arsenal_box)

	_start_button = Button.new()
	_start_button.custom_minimum_size = Vector2(204, 54)
	_start_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_start_button.add_theme_font_size_override("font_size", 15)
	UITheme.style_button(_start_button, UITheme.COL_CYAN, Color(0.10, 0.22, 0.26))
	_start_button.pressed.connect(_open_mission_popup)
	footer_hbox.add_child(_start_button)

	# 5. MISSION BRIEFING POPUP
	_build_mission_popup()

	# 6. MANUAL MODAL
	_build_manual_modal()

	# 7. SETTINGS MODAL (DE / EN + Audio + Reset)
	_build_settings_modal()

	# 8. DEFENSE RESEARCH FULL-SCREEN OVERLAY
	_hangar_screen = HangarScript.new()
	_hangar_screen.visible = false
	_hangar_screen.closed.connect(_on_hangar_closed)
	add_child(_hangar_screen)


func _build_mission_popup() -> void:
	_mission_popup = PanelContainer.new()
	_mission_popup.position = Vector2(165, 86)
	_mission_popup.size = Vector2(950, 548)
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color(0.06, 0.10, 0.12, 0.98)
	plate.border_color = UITheme.COL_CYAN
	plate.set_border_width_all(3)
	plate.corner_radius_top_left = 10
	plate.corner_radius_top_right = 4
	plate.corner_radius_bottom_right = 10
	plate.corner_radius_bottom_left = 4
	plate.content_margin_left = 22
	plate.content_margin_right = 22
	plate.content_margin_top = 16
	plate.content_margin_bottom = 16
	_mission_popup.add_theme_stylebox_override("panel", plate)
	_mission_popup.visible = false
	add_child(_mission_popup)

	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 12)
	_mission_popup.add_child(pv)

	var head := HBoxContainer.new()
	pv.add_child(head)

	var title_stack := VBoxContainer.new()
	title_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_stack.add_theme_constant_override("separation", 0)
	head.add_child(title_stack)

	_popup_tag = Label.new()
	_popup_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_popup_tag.add_theme_font_size_override("font_size", 10)
	_popup_tag.add_theme_color_override("font_color", UITheme.COL_CYAN)
	title_stack.add_child(_popup_tag)

	_popup_title = Label.new()
	_popup_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_popup_title.add_theme_font_size_override("font_size", 24)
	_popup_title.add_theme_color_override("font_color", UITheme.COL_TEXT)
	title_stack.add_child(_popup_title)

	var close_x := Button.new()
	close_x.text = "✕"
	close_x.custom_minimum_size = Vector2(44, 42)
	close_x.add_theme_font_size_override("font_size", 20)
	UITheme.style_button(close_x, UITheme.COL_RED, Color(0.24, 0.10, 0.10))
	close_x.pressed.connect(func():
		AudioManager.play_sfx("ui_click", 0.65, 0.0)
		_mission_popup.visible = false
	)
	head.add_child(close_x)

	var mid := HBoxContainer.new()
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.add_theme_constant_override("separation", 20)
	pv.add_child(mid)

	_popup_minimap = MinimapScript.new()
	_popup_minimap.custom_minimum_size = Vector2(548, 344)
	mid.add_child(_popup_minimap)

	var right_col := VBoxContainer.new()
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.add_theme_constant_override("separation", 9)
	mid.add_child(right_col)

	_popup_arsenal_lbl = Label.new()
	_popup_arsenal_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_popup_arsenal_lbl.add_theme_font_size_override("font_size", 14)
	_popup_arsenal_lbl.add_theme_color_override("font_color", UITheme.COL_CYAN)
	right_col.add_child(_popup_arsenal_lbl)

	_popup_arsenal_box = VBoxContainer.new()
	_popup_arsenal_box.add_theme_constant_override("separation", 7)
	right_col.add_child(_popup_arsenal_box)

	right_col.add_child(HSeparator.new())

	_popup_payout = Label.new()
	_popup_payout.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_popup_payout.add_theme_font_size_override("font_size", 13)
	_popup_payout.add_theme_color_override("font_color", UITheme.COL_GREEN)
	right_col.add_child(_popup_payout)

	_popup_briefing = Label.new()
	_popup_briefing.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_popup_briefing.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_popup_briefing.add_theme_font_size_override("font_size", 12)
	_popup_briefing.add_theme_color_override("font_color", Color(0.78, 0.88, 0.90))
	right_col.add_child(_popup_briefing)

	var bot := HBoxContainer.new()
	bot.alignment = BoxContainer.ALIGNMENT_CENTER
	bot.add_theme_constant_override("separation", 18)
	pv.add_child(bot)

	_popup_hangar_btn = Button.new()
	_popup_hangar_btn.text = "⚒ DEFENSE RESEARCH"
	_popup_hangar_btn.custom_minimum_size = Vector2(246, 54)
	_popup_hangar_btn.add_theme_font_size_override("font_size", 16)
	UITheme.style_button(_popup_hangar_btn, UITheme.COL_CYAN, Color(0.08, 0.18, 0.22))
	_popup_hangar_btn.pressed.connect(func():
		_mission_popup.visible = false
		_open_hangar()
	)
	bot.add_child(_popup_hangar_btn)

	_popup_start_btn = Button.new()
	_popup_start_btn.custom_minimum_size = Vector2(276, 54)
	_popup_start_btn.add_theme_font_size_override("font_size", 20)
	UITheme.style_button(_popup_start_btn, UITheme.COL_GREEN, Color(0.09, 0.28, 0.18))
	_popup_start_btn.pressed.connect(_launch_selected_level)
	bot.add_child(_popup_start_btn)


func _build_manual_modal() -> void:
	_manual_overlay = PanelContainer.new()
	_manual_overlay.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_manual_overlay.custom_minimum_size = Vector2(820, 560)
	_manual_overlay.offset_left = -410
	_manual_overlay.offset_right = 410
	_manual_overlay.offset_top = -280
	_manual_overlay.offset_bottom = 280
	_manual_overlay.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.06, 0.10, 0.12, 0.98), UITheme.COL_CYAN, 8, 2, 18))
	_manual_overlay.visible = false
	add_child(_manual_overlay)

	var man_vbox := VBoxContainer.new()
	man_vbox.add_theme_constant_override("separation", 10)
	_manual_overlay.add_child(man_vbox)

	var man_head := HBoxContainer.new()
	man_vbox.add_child(man_head)

	_manual_title_lbl = Label.new()
	_manual_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_manual_title_lbl.add_theme_font_size_override("font_size", 19)
	_manual_title_lbl.add_theme_color_override("font_color", UITheme.COL_CYAN)
	man_head.add_child(_manual_title_lbl)

	_manual_close_btn = Button.new()
	UITheme.style_button(_manual_close_btn, UITheme.COL_AMBER)
	_manual_close_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click", 0.7, 0.0)
		_manual_overlay.visible = false
	)
	man_head.add_child(_manual_close_btn)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	man_vbox.add_child(scroll)

	_manual_body_lbl = Label.new()
	_manual_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_manual_body_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_manual_body_lbl.add_theme_font_size_override("font_size", 13)
	_manual_body_lbl.add_theme_color_override("font_color", UITheme.COL_TEXT)
	scroll.add_child(_manual_body_lbl)


func _build_settings_modal() -> void:
	_settings_overlay = PanelContainer.new()
	_settings_overlay.position = Vector2(380, 175)
	_settings_overlay.size = Vector2(520, 370)
	_settings_overlay.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.06, 0.10, 0.12, 0.98), UITheme.COL_CYAN, 8, 3, 22))
	_settings_overlay.visible = false
	add_child(_settings_overlay)

	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 14)
	_settings_overlay.add_child(sv)

	var sh := HBoxContainer.new()
	sv.add_child(sh)

	_settings_title_lbl = Label.new()
	_settings_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_settings_title_lbl.add_theme_font_size_override("font_size", 20)
	_settings_title_lbl.add_theme_color_override("font_color", UITheme.COL_CYAN)
	sh.add_child(_settings_title_lbl)

	_settings_close_btn = Button.new()
	_settings_close_btn.custom_minimum_size = Vector2(110, 34)
	UITheme.style_button(_settings_close_btn, UITheme.COL_AMBER)
	_settings_close_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click", 0.7, 0.0)
		_settings_overlay.visible = false
		_reset_confirm_pending = false
	)
	sh.add_child(_settings_close_btn)

	sv.add_child(HSeparator.new())

	# Language Selector: Deutsch / English
	_lang_section_lbl = Label.new()
	_lang_section_lbl.add_theme_font_size_override("font_size", 12)
	_lang_section_lbl.add_theme_color_override("font_color", UITheme.COL_TEXT_DIM)
	sv.add_child(_lang_section_lbl)

	var lang_row := HBoxContainer.new()
	lang_row.add_theme_constant_override("separation", 12)
	sv.add_child(lang_row)

	_lang_de_btn = Button.new()
	_lang_de_btn.text = "DEUTSCH"
	_lang_de_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lang_de_btn.custom_minimum_size = Vector2(0, 42)
	_lang_de_btn.add_theme_font_size_override("font_size", 15)
	_lang_de_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click", 0.7, 0.04)
		Loc.set_language("de")
	)
	lang_row.add_child(_lang_de_btn)

	_lang_en_btn = Button.new()
	_lang_en_btn.text = "ENGLISH"
	_lang_en_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lang_en_btn.custom_minimum_size = Vector2(0, 42)
	_lang_en_btn.add_theme_font_size_override("font_size", 15)
	_lang_en_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click", 0.7, 0.04)
		Loc.set_language("en")
	)
	lang_row.add_child(_lang_en_btn)

	sv.add_child(HSeparator.new())

	# Audio Settings
	_audio_section_lbl = Label.new()
	_audio_section_lbl.add_theme_font_size_override("font_size", 12)
	_audio_section_lbl.add_theme_color_override("font_color", UITheme.COL_TEXT_DIM)
	sv.add_child(_audio_section_lbl)

	var aud_row := HBoxContainer.new()
	aud_row.add_theme_constant_override("separation", 12)
	sv.add_child(aud_row)

	_mute_button = Button.new()
	_mute_button.custom_minimum_size = Vector2(120, 36)
	UITheme.style_button(_mute_button, UITheme.COL_CYAN)
	_mute_button.pressed.connect(_on_toggle_mute)
	aud_row.add_child(_mute_button)

	_vol_slider = HSlider.new()
	_vol_slider.min_value = 0.0
	_vol_slider.max_value = 1.0
	_vol_slider.step = 0.05
	_vol_slider.value = AudioManager.volume
	_vol_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vol_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_vol_slider.value_changed.connect(_on_volume_changed)
	aud_row.add_child(_vol_slider)

	_vol_value_lbl = Label.new()
	_vol_value_lbl.custom_minimum_size = Vector2(46, 0)
	_vol_value_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_vol_value_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_vol_value_lbl.add_theme_font_size_override("font_size", 13)
	_vol_value_lbl.add_theme_color_override("font_color", UITheme.COL_TEXT)
	aud_row.add_child(_vol_value_lbl)

	sv.add_child(HSeparator.new())

	# Reset Campaign Progress
	_save_section_lbl = Label.new()
	_save_section_lbl.add_theme_font_size_override("font_size", 12)
	_save_section_lbl.add_theme_color_override("font_color", UITheme.COL_TEXT_DIM)
	sv.add_child(_save_section_lbl)

	_reset_button = Button.new()
	_reset_button.custom_minimum_size = Vector2(0, 38)
	UITheme.style_button(_reset_button, UITheme.COL_RED, Color(0.24, 0.10, 0.10))
	_reset_button.pressed.connect(_on_reset_pressed)
	sv.add_child(_reset_button)


func _open_settings() -> void:
	AudioManager.play_sfx("ui_click", 0.7, 0.0)
	_reset_confirm_pending = false
	_refresh_settings_ui()
	_settings_overlay.visible = true


func _refresh_settings_ui() -> void:
	_settings_title_lbl.text = Loc.pick("⚙ EINSTELLUNGEN", "⚙ SETTINGS")
	_settings_close_btn.text = Loc.pick("SCHLIESSEN", "CLOSE")
	_lang_section_lbl.text = Loc.pick("SPRACHE / LANGUAGE", "LANGUAGE / SPRACHE")
	_audio_section_lbl.text = Loc.pick("AUDIO & LAUTSTÄRKE", "AUDIO & VOLUME")
	_save_section_lbl.text = Loc.pick("KAMPAGNEN-SPIELSTAND", "CAMPAIGN SAVE DATA")

	if Loc.is_en():
		UITheme.style_button(_lang_en_btn, UITheme.COL_GREEN, Color(0.10, 0.28, 0.18))
		UITheme.style_button(_lang_de_btn, UITheme.COL_BORDER, Color(0.08, 0.12, 0.15))
	else:
		UITheme.style_button(_lang_de_btn, UITheme.COL_GREEN, Color(0.10, 0.28, 0.18))
		UITheme.style_button(_lang_en_btn, UITheme.COL_BORDER, Color(0.08, 0.12, 0.15))

	_mute_button.text = Loc.pick("TON: AUS", "AUDIO: OFF") if AudioManager.muted else Loc.pick("TON: AN", "AUDIO: ON")
	_vol_value_lbl.text = "%d%%" % int(round(AudioManager.volume * 100.0))
	if _reset_confirm_pending:
		_reset_button.text = Loc.pick("WIRKLICH LÖSCHEN? (NOCHMAL KLICKEN)", "CONFIRM RESET? (CLICK AGAIN)")
	else:
		_reset_button.text = Loc.pick("SPIELSTAND ZURÜCKSETZEN", "RESET CAMPAIGN PROGRESS")


func _on_language_changed(_new_lang: String) -> void:
	_refresh_all()
	if _mission_popup.visible:
		_open_mission_popup()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key_event: InputEventKey = event
		if key_event.pressed and not key_event.echo:
			if key_event.keycode == KEY_ESCAPE:
				if _hangar_screen.visible:
					_hangar_screen.visible = false
					_on_hangar_closed()
					get_viewport().set_input_as_handled()
				elif _settings_overlay.visible:
					_settings_overlay.visible = false
					_reset_confirm_pending = false
					get_viewport().set_input_as_handled()
				elif _mission_popup.visible:
					_mission_popup.visible = false
					get_viewport().set_input_as_handled()
				elif _manual_overlay.visible:
					_manual_overlay.visible = false
					get_viewport().set_input_as_handled()


func _refresh_all() -> void:
	_sub_lbl.text = Loc.pick(
		"15 SEKTOR-OPERATIONEN  •  DEFENSE RESEARCH  •  5 WAFFENSYSTEME",
		"15 SECTOR OPERATIONS  •  DEFENSE RESEARCH  •  5 WEAPON SYSTEMS"
	)
	_hangar_button.text = "⚒ DEFENSE RESEARCH ($%d)" % SaveManager.get_research_dollars()
	_manual_button.text = Loc.pick("HANDBUCH", "MANUAL")
	_settings_button.text = Loc.pick("⚙ EINSTELLUNGEN", "⚙ SETTINGS")
	_diff_header_lbl.text = Loc.pick("SCHWIERIGKEIT:", "DIFFICULTY:")
	_strip_lbl.text = Loc.pick("VERFÜGBARE WAFFEN", "AVAILABLE WEAPONS")
	_start_button.text = Loc.pick("⚡ SEKTOR-BRIEFING ▶", "⚡ SECTOR BRIEFING ▶")
	_manual_title_lbl.text = Loc.pick("FELDHANDBUCH – TAKTISCHE EINWEISUNG", "FIELD MANUAL – TACTICAL BRIEFING")
	_manual_close_btn.text = Loc.pick("SCHLIESSEN [ESC]", "CLOSE [ESC]")
	_manual_body_lbl.text = UITheme.build_manual_text()
	_refresh_settings_ui()

	var diff_stars := SaveManager.get_total_stars(_selected_diff)
	var diff_n := Loc.diff_name(_selected_diff)
	_stars_total_label.text = "★ %d/45 (%s)" % [diff_stars, diff_n]

	for diff_id in GameData.DIFFICULTY_ORDER:
		var btn: Button = _diff_buttons[diff_id]
		var cfg: Dictionary = GameData.DIFFICULTIES[diff_id]
		var col: Color = cfg["color"]
		btn.text = Loc.diff_name(diff_id).to_upper()
		if diff_id == _selected_diff:
			UITheme.style_button(btn, col, col.darkened(0.65))
		else:
			UITheme.style_button(btn, UITheme.COL_BORDER, Color(0.08, 0.12, 0.15))
	_diff_desc_label.text = Loc.diff_desc(_selected_diff)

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
		var status_line := star_str if unlocked else Loc.pick("GESPERRT", "LOCKED")
		var front_word := Loc.pick("Front" if path_cnt == 1 else "Fronten", "Front" if path_cnt == 1 else "Fronts")
		var wave_word := Loc.pick("Wellen", "Waves")
		btn.text = "OP-%02d  %s\n%d %s • %d %s\n%s" % [
			lvl_id,
			Loc.level_name(lvl_id),
			wave_cnt,
			wave_word,
			path_cnt,
			front_word,
			status_line,
		]
		btn.disabled = not unlocked
		if lvl_id == _selected_level and unlocked:
			UITheme.style_button(btn, UITheme.COL_AMBER, Color(0.14, 0.22, 0.26))
		elif unlocked:
			var border_c := UITheme.COL_GREEN if stars > 0 else UITheme.COL_CYAN.darkened(0.25)
			UITheme.style_button(btn, border_c, Color(0.08, 0.13, 0.16))
		else:
			UITheme.style_button(btn, Color(0.16, 0.22, 0.26), Color(0.06, 0.08, 0.10))

	var sel := LevelData.get_level(_selected_level)
	var diff_cfg: Dictionary = GameData.DIFFICULTIES[_selected_diff]
	var start_gold := int(round(float(sel["start_gold"]) * float(diff_cfg["gold_mult"])))
	var sel_paths: Array = sel["paths"]
	var sel_waves: Array = sel["waves"]
	var max_pay := SaveManager.compute_mission_max_payout(_selected_level, _selected_diff)

	_briefing_title.text = "MISSION %02d: %s" % [_selected_level, Loc.level_name(_selected_level).to_upper()]
	_briefing_desc.text = Loc.level_briefing(_selected_level)
	_briefing_meta.text = Loc.pick(
		"Wellen: %d  •  Fronten: %d  •  Startbudget: $%d  •  Kern-HP: %d  •  Research-Prämie (3★): $%d",
		"Waves: %d  •  Fronts: %d  •  Starting Funds: $%d  •  Core HP: %d  •  Research Reward (3★): $%d"
	) % [sel_waves.size(), sel_paths.size(), start_gold, int(diff_cfg["bunker_hp"]), max_pay]
	_refresh_footer_arsenal(_selected_level)
	_start_button.disabled = not SaveManager.is_level_unlocked(_selected_level)


func _refresh_footer_arsenal(mission_id: int) -> void:
	for c in _footer_arsenal_box.get_children():
		c.queue_free()

	for t_id in GameData.TOWER_ORDER:
		var avail := GameData.is_tower_available_in_mission(t_id, mission_id)
		var max_t := SaveManager.get_max_unlocked_tower_tier(t_id, mission_id) if avail else 1
		var ico := WeaponIconScript.new()
		ico.custom_minimum_size = Vector2(32, 32)
		ico.mouse_filter = Control.MOUSE_FILTER_STOP
		ico.configure("turret", t_id, maxi(1, max_t), not avail, true)
		var req_m: int = int(GameData.TOWER_UNLOCK_MISSION.get(t_id, 1))
		var status_s := Loc.pick("Verfügbar", "Available") if avail else Loc.pick("Ab Mission %d" % req_m, "From Mission %d" % req_m)
		ico.tooltip_text = "%s (%s)" % [Loc.tower_name(t_id), status_s]
		_footer_arsenal_box.add_child(ico)

	for ab_id in GameData.ABILITY_ORDER:
		var avail := GameData.is_ability_available_in_mission(ab_id, mission_id)
		var ico := WeaponIconScript.new()
		ico.custom_minimum_size = Vector2(30, 30)
		ico.mouse_filter = Control.MOUSE_FILTER_STOP
		ico.configure("symbol", ab_id, 1, not avail, true)
		var req_m: int = int(GameData.ABILITY_UNLOCK_MISSION.get(ab_id, 2))
		var status_s := Loc.pick("Verfügbar", "Available") if avail else Loc.pick("Ab Mission %d" % req_m, "From Mission %d" % req_m)
		ico.tooltip_text = "%s (%s)" % [Loc.ability_name(ab_id), status_s]
		_footer_arsenal_box.add_child(ico)


func _open_mission_popup() -> void:
	if not SaveManager.is_level_unlocked(_selected_level):
		return
	AudioManager.play_sfx("ui_click", 0.7, 0.04)
	var lvl := LevelData.get_level(_selected_level)
	_popup_tag.text = Loc.pick("// TAKTISCHES SEKTOR-BRIEFING • FREIGABE BESTÄTIGT", "// TACTICAL SECTOR BRIEFING • CLEARANCE CONFIRMED")
	_popup_title.text = "MISSION %d – %s" % [_selected_level, Loc.level_name(_selected_level).to_upper()]
	_popup_arsenal_lbl.text = Loc.pick("// VERFÜGBARES ARSENAL", "// AVAILABLE ARSENAL")
	_popup_start_btn.text = Loc.pick("⚡ EINSATZ STARTEN  ▶", "⚡ LAUNCH MISSION  ▶")
	_popup_minimap.set_level(lvl)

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
		sym.configure("symbol", t_id, 1, not avail, true)
		row.add_child(sym)

		var tur := WeaponIconScript.new()
		tur.custom_minimum_size = Vector2(30, 30)
		tur.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tur.configure("turret", t_id, maxi(1, max_t), not avail, true)
		row.add_child(tur)

		var name_lbl := Label.new()
		name_lbl.text = Loc.tower_short(t_id).to_upper()
		name_lbl.custom_minimum_size = Vector2(68, 0)
		name_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		name_lbl.add_theme_font_size_override("font_size", 13)
		name_lbl.add_theme_color_override("font_color", UITheme.COL_TEXT if avail else Color(0.42, 0.50, 0.54))
		row.add_child(name_lbl)

		for tier in range(1, 4):
			var led := Panel.new()
			led.custom_minimum_size = Vector2(34, 24)
			led.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(0.26, 0.92, 0.52) if tier <= max_t else Color(0.11, 0.16, 0.19)
			sb.border_color = Color(0.46, 1.0, 0.68) if tier <= max_t else Color(0.22, 0.32, 0.38)
			sb.set_border_width_all(2)
			sb.set_corner_radius_all(3)
			led.add_theme_stylebox_override("panel", sb)
			row.add_child(led)

	var ab_row := HBoxContainer.new()
	ab_row.add_theme_constant_override("separation", 8)
	_popup_arsenal_box.add_child(ab_row)

	var ab_lbl := Label.new()
	ab_lbl.text = Loc.pick("SPEZIAL:", "SPECIAL:")
	ab_lbl.custom_minimum_size = Vector2(66, 0)
	ab_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ab_lbl.add_theme_font_size_override("font_size", 11)
	ab_lbl.add_theme_color_override("font_color", UITheme.COL_CYAN)
	ab_row.add_child(ab_lbl)

	for ab_id in GameData.ABILITY_ORDER:
		var ab_avail := GameData.is_ability_available_in_mission(ab_id, _selected_level)
		var ab_ico := WeaponIconScript.new()
		ab_ico.custom_minimum_size = Vector2(28, 28)
		ab_ico.configure("symbol", ab_id, 1, not ab_avail, true)
		ab_row.add_child(ab_ico)
		var ab_name := Label.new()
		ab_name.text = Loc.ability_short(ab_id)
		ab_name.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ab_name.add_theme_font_size_override("font_size", 10)
		ab_name.add_theme_color_override("font_color", UITheme.COL_TEXT if ab_avail else Color(0.42, 0.50, 0.54))
		ab_row.add_child(ab_name)

	var max_pay := SaveManager.compute_mission_max_payout(_selected_level, _selected_diff)
	_popup_payout.text = Loc.pick(
		"Defense-Research-Prämie (3★): $%d  •  Dein Konto: $%d",
		"Defense Research Reward (3★): $%d  •  Your Funds: $%d"
	) % [max_pay, SaveManager.get_research_dollars()]
	_popup_briefing.text = Loc.level_briefing(_selected_level)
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
	_refresh_all()


func _on_level_card_pressed(level_id: int) -> void:
	if not SaveManager.is_level_unlocked(level_id):
		return
	_selected_level = level_id
	_reset_confirm_pending = false
	_refresh_all()
	_open_mission_popup()


func _launch_selected_level() -> void:
	AudioManager.play_sfx("wave_start", 0.7, 0.0)
	GameData.selected_level_id = _selected_level
	GameData.selected_difficulty = _selected_diff
	get_tree().change_scene_to_file("res://scenes/game.tscn")


func _on_toggle_mute() -> void:
	AudioManager.toggle_mute()
	_refresh_settings_ui()
	if not AudioManager.muted:
		AudioManager.play_sfx("ui_click", 0.7, 0.0)


func _on_volume_changed(val: float) -> void:
	AudioManager.set_volume(val)
	if AudioManager.muted and val > 0.0:
		AudioManager.set_muted(false)
	_refresh_settings_ui()


func _on_reset_pressed() -> void:
	if not _reset_confirm_pending:
		_reset_confirm_pending = true
		_refresh_settings_ui()
		AudioManager.play_sfx("ui_click", 0.7, 0.0)
		return
	_reset_confirm_pending = false
	SaveManager.reset_progress()
	_selected_level = 1
	AudioManager.play_sfx("sell", 0.7, 0.0)
	_settings_overlay.visible = false
	_refresh_all()
