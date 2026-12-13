extends RefCounted

const COL_BG_DARK := Color(0.11, 0.12, 0.11, 1.0)
const COL_PANEL := Color(0.16, 0.17, 0.16, 0.98)
const COL_PANEL_ALT := Color(0.20, 0.21, 0.19, 0.98)
const COL_BORDER := Color(0.36, 0.38, 0.35, 1.0)
const COL_BORDER_ACCENT := Color(0.84, 0.67, 0.30, 1.0)
const COL_TEXT := Color(0.88, 0.89, 0.85, 1.0)
const COL_TEXT_DIM := Color(0.64, 0.66, 0.62, 1.0)
const COL_AMBER := Color(0.90, 0.72, 0.30, 1.0)
const COL_GREEN := Color(0.45, 0.78, 0.44, 1.0)
const COL_RED := Color(0.88, 0.34, 0.28, 1.0)
const COL_CYAN := Color(0.42, 0.78, 0.88, 1.0)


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


static func style_button(btn: Button, accent: Color = COL_BORDER, bg_base: Color = Color(0.22, 0.24, 0.22)) -> void:
	btn.add_theme_stylebox_override("normal", make_button_style(bg_base, accent, 4, 1))
	btn.add_theme_stylebox_override("hover", make_button_style(bg_base.lightened(0.12), accent.lightened(0.2), 4, 1))
	btn.add_theme_stylebox_override("pressed", make_button_style(bg_base.darkened(0.15), COL_AMBER, 4, 2))
	btn.add_theme_stylebox_override("disabled", make_button_style(Color(0.14, 0.15, 0.14), Color(0.24, 0.25, 0.24), 4, 1))
	btn.add_theme_stylebox_override("focus", make_button_style(bg_base, COL_AMBER, 4, 1))
	btn.add_theme_color_override("font_color", COL_TEXT)
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.98, 0.90))
	btn.add_theme_color_override("font_pressed_color", COL_AMBER)
	btn.add_theme_color_override("font_disabled_color", Color(0.44, 0.46, 0.43))


static func build_manual_text() -> String:
	return (
		"ZIEL DER MISSION\n"
		+ "Verteidige deinen Kommandobunker gegen alle feindlichen Wellen. Jeder Gegner, der den Bunker erreicht, "
		+ "verursacht Bunkerschaden. Fällt die Bunker-HP auf 0, ist die Operation gescheitert.\n\n"
		+ "ZERSTÖRBARE HINDERNISSE (SCHLÜSSELMECHANIK!)\n"
		+ "• Bäume, Munitionskisten, Sandsäcke, Felsen und Ruinen blockieren erstklassige Bauplätze.\n"
		+ "• Klicke direkt auf ein Hindernis, um es mit dem roten Fadenkreuz als Ziel zu markieren.\n"
		+ "• Alle Türme in Reichweite beschießen das markierte Hindernis, räumen den Bauplatz frei und geben Bonus-Geld!\n"
		+ "• Ein erneuter Klick auf das Hindernis hebt die Zielmarkierung wieder auf.\n\n"
		+ "STEUERUNG & RADIAL-MENÜ (WIE IM ORIGINAL)\n"
		+ "• Klick auf ein freies Feld → öffnet direkt das taktische Radial-Baumenü mit Reichweiten-Vorschau.\n"
		+ "• Klick auf einen gebauten Turm → öffnet das Radial-Kommandomenü (Upgrade + neue Reichweite, Zielpriorität, Verkauf).\n"
		+ "• Klick auf das grüne/gelbe Pfeil-Symbol direkt am Straßen-Eingang (oder [N]) startet Welle 1 / ruft die nächste Welle früh!\n\n"
		+ "DIE 5 VERTEIDIGUNGSTÜRME (JE 3 STUFEN + HANGAR-FORSCHUNG)\n"
		+ "• [1] Maschinengewehr-Turm ($50): Ab Mission 1 (St.1–2). Schnellfeuer, +35 % gegen Infanterie, schwach gegen Panzer.\n"
		+ "• [2] Kanonen-Turm ($85): Ab Mission 1 (St.1). Flächenschaden, +28 % vs. mittlere Panzer & +55 % vs. Hindernisse!\n"
		+ "• [3] Scharfschützen-Turm / PaK ($100): Ab Mission 3. Enorme Reichweite & +85 % gegen schwere Panzer & Bosse.\n"
		+ "• [4] Verlangsamungs-Turm ($75): Ab Mission 4. Bremst alle Gegner (42–64 %) & +15–28 % erlittener Schaden.\n"
		+ "• [5] Taktik-Radar ($95): Ab Mission 6. Verstärkt Schaden (+18–42 %) & Reichweite (+12–26 %) ALLER Türme im Radius!\n\n"
		+ "HANGAR & FORSCHUNG ($)\n"
		+ "• Für Missionserfolge erhältst du Forschungs-Dollars ($) – je mehr Sterne (bis 3★) und höherer Schwierigkeitsgrad, desto höher die Prämie!\n"
		+ "• Im HANGAR schaltest du Stufe 2 & 3 der Türme frei und erforscht dauerhafte Boni auf Schaden, Reichweite, Feuerrate & Spezialwaffen.\n"
		+ "• Ab Mission 5–15 ist gezielte Hangar-Forschung zwingend nötig, um die feindlichen Panzer-Divisionen aufzuhalten!\n\n"
		+ "SPEZIALWAFFEN (COOLDOWN, IM HANGAR VERBESSERBAR)\n"
		+ "• [Q] Panzermine (ab Mission 2): Auf jeder Straße platzierbar (max. 6). Schwere Sprengladung bei Kontakt.\n"
		+ "• [W] Chrono-Teleport (ab Mission 5): Beamt Gegner im Zielkreis zurück an den Pfadanfang.\n"
		+ "• [E] Artillerie-Luftschlag (ab Mission 7): Bomber-Schlag gegen Panzerkolonnen & ganze Wald-/Ruinenfelder.\n\n"
		+ "HOTKEYS\n"
		+ "• [1]–[5]: Turm bauen (+ Shift-Klick für Mehrfachbau)   • [Q] [W] [E]: Spezialwaffen\n"
		+ "• [U]: Ausgewählten Turm upgraden   • [S] / [Entf]: Ausgewählten Turm verkaufen (70 % Erstattung)\n"
		+ "• [N]: Angriff starten / nächste Welle früh rufen (+Bonus)   • [F]: Tempo (1x / 2x / 3x)\n"
		+ "• [Leertaste]: Pause (Bauen & Upgraden aktiv!)   • [Esc] / Rechtsklick: Auswahl abbrechen"
	)
