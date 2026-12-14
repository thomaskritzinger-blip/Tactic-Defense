extends RefCounted

const COL_BG_DARK := Color(0.04, 0.06, 0.08, 1.0)
const COL_PANEL := Color(0.07, 0.10, 0.12, 0.98)
const COL_PANEL_ALT := Color(0.10, 0.14, 0.17, 0.98)
const COL_BORDER := Color(0.22, 0.36, 0.42, 1.0)
const COL_BORDER_ACCENT := Color(0.22, 0.84, 0.96, 1.0)
const COL_TEXT := Color(0.88, 0.95, 0.96, 1.0)
const COL_TEXT_DIM := Color(0.56, 0.68, 0.72, 1.0)
const COL_AMBER := Color(0.96, 0.74, 0.22, 1.0)
const COL_GREEN := Color(0.30, 0.94, 0.56, 1.0)
const COL_RED := Color(0.94, 0.32, 0.26, 1.0)
const COL_CYAN := Color(0.22, 0.86, 0.96, 1.0)


static func make_panel_style(bg: Color = COL_PANEL, border: Color = COL_BORDER, radius: int = 4, border_w: int = 1, pad: int = 8) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad
	sb.content_margin_right = pad
	sb.content_margin_top = pad
	sb.content_margin_bottom = pad
	return sb


static func make_button_style(bg: Color, border: Color, radius: int = 4, border_w: int = 1) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 5
	sb.content_margin_bottom = 5
	return sb


static func style_button(btn: Button, accent: Color = COL_BORDER, bg_base: Color = Color(0.10, 0.15, 0.18)) -> void:
	btn.add_theme_stylebox_override("normal", make_button_style(bg_base, accent, 4, 1))
	btn.add_theme_stylebox_override("hover", make_button_style(bg_base.lightened(0.12), COL_CYAN, 4, 1))
	btn.add_theme_stylebox_override("pressed", make_button_style(bg_base.darkened(0.15), COL_AMBER, 4, 2))
	btn.add_theme_stylebox_override("disabled", make_button_style(Color(0.07, 0.09, 0.11), Color(0.18, 0.24, 0.28), 4, 1))
	btn.add_theme_stylebox_override("focus", make_button_style(bg_base, COL_CYAN, 4, 1))
	btn.add_theme_color_override("font_color", COL_TEXT)
	btn.add_theme_color_override("font_hover_color", Color(0.96, 1.0, 1.0))
	btn.add_theme_color_override("font_pressed_color", COL_AMBER)
	btn.add_theme_color_override("font_disabled_color", Color(0.40, 0.48, 0.52))


static func build_manual_text() -> String:
	if Loc.is_en():
		return (
			"MISSION OBJECTIVE\n"
			+ "Defend your Command Core against all enemy waves. Every enemy that reaches the core "
			+ "inflicts Core Damage. If Core HP drops to 0, the operation fails.\n\n"
			+ "DESTRUCTIBLE OBSTACLES (KEY MECHANIC!)\n"
			+ "• Energy crystals, energy cells, shield barricades, plasma tank barriers, and relay wrecks block prime turret slots.\n"
			+ "• Click any obstacle directly to lock onto it with the red target reticle.\n"
			+ "• All turrets in range will blast the marked obstacle, clearing the build slot and awarding bonus funds!\n"
			+ "• Click the obstacle again to cancel the target lock.\n\n"
			+ "CONTROLS & RADIAL MENU\n"
			+ "• Click an open tile → opens the tactical Radial Build Menu with live range preview.\n"
			+ "• Click a built turret → opens the Radial Command Menu (Upgrade + new range, Target Priority, Sell).\n"
			+ "• Click the glowing launch badge at the road entrance (or press [N]) to start Wave 1 / call the next wave early!\n\n"
			+ "THE 5 DEFENSE TURRETS (3 TIERS EACH + DEFENSE RESEARCH)\n"
			+ "• [1] Machine Gun ($50): From Mission 1 (T1–2). Rapid fire, +35% vs. infantry, weak vs. armor.\n"
			+ "• [2] Cannon ($85): From Mission 1 (T1). Explosive splash, +28% vs. medium tanks & +55% vs. obstacles!\n"
			+ "• [3] Sniper / AT ($100): From Mission 3. Huge range & +85% vs. heavy tanks & bosses.\n"
			+ "• [4] Cryo Slow ($75): From Mission 4. Slows all enemies (42–64%) & amplifies damage (+15–28%).\n"
			+ "• [5] Tactical Radar ($95): From Mission 6. Boosts damage (+18–42%) & range (+12–26%) of ALL turrets in range!\n\n"
			+ "DEFENSE RESEARCH ($)\n"
			+ "• Completing missions awards Research Dollars ($) – more stars (up to 3★) and higher difficulty grant bigger payouts!\n"
			+ "• In DEFENSE RESEARCH you unlock Tiers 2 & 3 and research permanent bonuses to Damage, Range, Fire Rate & Special Weapons.\n"
			+ "• From Mission 5–15, targeted Defense Research is essential to stop enemy armored divisions!\n\n"
			+ "SPECIAL WEAPONS (COOLDOWN, UPGRADEABLE IN DEFENSE RESEARCH)\n"
			+ "• [Q] Anti-Tank Mine (Mission 2+): Place on any road tile (max 6). Heavy explosive blast on contact.\n"
			+ "• [W] Chrono Teleport (Mission 5+): Warps all enemies in the zone back to the start of their path.\n"
			+ "• [E] Artillery Airstrike (Mission 7+): Heavy bomber run against tank columns & entire obstacle fields.\n\n"
			+ "HOTKEYS\n"
			+ "• [1]–[5]: Build turret (+ Shift-Click for multi-build)   • [Q] [W] [E]: Special weapons\n"
			+ "• [U]: Upgrade selected turret   • [S] / [Del]: Sell selected turret (70% refund)\n"
			+ "• [N]: Start assault / call next wave early (+bonus)   • [F]: Speed (1x / 2x / 3x)\n"
			+ "• [Space]: Pause (building & upgrading stays active!)   • [Esc] / Right-Click: Cancel selection"
		)
	return (
		"ZIEL DER MISSION\n"
		+ "Verteidige deinen Kommandokern gegen alle feindlichen Wellen. Jeder Gegner, der den Kern erreicht, "
		+ "verursacht Kernschaden. Fällt die Kern-HP auf 0, ist die Operation gescheitert.\n\n"
		+ "ZERSTÖRBARE HINDERNISSE (SCHLÜSSELMECHANIK!)\n"
		+ "• Energiekristalle, Energiezellen, Schild-Barrikaden, Plasma-Panzersperren und Relais-Wracks blockieren erstklassige Bauplätze.\n"
		+ "• Klicke direkt auf ein Hindernis, um es mit dem roten Ziel-Lock als Ziel zu markieren.\n"
		+ "• Alle Türme in Reichweite beschießen das markierte Hindernis, räumen den Bauplatz frei und geben Bonus-Geld!\n"
		+ "• Ein erneuter Klick auf das Hindernis hebt die Zielmarkierung wieder auf.\n\n"
		+ "STEUERUNG & RADIAL-MENÜ\n"
		+ "• Klick auf ein freies Feld → öffnet direkt das taktische Radial-Baumenü mit Reichweiten-Vorschau.\n"
		+ "• Klick auf einen gebauten Turm → öffnet das Radial-Kommandomenü (Upgrade + neue Reichweite, Zielpriorität, Verkauf).\n"
		+ "• Klick auf das leuchtende Start-Symbol direkt am Straßen-Eingang (oder [N]) startet Welle 1 / ruft die nächste Welle früh!\n\n"
		+ "DIE 5 VERTEIDIGUNGSTÜRME (JE 3 STUFEN + DEFENSE RESEARCH)\n"
		+ "• [1] Maschinengewehr-Turm ($50): Ab Mission 1 (St.1–2). Schnellfeuer, +35 % gegen Infanterie, schwach gegen Panzer.\n"
		+ "• [2] Kanonen-Turm ($85): Ab Mission 1 (St.1). Flächenschaden, +28 % vs. mittlere Panzer & +55 % vs. Hindernisse!\n"
		+ "• [3] Scharfschützen-Turm / PaK ($100): Ab Mission 3. Enorme Reichweite & +85 % gegen schwere Panzer & Bosse.\n"
		+ "• [4] Verlangsamungs-Turm ($75): Ab Mission 4. Bremst alle Gegner (42–64 %) & +15–28 % erlittener Schaden.\n"
		+ "• [5] Taktik-Radar ($95): Ab Mission 6. Verstärkt Schaden (+18–42 %) & Reichweite (+12–26 %) ALLER Türme im Radius!\n\n"
		+ "DEFENSE RESEARCH ($)\n"
		+ "• Für Missionserfolge erhältst du Forschungs-Dollars ($) – je mehr Sterne (bis 3★) und höherer Schwierigkeitsgrad, desto höher die Prämie!\n"
		+ "• In DEFENSE RESEARCH schaltest du Stufe 2 & 3 der Türme frei und erforscht dauerhafte Boni auf Schaden, Reichweite, Feuerrate & Spezialwaffen.\n"
		+ "• Ab Mission 5–15 ist gezielte Defense Research zwingend nötig, um die feindlichen Panzer-Divisionen aufzuhalten!\n\n"
		+ "SPEZIALWAFFEN (COOLDOWN, IN DEFENSE RESEARCH VERBESSERBAR)\n"
		+ "• [Q] Panzermine (ab Mission 2): Auf jeder Straße platzierbar (max. 6). Schwere Sprengladung bei Kontakt.\n"
		+ "• [W] Chrono-Teleport (ab Mission 5): Beamt Gegner im Zielkreis zurück an den Pfadanfang.\n"
		+ "• [E] Artillerie-Luftschlag (ab Mission 7): Bomber-Schlag gegen Panzerkolonnen & ganze Kristall-/Relais-Felder.\n\n"
		+ "HOTKEYS\n"
		+ "• [1]–[5]: Turm bauen (+ Shift-Klick für Mehrfachbau)   • [Q] [W] [E]: Spezialwaffen\n"
		+ "• [U]: Ausgewählten Turm upgraden   • [S] / [Entf]: Ausgewählten Turm verkaufen (70 % Erstattung)\n"
		+ "• [N]: Angriff starten / nächste Welle früh rufen (+Bonus)   • [F]: Tempo (1x / 2x / 3x)\n"
		+ "• [Leertaste]: Pause (Bauen & Upgraden aktiv!)   • [Esc] / Rechtsklick: Auswahl abbrechen"
	)
