extends Control

const UITheme = preload("res://scripts/ui/ui_theme.gd")
const WeaponIconScript = preload("res://scripts/ui/weapon_icon.gd")

signal closed()

const TABS: Array[String] = ["mg", "cannon", "sniper", "slow", "radar", "abilities"]
const TAB_LABELS: Dictionary = {
	"mg": "MG-01",
	"cannon": "KANONE",
	"sniper": "SNIPER",
	"slow": "KRYO",
	"radar": "RADAR",
	"abilities": "SPEZIAL",
}

const STAT_ROWS: Array[String] = ["damage", "range", "fire_rate"]

# Military-Sci-Fi Holo Command Console Palette
const COL_BG_VOID := Color(0.04, 0.06, 0.07)
const COL_PANEL_DARK := Color(0.07, 0.10, 0.12, 0.96)
const COL_PANEL_MID := Color(0.10, 0.14, 0.17, 0.96)
const COL_STEEL_BORDER := Color(0.24, 0.34, 0.38)
const COL_HOLO_CYAN := Color(0.20, 0.86, 0.96)
const COL_HOLO_GREEN := Color(0.30, 0.96, 0.56)
const COL_MIL_AMBER := Color(0.96, 0.74, 0.22)
const COL_ALERT_RED := Color(0.92, 0.30, 0.26)
const COL_TEXT_BRIGHT := Color(0.90, 0.96, 0.97)
const COL_TEXT_DIM := Color(0.56, 0.68, 0.72)

var _selected_tab: String = "mg"
var _selected_node: Dictionary = {} # {kind: "tier"|"stat"|"ability", id, col, stat_key}
var _anim_time: float = 0.0

var _back_btn: Button
var _budget_sub_lbl: Label
var _bay_lbl: Label
var _insp_tag_lbl: Label
var _dollars_label: Label
var _tab_buttons: Dictionary = {}
var _tab_icons: Dictionary = {}
var _tab_labels: Dictionary = {}
var _tab_bars: Dictionary = {}
var _col_headers: Array[Label] = []
var _grid_canvas: Control
var _info_preview: WeaponIconScript
var _info_symbol: WeaponIconScript
var _info_title: Label
var _info_role: Label
var _info_body: Label
var _info_stats: Label
var _stat_bars_box: VBoxContainer
var _buy_btn: Button
var _font: Font


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_font = ThemeDB.fallback_font
	_build_ui()
	Loc.language_changed.connect(func(_l: String): _refresh())
	_select_tab("mg")


func _process(delta: float) -> void:
	if not visible:
		return
	_anim_time += delta
	queue_redraw()


func open_hangar() -> void:
	visible = true
	_refresh()


func _draw() -> void:
	# 1. Deep dark armored void + subtle gradient bands
	draw_rect(Rect2(Vector2.ZERO, size), COL_BG_VOID)
	draw_rect(Rect2(0.0, 0.0, size.x, 96.0), Color(0.06, 0.09, 0.11, 0.95))
	draw_rect(Rect2(0.0, size.y - 30.0, size.x, 30.0), Color(0.05, 0.08, 0.10, 0.98))

	# Outer beveled armored hull frame + cyan telemetry trim
	draw_rect(Rect2(6.0, 6.0, size.x - 12.0, size.y - 12.0), Color(0.18, 0.25, 0.28), false, 3.0)
	draw_rect(Rect2(11.0, 11.0, size.x - 22.0, size.y - 22.0), Color(0.16, 0.56, 0.64, 0.45), false, 1.2)

	# Military hazard stripes flanking top command rail
	_draw_hazard_strip(Rect2(220.0, 44.0, 138.0, 12.0))
	_draw_hazard_strip(Rect2(832.0, 44.0, 132.0, 12.0))
	draw_line(Vector2(18.0, 96.0), Vector2(size.x - 18.0, 96.0), Color(0.20, 0.72, 0.82, 0.50), 1.5)

	# 2. Central Holographic R&D Blueprint Viewport
	var vp := Rect2(214.0, 108.0, 594.0, 574.0)
	draw_rect(vp, Color(0.05, 0.09, 0.11, 0.98))
	draw_rect(vp, Color(0.18, 0.54, 0.62, 0.65), false, 2.0)

	# Holo blueprint grid (minor + major crosshairs)
	var gx := vp.position.x + 28.0
	var gx_idx := 0
	while gx < vp.end.x:
		var is_major := (gx_idx % 3 == 0)
		var gcol := Color(0.16, 0.56, 0.66, 0.22 if is_major else 0.10)
		draw_line(Vector2(gx, vp.position.y), Vector2(gx, vp.end.y), gcol, 1.0)
		gx += 32.0
		gx_idx += 1
	var gy := vp.position.y + 28.0
	var gy_idx := 0
	while gy < vp.end.y:
		var is_major := (gy_idx % 3 == 0)
		var gcol := Color(0.16, 0.56, 0.66, 0.22 if is_major else 0.10)
		draw_line(Vector2(vp.position.x, gy), Vector2(vp.end.x, gy), gcol, 1.0)
		gy += 32.0
		gy_idx += 1

	# Animated orbital radar rings & sweep inside holographic viewport
	var radar_c := Vector2(vp.position.x + vp.size.x * 0.5, vp.position.y + vp.size.y * 0.52)
	for r: float in [95.0, 185.0, 268.0]:
		draw_arc(radar_c, r, 0.0, TAU, 56, Color(0.18, 0.72, 0.82, 0.13), 1.2)
	var sweep_a := fmod(_anim_time * 0.65, TAU)
	var sweep_p1 := radar_c + Vector2(cos(sweep_a), sin(sweep_a)) * 268.0
	var sweep_p2 := radar_c + Vector2(cos(sweep_a - 0.28), sin(sweep_a - 0.28)) * 268.0
	draw_colored_polygon(PackedVector2Array([radar_c, sweep_p1, sweep_p2]), Color(0.18, 0.84, 0.94, 0.07))
	draw_line(radar_c, sweep_p1, Color(0.24, 0.92, 0.98, 0.24), 1.6)

	# Drifting subtle holographic scanline across central chamber
	var scan_y := vp.position.y + fmod(_anim_time * 48.0, vp.size.y)
	draw_rect(Rect2(vp.position.x + 2.0, scan_y - 6.0, vp.size.x - 4.0, 12.0), Color(0.20, 0.88, 0.96, 0.05))
	draw_line(Vector2(vp.position.x + 2.0, scan_y), Vector2(vp.end.x - 2.0, scan_y), Color(0.28, 0.92, 0.98, 0.20), 1.2)

	# Tactical corner brackets framing viewport
	_draw_corner_brackets(vp, 16.0, COL_HOLO_CYAN, 2.4)

	# 3. Animated glowing plasma energy conduits behind research nodes
	_draw_connector_pipes()

	# 4. Bottom military-sci-fi telemetry status strip
	if _font != null:
		var pulse_dot := 0.55 + 0.45 * sin(_anim_time * 4.0)
		draw_circle(Vector2(28.0, size.y - 15.0), 4.0, Color(0.28, 0.96, 0.54, pulse_dot))
		var footer_txt := Loc.pick(
			"SYS://DEFENSE-RESEARCH-CORE   •   UPLINK: ONLINE   •   KLASSIFIZIERUNG: STRENG GEHEIM   •   FREIGABE: KOMMANDANT",
			"SYS://DEFENSE-RESEARCH-CORE   •   UPLINK: ONLINE   •   CLASSIFICATION: TOP SECRET   •   CLEARANCE: COMMANDER"
		)
		draw_string(_font, Vector2(40.0, size.y - 10.0), footer_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.42, 0.66, 0.72, 0.85))


func _draw_hazard_strip(rect: Rect2) -> void:
	draw_rect(rect, Color(0.10, 0.11, 0.10))
	var x := rect.position.x - 8.0
	while x < rect.end.x:
		var x0 := clampf(x, rect.position.x, rect.end.x)
		var x1 := clampf(x + 8.0, rect.position.x, rect.end.x)
		var x2 := clampf(x + 2.0, rect.position.x, rect.end.x)
		var x3 := clampf(x - 6.0, rect.position.x, rect.end.x)
		if x1 > x0:
			draw_colored_polygon(PackedVector2Array([
				Vector2(x0, rect.position.y),
				Vector2(x1, rect.position.y),
				Vector2(x2, rect.end.y),
				Vector2(x3, rect.end.y),
			]), Color(0.86, 0.64, 0.16, 0.72))
		x += 16.0
	draw_rect(rect, Color(0.26, 0.34, 0.36), false, 1.2)


func _draw_corner_brackets(rect: Rect2, arm: float, col: Color, width: float) -> void:
	var tl := rect.position
	var tr := Vector2(rect.end.x, rect.position.y)
	var bl := Vector2(rect.position.x, rect.end.y)
	var br := rect.end
	draw_polyline(PackedVector2Array([tl + Vector2(0, arm), tl, tl + Vector2(arm, 0)]), col, width)
	draw_polyline(PackedVector2Array([tr + Vector2(-arm, 0), tr, tr + Vector2(0, arm)]), col, width)
	draw_polyline(PackedVector2Array([bl + Vector2(0, -arm), bl, bl + Vector2(arm, 0)]), col, width)
	draw_polyline(PackedVector2Array([br + Vector2(-arm, 0), br, br + Vector2(0, -arm)]), col, width)


func _draw_energy_conduit(p1: Vector2, p2: Vector2, active: bool, accent: Color = COL_HOLO_GREEN) -> void:
	if active:
		# Outer plasma glow + armored jacket + bright inner beam
		draw_line(p1, p2, Color(accent.r, accent.g, accent.b, 0.18), 13.0)
		draw_line(p1, p2, Color(0.06, 0.14, 0.14), 7.5)
		draw_line(p1, p2, Color(accent.r, accent.g, accent.b, 0.90), 3.4)
		# Traveling energy pulse packet along the conduit
		var t := fmod(_anim_time * 0.75, 1.0)
		var pulse_pos := p1.lerp(p2, t)
		draw_circle(pulse_pos, 5.2, Color(accent.r, accent.g, accent.b, 0.35))
		draw_circle(pulse_pos, 2.6, Color(0.92, 1.0, 0.96, 0.96))
	else:
		# Recessed offline cable channel
		draw_line(p1, p2, Color(0.08, 0.12, 0.14, 0.92), 7.0)
		draw_line(p1, p2, Color(0.18, 0.26, 0.30, 0.72), 2.2)


func _draw_connector_pipes() -> void:
	if _selected_tab == "abilities":
		for r in range(3):
			var ab_id: String = GameData.ABILITY_ORDER[r]
			var cur_lvl: int = SaveManager.get_ability_research_level(ab_id)
			var y := 230.0 + float(r) * 145.0
			for c in range(2):
				var x1 := 332.0 + float(c) * 178.0
				var x2 := 332.0 + float(c + 1) * 178.0
				_draw_energy_conduit(Vector2(x1, y), Vector2(x2, y), cur_lvl > c, COL_HOLO_CYAN)
		return

	# Tower 3x4 modular energy matrix conduits
	var t_id := _selected_tab
	var col_xs: Array[float] = [332.0, 510.0, 688.0]
	var row_ys: Array[float] = [204.0, 330.0, 456.0, 582.0]
	var t0_bought := SaveManager.is_tier_bought(t_id, 0)
	var t1_bought := SaveManager.is_tier_bought(t_id, 1)
	var t2_bought := SaveManager.is_tier_bought(t_id, 2)

	# Horizontal tier power bus
	_draw_energy_conduit(Vector2(214.0, row_ys[0]), Vector2(col_xs[0], row_ys[0]), t0_bought, COL_HOLO_GREEN)
	_draw_energy_conduit(Vector2(col_xs[0], row_ys[0]), Vector2(col_xs[1], row_ys[0]), t1_bought, COL_HOLO_GREEN)
	_draw_energy_conduit(Vector2(col_xs[1], row_ys[0]), Vector2(col_xs[2], row_ys[0]), t2_bought, COL_HOLO_GREEN)

	# Vertical stat research conduits per tier column
	for c in range(3):
		var tier_ok := SaveManager.is_tier_bought(t_id, c)
		var d_ok := SaveManager.is_stat_bought(t_id, "damage", c)
		var r_ok := SaveManager.is_stat_bought(t_id, "range", c)
		_draw_energy_conduit(Vector2(col_xs[c], row_ys[0]), Vector2(col_xs[c], row_ys[1]), tier_ok, COL_HOLO_CYAN)
		_draw_energy_conduit(Vector2(col_xs[c], row_ys[1]), Vector2(col_xs[c], row_ys[2]), d_ok, COL_HOLO_CYAN)
		_draw_energy_conduit(Vector2(col_xs[c], row_ys[2]), Vector2(col_xs[c], row_ys[3]), r_ok, COL_HOLO_CYAN)


func _make_tactical_style(bg: Color, border: Color, border_w: int = 2, corner_r: int = 4, pad_x: int = 10, pad_y: int = 6) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.corner_radius_top_left = corner_r + 4
	sb.corner_radius_top_right = corner_r
	sb.corner_radius_bottom_right = corner_r + 4
	sb.corner_radius_bottom_left = corner_r
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb


func _build_ui() -> void:
	# 1. TOP COMMAND HEADER BAR
	_back_btn = Button.new()
	_back_btn.position = Vector2(24, 22)
	_back_btn.size = Vector2(182, 54)
	_back_btn.add_theme_font_size_override("font_size", 16)
	_style_sci_button(_back_btn, Color(0.10, 0.15, 0.18), COL_TEXT_BRIGHT, COL_HOLO_CYAN)
	_back_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click", 0.7, 0.0)
		visible = false
		closed.emit()
	)
	add_child(_back_btn)

	var header_plate := PanelContainer.new()
	header_plate.position = Vector2(368, 16)
	header_plate.size = Vector2(454, 68)
	header_plate.add_theme_stylebox_override("panel", _make_tactical_style(Color(0.08, 0.13, 0.16, 0.98), COL_HOLO_CYAN, 2, 3, 12, 4))
	add_child(header_plate)

	var hv := VBoxContainer.new()
	hv.alignment = BoxContainer.ALIGNMENT_CENTER
	hv.add_theme_constant_override("separation", 0)
	header_plate.add_child(hv)

	var tag_lbl := Label.new()
	tag_lbl.text = "// TACTICAL R&D COMMAND TERMINAL"
	tag_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag_lbl.add_theme_font_size_override("font_size", 10)
	tag_lbl.add_theme_color_override("font_color", COL_HOLO_CYAN)
	hv.add_child(tag_lbl)

	var h_lbl := Label.new()
	h_lbl.text = "▸  DEFENSE RESEARCH  ◂"
	h_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h_lbl.add_theme_font_size_override("font_size", 24)
	h_lbl.add_theme_color_override("font_color", COL_TEXT_BRIGHT)
	hv.add_child(h_lbl)

	var dollar_plate := PanelContainer.new()
	dollar_plate.position = Vector2(974, 18)
	dollar_plate.size = Vector2(282, 62)
	dollar_plate.add_theme_stylebox_override("panel", _make_tactical_style(Color(0.06, 0.14, 0.11, 0.98), COL_HOLO_GREEN, 2, 3, 12, 4))
	add_child(dollar_plate)

	var dv := VBoxContainer.new()
	dv.alignment = BoxContainer.ALIGNMENT_CENTER
	dv.add_theme_constant_override("separation", 0)
	dollar_plate.add_child(dv)

	_budget_sub_lbl = Label.new()
	_budget_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_budget_sub_lbl.add_theme_font_size_override("font_size", 10)
	_budget_sub_lbl.add_theme_color_override("font_color", Color(0.55, 0.88, 0.66))
	dv.add_child(_budget_sub_lbl)

	_dollars_label = Label.new()
	_dollars_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dollars_label.add_theme_font_size_override("font_size", 25)
	_dollars_label.add_theme_color_override("font_color", COL_HOLO_GREEN)
	dv.add_child(_dollars_label)

	# 2. LEFT 6-MODULE ARMORED WEAPON SELECTOR
	var tab_frame := PanelContainer.new()
	tab_frame.position = Vector2(24, 108)
	tab_frame.size = Vector2(180, 574)
	tab_frame.add_theme_stylebox_override("panel", _make_tactical_style(COL_PANEL_DARK, COL_STEEL_BORDER, 2, 3, 8, 8))
	add_child(tab_frame)

	var tab_vbox := VBoxContainer.new()
	tab_vbox.add_theme_constant_override("separation", 7)
	tab_frame.add_child(tab_vbox)

	_bay_lbl = Label.new()
	_bay_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bay_lbl.add_theme_font_size_override("font_size", 11)
	_bay_lbl.add_theme_color_override("font_color", COL_HOLO_CYAN)
	tab_vbox.add_child(_bay_lbl)

	for tab_id in TABS:
		var btn := Button.new()
		btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
		btn.text = ""
		btn.pressed.connect(_select_tab.bind(tab_id))
		tab_vbox.add_child(btn)

		var row := HBoxContainer.new()
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row.offset_left = 7
		row.offset_right = -7
		row.offset_top = 4
		row.offset_bottom = -4
		row.alignment = BoxContainer.ALIGNMENT_BEGIN
		row.add_theme_constant_override("separation", 8)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(row)

		var ico := WeaponIconScript.new()
		ico.custom_minimum_size = Vector2(44, 44)
		ico.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ico.configure("symbol", tab_id, 1, false, true)
		row.add_child(ico)

		var col_v := VBoxContainer.new()
		col_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col_v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		col_v.add_theme_constant_override("separation", 2)
		col_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(col_v)

		var lbl := Label.new()
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col_v.add_child(lbl)

		var prog := Label.new()
		prog.add_theme_font_size_override("font_size", 10)
		prog.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col_v.add_child(prog)

		_tab_buttons[tab_id] = btn
		_tab_icons[tab_id] = ico
		_tab_labels[tab_id] = lbl
		_tab_bars[tab_id] = prog

	# 3. CENTER HOLOGRAPHIC RESEARCH NODE CONTAINER + COLUMN HEADERS
	_grid_canvas = Control.new()
	_grid_canvas.position = Vector2(214, 108)
	_grid_canvas.size = Vector2(594, 574)
	_grid_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_grid_canvas)

	_col_headers.clear()
	var col_header_xs: Array[float] = [50.0, 228.0, 406.0]
	for i in range(3):
		var ch := Label.new()
		ch.position = Vector2(col_header_xs[i], 14.0)
		ch.size = Vector2(136.0, 20.0)
		ch.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ch.add_theme_font_size_override("font_size", 11)
		ch.add_theme_color_override("font_color", COL_HOLO_CYAN)
		ch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_grid_canvas.add_child(ch)
		_col_headers.append(ch)

	# 4. RIGHT TACTICAL HOLO-SCHEMATIC INSPECTOR
	var info_plate := PanelContainer.new()
	info_plate.position = Vector2(822, 108)
	info_plate.size = Vector2(434, 574)
	info_plate.add_theme_stylebox_override("panel", _make_tactical_style(COL_PANEL_DARK, COL_HOLO_CYAN.darkened(0.25), 2, 4, 14, 12))
	add_child(info_plate)

	var iv := VBoxContainer.new()
	iv.add_theme_constant_override("separation", 10)
	info_plate.add_child(iv)

	_insp_tag_lbl = Label.new()
	_insp_tag_lbl.add_theme_font_size_override("font_size", 10)
	_insp_tag_lbl.add_theme_color_override("font_color", COL_HOLO_CYAN)
	iv.add_child(_insp_tag_lbl)

	var head_row := HBoxContainer.new()
	head_row.add_theme_constant_override("separation", 12)
	iv.add_child(head_row)

	var preview_frame := PanelContainer.new()
	preview_frame.add_theme_stylebox_override("panel", _make_tactical_style(Color(0.05, 0.11, 0.13), COL_HOLO_CYAN, 2, 3, 4, 4))
	head_row.add_child(preview_frame)

	_info_preview = WeaponIconScript.new()
	_info_preview.custom_minimum_size = Vector2(82, 82)
	_info_preview.configure("turret", "mg", 1, false, false)
	preview_frame.add_child(_info_preview)

	var title_col := VBoxContainer.new()
	title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_col.add_theme_constant_override("separation", 5)
	head_row.add_child(title_col)

	var title_line := HBoxContainer.new()
	title_line.add_theme_constant_override("separation", 7)
	title_col.add_child(title_line)

	_info_symbol = WeaponIconScript.new()
	_info_symbol.custom_minimum_size = Vector2(28, 28)
	_info_symbol.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_info_symbol.configure("symbol", "mg", 1, false, true)
	title_line.add_child(_info_symbol)

	_info_title = Label.new()
	_info_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_title.add_theme_font_size_override("font_size", 17)
	_info_title.add_theme_color_override("font_color", COL_TEXT_BRIGHT)
	title_line.add_child(_info_title)

	_info_role = Label.new()
	_info_role.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_role.add_theme_font_size_override("font_size", 12)
	_info_role.add_theme_color_override("font_color", COL_MIL_AMBER)
	title_col.add_child(_info_role)

	iv.add_child(HSeparator.new())

	_info_body = Label.new()
	_info_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_info_body.add_theme_font_size_override("font_size", 13)
	_info_body.add_theme_color_override("font_color", Color(0.80, 0.88, 0.90))
	iv.add_child(_info_body)

	var stat_box := PanelContainer.new()
	stat_box.add_theme_stylebox_override("panel", _make_tactical_style(Color(0.05, 0.08, 0.10), COL_STEEL_BORDER, 1, 3, 10, 8))
	iv.add_child(stat_box)

	var stat_inner := VBoxContainer.new()
	stat_inner.add_theme_constant_override("separation", 6)
	stat_box.add_child(stat_inner)

	_info_stats = Label.new()
	_info_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_stats.add_theme_font_size_override("font_size", 12)
	_info_stats.add_theme_color_override("font_color", COL_HOLO_CYAN)
	stat_inner.add_child(_info_stats)

	_stat_bars_box = VBoxContainer.new()
	_stat_bars_box.add_theme_constant_override("separation", 5)
	stat_inner.add_child(_stat_bars_box)

	_buy_btn = Button.new()
	_buy_btn.custom_minimum_size = Vector2(0, 54)
	_buy_btn.add_theme_font_size_override("font_size", 16)
	_buy_btn.pressed.connect(_on_buy_pressed)
	iv.add_child(_buy_btn)


func _style_sci_button(btn: Button, bg: Color, text_col: Color, border: Color = COL_STEEL_BORDER, border_w: int = 2) -> void:
	btn.add_theme_stylebox_override("normal", _make_tactical_style(bg, border, border_w, 3, 8, 5))
	btn.add_theme_stylebox_override("hover", _make_tactical_style(bg.lightened(0.10), COL_HOLO_CYAN, border_w, 3, 8, 5))
	btn.add_theme_stylebox_override("pressed", _make_tactical_style(bg.darkened(0.08), COL_MIL_AMBER, border_w + 1, 3, 8, 5))
	btn.add_theme_stylebox_override("disabled", _make_tactical_style(bg.darkened(0.18), border.darkened(0.35), 1, 3, 8, 5))
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", COL_TEXT_BRIGHT)
	btn.add_theme_color_override("font_pressed_color", COL_MIL_AMBER)
	btn.add_theme_color_override("font_disabled_color", Color(0.55, 0.62, 0.65))


func _select_tab(tab_id: String) -> void:
	AudioManager.play_sfx("ui_click", 0.65, 0.04)
	_selected_tab = tab_id
	_selected_node = {}
	_refresh()


func _count_tab_progress(tab_id: String) -> Vector2i:
	var done := 0
	var total := 0
	if tab_id == "abilities":
		for ab_id in GameData.ABILITY_ORDER:
			done += SaveManager.get_ability_research_level(ab_id)
			total += 3
		return Vector2i(done, total)
	total = 12
	for c in range(3):
		if SaveManager.is_tier_bought(tab_id, c):
			done += 1
		for sk in STAT_ROWS:
			if SaveManager.is_stat_bought(tab_id, sk, c):
				done += 1
	return Vector2i(done, total)


func _refresh() -> void:
	_back_btn.text = Loc.pick("◀  ZURÜCK", "◀  BACK")
	_budget_sub_lbl.text = Loc.pick("FORSCHUNGS-BUDGET", "RESEARCH FUNDS")
	_bay_lbl.text = Loc.pick("WAFFENSYSTEME", "WEAPON SYSTEMS")
	_insp_tag_lbl.text = Loc.pick("// MODUL-ANALYSE & SPEZIFIKATION", "// MODULE ANALYSIS & SPECS")
	_dollars_label.text = "$%d" % SaveManager.get_research_dollars()
	queue_redraw()

	# Refresh left armored weapon tabs
	var unlocked_lvl := SaveManager.get_unlocked_level()
	for tab_id in TABS:
		var btn: Button = _tab_buttons[tab_id]
		var ico: WeaponIconScript = _tab_icons[tab_id]
		var lbl: Label = _tab_labels[tab_id]
		var prog: Label = _tab_bars[tab_id]
		var is_sel := (tab_id == _selected_tab)
		var locked := false
		var req_m := 1
		if tab_id != "abilities":
			req_m = int(GameData.TOWER_UNLOCK_MISSION.get(tab_id, 1))
			locked = unlocked_lvl < req_m
		ico.configure("symbol", tab_id, 1, locked, true)
		lbl.text = Loc.tower_tab(tab_id)
		if locked:
			lbl.add_theme_color_override("font_color", Color(0.46, 0.52, 0.54))
			prog.text = "LOCKED • M%d" % req_m
			prog.add_theme_color_override("font_color", Color(0.64, 0.44, 0.30))
		else:
			var pr := _count_tab_progress(tab_id)
			lbl.add_theme_color_override("font_color", COL_HOLO_CYAN if is_sel else COL_TEXT_BRIGHT)
			prog.text = Loc.pick("FORSCH. %d/%d", "RES. %d/%d") % [pr.x, pr.y]
			prog.add_theme_color_override("font_color", COL_HOLO_GREEN if pr.x == pr.y else COL_TEXT_DIM)

		if is_sel:
			_style_sci_button(btn, Color(0.11, 0.22, 0.26), COL_TEXT_BRIGHT, COL_HOLO_CYAN, 2)
		elif locked:
			_style_sci_button(btn, Color(0.06, 0.08, 0.09), COL_TEXT_DIM, Color(0.16, 0.20, 0.22), 1)
		else:
			_style_sci_button(btn, Color(0.09, 0.13, 0.15), COL_TEXT_BRIGHT, COL_STEEL_BORDER, 1)

	# Update column headers
	if _selected_tab == "abilities":
		_col_headers[0].text = Loc.pick("STUFE I // MK-1", "LEVEL I // MK-1")
		_col_headers[1].text = Loc.pick("STUFE II // MK-2", "LEVEL II // MK-2")
		_col_headers[2].text = Loc.pick("STUFE III // MK-3", "LEVEL III // MK-3")
	else:
		_col_headers[0].text = Loc.pick("TIER I // BASIS", "TIER I // BASE")
		_col_headers[1].text = Loc.pick("TIER II // TAKTIK", "TIER II // TACTICAL")
		_col_headers[2].text = "TIER III // ELITE"

	# Rebuild grid node buttons (keep the 3 column header labels intact!)
	for child in _grid_canvas.get_children():
		if child is Button:
			child.queue_free()

	if _selected_tab == "abilities":
		_build_ability_grid()
	else:
		_build_tower_grid(_selected_tab)

	_refresh_inspector()


func _add_node_content(btn: Button, icon_mode: String, weapon_id: String, tier: int, locked: bool, top_text: String, bottom_text: String, bought: bool, selected: bool) -> void:
	btn.text = ""
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 5
	v.offset_right = -5
	v.offset_top = 4
	v.offset_bottom = -4
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(v)

	if top_text != "":
		var t_lbl := Label.new()
		t_lbl.text = top_text
		t_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t_lbl.add_theme_font_size_override("font_size", 10)
		if selected:
			t_lbl.add_theme_color_override("font_color", COL_MIL_AMBER)
		elif bought:
			t_lbl.add_theme_color_override("font_color", Color(0.62, 0.96, 0.72))
		elif locked:
			t_lbl.add_theme_color_override("font_color", Color(0.45, 0.52, 0.56))
		else:
			t_lbl.add_theme_color_override("font_color", Color(0.70, 0.88, 0.94))
		t_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(t_lbl)

	var ico := WeaponIconScript.new()
	ico.custom_minimum_size = Vector2(48, 44)
	ico.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ico.configure(icon_mode, weapon_id, tier, locked, true)
	v.add_child(ico)

	var b_lbl := Label.new()
	b_lbl.text = bottom_text
	b_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b_lbl.add_theme_font_size_override("font_size", 13)
	if bought:
		b_lbl.add_theme_color_override("font_color", COL_HOLO_GREEN)
	elif locked:
		b_lbl.add_theme_color_override("font_color", Color(0.46, 0.52, 0.55))
	else:
		b_lbl.add_theme_color_override("font_color", COL_MIL_AMBER)
	b_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(b_lbl)


func _build_tower_grid(t_id: String) -> void:
	var cfg: Dictionary = GameData.TOWERS[t_id]
	var tier_costs: Array = cfg["hangar_tier_costs"]
	var stat_costs: Dictionary = cfg["hangar_stat_costs"]
	var col_xs: Array[float] = [50.0, 228.0, 406.0]
	var row_ys: Array[float] = [44.0, 170.0, 296.0, 422.0]
	var bw := 136.0
	var bh := 104.0

	var stat_labels := {
		"damage": (Loc.pick("SCHADEN", "DAMAGE") if t_id != "radar" else Loc.pick("AURA-SCHD", "AURA DMG")),
		"range": Loc.pick("REICHWEITE", "RANGE"),
		"fire_rate": (Loc.pick("FEUERRATE", "FIRE RATE") if t_id != "radar" else Loc.pick("AURA-RNG", "AURA RNG")),
	}

	# Row 0: Tier 1 / 2 / 3 unlocks with crisp top-down turret illustrations
	for c in range(3):
		var bought := SaveManager.is_tier_bought(t_id, c)
		var can_buy := SaveManager.can_buy_tier(t_id, c)
		var cost: int = int(tier_costs[c])
		var meta := {"kind": "tier", "id": t_id, "col": c, "cost": cost}
		var sel := _is_node_selected(meta)
		var btn := Button.new()
		btn.position = Vector2(col_xs[c], row_ys[0])
		btn.size = Vector2(bw, bh)
		_style_research_node(btn, bought, can_buy, sel)
		var status_txt := Loc.pick("AKTIV ✓", "ACTIVE ✓") if bought else ("$%d" % cost)
		_add_node_content(btn, "turret", t_id, c + 1, not bought and not can_buy, Loc.pick("STUFE %d", "TIER %d") % (c + 1), status_txt, bought, sel)
		btn.pressed.connect(_on_node_clicked.bind(meta))
		_grid_canvas.add_child(btn)

	# Rows 1-3: Damage / Range / Fire Rate with crisp stat icons
	for r_i in range(STAT_ROWS.size()):
		var stat_key: String = STAT_ROWS[r_i]
		var costs_arr: Array = stat_costs[stat_key]
		for c in range(3):
			var bought := SaveManager.is_stat_bought(t_id, stat_key, c)
			var can_buy := SaveManager.can_buy_stat(t_id, stat_key, c)
			var cost: int = int(costs_arr[c])
			var meta := {"kind": "stat", "id": t_id, "col": c, "stat_key": stat_key, "cost": cost}
			var sel := _is_node_selected(meta)
			var btn := Button.new()
			btn.position = Vector2(col_xs[c], row_ys[r_i + 1])
			btn.size = Vector2(bw, bh)
			_style_research_node(btn, bought, can_buy, sel)
			var bonus_pct := int(round(float(GameData.HANGAR_STAT_BONUSES[stat_key][c]) * 100.0))
			var top_txt := "%s +%d%%" % [str(stat_labels[stat_key]), bonus_pct]
			var bot_txt := Loc.pick("AKTIV ✓", "ACTIVE ✓") if bought else ("$%d" % cost)
			_add_node_content(btn, "stat", stat_key, 1, not bought and not can_buy, top_txt, bot_txt, bought, sel)
			btn.pressed.connect(_on_node_clicked.bind(meta))
			_grid_canvas.add_child(btn)


func _build_ability_grid() -> void:
	var col_xs: Array[float] = [50.0, 228.0, 406.0]
	var row_ys: Array[float] = [68.0, 213.0, 358.0]
	var bw := 136.0
	var bh := 108.0

	for r in range(3):
		var ab_id: String = GameData.ABILITY_ORDER[r]
		var costs: Array = GameData.ABILITY_HANGAR_COSTS[ab_id]
		var cur_lvl := SaveManager.get_ability_research_level(ab_id)
		for c in range(3):
			var target_lvl := c + 1
			var bought := cur_lvl >= target_lvl
			var can_buy := SaveManager.can_buy_ability_level(ab_id, target_lvl)
			var cost: int = int(costs[c])
			var meta := {"kind": "ability", "id": ab_id, "col": target_lvl, "cost": cost}
			var sel := _is_node_selected(meta)
			var btn := Button.new()
			btn.position = Vector2(col_xs[c], row_ys[r])
			btn.size = Vector2(bw, bh)
			_style_research_node(btn, bought, can_buy, sel)
			var top_txt := "%s MK-%d" % [Loc.ability_short(ab_id), target_lvl]
			var bot_txt := Loc.pick("AKTIV ✓", "ACTIVE ✓") if bought else ("$%d" % cost)
			_add_node_content(btn, "symbol", ab_id, target_lvl, not bought and not can_buy, top_txt, bot_txt, bought, sel)
			btn.pressed.connect(_on_node_clicked.bind(meta))
			_grid_canvas.add_child(btn)


func _style_research_node(btn: Button, bought: bool, can_buy: bool, selected: bool) -> void:
	if selected:
		var sel_bg := Color(0.12, 0.25, 0.22) if bought else Color(0.14, 0.20, 0.26)
		_style_sci_button(btn, sel_bg, COL_TEXT_BRIGHT, COL_MIL_AMBER, 3)
	elif bought:
		_style_sci_button(btn, Color(0.08, 0.20, 0.15), COL_HOLO_GREEN, COL_HOLO_GREEN, 2)
	elif can_buy:
		_style_sci_button(btn, Color(0.09, 0.16, 0.20), COL_TEXT_BRIGHT, COL_HOLO_CYAN, 2)
	else:
		_style_sci_button(btn, Color(0.07, 0.09, 0.11), COL_TEXT_DIM, Color(0.20, 0.26, 0.30), 1)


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


func _rebuild_stat_bars(entries: Array) -> void:
	for c in _stat_bars_box.get_children():
		c.queue_free()

	for item_val in entries:
		var item: Dictionary = item_val
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_stat_bars_box.add_child(row)

		var lbl := Label.new()
		lbl.text = str(item["label"])
		lbl.custom_minimum_size = Vector2(96, 0)
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.add_theme_color_override("font_color", COL_TEXT_DIM)
		row.add_child(lbl)

		var pb := ProgressBar.new()
		pb.min_value = 0.0
		pb.max_value = float(item["max"])
		pb.value = float(item["val"])
		pb.show_percentage = false
		pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pb.custom_minimum_size = Vector2(0, 11)
		pb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var bg_sb := StyleBoxFlat.new()
		bg_sb.bg_color = Color(0.08, 0.12, 0.14)
		bg_sb.border_color = Color(0.18, 0.28, 0.32)
		bg_sb.set_border_width_all(1)
		bg_sb.set_corner_radius_all(2)
		var fill_sb := StyleBoxFlat.new()
		fill_sb.bg_color = item["color"]
		fill_sb.set_corner_radius_all(2)
		pb.add_theme_stylebox_override("background", bg_sb)
		pb.add_theme_stylebox_override("fill", fill_sb)
		row.add_child(pb)

		var val_lbl := Label.new()
		val_lbl.text = str(item["text"])
		val_lbl.custom_minimum_size = Vector2(46, 0)
		val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		val_lbl.add_theme_font_size_override("font_size", 11)
		val_lbl.add_theme_color_override("font_color", item["color"])
		row.add_child(val_lbl)


func _refresh_inspector() -> void:
	if _selected_tab == "abilities":
		var m_l := SaveManager.get_ability_research_level("mine")
		var t_l := SaveManager.get_ability_research_level("teleport")
		var a_l := SaveManager.get_ability_research_level("airstrike")
		_rebuild_stat_bars([
			{"label": Loc.pick("PANZERMINE", "AT MINE"), "val": float(m_l), "max": 3.0, "text": "MK-%d" % m_l, "color": COL_MIL_AMBER},
			{"label": "TELEPORT", "val": float(t_l), "max": 3.0, "text": "MK-%d" % t_l, "color": COL_HOLO_CYAN},
			{"label": Loc.pick("LUFTSCHLAG", "AIRSTRIKE"), "val": float(a_l), "max": 3.0, "text": "MK-%d" % a_l, "color": COL_HOLO_GREEN},
		])

		if _selected_node.is_empty():
			_info_preview.configure("symbol", "abilities", 1, false, false)
			_info_symbol.configure("symbol", "abilities", 1, false, true)
			_info_title.text = Loc.pick("SPEZIALWAFFEN-LAB", "SPECIAL WEAPONS LAB")
			_info_role.text = Loc.pick("TAKTIK- & SPEZIALSYSTEME", "TACTICAL SPECIAL SYSTEMS")
			_info_body.text = Loc.pick(
				"Wähle links ein Forschungsmodul für Panzermine, Chrono-Teleport oder Artillerie-Luftschlag.\n\nSpezialwaffen werden im Kampagnenverlauf (Mission 2, 5 & 7) freigegeben und hier permanent verstärkt.",
				"Select a research module on the left for Anti-Tank Mine, Chrono Teleport, or Artillery Airstrike.\n\nSpecial weapons unlock during the campaign (Missions 2, 5 & 7) and can be permanently upgraded here."
			)
			_info_stats.text = Loc.pick("SPEZIALSYSTEM-FORTSCHRITT", "SPECIAL SYSTEM PROGRESS")
			_buy_btn.text = Loc.pick("MODUL AUSWÄHLEN", "SELECT MODULE")
			_buy_btn.disabled = true
			_style_sci_button(_buy_btn, Color(0.10, 0.13, 0.15), COL_TEXT_DIM, COL_STEEL_BORDER, 1)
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

		_info_preview.configure("symbol", ab_id, target_lvl, ab_locked, false)
		_info_symbol.configure("symbol", ab_id, 1, ab_locked, true)
		_info_title.text = "%s // MK-%d" % [Loc.ability_name(ab_id).to_upper(), target_lvl]
		_info_role.text = Loc.pick("SPEZIALWAFFE  •  HOTKEY [%s]  •  AB M%d", "SPECIAL WEAPON  •  HOTKEY [%s]  •  MISSION %d+") % [str(cfg["hotkey"]), req_m]
		_info_body.text = Loc.pick(
			"%s\n\nVerstärkt Wirkung, Radius und verkürzt die Nachladezeit dauerhaft in allen Operationen.",
			"%s\n\nPermanently increases power, effect radius, and reduces cooldown across all operations."
		) % Loc.ability_desc(ab_id)
		var dmg_str := (Loc.pick("  •  Schaden %d", "  •  Damage %d") % int(eff["damage"])) if float(eff["damage"]) > 0.0 else ""
		_info_stats.text = Loc.pick("AKTUELL (MK-%d): Radius %d px  •  Cooldown %ds%s", "CURRENT (MK-%d): Radius %d px  •  Cooldown %ds%s") % [
			cur_lvl, int(eff["radius"]), int(round(float(eff["cooldown"]))), dmg_str
		]
		if bought:
			_buy_btn.text = Loc.pick("✓ MODUL INSTALLIERT", "✓ MODULE INSTALLED")
			_buy_btn.disabled = true
			_style_sci_button(_buy_btn, Color(0.08, 0.22, 0.15), COL_HOLO_GREEN, COL_HOLO_GREEN, 2)
		elif ab_locked:
			_buy_btn.text = Loc.pick("GESPERRT • AB MISSION %d", "LOCKED • MISSION %d+") % req_m
			_buy_btn.disabled = true
			_style_sci_button(_buy_btn, Color(0.10, 0.12, 0.14), COL_TEXT_DIM, COL_STEEL_BORDER, 1)
		elif target_lvl > cur_lvl + 1:
			_buy_btn.text = Loc.pick("BENÖTIGT FORSCHUNG MK-%d", "REQUIRES MK-%d FIRST") % (target_lvl - 1)
			_buy_btn.disabled = true
			_style_sci_button(_buy_btn, Color(0.10, 0.12, 0.14), COL_TEXT_DIM, COL_STEEL_BORDER, 1)
		elif can_buy:
			_buy_btn.text = Loc.pick("⚡ FORSCHUNG STARTEN – $%d", "⚡ RESEARCH MODULE – $%d") % cost
			_buy_btn.disabled = false
			_style_sci_button(_buy_btn, Color(0.10, 0.34, 0.22), COL_TEXT_BRIGHT, COL_HOLO_GREEN, 2)
		else:
			_buy_btn.text = Loc.pick("✕ BUDGET UNZUREICHEND ($%d)", "✕ INSUFFICIENT FUNDS ($%d)") % cost
			_buy_btn.disabled = true
			_style_sci_button(_buy_btn, Color(0.28, 0.10, 0.10), Color(1.0, 0.78, 0.74), COL_ALERT_RED, 2)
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

	var max_dmg_pct := int(round((float(GameData.HANGAR_STAT_BONUSES["damage"][0]) + float(GameData.HANGAR_STAT_BONUSES["damage"][1]) + float(GameData.HANGAR_STAT_BONUSES["damage"][2])) * 100.0))
	var max_rng_pct := int(round((float(GameData.HANGAR_STAT_BONUSES["range"][0]) + float(GameData.HANGAR_STAT_BONUSES["range"][1]) + float(GameData.HANGAR_STAT_BONUSES["range"][2])) * 100.0))
	var max_rate_pct := int(round((float(GameData.HANGAR_STAT_BONUSES["fire_rate"][0]) + float(GameData.HANGAR_STAT_BONUSES["fire_rate"][1]) + float(GameData.HANGAR_STAT_BONUSES["fire_rate"][2])) * 100.0))

	_rebuild_stat_bars([
		{"label": (Loc.pick("SCHADEN", "DAMAGE") if t_id != "radar" else Loc.pick("AURA-SCHD", "AURA DMG")), "val": float(dmg_b), "max": float(maxi(1, max_dmg_pct)), "text": "+%d%%" % dmg_b, "color": COL_MIL_AMBER},
		{"label": Loc.pick("REICHWEITE", "RANGE"), "val": float(rng_b), "max": float(maxi(1, max_rng_pct)), "text": "+%d%%" % rng_b, "color": COL_HOLO_CYAN},
		{"label": (Loc.pick("FEUERRATE", "FIRE RATE") if t_id != "radar" else Loc.pick("AURA-RNG", "AURA RNG")), "val": float(rate_b), "max": float(maxi(1, max_rate_pct)), "text": "+%d%%" % rate_b, "color": COL_HOLO_GREEN},
	])

	_info_symbol.configure("symbol", t_id, 1, tower_locked, true)

	if _selected_node.is_empty():
		_info_preview.configure("turret", t_id, maxi(1, max_t), tower_locked, false)
		_info_title.text = Loc.tower_name(t_id).to_upper()
		_info_role.text = "%s  •  HOTKEY [%s]" % [Loc.tower_role(t_id).to_upper(), str(cfg["hotkey"])]
		_info_body.text = Loc.pick(
			"%s\n\nWähle links ein Forschungsmodul aus dem Holo-Raster, um höhere Ausbaustufen oder permanente System-Boni zu installieren.",
			"%s\n\nSelect a research module on the left to unlock higher turret tiers or install permanent system upgrades."
		) % Loc.tower_desc(t_id)
		_info_stats.text = Loc.pick("FREIGEGEBENE STUFEN: %d / 3   •   AKTIVE BONI", "UNLOCKED TIERS: %d / 3   •   ACTIVE BONUSES") % max_t
		_buy_btn.text = Loc.pick("MODUL AUSWÄHLEN", "SELECT MODULE")
		_buy_btn.disabled = true
		_style_sci_button(_buy_btn, Color(0.10, 0.13, 0.15), COL_TEXT_DIM, COL_STEEL_BORDER, 1)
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
		_info_preview.configure("turret", t_id, col + 1, not bought and not can_buy, false)
		_info_title.text = "%s // %s %d" % [Loc.tower_short(t_id).to_upper(), Loc.pick("STUFE", "TIER"), col + 1]
		_info_role.text = "%s  •  CHASSIS %d/3" % [Loc.tower_name(t_id).to_upper(), col + 1]
		_info_body.text = Loc.pick(
			"Schaltet die Ausbaustufe %d für den %s in allen Missionen frei.\n\nAktiviert gleichzeitig die Energie-Leitung für Schaden, Reichweite & Feuerrate in dieser Spalte!",
			"Unlocks Tier %d for the %s across all missions.\n\nAlso powers the conduit column for Damage, Range & Fire Rate upgrades!"
		) % [col + 1, Loc.tower_name(t_id)]
		if tower_locked:
			prereq_msg = Loc.pick("GESPERRT • AB MISSION %d", "LOCKED • MISSION %d+") % req_m
		elif col > 0 and not SaveManager.is_tier_bought(t_id, col - 1):
			prereq_msg = Loc.pick("ZUERST STUFE %d ERFORSCHEN", "RESEARCH TIER %d FIRST") % col
	else:
		var stat_key: String = str(_selected_node["stat_key"])
		bought = SaveManager.is_stat_bought(t_id, stat_key, col)
		can_buy = SaveManager.can_buy_stat(t_id, stat_key, col)
		_info_preview.configure("turret", t_id, col + 1, tower_locked, false)
		var pct := int(round(float(GameData.HANGAR_STAT_BONUSES[stat_key][col]) * 100.0))
		var nice_stat := Loc.pick("SCHADEN", "DAMAGE") if stat_key == "damage" else (Loc.pick("REICHWEITE", "RANGE") if stat_key == "range" else Loc.pick("FEUERRATE", "FIRE RATE"))
		if t_id == "radar" and stat_key == "damage":
			nice_stat = Loc.pick("AURA-SCHADENSBONUS", "AURA DAMAGE BONUS")
		elif t_id == "radar" and stat_key == "fire_rate":
			nice_stat = Loc.pick("AURA-REICHWEITENBONUS", "AURA RANGE BONUS")
		_info_title.text = "%s: %s +%d%%" % [Loc.tower_short(t_id).to_upper(), nice_stat, pct]
		_info_role.text = Loc.pick("%s  •  FORSCHUNGS-SPALTE %d", "%s  •  RESEARCH COLUMN %d") % [Loc.tower_name(t_id).to_upper(), col + 1]
		_info_body.text = Loc.pick(
			"Installiert eine permanente +%d%% Steigerung auf %s für alle %s (Stufe 1–3) im gesamten Feldzug.",
			"Installs a permanent +%d%% boost to %s for all %s (Tiers 1–3) throughout the campaign."
		) % [pct, nice_stat, Loc.tower_name(t_id)]
		if not SaveManager.is_tier_bought(t_id, col):
			prereq_msg = Loc.pick("BENÖTIGT STUFE %d", "REQUIRES TIER %d") % (col + 1)
		elif stat_key == "range" and not SaveManager.is_stat_bought(t_id, "damage", col):
			prereq_msg = Loc.pick("ZUERST SCHADEN (SPALTE %d)", "DAMAGE FIRST (COL %d)") % (col + 1)
		elif stat_key == "fire_rate" and not SaveManager.is_stat_bought(t_id, "range", col):
			prereq_msg = Loc.pick("ZUERST REICHWEITE (SPALTE %d)", "RANGE FIRST (COL %d)") % (col + 1)

	_info_stats.text = Loc.pick("SYSTEM-TELEMETRIE (%s • STUFE %d/3)", "SYSTEM TELEMETRY (%s • TIER %d/3)") % [Loc.tower_short(t_id).to_upper(), max_t]

	if bought:
		_buy_btn.text = Loc.pick("✓ MODUL INSTALLIERT", "✓ MODULE INSTALLED")
		_buy_btn.disabled = true
		_style_sci_button(_buy_btn, Color(0.08, 0.22, 0.15), COL_HOLO_GREEN, COL_HOLO_GREEN, 2)
	elif prereq_msg != "":
		_buy_btn.text = prereq_msg
		_buy_btn.disabled = true
		_style_sci_button(_buy_btn, Color(0.10, 0.12, 0.14), COL_TEXT_DIM, COL_STEEL_BORDER, 1)
	elif can_buy:
		_buy_btn.text = Loc.pick("⚡ FORSCHUNG STARTEN – $%d", "⚡ RESEARCH MODULE – $%d") % cost
		_buy_btn.disabled = false
		_style_sci_button(_buy_btn, Color(0.10, 0.34, 0.22), COL_TEXT_BRIGHT, COL_HOLO_GREEN, 2)
	else:
		_buy_btn.text = Loc.pick("✕ BUDGET UNZUREICHEND ($%d)", "✕ INSUFFICIENT FUNDS ($%d)") % cost
		_buy_btn.disabled = true
		_style_sci_button(_buy_btn, Color(0.28, 0.10, 0.10), Color(1.0, 0.78, 0.74), COL_ALERT_RED, 2)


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
