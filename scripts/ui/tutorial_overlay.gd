extends Control

const UITheme = preload("res://scripts/ui/ui_theme.gd")
const WeaponIconScript = preload("res://scripts/ui/weapon_icon.gd")

signal intro_dismissed()

const TUTORIAL_STEPS: Array = [
	{
		"title": "TUTORIAL 1/5 – ERSTEN TURM BAUEN",
		"body": "Willkommen, Kommandant! Klicke auf ein freies Feld neben der Straße und wähle den MG-TURM ($50) im Radial-Menü (oder drücke [1]).",
	},
	{
		"title": "TUTORIAL 2/5 – ANGRIFF STARTEN",
		"body": "Perfekt! Klicke jetzt auf das grüne Start-Symbol direkt am Straßeneingang (oder drücke [N]), um die erste Welle zu starten.",
	},
	{
		"title": "TUTORIAL 3/5 – KRISTALLE & SPERREN FREISCHIESSEN!",
		"body": "Fast der gesamte Sektor ist von Energiekristallen & Plasma-Panzersperren blockiert! Klicke direkt auf ein HINDERNIS neben deinem Turm, um es mit dem roten Ziel-Lock zu markieren – dein Turm sprengt es weg und schafft neuen Bauplatz!",
	},
	{
		"title": "TUTORIAL 4/5 – AUSBAU & KANONE",
		"body": "Stark! Sobald Kristalle weggesprengt sind, kannst du dort eine KANONE ($85, stark gegen Panzer & Hindernisse) bauen – oder deinen MG-Turm anklicken und auf Stufe 2 aufwerten!",
	},
	{
		"title": "TUTORIAL 5/5 – DEFENSE RESEARCH",
		"body": "Für Siege erhältst du Forschungs-Dollars ($). Investiere sie zwischen den Missionen in DEFENSE RESEARCH in Stufe 3, Schaden, Reichweite & Feuerrate – in späteren Missionen schaltest du zudem 3 weitere Türme & 3 Spezialwaffen frei!",
	},
]

const TUTORIAL_STEPS_EN: Array = [
	{
		"title": "TUTORIAL 1/5 – BUILD YOUR FIRST TURRET",
		"body": "Welcome, Commander! Click an open deck tile next to the road and choose the MG TURRET ($50) in the Radial Menu (or press [1]).",
	},
	{
		"title": "TUTORIAL 2/5 – LAUNCH THE ASSAULT",
		"body": "Perfect! Now click the glowing Launch Badge right at the road entrance (or press [N]) to start Wave 1.",
	},
	{
		"title": "TUTORIAL 3/5 – BLAST CRYSTALS & BARRIERS!",
		"body": "Almost the whole sector is blocked by Energy Crystals & Plasma Barriers! Click any OBSTACLE next to your turret to lock onto it – your turret blasts it away to open a new build slot!",
	},
	{
		"title": "TUTORIAL 4/5 – UPGRADE & CANNON",
		"body": "Nice! Once crystals are cleared, build a CANNON ($85, strong vs. armor & obstacles) there – or click your MG turret to upgrade it to Tier 2!",
	},
	{
		"title": "TUTORIAL 5/5 – DEFENSE RESEARCH",
		"body": "Victories earn Research Dollars ($). Spend them between missions in DEFENSE RESEARCH on Tier 3, Damage, Range & Fire Rate – later missions also unlock 3 more turrets & 3 special weapons!",
	},
]

var tutorial_active: bool = false
var tutorial_step: int = 0
var _active_intro_mission: int = -1

var _tut_panel: PanelContainer
var _tut_title: Label
var _tut_body: Label
var _tut_next_btn: Button
var _tut_skip_btn: Button

var _intro_panel: PanelContainer
var _intro_tag_lbl: Label
var _intro_icon: WeaponIconScript
var _intro_title: Label
var _intro_sub: Label
var _intro_body: Label
var _intro_ok_btn: Button


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_tutorial_banner()
	_build_weapon_intro_modal()
	Loc.language_changed.connect(_on_language_changed)


func _build_tutorial_banner() -> void:
	# Non-blocking tactical radio briefing banner at bottom-center of battlefield
	_tut_panel = PanelContainer.new()
	_tut_panel.position = Vector2(24, 588)
	_tut_panel.size = Vector2(976, 98)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.10, 0.12, 0.96)
	sb.border_color = Color(0.22, 0.86, 0.96)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	_tut_panel.add_theme_stylebox_override("panel", sb)
	_tut_panel.visible = false
	add_child(_tut_panel)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 14)
	_tut_panel.add_child(hbox)

	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 4)
	hbox.add_child(vbox)

	_tut_title = Label.new()
	_tut_title.add_theme_font_size_override("font_size", 15)
	_tut_title.add_theme_color_override("font_color", Color(0.26, 0.90, 0.98))
	vbox.add_child(_tut_title)

	_tut_body = Label.new()
	_tut_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tut_body.add_theme_font_size_override("font_size", 13)
	_tut_body.add_theme_color_override("font_color", Color(0.92, 0.93, 0.88))
	vbox.add_child(_tut_body)

	var btns := VBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	btns.add_theme_constant_override("separation", 5)
	hbox.add_child(btns)

	_tut_next_btn = Button.new()
	_tut_next_btn.text = "VERSTANDEN ✓"
	_tut_next_btn.custom_minimum_size = Vector2(138, 34)
	UITheme.style_button(_tut_next_btn, Color(0.52, 0.86, 0.38), Color(0.18, 0.30, 0.16))
	_tut_next_btn.pressed.connect(_on_tutorial_ack)
	btns.add_child(_tut_next_btn)

	_tut_skip_btn = Button.new()
	_tut_skip_btn.text = "Überspringen"
	_tut_skip_btn.custom_minimum_size = Vector2(138, 28)
	_tut_skip_btn.add_theme_font_size_override("font_size", 11)
	UITheme.style_button(_tut_skip_btn)
	_tut_skip_btn.pressed.connect(finish_tutorial)
	btns.add_child(_tut_skip_btn)


func _build_weapon_intro_modal() -> void:
	_intro_panel = PanelContainer.new()
	_intro_panel.position = Vector2(202, 160)
	_intro_panel.size = Vector2(620, 355)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.10, 0.12, 0.98)
	sb.border_color = Color(0.22, 0.86, 0.96)
	sb.set_border_width_all(3)
	sb.corner_radius_top_left = 10
	sb.corner_radius_top_right = 4
	sb.corner_radius_bottom_right = 10
	sb.corner_radius_bottom_left = 4
	sb.content_margin_left = 24
	sb.content_margin_right = 24
	sb.content_margin_top = 18
	sb.content_margin_bottom = 18
	_intro_panel.add_theme_stylebox_override("panel", sb)
	_intro_panel.visible = false
	add_child(_intro_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_intro_panel.add_child(v)

	_intro_tag_lbl = Label.new()
	_intro_tag_lbl.text = "// DEFENSE RESEARCH • NEUE WAFFENFREIGABE"
	_intro_tag_lbl.add_theme_font_size_override("font_size", 10)
	_intro_tag_lbl.add_theme_color_override("font_color", Color(0.22, 0.86, 0.96))
	v.add_child(_intro_tag_lbl)

	var head_row := HBoxContainer.new()
	head_row.add_theme_constant_override("separation", 14)
	v.add_child(head_row)

	_intro_icon = WeaponIconScript.new()
	_intro_icon.custom_minimum_size = Vector2(76, 76)
	_intro_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_intro_icon.configure("turret", "sniper", 1, false, true)
	head_row.add_child(_intro_icon)

	var head_col := VBoxContainer.new()
	head_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head_col.add_theme_constant_override("separation", 4)
	head_row.add_child(head_col)

	_intro_title = Label.new()
	_intro_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_intro_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_intro_title.add_theme_font_size_override("font_size", 19)
	_intro_title.add_theme_color_override("font_color", Color(0.90, 0.96, 0.98))
	head_col.add_child(_intro_title)

	_intro_sub = Label.new()
	_intro_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_intro_sub.add_theme_font_size_override("font_size", 13)
	_intro_sub.add_theme_color_override("font_color", Color(0.96, 0.74, 0.22))
	head_col.add_child(_intro_sub)

	v.add_child(HSeparator.new())

	_intro_body = Label.new()
	_intro_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_intro_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_intro_body.add_theme_font_size_override("font_size", 14)
	_intro_body.add_theme_color_override("font_color", Color(0.80, 0.89, 0.92))
	v.add_child(_intro_body)

	_intro_ok_btn = Button.new()
	_intro_ok_btn.text = "⚡ VERSTANDEN – EINSATZ STARTEN  ▶"
	_intro_ok_btn.custom_minimum_size = Vector2(0, 48)
	_intro_ok_btn.add_theme_font_size_override("font_size", 16)
	UITheme.style_button(_intro_ok_btn, Color(0.30, 0.94, 0.56), Color(0.09, 0.28, 0.18))
	_intro_ok_btn.pressed.connect(dismiss_intro)
	v.add_child(_intro_ok_btn)


func start_mission_1_tutorial() -> void:
	tutorial_active = true
	tutorial_step = 0
	_refresh_tutorial()


func advance_tutorial_if_step(expected_step: int) -> void:
	if not tutorial_active or tutorial_step != expected_step:
		return
	tutorial_step += 1
	if tutorial_step >= TUTORIAL_STEPS.size():
		finish_tutorial()
	else:
		AudioManager.play_sfx("ui_click", 0.65, 0.12)
		_refresh_tutorial()


func finish_tutorial() -> void:
	tutorial_active = false
	_tut_panel.visible = false
	SaveManager.mark_tutorial_done()


func _on_tutorial_ack() -> void:
	AudioManager.play_sfx("ui_click", 0.7, 0.05)
	if tutorial_step >= TUTORIAL_STEPS.size() - 1:
		finish_tutorial()
	else:
		tutorial_step += 1
		_refresh_tutorial()


func _on_language_changed(_new_lang: String) -> void:
	_refresh_tutorial()
	if _intro_panel.visible and _active_intro_mission > 0:
		_populate_intro(_active_intro_mission)


func _refresh_tutorial() -> void:
	if not tutorial_active or tutorial_step >= TUTORIAL_STEPS.size():
		_tut_panel.visible = false
		return
	var steps_src: Array = TUTORIAL_STEPS_EN if Loc.is_en() else TUTORIAL_STEPS
	var data: Dictionary = steps_src[tutorial_step]
	_tut_title.text = str(data["title"])
	_tut_body.text = str(data["body"])
	_tut_next_btn.text = Loc.pick("VERSTANDEN ✓", "GOT IT ✓")
	_tut_skip_btn.text = Loc.pick("Überspringen", "Skip")
	_tut_next_btn.visible = (tutorial_step >= 3)
	_tut_panel.visible = true


func _populate_intro(mission_id: int) -> void:
	var info: Dictionary = Loc.weapon_intro(mission_id)
	var w_id: String = str(info.get("id", "mg"))
	var w_mode := "turret" if GameData.TOWERS.has(w_id) else "symbol"
	_intro_tag_lbl.text = Loc.pick("// DEFENSE RESEARCH • NEUE WAFFENFREIGABE", "// DEFENSE RESEARCH • NEW WEAPON CLEARANCE")
	_intro_ok_btn.text = Loc.pick("⚡ VERSTANDEN – EINSATZ STARTEN  ▶", "⚡ UNDERSTOOD – LAUNCH MISSION  ▶")
	_intro_icon.configure(w_mode, w_id, 1, false, true)
	_intro_title.text = str(info["title"])
	_intro_sub.text = str(info["subtitle"])
	_intro_body.text = str(info["body"])


func show_weapon_intro(mission_id: int) -> bool:
	if not GameData.WEAPON_INTROS.has(mission_id):
		return false
	if SaveManager.has_seen_intro(mission_id):
		return false
	_active_intro_mission = mission_id
	_populate_intro(mission_id)
	_intro_panel.visible = true
	SaveManager.mark_intro_seen(mission_id)
	return true


func is_intro_open() -> bool:
	return _intro_panel.visible


func dismiss_intro() -> void:
	if not _intro_panel.visible:
		return
	AudioManager.play_sfx("wave_start", 0.65, 0.04)
	_intro_panel.visible = false
	intro_dismissed.emit()
