extends Node

signal language_changed(lang: String)

var lang: String = "de" # "de" or "en"

const DIFF_TEXTS: Dictionary = {
	"recruit": {
		"name_de": "Rekrut",
		"name_en": "Recruit",
		"desc_de": "Mehr Startbudget (+20 %), 25 Kern-HP, 22 % schwächere Gegner (0.85x Research-$).",
		"desc_en": "More starting funds (+20%), 25 Core HP, 22% weaker enemies (0.85x Research $).",
	},
	"tactician": {
		"name_de": "Taktiker",
		"name_en": "Tactician",
		"desc_de": "Anspruchsvolle Kampagne: Defense Research ab Mitte zwingend nötig.",
		"desc_en": "Challenging campaign: Defense Research becomes essential from mid-game on.",
	},
	"hardcore": {
		"name_de": "Hardcore",
		"name_en": "Hardcore",
		"desc_de": "Gnadenlos: +30 % Gegner-HP, -10 % Startgeld, 15 Kern-HP (+35 % Research-$!).",
		"desc_en": "Relentless: +30% enemy HP, -10% starting funds, 15 Core HP (+35% Research $!).",
	},
}

const TOWER_TEXTS: Dictionary = {
	"mg": {
		"name_de": "Maschinengewehr-Turm",
		"name_en": "Machine Gun Turret",
		"short_de": "MG",
		"short_en": "MG",
		"tab_de": "MG-01",
		"tab_en": "MG-01",
		"role_de": "Schnellfeuer • Anti-Infanterie",
		"role_en": "Rapid Fire • Anti-Infantry",
		"desc_de": "Maschinengewehre sind sehr effektiv gegen leicht bewaffnete Feinde, wie z. B. Soldaten und Sturmtrupps. Gegen schwere Panzer richten sie kaum Schaden an.",
		"desc_en": "Machine guns shred lightly armored targets like infantry and assault squads. They deal very little damage against heavy armor.",
	},
	"cannon": {
		"name_de": "Kanonen-Turm",
		"name_en": "Cannon Turret",
		"short_de": "Kanone",
		"short_en": "Cannon",
		"tab_de": "KANONE",
		"tab_en": "CANNON",
		"role_de": "Flächenschaden • Anti-Panzer & Räumung",
		"role_en": "Splash Damage • Anti-Armor & Clearing",
		"desc_de": "Schwere Artillerie-Kanonen verursachen hohen Explosiv-Flächenschaden. Ideal gegen Fahrzeugkolonnen, mittlere Panzer und zum Freisprengen von Energiekristallen & Panzersperren (+55 %).",
		"desc_en": "Heavy artillery cannons deal strong explosive splash damage. Ideal against vehicle convoys, medium tanks, and blasting energy crystals & tank barriers (+55%).",
	},
	"sniper": {
		"name_de": "Scharfschützen-Turm (PaK)",
		"name_en": "Sniper / AT Turret",
		"short_de": "Sniper",
		"short_en": "Sniper",
		"tab_de": "SNIPER",
		"tab_en": "SNIPER",
		"role_de": "Panzerbrechend • Extrem-Reichweite",
		"role_en": "Armor-Piercing • Extreme Range",
		"desc_de": "Panzerabwehr-Präzisionsgeschütze mit gewaltiger Reichweite und panzerbrechenden Geschossen. Vernichtet schwere Panzer und Boss-Einheiten aus sicherer Distanz.",
		"desc_en": "Long-range anti-tank precision cannons firing armor-piercing rounds. Eliminates heavy tanks and boss units from across the battlefield.",
	},
	"slow": {
		"name_de": "Verlangsamungs-Turm",
		"name_en": "Cryo Slow Tower",
		"short_de": "Slow",
		"short_en": "Cryo",
		"tab_de": "KRYO",
		"tab_en": "CRYO",
		"role_de": "Verlangsamung • Schadensverstärker",
		"role_en": "Area Slow • Damage Amplifier",
		"desc_de": "Sendet elektro-taktische Störimpulse aus, die feindliche Verbände im gesamten Umkreis abbremsen und deren Panzerung schwächen (+15–28 % erlittener Schaden).",
		"desc_en": "Emits cryo-tactical shock pulses that heavily slow all nearby enemies and weaken their armor (+15–28% incoming damage).",
	},
	"radar": {
		"name_de": "Taktik-Radar",
		"name_en": "Tactical Radar",
		"short_de": "Radar",
		"short_en": "Radar",
		"tab_de": "RADAR",
		"tab_en": "RADAR",
		"role_de": "Aura-Buff • +Schaden & +Reichweite",
		"role_en": "Aura Buff • +Damage & +Range",
		"desc_de": "Passiver Kommando-Radarturm: Erhöht Feuerkraft (+18–42 %) und Zielreichweite (+12–26 %) ALLER befreundeten Türme in seinem Wirkungsradius!",
		"desc_en": "Passive command radar tower: boosts firepower (+18–42%) and targeting range (+12–26%) of ALL allied turrets within its aura!",
	},
}

const ABILITY_TEXTS: Dictionary = {
	"mine": {
		"name_de": "Panzermine",
		"name_en": "Anti-Tank Mine",
		"short_de": "MINE",
		"short_en": "MINE",
		"desc_de": "Auf einer Straße platzieren. Schwere Sprengladung bei Gegnerkontakt.",
		"desc_en": "Place on any road tile. Heavy explosive charge detonates on enemy contact.",
	},
	"teleport": {
		"name_de": "Teleport",
		"name_en": "Teleport",
		"short_de": "TELE",
		"short_en": "TELE",
		"desc_de": "Schickt alle Gegner im Zielkreis zurück an den Pfadanfang.",
		"desc_en": "Warps all enemies inside the target zone back to the start of their path.",
	},
	"airstrike": {
		"name_de": "Luftschlag",
		"name_en": "Airstrike",
		"short_de": "LUFT",
		"short_en": "BOMB",
		"desc_de": "Ruft einen Bomber für ein schweres Flächenbombardement.",
		"desc_en": "Calls in a heavy bomber run for devastating area bombardment.",
	},
}

const ENEMY_NAMES: Dictionary = {
	"infantry": {"de": "Infanterie", "en": "Infantry"},
	"assault": {"de": "Sturmtrupp", "en": "Assault Squad"},
	"jeep": {"de": "Spähwagen", "en": "Recon Jeep"},
	"apc": {"de": "Schützenpanzer", "en": "Armored APC"},
	"light_tank": {"de": "Leichter Panzer", "en": "Light Tank"},
	"medium_tank": {"de": "Mittlerer Panzer", "en": "Medium Tank"},
	"heavy_tank": {"de": "Schwerer Panzer", "en": "Heavy Tank"},
	"boss_tank": {"de": "Superpanzer Goliath", "en": "Goliath Super-Tank"},
}

const OBSTACLE_NAMES: Dictionary = {
	"trees": {"de": "Energiekristalle", "en": "Energy Crystals"},
	"crates": {"de": "Energiezellen", "en": "Energy Cells"},
	"sandbags": {"de": "Schild-Barrikade", "en": "Shield Barricade"},
	"rock": {"de": "Plasma-Panzersperre", "en": "Plasma Tank Barrier"},
	"house": {"de": "Relais-Wrack", "en": "Relay Wreckage"},
}

const DAMAGE_TYPE_NAMES: Dictionary = {
	"ballistic": {"de": "Ballistik", "en": "Ballistic"},
	"explosive": {"de": "Explosiv", "en": "Explosive"},
	"ap": {"de": "Panzerbrechend", "en": "Armor-Piercing"},
	"shock": {"de": "Kryo-Impuls", "en": "Cryo Pulse"},
	"support": {"de": "Taktik-Aura", "en": "Tactical Aura"},
}

const PRIORITY_NAMES: Dictionary = {
	0: {"de": "Erster am Ziel", "en": "First in Line", "short_de": "ERSTER", "short_en": "FIRST"},
	1: {"de": "Stärkster", "en": "Strongest", "short_de": "STARK", "short_en": "STRONG"},
	2: {"de": "Nächster", "en": "Closest", "short_de": "NAH", "short_en": "CLOSE"},
}

const LEVEL_TEXTS: Dictionary = {
	1: {
		"name_de": "Außenposten Alpha-1",
		"name_en": "Outpost Alpha-1",
		"brief_de": "Start-Operation: MG (St.1–2) & Kanone (St.1) online. Spreng Energiekristalle frei für neue Bauplätze!",
		"brief_en": "Opening Operation: MG (T1–2) & Cannon (T1) online. Blast energy crystals to open new turret slots!",
	},
	2: {
		"name_de": "Sektor-Brücke Beta",
		"name_en": "Sector Bridge Beta",
		"brief_de": "Enge Transit-Kurven fordern Artillerie-Kanone + Panzerminen. Werte deine Kerntürme früh auf!",
		"brief_en": "Tight transit bends demand Artillery Cannons + Anti-Tank Mines. Upgrade your core turrets early!",
	},
	3: {
		"name_de": "Orbital-Knoten 03",
		"name_en": "Sector Junction 03",
		"brief_de": "Gepanzerte Verbände durchbrechen MGs mühelos. Setze PaK-Sniper und Kanonen an den Kehren ein!",
		"brief_en": "Armored columns shred MGs easily. Deploy Sniper AT turrets and Cannons around the switchbacks!",
	},
	4: {
		"name_de": "Kryo-Schlucht",
		"name_en": "Cryo Canyon",
		"brief_de": "Die besten inneren Deck-Slots sind blockiert. Räume frühzeitig Relais-Wracks & Plasma-Sperren frei!",
		"brief_en": "The best inner deck slots are blocked. Clear relay wrecks and plasma barriers early!",
	},
	5: {
		"name_de": "Titan-Viadukt",
		"name_en": "Titanium Viaduct",
		"brief_de": "Schwere Panzer stürmen die zentrale Titan-Passage. Kryo-Slow + PaK & Chrono-Teleport sichern das Deck!",
		"brief_en": "Heavy tanks assault the central Titanium bridge. Cryo Slow + Sniper & Chrono Teleport hold the line!",
	},
	6: {
		"name_de": "Zangen-Sektor 06",
		"name_en": "Pincer Sector 06",
		"brief_de": "Erster Zweifronten-Vorstoß! Vernetze den Ost-Knoten mit einem Taktik-Radar für maximale Feuerkraft.",
		"brief_en": "First dual-front assault! Link the eastern hub with a Tactical Radar for maximum firepower.",
	},
	7: {
		"name_de": "Relais-Trümmerzone",
		"name_en": "Relay Debris Zone",
		"brief_de": "Zerstörte Relais-Bunker und Kristallfelder versperren das Deck. Nutze Luftschläge zum Freisprengen!",
		"brief_en": "Wrecked relay bunkers and crystal fields choke the deck. Use Airstrikes to blast open lanes!",
	},
	8: {
		"name_de": "Vektor-Durchbruch",
		"name_en": "Vector Breakthrough",
		"brief_de": "Zwei feindliche Konvois kreuzen sich im Zentrum. Räume die Mittel-Plattform für volle Sektorkontrolle!",
		"brief_en": "Two enemy convoys intersect at the center. Clear the middle platform for total sector control!",
	},
	9: {
		"name_de": "Panzerkeil Kryo-9",
		"name_en": "Armor Wedge Cryo-9",
		"brief_de": "Lange Schusskorridore begünstigen PaK-Geschütze. Am Ende rückt der erste Superpanzer Goliath an!",
		"brief_en": "Long firing lanes favor Sniper AT cannons. The first Goliath Super-Tank rolls in on the final wave!",
	},
	10: {
		"name_de": "Kessel-Perimeter",
		"name_en": "Siege Perimeter",
		"brief_de": "Eingekesselt! Schütze den zentralen Kommandokern gegen Zangenangriffe aus West und Ost.",
		"brief_en": "Surrounded! Defend the central Command Core against pincer assaults from both West and East.",
	},
	11: {
		"name_de": "Plasma-Kreuzung",
		"name_en": "Plasma Crossroads",
		"brief_de": "Beide Transit-Routen kreuzen sich im Kernsektor. Halte das Zentrum mit Taktik-Radar & Artillerie!",
		"brief_en": "Both transit routes cross in the core sector. Anchor the center with Tactical Radar & Artillery!",
	},
	12: {
		"name_de": "Reaktor-Sektor 12",
		"name_en": "Reactor Sector 12",
		"brief_de": "Reaktor-Trümmer und Energiezellen prägen das Deck. Räume Schlüsselpositionen für +Credits frei!",
		"brief_en": "Reactor wreckage and energy cells cover the deck. Clear key positions for bonus credits!",
	},
	13: {
		"name_de": "Tri-Fronten-Sturm",
		"name_en": "Tri-Front Assault",
		"brief_de": "Großangriff aus Nord, West und Süd! Bündle deine Feuerkraft rund um den östlichen Verteidigungstrichter.",
		"brief_en": "Three-way assault from North, West, and South! Focus firepower around the eastern kill funnel.",
	},
	14: {
		"name_de": "Titan-Zitadelle",
		"name_en": "Titanium Citadel",
		"brief_de": "Der Kommandokern im Zentrum steht unter Dauerbeschuss. Chrono-Teleport & Luftschlag entscheiden!",
		"brief_en": "The central Command Core is under relentless siege. Chrono Teleport & Airstrike will save the day!",
	},
	15: {
		"name_de": "Operation Omega",
		"name_en": "Operation Omega",
		"brief_de": "Finale Entscheidungsschlacht! Alle feindlichen Divisionen stürmen deinen Kommandokern.",
		"brief_en": "Final decisive battle! Every enemy armored division storms your Command Core.",
	},
}

const WEAPON_INTROS_EN: Dictionary = {
	2: {
		"title": "NEW SPECIAL WEAPON: ANTI-TANK MINE",
		"subtitle": "Available from Mission 2  •  Hotkey [Q]",
		"body": "Anti-tank mines can be deployed directly on any road tile (up to 6 active at once).\n\n• When an enemy convoy drives over a mine, it detonates with heavy area blast damage.\n• Ideal for stopping fast recon jeeps or emergency breakthroughs near your Command Core.\n• Permanently upgrade blast damage, radius, and cooldown in DEFENSE RESEARCH!",
	},
	3: {
		"title": "NEW TURRET: SNIPER / AT CANNON",
		"subtitle": "Available from Mission 3  •  Hotkey [3]",
		"body": "Heavy anti-tank precision turret with massive range and armor-piercing shells (+85% damage vs. heavy tanks!).\n\n• Place Sniper turrets in the backline to cover half the battlefield.\n• Set targeting priority to 'STRONGEST' to focus down heavy tanks and bosses.\n• Tiers 2 & 3 plus Damage/Range/Fire Rate can now be researched in DEFENSE RESEARCH!",
	},
	4: {
		"title": "NEW TURRET: CRYO SLOW TOWER",
		"subtitle": "Available from Mission 4  •  Hotkey [4]",
		"body": "The Cryo Slow Tower emits shock pulses that drastically slow all enemies in range (42% to 64%) AND make them take extra damage from all other turrets (+15% to +28%!).\n\n• Combine it at corners with Cannons and Snipers for lethal kill zones.\n• Upgrade higher tiers, range, and pulse power in DEFENSE RESEARCH!",
	},
	5: {
		"title": "NEW SPECIAL WEAPON: CHRONO TELEPORT",
		"subtitle": "Available from Mission 5  •  Hotkey [W]",
		"body": "R&D has cleared the Chrono Teleport prototype for field use!\n\n• Target any zone on the battlefield to instantly warp all enemies inside back to the start of their path.\n• A lifesaver against heavy armor breakthroughs right in front of your Command Core!",
	},
	6: {
		"title": "NEW TURRET: TACTICAL RADAR",
		"subtitle": "Available from Mission 6  •  Hotkey [5]",
		"body": "The Tactical Radar does not fire directly — instead, it empowers ALL allied turrets within its radius!\n\n• Tier 1: +18% Damage & +12% Range for every turret in range.\n• Tiers 2 & 3 (via Defense Research): up to +42% Damage & +26% Range!\n• Place a Radar in the heart of your main turret cluster to multiply your firepower!",
	},
	7: {
		"title": "NEW SPECIAL WEAPON: ARTILLERY AIRSTRIKE",
		"subtitle": "Available from Mission 7  •  Hotkey [E]",
		"body": "Heavy bombers are standing by for immediate strike authorization!\n\n• Mark any target zone → a bomber flies over and drops 5 heavy high-explosive bombs.\n• Obliterates dense tank columns AND blasts entire crystal & relay fields clear at once!",
	},
}


func is_en() -> bool:
	return lang == "en"


func set_language(new_lang: String) -> void:
	var norm := "en" if new_lang == "en" else "de"
	if norm == lang:
		return
	lang = norm
	SaveManager.set_language(lang)
	language_changed.emit(lang)


func pick(de_text: String, en_text: String) -> String:
	return en_text if lang == "en" else de_text


func diff_name(diff_id: String) -> String:
	var d: Dictionary = DIFF_TEXTS.get(diff_id, {})
	return str(d.get("name_en" if lang == "en" else "name_de", diff_id))


func diff_desc(diff_id: String) -> String:
	var d: Dictionary = DIFF_TEXTS.get(diff_id, {})
	return str(d.get("desc_en" if lang == "en" else "desc_de", ""))


func tower_name(t_id: String) -> String:
	var d: Dictionary = TOWER_TEXTS.get(t_id, {})
	return str(d.get("name_en" if lang == "en" else "name_de", t_id))


func tower_short(t_id: String) -> String:
	var d: Dictionary = TOWER_TEXTS.get(t_id, {})
	return str(d.get("short_en" if lang == "en" else "short_de", t_id))


func tower_tab(t_id: String) -> String:
	if t_id == "abilities":
		return "SPECIAL" if lang == "en" else "SPEZIAL"
	var d: Dictionary = TOWER_TEXTS.get(t_id, {})
	return str(d.get("tab_en" if lang == "en" else "tab_de", t_id.to_upper()))


func tower_role(t_id: String) -> String:
	var d: Dictionary = TOWER_TEXTS.get(t_id, {})
	return str(d.get("role_en" if lang == "en" else "role_de", ""))


func tower_desc(t_id: String) -> String:
	var d: Dictionary = TOWER_TEXTS.get(t_id, {})
	return str(d.get("desc_en" if lang == "en" else "desc_de", ""))


func ability_name(ab_id: String) -> String:
	var d: Dictionary = ABILITY_TEXTS.get(ab_id, {})
	return str(d.get("name_en" if lang == "en" else "name_de", ab_id))


func ability_short(ab_id: String) -> String:
	var d: Dictionary = ABILITY_TEXTS.get(ab_id, {})
	return str(d.get("short_en" if lang == "en" else "short_de", ab_id.to_upper()))


func ability_desc(ab_id: String) -> String:
	var d: Dictionary = ABILITY_TEXTS.get(ab_id, {})
	return str(d.get("desc_en" if lang == "en" else "desc_de", ""))


func enemy_name(e_id: String) -> String:
	var d: Dictionary = ENEMY_NAMES.get(e_id, {})
	return str(d.get(lang, e_id))


func obstacle_name(o_type: String) -> String:
	var d: Dictionary = OBSTACLE_NAMES.get(o_type, {})
	return str(d.get(lang, o_type))


func damage_type_name(dt: String) -> String:
	var d: Dictionary = DAMAGE_TYPE_NAMES.get(dt, {})
	return str(d.get(lang, dt))


func priority_name(prio: int) -> String:
	var d: Dictionary = PRIORITY_NAMES.get(prio, PRIORITY_NAMES[0])
	return str(d.get(lang, ""))


func priority_short(prio: int) -> String:
	var d: Dictionary = PRIORITY_NAMES.get(prio, PRIORITY_NAMES[0])
	return str(d.get("short_en" if lang == "en" else "short_de", ""))


func level_name(lvl_id: int) -> String:
	var d: Dictionary = LEVEL_TEXTS.get(lvl_id, {})
	return str(d.get("name_en" if lang == "en" else "name_de", "Sector %d" % lvl_id))


func level_briefing(lvl_id: int) -> String:
	var d: Dictionary = LEVEL_TEXTS.get(lvl_id, {})
	return str(d.get("brief_en" if lang == "en" else "brief_de", ""))


func weapon_intro(mission_id: int) -> Dictionary:
	if lang == "en" and WEAPON_INTROS_EN.has(mission_id):
		var en_d: Dictionary = WEAPON_INTROS_EN[mission_id]
		var base_d: Dictionary = GameData.WEAPON_INTROS.get(mission_id, {})
		return {
			"id": str(base_d.get("id", "mg")),
			"title": str(en_d["title"]),
			"subtitle": str(en_d["subtitle"]),
			"body": str(en_d["body"]),
		}
	return GameData.WEAPON_INTROS.get(mission_id, {})
