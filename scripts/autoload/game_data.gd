extends Node

const GRID_COLS: int = 16
const GRID_ROWS: int = 10
const TILE_SIZE: int = 64
const SELL_REFUND_RATE: float = 0.70

enum TargetPriority {
	FIRST,
	STRONGEST,
	CLOSEST,
}

const TARGET_PRIORITY_NAMES: Dictionary = {
	TargetPriority.FIRST: "Erster im Pfad",
	TargetPriority.STRONGEST: "Stärkster Gegner",
	TargetPriority.CLOSEST: "Nächster Gegner",
}

const TARGET_PRIORITY_SHORT: Dictionary = {
	TargetPriority.FIRST: "ERSTER",
	TargetPriority.STRONGEST: "STARK",
	TargetPriority.CLOSEST: "NAH",
}

const DAMAGE_TYPE_NAMES: Dictionary = {
	"bullet": "MG-Salve",
	"explosive": "Sprengstoff",
	"piercing": "Panzerbrechend",
	"shock": "Störimpuls",
	"buff": "Unterstützung",
}

const ARMOR_TYPE_NAMES: Dictionary = {
	"unarmored": "Ungepanzert",
	"light": "Leicht gepanzert",
	"medium": "Mittel gepanzert",
	"heavy": "Schwer gepanzert",
	"obstacle": "Hindernis",
}

# Authentic rock-paper-scissors armor matrix
const ARMOR_MULTIPLIERS: Dictionary = {
	"bullet": {
		"unarmored": 1.35,
		"light": 0.75,
		"medium": 0.28,
		"heavy": 0.12,
		"obstacle": 0.80,
	},
	"explosive": {
		"unarmored": 1.05,
		"light": 1.15,
		"medium": 1.28,
		"heavy": 1.02,
		"obstacle": 1.55,
	},
	"piercing": {
		"unarmored": 0.75,
		"light": 1.15,
		"medium": 1.40,
		"heavy": 1.85,
		"obstacle": 1.25,
	},
	"shock": {
		"unarmored": 1.00,
		"light": 1.00,
		"medium": 0.90,
		"heavy": 0.85,
		"obstacle": 0.45,
	},
}

const DIFFICULTIES: Dictionary = {
	"recruit": {
		"id": "recruit",
		"name": "Rekrut",
		"desc": "Mehr Startbudget (+20 %), 25 Bunker-HP, 22 % schwächere Gegner (0.85x Research-$).",
		"hp_mult": 0.78,
		"gold_mult": 1.20,
		"bunker_hp": 25,
		"cooldown_mult": 0.85,
		"research_mult": 0.85,
		"color": Color(0.55, 0.72, 0.50),
	},
	"tactician": {
		"id": "tactician",
		"name": "Taktiker",
		"desc": "Anspruchsvolle Original-Kampagne: Defense Research ab Mitte zwingend nötig.",
		"hp_mult": 1.00,
		"gold_mult": 1.00,
		"bunker_hp": 20,
		"cooldown_mult": 1.00,
		"research_mult": 1.00,
		"color": Color(0.84, 0.67, 0.30),
	},
	"hardcore": {
		"id": "hardcore",
		"name": "Hardcore",
		"desc": "Gnadenlos: +30 % Gegner-HP, -10 % Startgeld, 15 Bunker-HP (+35 % Research-$!).",
		"hp_mult": 1.30,
		"gold_mult": 0.90,
		"bunker_hp": 15,
		"cooldown_mult": 1.15,
		"research_mult": 1.35,
		"color": Color(0.82, 0.34, 0.28),
	},
}

const DIFFICULTY_ORDER: Array[String] = ["recruit", "tactician", "hardcore"]

# 5 authentic towers matching the original Hangar & Mission Arsenal UI!
const TOWER_ORDER: Array[String] = ["mg", "cannon", "sniper", "slow", "radar"]

# Progressive campaign unlock schedule (Mission number where each weapon becomes available)
const TOWER_UNLOCK_MISSION: Dictionary = {
	"mg": 1,
	"cannon": 1,
	"sniper": 3,
	"slow": 4,
	"radar": 6,
}

const ABILITY_UNLOCK_MISSION: Dictionary = {
	"mine": 2,
	"teleport": 5,
	"airstrike": 7,
}

# New-weapon tactical briefing shown before starting the mission where it unlocks
const WEAPON_INTROS: Dictionary = {
	2: {
		"id": "mine",
		"title": "NEUE SPEZIALWAFFE: PANZERMINE",
		"subtitle": "Verfügbar ab Mission 2  •  Hotkey [Q]",
		"body": "Panzerminen können direkt auf jeder Straße platziert werden (bis zu 6 gleichzeitig).\n\n• Fährt ein feindlicher Konvoi über eine Mine, detoniert sie mit massivem Flächenschaden.\n• Ideal, um schnelle Spähwagen abzufangen oder Durchbrüche vor dem Bunker zu stoppen.\n• In DEFENSE RESEARCH kannst du Sprengkraft, Radius und Nachladezeit dauerhaft verbessern!",
	},
	3: {
		"id": "sniper",
		"title": "NEUER TURM: SCHARFSCHÜTZEN-TURM (PaK)",
		"subtitle": "Verfügbar ab Mission 3  •  Hotkey [3]",
		"body": "Das schwere Panzerabwehr-Geschütz besitzt eine enorme Reichweite und panzerbrechende Munition (+85 % Schaden gegen schwere Panzer!).\n\n• Platziere PaK-Türme im Hinterland, um das halbe Schlachtfeld abzudecken.\n• Stelle die Zielpriorität auf „STARK“, damit sie gezielt Panzer und Bosse ausschalten.\n• Stufe 2 & 3 sowie Schaden/Reichweite/Feuerrate sind ab sofort in DEFENSE RESEARCH erforschbar!",
	},
	4: {
		"id": "slow",
		"title": "NEUER TURM: VERLANGSAMUNGS-TURM",
		"subtitle": "Verfügbar ab Mission 4  •  Hotkey [4]",
		"body": "Der Verlangsamungs-Turm sendet Störimpulse aus, die alle Gegner im Radius drastisch abbremsen (42 % bis 64 %) UND sie für alle anderen Türme verwundbarer machen (+15 % bis +28 % Schaden!).\n\n• Kombiniere ihn an Kurven mit Kanonen und PaK für tödliche Kill-Zonen.\n• In DEFENSE RESEARCH lassen sich höhere Stufen, Reichweite und Impuls-Stärke erforschen!",
	},
	5: {
		"id": "teleport",
		"title": "NEUE SPEZIALWAFFE: CHRONO-TELEPORT",
		"subtitle": "Verfügbar ab Mission 5  •  Hotkey [W]",
		"body": "Unsere Geheimforschung liefert den Chrono-Teleport!\n\n• Markiere einen Bereich auf dem Schlachtfeld, um alle feindlichen Einheiten darin sofort zurück an den Anfang ihres Pfades zu beamen.\n• Perfekt gegen schwere Panzer-Durchbrüche kurz vor deinem Kommandobunker!",
	},
	6: {
		"id": "radar",
		"title": "NEUER TURM: TAKTIK-RADAR",
		"subtitle": "Verfügbar ab Mission 6  •  Hotkey [5]",
		"body": "Das Taktik-Radar feuert nicht selbst, sondern verstärkt ALLE befreundeten Türme in seinem Radius!\n\n• Stufe 1: +18 % Schaden & +12 % Reichweite für jeden Turm in Reichweite.\n• Stufe 2 & 3 (in Defense Research erforschbar): Bis zu +42 % Schaden & +26 % Reichweite!\n• Platziere ein Radar mitten in dein zentrales Turm-Cluster, um die Feuerkraft zu multiplizieren!",
	},
	7: {
		"id": "airstrike",
		"title": "NEUE SPEZIALWAFFE: ARTILLERIE-LUFTSCHLAG",
		"subtitle": "Verfügbar ab Mission 7  •  Hotkey [E]",
		"body": "Schwere Bomber stehen auf Abruf bereit!\n\n• Zielbereich markieren → ein Bomber überfliegt die Zone und legt 5 schwere Bomben ab.\n• Zerstört dichte Panzerkolonnen UND sprengt gleichzeitig ganze Kristall- und Relais-Felder frei!",
	},
}

# Authentic 3-Tier towers (base values BEFORE Hangar research bonuses!)
const TOWERS: Dictionary = {
	"mg": {
		"id": "mg",
		"name": "Maschinengewehr-Turm",
		"short_name": "MG",
		"hotkey": "1",
		"role": "Schnellfeuer vs. Infanterie (+35%)",
		"hangar_desc": "Maschinengewehre sind sehr effektiv gegen leicht bewaffnete Feinde, wie z. B. Soldaten und Sturmtrupps. Gegen schwere Panzer richten sie kaum Schaden an.",
		"damage_type": "bullet",
		"accent": Color(0.82, 0.76, 0.50),
		"levels": [
			{"cost": 50,  "damage": 10.0, "fire_rate": 4.4, "range": 140.0, "splash": 0.0, "slow_factor": 1.0, "slow_dur": 0.0, "vuln": 0.0, "buff_dmg": 0.0, "buff_rng": 0.0},
			{"cost": 70,  "damage": 18.0, "fire_rate": 5.5, "range": 162.0, "splash": 0.0, "slow_factor": 1.0, "slow_dur": 0.0, "vuln": 0.0, "buff_dmg": 0.0, "buff_rng": 0.0},
			{"cost": 125, "damage": 31.0, "fire_rate": 7.0, "range": 188.0, "splash": 0.0, "slow_factor": 1.0, "slow_dur": 0.0, "vuln": 0.0, "buff_dmg": 0.0, "buff_rng": 0.0},
		],
		"hangar_tier_costs": [0, 0, 200], # Tier 1 & 2 owned from start (exact match to original!)
		"hangar_stat_costs": {
			"damage": [50, 100, 150],
			"range": [100, 150, 200],
			"fire_rate": [150, 200, 250],
		},
	},
	"cannon": {
		"id": "cannon",
		"name": "Kanonen-Turm",
		"short_name": "Kanone",
		"hotkey": "2",
		"role": "Flächenschaden, Panzer & Hindernisse",
		"hangar_desc": "Schwere Artillerie-Kanonen verursachen hohen Explosiv-Flächenschaden. Ideal gegen Fahrzeugkolonnen, mittlere Panzer und zum Freisprengen von Energiekristallen & Panzersperren (+55 %).",
		"damage_type": "explosive",
		"accent": Color(0.88, 0.54, 0.26),
		"levels": [
			{"cost": 85,  "damage": 48.0,  "fire_rate": 0.78, "range": 162.0, "splash": 62.0, "slow_factor": 1.0, "slow_dur": 0.0, "vuln": 0.0, "buff_dmg": 0.0, "buff_rng": 0.0},
			{"cost": 115, "damage": 94.0,  "fire_rate": 0.90, "range": 186.0, "splash": 76.0, "slow_factor": 1.0, "slow_dur": 0.0, "vuln": 0.0, "buff_dmg": 0.0, "buff_rng": 0.0},
			{"cost": 195, "damage": 178.0, "fire_rate": 1.06, "range": 214.0, "splash": 94.0, "slow_factor": 1.0, "slow_dur": 0.0, "vuln": 0.0, "buff_dmg": 0.0, "buff_rng": 0.0},
		],
		"hangar_tier_costs": [0, 160, 300], # Tier 1 owned from start!
		"hangar_stat_costs": {
			"damage": [75, 130, 210],
			"range": [110, 165, 230],
			"fire_rate": [150, 210, 280],
		},
	},
	"sniper": {
		"id": "sniper",
		"name": "Scharfschützen-Turm (PaK)",
		"short_name": "Sniper",
		"hotkey": "3",
		"role": "Panzerbrechend (+85% vs. Schwer)",
		"hangar_desc": "Panzerabwehr-Präzisionsgeschütze mit gewaltiger Reichweite und panzerbrechenden Geschossen. Vernichtet schwere Panzer und Boss-Einheiten aus sicherer Distanz.",
		"damage_type": "piercing",
		"accent": Color(0.72, 0.82, 0.90),
		"levels": [
			{"cost": 100, "damage": 80.0,  "fire_rate": 0.58, "range": 255.0, "splash": 0.0, "slow_factor": 1.0, "slow_dur": 0.0, "vuln": 0.0, "buff_dmg": 0.0, "buff_rng": 0.0},
			{"cost": 140, "damage": 162.0, "fire_rate": 0.70, "range": 305.0, "splash": 0.0, "slow_factor": 1.0, "slow_dur": 0.0, "vuln": 0.0, "buff_dmg": 0.0, "buff_rng": 0.0},
			{"cost": 230, "damage": 315.0, "fire_rate": 0.84, "range": 370.0, "splash": 0.0, "slow_factor": 1.0, "slow_dur": 0.0, "vuln": 0.0, "buff_dmg": 0.0, "buff_rng": 0.0},
		],
		"hangar_tier_costs": [0, 180, 340], # Tier 1 auto-unlocked at Mission 3!
		"hangar_stat_costs": {
			"damage": [90, 150, 230],
			"range": [120, 180, 250],
			"fire_rate": [160, 225, 300],
		},
	},
	"slow": {
		"id": "slow",
		"name": "Verlangsamungs-Turm",
		"short_name": "Slow",
		"hotkey": "4",
		"role": "Verlangsamt & +Schadens-Debuff",
		"hangar_desc": "Sendet elektro-taktische Störimpulse aus, die feindliche Verbände im gesamten Umkreis abbremsen und deren Panzerung schwächen (+15–28 % erlittener Schaden).",
		"damage_type": "shock",
		"accent": Color(0.38, 0.78, 0.90),
		"levels": [
			{"cost": 75,  "damage": 9.0,  "fire_rate": 0.90, "range": 142.0, "splash": 142.0, "slow_factor": 0.58, "slow_dur": 2.6, "vuln": 0.15, "buff_dmg": 0.0, "buff_rng": 0.0},
			{"cost": 105, "damage": 18.0, "fire_rate": 1.05, "range": 166.0, "splash": 166.0, "slow_factor": 0.47, "slow_dur": 3.2, "vuln": 0.22, "buff_dmg": 0.0, "buff_rng": 0.0},
			{"cost": 175, "damage": 34.0, "fire_rate": 1.22, "range": 194.0, "splash": 194.0, "slow_factor": 0.36, "slow_dur": 4.0, "vuln": 0.28, "buff_dmg": 0.0, "buff_rng": 0.0},
		],
		"hangar_tier_costs": [0, 160, 300], # Tier 1 auto-unlocked at Mission 4!
		"hangar_stat_costs": {
			"damage": [70, 120, 190],
			"range": [110, 165, 230],
			"fire_rate": [140, 200, 265],
		},
	},
	"radar": {
		"id": "radar",
		"name": "Taktik-Radar",
		"short_name": "Radar",
		"hotkey": "5",
		"role": "Verstärkt Schaden & Reichweite naher Türme",
		"hangar_desc": "Passiver Kommando-Radarturm: Erhöht Feuerkraft (+18–42 %) und Zielreichweite (+12–26 %) ALLER befreundeten Türme in seinem Wirkungsradius!",
		"damage_type": "buff",
		"accent": Color(0.54, 0.86, 0.48),
		"levels": [
			{"cost": 95,  "damage": 0.0, "fire_rate": 0.0, "range": 148.0, "splash": 0.0, "slow_factor": 1.0, "slow_dur": 0.0, "vuln": 0.0, "buff_dmg": 0.18, "buff_rng": 0.12},
			{"cost": 135, "damage": 0.0, "fire_rate": 0.0, "range": 172.0, "splash": 0.0, "slow_factor": 1.0, "slow_dur": 0.0, "vuln": 0.0, "buff_dmg": 0.29, "buff_rng": 0.19},
			{"cost": 215, "damage": 0.0, "fire_rate": 0.0, "range": 200.0, "splash": 0.0, "slow_factor": 1.0, "slow_dur": 0.0, "vuln": 0.0, "buff_dmg": 0.42, "buff_rng": 0.26},
		],
		"hangar_tier_costs": [0, 185, 330], # Tier 1 auto-unlocked at Mission 6!
		"hangar_stat_costs": {
			"damage": [95, 160, 240],    # Boosts Radar damage aura!
			"range": [110, 170, 240],    # Boosts Radar aura radius!
			"fire_rate": [130, 195, 270], # Boosts Radar range-buff aura!
		},
	},
}

# Research bonus granted by each column upgrade node in Hangar (per tower tier 1/2/3)
const HANGAR_STAT_BONUSES: Dictionary = {
	"damage": [0.12, 0.16, 0.22],    # Up to +50% permanent damage when all 3 researched!
	"range": [0.07, 0.09, 0.12],     # Up to +28% permanent range!
	"fire_rate": [0.09, 0.12, 0.16], # Up to +37% permanent fire rate!
}

const ABILITY_HANGAR_COSTS: Dictionary = {
	"mine": [90, 160, 250],      # 3 upgrade levels: +30% dmg & +10% radius & -12% cd per level
	"teleport": [110, 190, 290], # 3 upgrade levels: +15% radius & -14% cd per level
	"airstrike": [125, 210, 320], # 3 upgrade levels: +28% dmg, +1 bomb at Lv3, -12% cd per level
}

const ENEMIES: Dictionary = {
	"infantry": {
		"id": "infantry",
		"name": "Infanterie",
		"hp": 84.0,
		"speed": 70.0,
		"armor": "unarmored",
		"reward": 6,
		"bunker_dmg": 1,
		"radius": 13.0,
		"color": Color(0.54, 0.58, 0.47),
	},
	"assault": {
		"id": "assault",
		"name": "Sturmtrupp",
		"hp": 192.0,
		"speed": 64.0,
		"armor": "unarmored",
		"reward": 9,
		"bunker_dmg": 1,
		"radius": 14.0,
		"color": Color(0.45, 0.49, 0.42),
	},
	"jeep": {
		"id": "jeep",
		"name": "Spähwagen",
		"hp": 175.0,
		"speed": 114.0,
		"armor": "light",
		"reward": 10,
		"bunker_dmg": 1,
		"radius": 14.0,
		"color": Color(0.62, 0.57, 0.45),
	},
	"apc": {
		"id": "apc",
		"name": "Schützenpanzer",
		"hp": 420.0,
		"speed": 78.0,
		"armor": "light",
		"reward": 14,
		"bunker_dmg": 2,
		"radius": 16.0,
		"color": Color(0.48, 0.51, 0.46),
	},
	"light_tank": {
		"id": "light_tank",
		"name": "Leichter Panzer",
		"hp": 740.0,
		"speed": 63.0,
		"armor": "medium",
		"reward": 19,
		"bunker_dmg": 2,
		"radius": 17.0,
		"color": Color(0.44, 0.47, 0.43),
	},
	"medium_tank": {
		"id": "medium_tank",
		"name": "Mittlerer Panzer",
		"hp": 1360.0,
		"speed": 52.0,
		"armor": "medium",
		"reward": 27,
		"bunker_dmg": 3,
		"radius": 19.0,
		"color": Color(0.38, 0.41, 0.38),
	},
	"heavy_tank": {
		"id": "heavy_tank",
		"name": "Schwerer Panzer",
		"hp": 2680.0,
		"speed": 41.0,
		"armor": "heavy",
		"reward": 44,
		"bunker_dmg": 4,
		"radius": 21.0,
		"color": Color(0.31, 0.33, 0.32),
	},
	"boss_tank": {
		"id": "boss_tank",
		"name": "Superpanzer Goliath",
		"hp": 8200.0,
		"speed": 30.0,
		"armor": "heavy",
		"reward": 135,
		"bunker_dmg": 8,
		"radius": 25.0,
		"color": Color(0.24, 0.23, 0.23),
	},
}

const OBSTACLES: Dictionary = {
	"trees": {
		"id": "trees",
		"name": "Energiekristalle",
		"hp": 72.0,
		"reward": 5,
	},
	"crates": {
		"id": "crates",
		"name": "Energiezellen",
		"hp": 65.0,
		"reward": 28,
	},
	"sandbags": {
		"id": "sandbags",
		"name": "Schild-Barrikade",
		"hp": 115.0,
		"reward": 10,
	},
	"rock": {
		"id": "rock",
		"name": "Plasma-Panzersperre",
		"hp": 145.0,
		"reward": 8,
	},
	"house": {
		"id": "house",
		"name": "Relais-Wrack",
		"hp": 215.0,
		"reward": 32,
	},
}

const ABILITY_ORDER: Array[String] = ["mine", "teleport", "airstrike"]

const ABILITIES: Dictionary = {
	"mine": {
		"id": "mine",
		"name": "Panzermine",
		"hotkey": "Q",
		"cooldown": 24.0,
		"radius": 68.0,
		"trigger_radius": 24.0,
		"damage": 390.0,
		"max_active": 6,
		"desc": "Auf einer Straße platzieren. Schwere Sprengladung bei Gegnerkontakt.",
		"accent": Color(0.88, 0.46, 0.25),
	},
	"teleport": {
		"id": "teleport",
		"name": "Teleport",
		"hotkey": "W",
		"cooldown": 36.0,
		"radius": 88.0,
		"damage": 0.0,
		"desc": "Schickt alle Gegner im Zielkreis zurück an den Pfadanfang.",
		"accent": Color(0.38, 0.78, 0.90),
	},
	"airstrike": {
		"id": "airstrike",
		"name": "Luftschlag",
		"hotkey": "E",
		"cooldown": 46.0,
		"radius": 122.0,
		"damage": 580.0,
		"bombs": 5,
		"desc": "Ruft einen Bomber für ein schweres Flächenbombardement.",
		"accent": Color(0.92, 0.66, 0.26),
	},
}

# Active session state passed between MainMenu and GameScene
var selected_level_id: int = 1
var selected_difficulty: String = "tactician"


func get_damage_multiplier(damage_type: String, armor_type: String) -> float:
	if ARMOR_MULTIPLIERS.has(damage_type):
		var map: Dictionary = ARMOR_MULTIPLIERS[damage_type]
		if map.has(armor_type):
			return float(map[armor_type])
	return 1.0


func get_difficulty_config(diff_id: String = "") -> Dictionary:
	var key := diff_id if diff_id != "" else selected_difficulty
	if DIFFICULTIES.has(key):
		return DIFFICULTIES[key]
	return DIFFICULTIES["tactician"]


func is_tower_available_in_mission(tower_id: String, mission_id: int) -> bool:
	var req := int(TOWER_UNLOCK_MISSION.get(tower_id, 1))
	return mission_id >= req or SaveManager.get_unlocked_level() >= req


func is_ability_available_in_mission(ab_id: String, mission_id: int) -> bool:
	var req := int(ABILITY_UNLOCK_MISSION.get(ab_id, 1))
	return mission_id >= req or SaveManager.get_unlocked_level() >= req


func get_effective_tower_stats(tower_id: String, level: int) -> Dictionary:
	var cfg: Dictionary = TOWERS.get(tower_id, TOWERS["mg"])
	var levels_arr: Array = cfg["levels"]
	var base: Dictionary = levels_arr[clampi(level - 1, 0, levels_arr.size() - 1)].duplicate()

	var dmg_mult: float = 1.0 + SaveManager.get_tower_stat_bonus(tower_id, "damage")
	var rng_mult: float = 1.0 + SaveManager.get_tower_stat_bonus(tower_id, "range")
	var rate_mult: float = 1.0 + SaveManager.get_tower_stat_bonus(tower_id, "fire_rate")

	if tower_id == "radar":
		base["buff_dmg"] = float(base["buff_dmg"]) * dmg_mult
		base["range"] = float(base["range"]) * rng_mult
		base["buff_rng"] = float(base["buff_rng"]) * rate_mult
	else:
		base["damage"] = float(base["damage"]) * dmg_mult
		base["range"] = float(base["range"]) * rng_mult
		base["fire_rate"] = float(base["fire_rate"]) * rate_mult
		if tower_id == "slow":
			base["splash"] = float(base["range"])
	return base


func get_effective_ability_stats(ab_id: String) -> Dictionary:
	var base: Dictionary = ABILITIES.get(ab_id, ABILITIES["mine"]).duplicate()
	var lvl: int = SaveManager.get_ability_research_level(ab_id)
	if lvl <= 0:
		return base
	match ab_id:
		"mine":
			base["damage"] = float(base["damage"]) * (1.0 + 0.30 * float(lvl))
			base["radius"] = float(base["radius"]) * (1.0 + 0.10 * float(lvl))
			base["cooldown"] = float(base["cooldown"]) * (1.0 - 0.12 * float(lvl))
		"teleport":
			base["radius"] = float(base["radius"]) * (1.0 + 0.15 * float(lvl))
			base["cooldown"] = float(base["cooldown"]) * (1.0 - 0.13 * float(lvl))
		"airstrike":
			base["damage"] = float(base["damage"]) * (1.0 + 0.28 * float(lvl))
			base["cooldown"] = float(base["cooldown"]) * (1.0 - 0.12 * float(lvl))
			if lvl >= 3:
				base["bombs"] = int(base["bombs"]) + 2
	return base


func grid_to_world(grid_pos: Vector2i) -> Vector2:
	return Vector2(
		grid_pos.x * TILE_SIZE + TILE_SIZE * 0.5,
		grid_pos.y * TILE_SIZE + TILE_SIZE * 0.5
	)


func world_to_grid(world_pos: Vector2) -> Vector2i:
	return Vector2i(
		int(floor(world_pos.x / float(TILE_SIZE))),
		int(floor(world_pos.y / float(TILE_SIZE)))
	)


func is_in_grid(grid_pos: Vector2i) -> bool:
	return grid_pos.x >= 0 and grid_pos.x < GRID_COLS and grid_pos.y >= 0 and grid_pos.y < GRID_ROWS
