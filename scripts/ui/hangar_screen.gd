extends Control

const UITheme = preload("res://scripts/ui/ui_theme.gd")
const WeaponIconScript = preload("res://scripts/ui/weapon_icon.gd")

signal closed()

const TABS: Array[String] = ["mg", "cannon", "sniper", "slow", "radar", "abilities"]
const TAB_LABELS: Dictionary = {
	"mg": "MG",
	"cannon": "KANONE",
	"sniper": "SNIPER",
	"slow": "SLOW",
	"radar": "RADAR",
	"abilities": "SPEZIAL",
}

const STAT_ROWS: Array[String] = ["damage", "range", "fire_rate"]

var _selected_tab: String = "mg"
var _selected_node: Dictionary = {} # {kind: "tier"|"stat"|"ability", id, col, stat_key}

var _dollars_label: Label
var _tab_buttons: Dictionary = {}
var _tab_icons: Dictionary = {}
var _tab_labels: Dictionary = {}
var _grid_canvas: Control
var _node_buttons: Array = []
var _info_preview: WeaponIconScript
var _info_symbol: WeaponIconScript
var _info_title: Label
var _info_role: Label
var _info_body: Label
var _info_stats: Label
var _buy_btn: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_select_tab("mg")


func open_hangar() -> void:
	visible = true
	_refresh()


func _draw() -> void:
	# Authentic riveted dark steel grid background from original Hangar!
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.13, 0.14, 0.13))
	# Outer riveted steel frame
	draw_rect(Rect2(8, 8, size.x - 16, size.y - 16), Color(0.56, 0.57, 0.54), false, 8.0)
	draw_rect(Rect2(12, 12, size.x - 24, size.y - 24), Color(0.08, 0.09, 0.08), false, 2.0)

	# Tactical dark blueprint grid in center
	var gx := 200.0
	while gx < 840.0:
		draw_line(Vector2(gx, 96), Vector2(gx, 690), Color(0.22, 0.24, 0.22, 0.45), 1.0)
		gx += 32.0
	var gy := 96.0
	while gy < 690.0:
		draw_line(Vector2(200, gy), Vector2(840, gy), Color(0.22, 0.24, 0.22, 0.45), 1.0)
		gy += 32.0

	# Glowing green Hangar power-line connectors behind the 3x4 grid!
	_draw_connector_pipes()


func _draw_connector_pipes() -> void:
	var pipe_on := Color(0.56, 0.88, 0.36, 0.92)
	var pipe_off := Color(0.26, 0.30, 0.25, 0.70)

	if _selected_tab == "abilities":
		for r in range(3):
			var ab_id: String = GameData.ABILITY_ORDER[r]
			var cur_lvl: int = SaveManager.get_ability_research_level(ab_id)
			var y := 215.0 + float(r) * 145.0
			for c in range(2):
				var x1 := 325.0 + float(c) * 175.0
				var x2 := 325.0 + float(c + 1) * 175.0
				var col := pipe_on if cur_lvl > c else pipe_off
				draw_line(Vector2(x1, y), Vector2(x2, y), col, 7.0)
		return

	# Tower 3x4 grid connectors (matching Screenshot 1 exactly!)
	var t_id := _selected_tab
	var row0_y := 185.0
	var t0_bought := SaveManager.is_tier_bought(t_id, 0)
	var t1_bought := SaveManager.is_tier_bought(t_id, 1)
	var t2_bought := SaveManager.is_tier_bought(t_id, 2)
	draw_line(Vector2(206, row0_y), Vector2(325, row0_y), pipe_on if t0_bought else pipe_off, 7.0)
	draw_line(Vector2(325, row0_y), Vector2(500, row0_y), pipe_on if t1_bought else pipe_off, 7.0)
	draw_line(Vector2(500, row0_y), Vector2(675, row0_y), pipe_on if t2_bought else pipe_off, 7.0)

	var col_xs: Array[float] = [325.0, 500.0, 675.0]
	var row_ys: Array[float] = [185.0, 315.0, 445.0, 575.0]
	for c in range(3):
		var tier_ok := SaveManager.is_tier_bought(t_id, c)
		var d_ok := SaveManager.is_stat_bought(t_id, "damage", c)
		var r_ok := SaveManager.is_stat_bought(t_id, "range", c)
		draw_line(Vector2(col_xs[c], row_ys[0]), Vector2(col_xs[c], row_ys[1]), pipe_on if tier_ok else pipe_off, 7.0)
		draw_line(Vector2(col_xs[c], row_ys[1]), Vector2(col_xs[c], row_ys[2]), pipe_on if d_ok else pipe_off, 7.0)
		draw_line(Vector2(col_xs[c], row_ys[2]), Vector2(col_xs[c], row_ys[3]), pipe_on if r_ok else pipe_off, 7.0)


func _make_riveted_style(bg: Color, border: Color, border_w: int = 3) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 5
	sb.content_margin_bottom = 5
	return sb


func _build_ui() -> void:
	# TOP HEADER BAR: [ZURÜCK]   [ HANGAR ]   [ $XXX ]
	var back_btn := Button.new()
	back_btn.text = "◀  ZURÜCK"
	back_btn.position = Vector2(36, 28)
	back_btn.size = Vector2(180, 54)
	back_btn.add_theme_font_size_override("font_size", 20)
	_style_plate_button(back_btn, Color(0.88, 0.87, 0.80), Color(0.14, 0.15, 0.14))
	back_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click", 0.7, 0.0)
		visible = false
		closed.emit()
	)
	add_child(back_btn)

	var header_plate := PanelContainer.new()
	header_plate.position = Vector2(440, 24)
	header_plate.size = Vector2(380, 62)
	header_plate.add_theme_stylebox_override("panel", _make_riveted_style(Color(0.88, 0.87, 0.80), Color(0.24, 0.25, 0.23), 4))
	add_child(header_plate)

	var h_lbl := Label.new()
	h_lbl.text = "HANGAR – FORSCHUNG"
	h_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h_lbl.add_theme_font_size_override("font_size", 26)
	h_lbl.add_theme_color_override("font_color", Color(0.14, 0.15, 0.14))
	header_plate.add_child(h_lbl)

	var dollar_plate := PanelContainer.new()
	dollar_plate.position = Vector2(980, 28)
	dollar_plate.size = Vector2(264, 54)
	dollar_plate.add_theme_stylebox_override("panel", _make_riveted_style(Color(0.86, 0.85, 0.78), Color(0.24, 0.25, 0.23), 4))
	add_child(dollar_plate)

	_dollars_label = Label.new()
	_dollars_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dollars_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_dollars_label.add_theme_font_size_override("font_size", 26)
	_dollars_label.add_theme_color_override("font_color", Color(0.12, 0.28, 0.10))
	dollar_plate.add_child(_dollars_label)

	# LEFT 6-TAB VERTICAL BAR WITH AUTHENTIC WEAPON SYMBOLS (Screenshot 1!)
	var tab_frame := PanelContainer.new()
	tab_frame.position = Vector2(28, 118)
	tab_frame.size = Vector2(174, 562)
	tab_frame.add_theme_stylebox_override("panel", _make_riveted_style(Color(0.78, 0.78, 0.72), Color(0.20, 0.22, 0.20), 4))
	add_child(tab_frame)

	var tab_vbox := VBoxContainer.new()
	tab_vbox.add_theme_constant_override("separation", 6)
	tab_frame.add_child(tab_vbox)

	for tab_id in TABS:
		var btn := Button.new()
		btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
		btn.text = ""
		btn.pressed.connect(_select_tab.bind(tab_id))
		tab_vbox.add_child(btn)

		var row := HBoxContainer.new()
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row.offset_left = 8
		row.offset_right = -6
		row.offset_top = 4
		row.offset_bottom = -4
		row.alignment = BoxContainer.ALIGNMENT_BEGIN
		row.add_theme_constant_override("separation", 8)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(row)

		var ico := WeaponIconScript.new()
		ico.custom_minimum_size = Vector2(46, 46)
		ico.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ico.configure("symbol", tab_id, 1, false, false)
		row.add_child(ico)

		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(lbl)

		_tab_buttons[tab_id] = btn
		_tab_icons[tab_id] = ico
		_tab_labels[tab_id] = lbl

	# CENTER RESEARCH NODE CONTAINER
	_grid_canvas = Control.new()
	_grid_canvas.position = Vector2(215, 118)
	_grid_canvas.size = Vector2(580, 562)
	_grid_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_grid_canvas)

	# RIGHT RIVETED CLIPBOARD INSPECTOR WITH LARGE WEAPON ILLUSTRATION
	var info_plate := PanelContainer.new()
	info_plate.position = Vector2(822, 118)
	info_plate.size = Vector2(422, 562)
	info_plate.add_theme_stylebox_override("panel", _make_riveted_style(Color(0.88, 0.87, 0.80), Color(0.24, 0.25, 0.23), 5))
	add_child(info_plate)

	var iv := VBoxContainer.new()
	iv.add_theme_constant_override("separation", 12)
	info_plate.add_child(iv)

	var head_row := HBoxContainer.new()
	head_row.add_theme_constant_override("separation", 12)
	iv.add_child(head_row)

	_info_preview = WeaponIconScript.new()
	_info_preview.custom_minimum_size = Vector2(86, 86)
	_info_preview.configure("turret", "mg", 1, false, true)
	head_row.add_child(_info_preview)

	var title_col := VBoxContainer.new()
	title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_col.add_theme_constant_override("separation", 4)
	head_row.add_child(title_col)

	var title_line := HBoxContainer.new()
	title_line.add_theme_constant_override("separation", 6)
	title_col.add_child(title_line)

	_info_symbol = WeaponIconScript.new()
	_info_symbol.custom_minimum_size = Vector2(26, 26)
	_info_symbol.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_info_symbol.configure("symbol", "mg", 1, false, false)
	title_line.add_child(_info_symbol)

	_info_title = Label.new()
	_info_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_title.add_theme_font_size_override("font_size", 18)
	_info_title.add_theme_color_override("font_color", Color(0.12, 0.13, 0.12))
	title_line.add_child(_info_title)

	_info_role = Label.new()
	_info_role.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_role.add_theme_font_size_override("font_size", 12)
	_info_role.add_theme_color_override("font_color", Color(0.24, 0.36, 0.18))
	title_col.add_child(_info_role)

	iv.add_child(HSeparator.new())

	_info_body = Label.new()
	_info_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_info_body.add_theme_font_size_override("font_size", 14)
	_info_body.add_theme_color_override("font_color", Color(0.18, 0.19, 0.17))
	iv.add_child(_info_body)

	var stat_box := PanelContainer.new()
	stat_box.add_theme_stylebox_override("panel", _make_riveted_style(Color(0.16, 0.18, 0.16), Color(0.32, 0.34, 0.31), 2))
	iv.add_child(stat_box)

	_info_stats = Label.new()
	_info_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_stats.add_theme_font_size_override("font_size", 13)
	_info_stats.add_theme_color_override("font_color", Color(0.88, 0.90, 0.84))
	stat_box.add_child(_info_stats)

	_buy_btn = Button.new()
	_buy_btn.custom_minimum_size = Vector2(0, 56)
	_buy_btn.add_theme_font_size_override("font_size", 18)
	_buy_btn.pressed.connect(_on_buy_pressed)
	iv.add_child(_buy_btn)


func _style_plate_button(btn: Button, bg: Color, text_col: Color, border: Color = Color(0.22, 0.24, 0.22)) -> void:
	btn.add_theme_stylebox_override("normal", _make_riveted_style(bg, border, 3))
	btn.add_theme_stylebox_override("hover", _make_riveted_style(bg.lightened(0.08), Color(0.88, 0.68, 0.24), 3))
	btn.add_theme_stylebox_override("pressed", _make_riveted_style(bg.darkened(0.10), Color(0.92, 0.72, 0.24), 4))
	btn.add_theme_stylebox_override("disabled", _make_riveted_style(Color(0.34, 0.35, 0.33), Color(0.20, 0.21, 0.20), 2))
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col)
	btn.add_theme_color_override("font_pressed_color", text_col)
	btn.add_theme_color_override("font_disabled_color", Color(0.62, 0.62, 0.60))


func _select_tab(tab_id: String) -> void:
	AudioManager.play_sfx("ui_click", 0.65, 0.04)
	_selected_tab = tab_id
	_selected_node = {}
	_refresh()


func _refresh() -> void:
	_dollars_label.text = "$%d" % SaveManager.get_research_dollars()
	queue_redraw()

	# Refresh left tabs with weapon symbols
	var unlocked_lvl := SaveManager.get_unlocked_level()
	for tab_id in TABS:
		var btn: Button = _tab_buttons[tab_id]
		var ico: WeaponIconScript = _tab_icons[tab_id]
		var lbl: Label = _tab_labels[tab_id]
		var is_sel := (tab_id == _selected_tab)
		var locked := false
		var req_m := 1
		if tab_id != "abilities":
			req_m = int(GameData.TOWER_UNLOCK_MISSION.get(tab_id, 1))
			locked = unlocked_lvl < req_m
		ico.configure("symbol", tab_id, 1, locked, false)
		var title_txt: String = str(TAB_LABELS[tab_id])
		if locked:
			lbl.text = "%s\n(Ab M%d)" % [title_txt, req_m]
			lbl.add_theme_color_override("font_color", Color(0.24, 0.24, 0.22))
		else:
			lbl.text = title_txt
			lbl.add_theme_color_override("font_color", Color(0.10, 0.12, 0.10) if is_sel else Color(0.18, 0.19, 0.18))
		if is_sel:
			_style_plate_button(btn, Color(0.95, 0.94, 0.84), Color(0.10, 0.12, 0.10), Color(0.45, 0.80, 0.30))
		elif locked:
			_style_plate_button(btn, Color(0.48, 0.49, 0.46), Color(0.22, 0.22, 0.20), Color(0.25, 0.26, 0.24))
		else:
			_style_plate_button(btn, Color(0.84, 0.83, 0.76), Color(0.16, 0.17, 0.16), Color(0.32, 0.34, 0.31))

	# Rebuild grid node buttons
	for child in _grid_canvas.get_children():
		child.queue_free()
	_node_buttons.clear()

	if _selected_tab == "abilities":
		_build_ability_grid()
	else:
		_build_tower_grid(_selected_tab)

	_refresh_inspector()


func _add_node_content(btn: Button, icon_mode: String, weapon_id: String, tier: int, locked: bool, top_text: String, bottom_text: String, bought: bool) -> void:
	btn.text = ""
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 4
	v.offset_right = -4
	v.offset_top = 4
	v.offset_bottom = -4
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 1)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(v)

	if top_text != "":
		var t_lbl := Label.new()
		t_lbl.text = top_text
		t_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t_lbl.add_theme_font_size_override("font_size", 10)
		t_lbl.add_theme_color_override("font_color", Color(0.18, 0.22, 0.16))
		t_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(t_lbl)

	var ico := WeaponIconScript.new()
	ico.custom_minimum_size = Vector2(58, 54) if top_text == "" else Vector2(46, 44)
	ico.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ico.configure(icon_mode, weapon_id, tier, locked, false)
	v.add_child(ico)

	var b_lbl := Label.new()
	b_lbl.text = bottom_text
	b_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b_lbl.add_theme_font_size_override("font_size", 14)
	if bought:
		b_lbl.add_theme_color_override("font_color", Color(0.14, 0.42, 0.08))
	elif locked:
		b_lbl.add_theme_color_override("font_color", Color(0.24, 0.25, 0.23))
	else:
		b_lbl.add_theme_color_override("font_color", Color(0.12, 0.13, 0.12))
	b_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(b_lbl)


func _build_tower_grid(t_id: String) -> void:
	var cfg: Dictionary = GameData.TOWERS[t_id]
	var tier_costs: Array = cfg["hangar_tier_costs"]
	var stat_costs: Dictionary = cfg["hangar_stat_costs"]
	var col_xs: Array[float] = [44.0, 219.0, 394.0]
	var row_ys: Array[float] = [14.0, 144.0, 274.0, 404.0]
	var bw := 132.0
	var bh := 104.0

	var stat_labels := {
		"damage": "SCHADEN" if t_id != "radar" else "AURA-SCHD",
		"range": "REICHWEITE",
		"fire_rate": "FEUERRATE" if t_id != "radar" else "AURA-RNG",
	}

	# Row 0: Tier 1 / 2 / 3 unlocks with authentic top-down turret illustrations (Screenshot 1!)
	for c in range(3):
		var bought := SaveManager.is_tier_bought(t_id, c)
		var can_buy := SaveManager.can_buy_tier(t_id, c)
		var cost: int = int(tier_costs[c])
		var meta := {"kind": "tier", "id": t_id, "col": c, "cost": cost}
		var btn := Button.new()
		btn.position = Vector2(col_xs[c], row_ys[0])
		btn.size = Vector2(bw, bh)
		_style_research_node(btn, bought, can_buy, _is_node_selected(meta))
		var status_txt := "GEKAUFT" if bought else ("$%d" % cost)
		_add_node_content(btn, "turret", t_id, c + 1, not bought and not can_buy, "STUFE %d" % (c + 1), status_txt, bought)
		btn.pressed.connect(_on_node_clicked.bind(meta))
		_grid_canvas.add_child(btn)

	# Rows 1-3: Damage / Range / Fire Rate with authentic stat icons (Screenshot 1!)
	for r_i in range(STAT_ROWS.size()):
		var stat_key: String = STAT_ROWS[r_i]
		var costs_arr: Array = stat_costs[stat_key]
		for c in range(3):
			var bought := SaveManager.is_stat_bought(t_id, stat_key, c)
			var can_buy := SaveManager.can_buy_stat(t_id, stat_key, c)
			var cost: int = int(costs_arr[c])
			var meta := {"kind": "stat", "id": t_id, "col": c, "stat_key": stat_key, "cost": cost}
			var btn := Button.new()
			btn.position = Vector2(col_xs[c], row_ys[r_i + 1])
			btn.size = Vector2(bw, bh)
			_style_research_node(btn, bought, can_buy, _is_node_selected(meta))
			var bonus_pct := int(round(float(GameData.HANGAR_STAT_BONUSES[stat_key][c]) * 100.0))
			var top_txt := "%s +%d%%" % [str(stat_labels[stat_key]), bonus_pct]
			var bot_txt := "GEKAUFT" if bought else ("$%d" % cost)
			_add_node_content(btn, "stat", stat_key, 1, not bought and not can_buy, top_txt, bot_txt, bought)
			btn.pressed.connect(_on_node_clicked.bind(meta))
			_grid_canvas.add_child(btn)


func _build_ability_grid() -> void:
	var col_xs: Array[float] = [44.0, 219.0, 394.0]
	var row_ys: Array[float] = [46.0, 191.0, 336.0]
	var bw := 132.0
	var bh := 108.0

	for r in range(3):
		var ab_id: String = GameData.ABILITY_ORDER[r]
		var cfg: Dictionary = GameData.ABILITIES[ab_id]
		var costs: Array = GameData.ABILITY_HANGAR_COSTS[ab_id]
		var cur_lvl := SaveManager.get_ability_research_level(ab_id)
		for c in range(3):
			var target_lvl := c + 1
			var bought := cur_lvl >= target_lvl
			var can_buy := SaveManager.can_buy_ability_level(ab_id, target_lvl)
			var cost: int = int(costs[c])
			var meta := {"kind": "ability", "id": ab_id, "col": target_lvl, "cost": cost}
			var btn := Button.new()
			btn.position = Vector2(col_xs[c], row_ys[r])
			btn.size = Vector2(bw, bh)
			_style_research_node(btn, bought, can_buy, _is_node_selected(meta))
			var top_txt := "%s ST.%d" % [str(cfg["name"]).to_upper(), target_lvl]
			var bot_txt := "GEKAUFT" if bought else ("$%d" % cost)
			_add_node_content(btn, "symbol", ab_id, target_lvl, not bought and not can_buy, top_txt, bot_txt, bought)
			btn.pressed.connect(_on_node_clicked.bind(meta))
			_grid_canvas.add_child(btn)


func _style_research_node(btn: Button, bought: bool, can_buy: bool, selected: bool) -> void:
	var border := Color(0.96, 0.78, 0.22) if selected else (Color(0.42, 0.78, 0.30) if bought else (Color(0.24, 0.26, 0.24) if can_buy else Color(0.18, 0.19, 0.18)))
	if bought:
		_style_plate_button(btn, Color(0.80, 0.88, 0.72), Color(0.12, 0.26, 0.08), border)
	elif can_buy:
		_style_plate_button(btn, Color(0.92, 0.91, 0.84), Color(0.14, 0.15, 0.14), border)
	else:
		_style_plate_button(btn, Color(0.56, 0.57, 0.54), Color(0.20, 0.21, 0.20), border)


func _is_node_selected(meta: Dictionary) -> bool:
	if _selected_node.is_empty():
		return false
	return (
		str(_selected_node.get("kind", "")) == str(meta.get("kind", ""))
		and str(_selected_node.get("id", "")) == str(meta.get("id", ""))
		and int(_selected_node.get("col", -1)) == int(meta.get("col", -2))
		and str(_selected_node.get("stat_key", "")) == str(meta.get("stat_key", ""))
	)


func _on_node_clicked(meta: Dictionary) -> void:
	AudioManager.play_sfx("ui_click", 0.7, 0.05)
	_selected_node = meta
	_refresh()


func _refresh_inspector() -> void:
	if _selected_tab == "abilities":
		if _selected_node.is_empty():
			_info_preview.configure("symbol", "abilities", 1, false, true)
			_info_symbol.configure("symbol", "abilities", 1, false, false)
			_info_title.text = "SPEZIALWAFFEN"
			_info_role.text = "Mine • Chrono-Teleport • Luftschlag"
			_info_body.text = "Wähle links ein Upgrade für Panzermine, Chrono-Teleport oder Artillerie-Luftschlag.\n\nSpezialwaffen schalten sich im Kampagnenverlauf frei (Mission 2, 5 und 7) und können hier dauerhaft verstärkt werden!"
			_info_stats.text = "Mine: Stufe %d/3  •  Teleport: Stufe %d/3  •  Luftschlag: Stufe %d/3" % [
				SaveManager.get_ability_research_level("mine"),
				SaveManager.get_ability_research_level("teleport"),
				SaveManager.get_ability_research_level("airstrike"),
			]
			_buy_btn.text = "KNOTEN AUSWÄHLEN"
			_buy_btn.disabled = true
			_style_plate_button(_buy_btn, Color(0.45, 0.46, 0.44), Color(0.20, 0.20, 0.20))
			return

		var ab_id: String = str(_selected_node["id"])
		var target_lvl: int = int(_selected_node["col"])
		var cost: int = int(_selected_node["cost"])
		var cfg: Dictionary = GameData.ABILITIES[ab_id]
		var eff: Dictionary = GameData.get_effective_ability_stats(ab_id)
		var req_m: int = int(GameData.ABILITY_UNLOCK_MISSION.get(ab_id, 1))
		var cur_lvl := SaveManager.get_ability_research_level(ab_id)
		var bought := cur_lvl >= target_lvl
		var can_buy := SaveManager.can_buy_ability_level(ab_id, target_lvl)
		var ab_locked := SaveManager.get_unlocked_level() < req_m

		_info_preview.configure("symbol", ab_id, target_lvl, ab_locked, true)
		_info_symbol.configure("symbol", ab_id, 1, ab_locked, false)
		_info_title.text = "%s – STUFE %d" % [str(cfg["name"]).to_upper(), target_lvl]
		_info_role.text = "Spezialwaffe  •  Hotkey [%s]  •  Ab Mission %d" % [str(cfg["hotkey"]), req_m]
		_info_body.text = "%s\n\nVerstärkt Wirkung, Radius und verkürzt die Nachladezeit dauerhaft in allen Missionen." % str(cfg["desc"])
		_info_stats.text = "Aktuell (Stufe %d/3): Radius %d px  •  Cooldown %ds%s" % [
			cur_lvl, int(eff["radius"]), int(round(float(eff["cooldown"]))),
			("  •  Schaden %d" % int(eff["damage"])) if float(eff["damage"]) > 0.0 else ""
		]
		if bought:
			_buy_btn.text = "BEREITS ERFORSCHT ✓"
			_buy_btn.disabled = true
			_style_plate_button(_buy_btn, Color(0.55, 0.72, 0.48), Color(0.10, 0.20, 0.08))
		elif ab_locked:
			_buy_btn.text = "FREIGESCHALTET AB MISSION %d" % req_m
			_buy_btn.disabled = true
			_style_plate_button(_buy_btn, Color(0.44, 0.45, 0.43), Color(0.20, 0.20, 0.20))
		elif target_lvl > cur_lvl + 1:
			_buy_btn.text = "ZUERST FORSCHUNG %d KAUFEN" % (target_lvl - 1)
			_buy_btn.disabled = true
			_style_plate_button(_buy_btn, Color(0.44, 0.45, 0.43), Color(0.20, 0.20, 0.20))
		elif can_buy:
			_buy_btn.text = "ERFORSCHEN – $%d" % cost
			_buy_btn.disabled = false
			_style_plate_button(_buy_btn, Color(0.46, 0.78, 0.36), Color(0.08, 0.16, 0.06), Color(0.20, 0.44, 0.16))
		else:
			_buy_btn.text = "ZU WENIG $ ($%d BENÖTIGT)" % cost
			_buy_btn.disabled = true
			_style_plate_button(_buy_btn, Color(0.62, 0.36, 0.32), Color(0.95, 0.92, 0.88))
		return

	# Tower tab inspector
	var t_id := _selected_tab
	var cfg: Dictionary = GameData.TOWERS[t_id]
	var req_m: int = int(GameData.TOWER_UNLOCK_MISSION.get(t_id, 1))
	var tower_locked := SaveManager.get_unlocked_level() < req_m
	var dmg_b := int(round(SaveManager.get_tower_stat_bonus(t_id, "damage") * 100.0))
	var rng_b := int(round(SaveManager.get_tower_stat_bonus(t_id, "range") * 100.0))
	var rate_b := int(round(SaveManager.get_tower_stat_bonus(t_id, "fire_rate") * 100.0))
	var max_t := SaveManager.get_max_unlocked_tower_tier(t_id)

	_info_symbol.configure("symbol", t_id, 1, tower_locked, false)

	if _selected_node.is_empty():
		_info_preview.configure("turret", t_id, maxi(1, max_t), tower_locked, true)
		_info_title.text = str(cfg["name"]).to_upper()
		_info_role.text = "%s  •  Hotkey [%s]" % [str(cfg["role"]), str(cfg["hotkey"])]
		_info_body.text = "%s\n\nKlicke ein Feld im Forschungsbaum an, um eine neue Ausbaustufe oder dauerhafte Waffen-Upgrades mit deinen Hangar-$ zu kaufen." % str(cfg["hangar_desc"])
		_info_stats.text = "Freigeschaltete Stufen: %d / 3\nBoni: Schaden +%d%%  •  Reichweite +%d%%  •  Feuerrate +%d%%" % [max_t, dmg_b, rng_b, rate_b]
		_buy_btn.text = "UPGRADE AUSWÄHLEN"
		_buy_btn.disabled = true
		_style_plate_button(_buy_btn, Color(0.45, 0.46, 0.44), Color(0.20, 0.20, 0.20))
		return

	var kind: String = str(_selected_node["kind"])
	var col: int = int(_selected_node["col"])
	var cost: int = int(_selected_node["cost"])
	var bought := false
	var can_buy := false
	var prereq_msg := ""

	if kind == "tier":
		bought = SaveManager.is_tier_bought(t_id, col)
		can_buy = SaveManager.can_buy_tier(t_id, col)
		_info_preview.configure("turret", t_id, col + 1, not bought and not can_buy, true)
		_info_title.text = "%s – STUFE %d" % [str(cfg["short_name"]).to_upper(), col + 1]
		_info_role.text = "%s  •  Ausbaustufe %d/3" % [str(cfg["name"]), col + 1]
		_info_body.text = "Schaltet die Ausbaustufe %d für den %s in allen Missionen frei.\n\nErmöglicht außerdem die zugehörige Forschungsspalte für Schaden, Reichweite und Feuerrate!" % [col + 1, str(cfg["name"])]
		if tower_locked:
			prereq_msg = "FREIGESCHALTET AB MISSION %d" % req_m
		elif col > 0 and not SaveManager.is_tier_bought(t_id, col - 1):
			prereq_msg = "ZUERST STUFE %d ERFORSCHEN" % col
	else:
		var stat_key: String = str(_selected_node["stat_key"])
		bought = SaveManager.is_stat_bought(t_id, stat_key, col)
		can_buy = SaveManager.can_buy_stat(t_id, stat_key, col)
		_info_preview.configure("turret", t_id, col + 1, tower_locked, true)
		var pct := int(round(float(GameData.HANGAR_STAT_BONUSES[stat_key][col]) * 100.0))
		var nice_stat := "SCHADEN" if stat_key == "damage" else ("REICHWEITE" if stat_key == "range" else "FEUERRATE")
		if t_id == "radar" and stat_key == "damage":
			nice_stat = "AURA-SCHADENSBONUS"
		elif t_id == "radar" and stat_key == "fire_rate":
			nice_stat = "AURA-REICHWEITENBONUS"
		_info_title.text = "%s: %s +%d%%" % [str(cfg["short_name"]).to_upper(), nice_stat, pct]
		_info_role.text = "%s  •  Forschung Spalte %d" % [str(cfg["name"]), col + 1]
		_info_body.text = "Erhöht dauerhaft %s für alle %s (Stufe 1–3) in jeder Mission um +%d%%." % [nice_stat, str(cfg["name"]), pct]
		if not SaveManager.is_tier_bought(t_id, col):
			prereq_msg = "BENÖTIGT STUFE %d" % (col + 1)
		elif stat_key == "range" and not SaveManager.is_stat_bought(t_id, "damage", col):
			prereq_msg = "ZUERST SCHADEN (SPALTE %d)" % (col + 1)
		elif stat_key == "fire_rate" and not SaveManager.is_stat_bought(t_id, "range", col):
			prereq_msg = "ZUERST REICHWEITE (SPALTE %d)" % (col + 1)

	_info_stats.text = "Aktuelle Boni (%s):\nSchaden +%d%%  •  Reichweite +%d%%  •  Feuerrate +%d%%" % [str(cfg["short_name"]), dmg_b, rng_b, rate_b]

	if bought:
		_buy_btn.text = "BEREITS GEKAUFT ✓"
		_buy_btn.disabled = true
		_style_plate_button(_buy_btn, Color(0.55, 0.72, 0.48), Color(0.10, 0.20, 0.08))
	elif prereq_msg != "":
		_buy_btn.text = prereq_msg
		_buy_btn.disabled = true
		_style_plate_button(_buy_btn, Color(0.44, 0.45, 0.43), Color(0.20, 0.20, 0.20))
	elif can_buy:
		_buy_btn.text = "KAUFEN – $%d" % cost
		_buy_btn.disabled = false
		_style_plate_button(_buy_btn, Color(0.46, 0.78, 0.36), Color(0.08, 0.16, 0.06), Color(0.20, 0.44, 0.16))
	else:
		_buy_btn.text = "ZU WENIG $ ($%d BENÖTIGT)" % cost
		_buy_btn.disabled = true
		_style_plate_button(_buy_btn, Color(0.62, 0.36, 0.32), Color(0.95, 0.92, 0.88))


func _on_buy_pressed() -> void:
	if _selected_node.is_empty():
		return
	var kind: String = str(_selected_node["kind"])
	var id: String = str(_selected_node["id"])
	var col: int = int(_selected_node["col"])
	var ok := false
	if kind == "tier":
		ok = SaveManager.buy_tier(id, col)
	elif kind == "stat":
		ok = SaveManager.buy_stat(id, str(_selected_node["stat_key"]), col)
	elif kind == "ability":
		ok = SaveManager.buy_ability_level(id, col)

	if ok:
		AudioManager.play_sfx("upgrade", 0.9, 0.04)
		_refresh()
	else:
		AudioManager.play_sfx("ui_click", 0.5, -0.2)
