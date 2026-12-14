extends Node

var levels: Array = []


func _ready() -> void:
	_build_all_levels()
	_populate_dense_terrain()


func get_level(level_id: int) -> Dictionary:
	for lvl in levels:
		if int(lvl["id"]) == level_id:
			return lvl
	return levels[0]


func get_level_count() -> int:
	return levels.size()


func expand_path_tiles(waypoints: Array) -> Array:
	var tiles: Array = []
	for i in range(waypoints.size() - 1):
		var a: Vector2i = waypoints[i]
		var b: Vector2i = waypoints[i + 1]
		var step := Vector2i(signi(b.x - a.x), signi(b.y - a.y))
		var cur := a
		while cur != b:
			if tiles.is_empty() or tiles[-1] != cur:
				tiles.append(cur)
			cur += step
	if not waypoints.is_empty():
		var last_pt: Vector2i = waypoints[-1]
		if tiles.is_empty() or tiles[-1] != last_pt:
			tiles.append(last_pt)
	return tiles


func get_road_tile_set(level: Dictionary) -> Dictionary:
	var road_set: Dictionary = {}
	for path_val in level["paths"]:
		var path: Array = path_val
		for tile_val in expand_path_tiles(path):
			var tile: Vector2i = tile_val
			road_set[tile] = true
	return road_set


func _g(enemy_id: String, count: int, interval: float, path_idx: int = 0, delay: float = 0.0) -> Dictionary:
	return {
		"enemy": enemy_id,
		"count": count,
		"interval": interval,
		"path": path_idx,
		"delay": delay,
	}


func _obs(x: int, y: int, obs_type: String) -> Dictionary:
	return {"pos": Vector2i(x, y), "type": obs_type}


func _build_all_levels() -> void:
	levels = [
		# LEVEL 1: Vorposten Nord (Tutorial mission: MG T1-2 + Cannon T1, dense woods!)
		{
			"id": 1,
			"name": "Außenposten Alpha-1",
			"briefing": "Start-Operation: MG (St.1–2) & Kanone (St.1) online. Spreng Energiekristalle frei für neue Bauplätze!",
			"theme": "mud",
			"start_gold": 140,
			"hp_scale": 0.92,
			"clear_slots": [Vector2i(2, 1), Vector2i(3, 1), Vector2i(4, 3), Vector2i(6, 3), Vector2i(10, 6)],
			"paths": [
				[Vector2i(0, 2), Vector2i(5, 2), Vector2i(5, 7), Vector2i(11, 7), Vector2i(11, 3), Vector2i(15, 3)],
			],
			"obstacles": [
				_obs(3, 3, "crates"), _obs(4, 4, "trees"), _obs(6, 5, "crates"),
				_obs(7, 4, "trees"), _obs(8, 5, "rock"), _obs(9, 6, "crates"),
				_obs(10, 4, "trees"), _obs(12, 5, "rock"), _obs(2, 6, "trees"),
				_obs(13, 1, "rock"), _obs(8, 2, "trees"),
			],
			"waves": [
				[_g("infantry", 8, 0.92)],
				[_g("infantry", 12, 0.72), _g("jeep", 3, 1.05, 0, 3.0)],
				[_g("assault", 9, 0.80), _g("jeep", 5, 0.88, 0, 2.5)],
				[_g("apc", 4, 1.30), _g("infantry", 12, 0.52, 0, 2.0)],
				[_g("jeep", 9, 0.68), _g("light_tank", 3, 1.75, 0, 3.0)],
				[_g("assault", 12, 0.62), _g("light_tank", 5, 1.50, 0, 2.5)],
				[_g("light_tank", 6, 1.45), _g("apc", 5, 1.10, 0, 2.2), _g("assault", 10, 0.50, 0, 4.5)],
			],
		},

		# LEVEL 2: Flussübergang (Deep U-bend + tight AoE choke)
		{
			"id": 2,
			"name": "Sektor-Brücke Beta",
			"briefing": "Enge Transit-Kurven fordern Artillerie-Kanone + Panzerminen. Werte deine Kerntürme früh auf!",
			"theme": "mud",
			"start_gold": 165,
			"hp_scale": 1.05,
			"clear_slots": [Vector2i(2, 2), Vector2i(4, 2), Vector2i(9, 2), Vector2i(12, 3), Vector2i(4, 5), Vector2i(8, 5), Vector2i(4, 7)],
			"paths": [
				[Vector2i(0, 1), Vector2i(13, 1), Vector2i(13, 4), Vector2i(3, 4), Vector2i(3, 8), Vector2i(15, 8)],
			],
			"obstacles": [
				_obs(6, 2, "crates"), _obs(8, 2, "trees"), _obs(11, 2, "sandbags"),
				_obs(11, 3, "crates"), _obs(5, 3, "trees"), _obs(5, 5, "crates"),
				_obs(6, 6, "rock"), _obs(9, 6, "house"), _obs(11, 6, "trees"),
				_obs(1, 5, "trees"), _obs(14, 6, "sandbags"), _obs(7, 7, "crates"),
			],
			"waves": [
				[_g("infantry", 11, 0.72), _g("jeep", 4, 0.9, 0, 3.0)],
				[_g("assault", 10, 0.68), _g("jeep", 6, 0.75, 0, 2.5)],
				[_g("apc", 6, 1.15), _g("infantry", 12, 0.48, 0, 2.5)],
				[_g("light_tank", 6, 1.45), _g("jeep", 8, 0.65, 0, 3.0)],
				[_g("assault", 14, 0.55), _g("apc", 7, 1.0, 0, 2.5)],
				[_g("medium_tank", 4, 1.85), _g("light_tank", 5, 1.35, 0, 3.0)],
				[_g("jeep", 16, 0.45), _g("medium_tank", 5, 1.65, 0, 3.0)],
				[_g("heavy_tank", 2, 2.6), _g("medium_tank", 5, 1.5, 0, 2.5), _g("apc", 8, 0.9, 0, 4.5)],
			],
		},

		# LEVEL 3: Eisenbahnknoten (Double serpentine)
		{
			"id": 3,
			"name": "Orbital-Knoten 03",
			"briefing": "Gepanzerte Verbände durchbrechen MGs mühelos. Setze PaK-Sniper und Kanonen an den Kehren ein!",
			"theme": "industrial",
			"start_gold": 185,
			"hp_scale": 1.18,
			"clear_slots": [Vector2i(2, 6), Vector2i(4, 3), Vector2i(6, 3), Vector2i(8, 7), Vector2i(10, 7), Vector2i(12, 3), Vector2i(13, 3)],
			"paths": [
				[Vector2i(0, 7), Vector2i(3, 7), Vector2i(3, 2), Vector2i(7, 2), Vector2i(7, 8), Vector2i(11, 8), Vector2i(11, 2), Vector2i(15, 2)],
			],
			"obstacles": [
				_obs(5, 4, "crates"), _obs(5, 5, "house"), _obs(5, 6, "sandbags"),
				_obs(9, 4, "rock"), _obs(9, 5, "crates"), _obs(9, 6, "trees"),
				_obs(1, 4, "trees"), _obs(13, 4, "crates"), _obs(13, 5, "house"),
				_obs(6, 1, "trees"), _obs(10, 1, "sandbags"), _obs(2, 8, "rock"),
			],
			"waves": [
				[_g("assault", 10, 0.68), _g("jeep", 5, 0.85, 0, 2.5)],
				[_g("apc", 6, 1.1), _g("infantry", 14, 0.45, 0, 2.0)],
				[_g("light_tank", 7, 1.35), _g("jeep", 8, 0.60, 0, 3.0)],
				[_g("medium_tank", 5, 1.75), _g("assault", 12, 0.55, 0, 2.5)],
				[_g("jeep", 16, 0.42), _g("apc", 8, 0.95, 0, 2.5)],
				[_g("light_tank", 9, 1.15), _g("medium_tank", 5, 1.65, 0, 3.0)],
				[_g("heavy_tank", 3, 2.4), _g("apc", 8, 0.95, 0, 2.0)],
				[_g("heavy_tank", 4, 2.1), _g("medium_tank", 7, 1.45, 0, 2.5), _g("assault", 14, 0.45, 0, 5.0)],
			],
		},

		# LEVEL 4: Nebel-Schlucht (Spiral canyon heavily obstructed)
		{
			"id": 4,
			"name": "Kryo-Schlucht",
			"briefing": "Die besten inneren Deck-Slots sind blockiert. Räume frühzeitig Relais-Wracks & Plasma-Sperren frei!",
			"theme": "winter",
			"start_gold": 200,
			"hp_scale": 1.32,
			"clear_slots": [Vector2i(2, 2), Vector2i(3, 2), Vector2i(6, 2), Vector2i(13, 2), Vector2i(13, 5), Vector2i(6, 7), Vector2i(3, 5)],
			"paths": [
				[Vector2i(0, 1), Vector2i(14, 1), Vector2i(14, 8), Vector2i(2, 8), Vector2i(2, 4), Vector2i(10, 4), Vector2i(10, 6), Vector2i(6, 6)],
			],
			"obstacles": [
				_obs(5, 2, "rock"), _obs(8, 2, "trees"), _obs(11, 2, "crates"),
				_obs(4, 3, "trees"), _obs(7, 3, "house"), _obs(9, 3, "crates"),
				_obs(12, 3, "rock"), _obs(12, 5, "sandbags"), _obs(12, 6, "trees"),
				_obs(4, 5, "crates"), _obs(8, 5, "house"), _obs(5, 7, "rock"),
				_obs(9, 7, "crates"), _obs(11, 7, "trees"),
			],
			"waves": [
				[_g("infantry", 14, 0.58), _g("jeep", 6, 0.75, 0, 2.5)],
				[_g("apc", 7, 1.05), _g("assault", 10, 0.60, 0, 2.5)],
				[_g("light_tank", 8, 1.25), _g("jeep", 10, 0.55, 0, 3.0)],
				[_g("medium_tank", 6, 1.65), _g("assault", 14, 0.50, 0, 2.5)],
				[_g("apc", 10, 0.90), _g("light_tank", 7, 1.20, 0, 3.0)],
				[_g("heavy_tank", 3, 2.4), _g("jeep", 16, 0.42, 0, 2.5)],
				[_g("medium_tank", 9, 1.40), _g("apc", 8, 0.90, 0, 3.0)],
				[_g("heavy_tank", 5, 2.1), _g("assault", 16, 0.45, 0, 2.0)],
				[_g("heavy_tank", 6, 1.9), _g("medium_tank", 8, 1.35, 0, 2.5), _g("jeep", 14, 0.42, 0, 5.0)],
			],
		},

		# LEVEL 5: Stahlbrücke (Central fortified loop)
		{
			"id": 5,
			"name": "Titan-Viadukt",
			"briefing": "Schwere Panzer stürmen die zentrale Titan-Passage. Kryo-Slow + PaK & Chrono-Teleport sichern das Deck!",
			"theme": "concrete",
			"start_gold": 220,
			"hp_scale": 1.46,
			"clear_slots": [Vector2i(2, 4), Vector2i(3, 4), Vector2i(5, 3), Vector2i(7, 2), Vector2i(9, 3), Vector2i(11, 3), Vector2i(11, 5)],
			"paths": [
				[Vector2i(0, 5), Vector2i(4, 5), Vector2i(4, 1), Vector2i(10, 1), Vector2i(10, 8), Vector2i(6, 8), Vector2i(6, 4), Vector2i(15, 4)],
			],
			"obstacles": [
				_obs(2, 3, "trees"), _obs(2, 6, "crates"), _obs(5, 2, "crates"),
				_obs(8, 2, "sandbags"), _obs(8, 3, "house"), _obs(8, 5, "crates"),
				_obs(8, 6, "rock"), _obs(7, 6, "trees"), _obs(12, 2, "house"),
				_obs(12, 5, "sandbags"), _obs(12, 6, "crates"), _obs(13, 2, "trees"),
				_obs(3, 8, "rock"),
			],
			"waves": [
				[_g("assault", 12, 0.65), _g("jeep", 6, 0.75, 0, 2.5)],
				[_g("apc", 8, 1.0), _g("infantry", 14, 0.45, 0, 2.0)],
				[_g("light_tank", 8, 1.25), _g("jeep", 10, 0.55, 0, 2.5)],
				[_g("medium_tank", 7, 1.55), _g("assault", 12, 0.55, 0, 2.5)],
				[_g("apc", 10, 0.90), _g("light_tank", 8, 1.15, 0, 2.5)],
				[_g("heavy_tank", 4, 2.2), _g("infantry", 16, 0.40, 0, 2.0)],
				[_g("jeep", 18, 0.38), _g("medium_tank", 8, 1.40, 0, 2.5)],
				[_g("heavy_tank", 6, 1.95), _g("apc", 10, 0.85, 0, 2.0)],
				[_g("heavy_tank", 7, 1.80), _g("medium_tank", 8, 1.35, 0, 2.5), _g("assault", 16, 0.42, 0, 4.5)],
			],
		},

		# LEVEL 6: Zangenangriff (2 Paths converging on eastern bunker)
		{
			"id": 6,
			"name": "Zangen-Sektor 06",
			"briefing": "Erster Zweifronten-Vorstoß! Vernetze den Ost-Knoten mit einem Taktik-Radar für maximale Feuerkraft.",
			"theme": "mud",
			"start_gold": 260,
			"hp_scale": 1.42,
			"clear_slots": [Vector2i(3, 2), Vector2i(3, 7), Vector2i(5, 2), Vector2i(5, 7), Vector2i(10, 4), Vector2i(10, 5), Vector2i(12, 4), Vector2i(12, 6)],
			"paths": [
				[Vector2i(0, 1), Vector2i(6, 1), Vector2i(6, 3), Vector2i(11, 3), Vector2i(11, 5), Vector2i(15, 5)],
				[Vector2i(0, 8), Vector2i(6, 8), Vector2i(6, 6), Vector2i(11, 6), Vector2i(11, 5), Vector2i(15, 5)],
			],
			"obstacles": [
				_obs(3, 3, "trees"), _obs(3, 6, "trees"), _obs(4, 4, "crates"),
				_obs(4, 5, "crates"), _obs(8, 4, "house"), _obs(8, 5, "sandbags"),
				_obs(9, 4, "crates"), _obs(9, 5, "rock"), _obs(12, 3, "trees"),
				_obs(12, 7, "rock"), _obs(13, 3, "crates"), _obs(13, 7, "crates"),
				_obs(9, 1, "trees"), _obs(9, 8, "trees"),
			],
			"waves": [
				[_g("infantry", 8, 0.75, 0), _g("infantry", 8, 0.75, 1, 1.2)],
				[_g("jeep", 6, 0.80, 0), _g("assault", 7, 0.80, 1, 1.0)],
				[_g("apc", 4, 1.25, 0), _g("apc", 4, 1.25, 1, 1.5)],
				[_g("light_tank", 4, 1.45, 0), _g("jeep", 8, 0.65, 1, 1.0)],
				[_g("assault", 11, 0.58, 0), _g("light_tank", 5, 1.35, 1, 1.5)],
				[_g("medium_tank", 4, 1.85, 0), _g("medium_tank", 4, 1.85, 1, 1.2)],
				[_g("jeep", 10, 0.55, 0), _g("apc", 6, 1.00, 1, 1.0), _g("infantry", 12, 0.45, 0, 4.0)],
				[_g("heavy_tank", 2, 2.7, 0), _g("medium_tank", 5, 1.55, 1, 1.0)],
				[_g("heavy_tank", 3, 2.3, 1), _g("light_tank", 6, 1.25, 0, 0.5), _g("assault", 12, 0.50, 1, 3.5)],
				[_g("heavy_tank", 4, 2.1, 0), _g("heavy_tank", 4, 2.1, 1, 1.2), _g("apc", 6, 0.95, 0, 3.0)],
			],
		},

		# LEVEL 7: Ruinenstadt (Dense urban ruins + winding streets)
		{
			"id": 7,
			"name": "Relais-Trümmerzone",
			"briefing": "Zerstörte Relais-Bunker und Kristallfelder versperren das Deck. Nutze Luftschläge zum Freisprengen!",
			"theme": "ruins",
			"start_gold": 270,
			"hp_scale": 1.68,
			"clear_slots": [Vector2i(2, 3), Vector2i(3, 3), Vector2i(5, 3), Vector2i(7, 7), Vector2i(9, 2), Vector2i(12, 2), Vector2i(12, 6)],
			"paths": [
				[Vector2i(0, 2), Vector2i(4, 2), Vector2i(4, 8), Vector2i(8, 8), Vector2i(8, 1), Vector2i(13, 1), Vector2i(13, 7), Vector2i(15, 7)],
			],
			"obstacles": [
				_obs(2, 4, "house"), _obs(2, 5, "crates"), _obs(2, 6, "house"),
				_obs(6, 2, "house"), _obs(6, 3, "crates"), _obs(6, 5, "house"),
				_obs(6, 6, "sandbags"), _obs(10, 3, "house"), _obs(10, 4, "crates"),
				_obs(10, 5, "house"), _obs(10, 6, "rock"), _obs(10, 8, "crates"),
				_obs(11, 3, "sandbags"), _obs(11, 5, "crates"), _obs(5, 4, "rock"),
				_obs(14, 4, "house"),
			],
			"waves": [
				[_g("assault", 12, 0.65), _g("jeep", 6, 0.70, 0, 2.5)],
				[_g("jeep", 10, 0.62), _g("apc", 5, 1.10, 0, 2.5)],
				[_g("light_tank", 8, 1.25), _g("infantry", 14, 0.45, 0, 2.5)],
				[_g("medium_tank", 7, 1.60), _g("assault", 12, 0.55, 0, 2.5)],
				[_g("apc", 10, 0.92), _g("jeep", 12, 0.50, 0, 2.5)],
				[_g("heavy_tank", 5, 2.2), _g("light_tank", 7, 1.20, 0, 3.0)],
				[_g("medium_tank", 9, 1.40), _g("assault", 16, 0.45, 0, 2.5)],
				[_g("heavy_tank", 6, 2.0), _g("apc", 9, 0.90, 0, 2.5)],
				[_g("jeep", 18, 0.40), _g("heavy_tank", 5, 2.0, 0, 3.0)],
				[_g("heavy_tank", 7, 1.85), _g("medium_tank", 8, 1.35, 0, 2.5), _g("assault", 16, 0.42, 0, 4.5)],
			],
		},

		# LEVEL 8: Doppel-Durchbruch (Twin crossing lanes)
		{
			"id": 8,
			"name": "Vektor-Durchbruch",
			"briefing": "Zwei feindliche Konvois kreuzen sich im Zentrum. Räume die Mittel-Plattform für volle Sektorkontrolle!",
			"theme": "concrete",
			"start_gold": 295,
			"hp_scale": 1.62,
			"clear_slots": [Vector2i(3, 3), Vector2i(3, 6), Vector2i(6, 3), Vector2i(6, 6), Vector2i(9, 3), Vector2i(9, 6), Vector2i(11, 3), Vector2i(11, 6)],
			"paths": [
				[Vector2i(0, 2), Vector2i(5, 2), Vector2i(5, 7), Vector2i(10, 7), Vector2i(10, 2), Vector2i(15, 2)],
				[Vector2i(0, 7), Vector2i(5, 7), Vector2i(5, 2), Vector2i(10, 2), Vector2i(10, 7), Vector2i(15, 7)],
			],
			"obstacles": [
				_obs(7, 4, "house"), _obs(8, 4, "crates"), _obs(7, 5, "crates"),
				_obs(8, 5, "sandbags"), _obs(2, 4, "trees"), _obs(2, 5, "rock"),
				_obs(12, 4, "rock"), _obs(12, 5, "crates"), _obs(3, 1, "trees"),
				_obs(12, 1, "trees"), _obs(3, 8, "trees"), _obs(12, 8, "trees"),
				_obs(7, 1, "sandbags"), _obs(8, 8, "sandbags"),
			],
			"waves": [
				[_g("infantry", 9, 0.68, 0), _g("assault", 7, 0.78, 1, 1.2)],
				[_g("jeep", 7, 0.72, 0), _g("jeep", 7, 0.72, 1, 0.8)],
				[_g("apc", 5, 1.18, 0), _g("light_tank", 4, 1.50, 1, 1.2)],
				[_g("light_tank", 5, 1.38, 0), _g("apc", 6, 1.05, 1, 1.0)],
				[_g("medium_tank", 4, 1.75, 0), _g("medium_tank", 4, 1.75, 1, 1.2)],
				[_g("assault", 14, 0.48, 0), _g("jeep", 12, 0.52, 1, 1.0)],
				[_g("heavy_tank", 3, 2.4, 0), _g("light_tank", 6, 1.20, 1, 1.0)],
				[_g("medium_tank", 6, 1.48, 0), _g("heavy_tank", 3, 2.4, 1, 1.0)],
				[_g("apc", 8, 0.90, 0), _g("heavy_tank", 4, 2.1, 1, 1.5), _g("jeep", 10, 0.48, 0, 4.0)],
				[_g("heavy_tank", 5, 1.95, 0), _g("heavy_tank", 5, 1.95, 1, 1.0), _g("medium_tank", 5, 1.35, 0, 3.5)],
			],
		},

		# LEVEL 9: Panzerkeil (Fast armored thrust + first Boss Goliath!)
		{
			"id": 9,
			"name": "Panzerkeil Kryo-9",
			"briefing": "Lange Schusskorridore begünstigen PaK-Geschütze. Am Ende rückt der erste Superpanzer Goliath an!",
			"theme": "winter",
			"start_gold": 310,
			"hp_scale": 1.88,
			"clear_slots": [Vector2i(2, 2), Vector2i(5, 2), Vector2i(8, 2), Vector2i(11, 4), Vector2i(4, 5), Vector2i(4, 7), Vector2i(8, 8)],
			"paths": [
				[Vector2i(0, 3), Vector2i(12, 3), Vector2i(12, 6), Vector2i(3, 6), Vector2i(3, 9), Vector2i(15, 9)],
			],
			"obstacles": [
				_obs(4, 1, "trees"), _obs(7, 1, "rock"), _obs(10, 1, "crates"),
				_obs(5, 4, "crates"), _obs(7, 4, "house"), _obs(9, 4, "sandbags"),
				_obs(6, 5, "rock"), _obs(8, 5, "crates"), _obs(10, 5, "trees"),
				_obs(6, 7, "sandbags"), _obs(9, 7, "house"), _obs(12, 7, "crates"),
				_obs(14, 5, "trees"), _obs(1, 7, "rock"),
			],
			"waves": [
				[_g("jeep", 9, 0.62), _g("apc", 4, 1.15, 0, 2.5)],
				[_g("light_tank", 8, 1.25)],
				[_g("medium_tank", 6, 1.60), _g("jeep", 8, 0.58, 0, 3.0)],
				[_g("apc", 10, 0.92), _g("assault", 14, 0.48, 0, 2.5)],
				[_g("heavy_tank", 4, 2.2), _g("light_tank", 7, 1.15, 0, 3.0)],
				[_g("medium_tank", 9, 1.38), _g("jeep", 12, 0.45, 0, 3.0)],
				[_g("heavy_tank", 6, 1.95), _g("apc", 9, 0.88, 0, 2.5)],
				[_g("light_tank", 11, 0.98), _g("medium_tank", 7, 1.35, 0, 3.5)],
				[_g("heavy_tank", 7, 1.85), _g("assault", 16, 0.42, 0, 2.0)],
				[_g("heavy_tank", 8, 1.75), _g("medium_tank", 7, 1.32, 0, 3.0)],
				[_g("boss_tank", 1, 1.0), _g("medium_tank", 6, 1.45, 0, 2.0), _g("apc", 8, 0.88, 0, 4.0)],
			],
		},

		# LEVEL 10: Kessel-Verteidigung (2 opposite flanks into central bunker)
		{
			"id": 10,
			"name": "Kessel-Perimeter",
			"briefing": "Eingekesselt! Schütze den zentralen Kommandokern gegen Zangenangriffe aus West und Ost.",
			"theme": "ruins",
			"start_gold": 340,
			"hp_scale": 1.82,
			"clear_slots": [Vector2i(2, 2), Vector2i(4, 2), Vector2i(4, 7), Vector2i(7, 4), Vector2i(7, 6), Vector2i(8, 4), Vector2i(11, 2), Vector2i(11, 6)],
			"paths": [
				[Vector2i(0, 1), Vector2i(3, 1), Vector2i(3, 8), Vector2i(6, 8), Vector2i(6, 5), Vector2i(8, 5)],
				[Vector2i(15, 8), Vector2i(12, 8), Vector2i(12, 1), Vector2i(9, 1), Vector2i(9, 5), Vector2i(8, 5)],
			],
			"obstacles": [
				_obs(5, 3, "crates"), _obs(5, 4, "house"), _obs(7, 3, "sandbags"),
				_obs(7, 7, "crates"), _obs(10, 3, "crates"), _obs(10, 6, "house"),
				_obs(8, 3, "rock"), _obs(8, 7, "sandbags"), _obs(1, 5, "trees"),
				_obs(14, 4, "trees"), _obs(5, 6, "rock"), _obs(10, 4, "rock"),
				_obs(7, 2, "trees"), _obs(11, 7, "crates"),
			],
			"waves": [
				[_g("assault", 8, 0.72, 0), _g("assault", 8, 0.72, 1, 1.0)],
				[_g("jeep", 8, 0.68, 0), _g("apc", 4, 1.20, 1, 1.0)],
				[_g("light_tank", 5, 1.38, 0), _g("light_tank", 5, 1.38, 1, 1.2)],
				[_g("medium_tank", 4, 1.72, 0), _g("jeep", 10, 0.55, 1, 1.0)],
				[_g("apc", 7, 1.00, 0), _g("medium_tank", 5, 1.60, 1, 1.0)],
				[_g("heavy_tank", 3, 2.4, 0), _g("heavy_tank", 3, 2.4, 1, 1.2)],
				[_g("assault", 14, 0.45, 0), _g("light_tank", 7, 1.15, 1, 1.0)],
				[_g("medium_tank", 6, 1.45, 0), _g("heavy_tank", 4, 2.2, 1, 1.0)],
				[_g("heavy_tank", 4, 2.1, 0), _g("apc", 8, 0.90, 1, 0.8), _g("jeep", 10, 0.50, 0, 3.0)],
				[_g("heavy_tank", 5, 2.0, 0), _g("heavy_tank", 5, 2.0, 1, 1.0)],
				[_g("boss_tank", 1, 1.0, 0), _g("heavy_tank", 4, 2.0, 1, 1.5), _g("medium_tank", 6, 1.4, 0, 4.0)],
			],
		},

		# LEVEL 11: Todeskreuzung (X-crossing twin routes from North & South)
		{
			"id": 11,
			"name": "Plasma-Kreuzung",
			"briefing": "Beide Transit-Routen kreuzen sich im Kernsektor. Halte das Zentrum mit Taktik-Radar & Artillerie!",
			"theme": "mud",
			"start_gold": 360,
			"hp_scale": 2.02,
			"clear_slots": [Vector2i(3, 3), Vector2i(3, 5), Vector2i(7, 3), Vector2i(7, 5), Vector2i(9, 3), Vector2i(9, 5), Vector2i(12, 3), Vector2i(12, 5)],
			"paths": [
				[Vector2i(2, 0), Vector2i(2, 4), Vector2i(13, 4), Vector2i(13, 8), Vector2i(15, 8)],
				[Vector2i(2, 9), Vector2i(2, 6), Vector2i(8, 6), Vector2i(8, 2), Vector2i(13, 2), Vector2i(13, 8), Vector2i(15, 8)],
			],
			"obstacles": [
				_obs(5, 2, "house"), _obs(5, 3, "crates"), _obs(5, 5, "sandbags"),
				_obs(6, 5, "crates"), _obs(10, 3, "crates"), _obs(10, 5, "house"),
				_obs(10, 6, "rock"), _obs(11, 6, "crates"), _obs(4, 7, "trees"),
				_obs(6, 8, "rock"), _obs(11, 1, "trees"), _obs(14, 5, "sandbags"),
				_obs(0, 4, "trees"), _obs(9, 8, "trees"),
			],
			"waves": [
				[_g("assault", 10, 0.65, 0), _g("jeep", 7, 0.70, 1, 1.0)],
				[_g("apc", 5, 1.12, 0), _g("apc", 5, 1.12, 1, 1.0)],
				[_g("light_tank", 6, 1.30, 0), _g("assault", 12, 0.52, 1, 1.0)],
				[_g("medium_tank", 5, 1.60, 0), _g("light_tank", 6, 1.25, 1, 1.0)],
				[_g("jeep", 14, 0.45, 0), _g("medium_tank", 6, 1.50, 1, 1.5)],
				[_g("heavy_tank", 4, 2.2, 0), _g("apc", 8, 0.95, 1, 1.0)],
				[_g("medium_tank", 7, 1.40, 0), _g("heavy_tank", 4, 2.2, 1, 1.0)],
				[_g("heavy_tank", 5, 2.0, 0), _g("heavy_tank", 5, 2.0, 1, 1.5)],
				[_g("jeep", 16, 0.40, 0), _g("apc", 10, 0.85, 1, 1.0)],
				[_g("heavy_tank", 6, 1.85, 0), _g("medium_tank", 8, 1.30, 1, 1.0)],
				[_g("boss_tank", 1, 1.0, 0), _g("heavy_tank", 5, 1.90, 1, 1.0)],
				[_g("boss_tank", 1, 1.0, 1), _g("heavy_tank", 6, 1.80, 0, 1.0), _g("medium_tank", 6, 1.30, 1, 4.0)],
			],
		},

		# LEVEL 12: Industrie-Sektor (Dual winding factory lanes)
		{
			"id": 12,
			"name": "Reaktor-Sektor 12",
			"briefing": "Reaktor-Trümmer und Energiezellen prägen das Deck. Räume Schlüsselpositionen für +Credits frei!",
			"theme": "industrial",
			"start_gold": 385,
			"hp_scale": 2.20,
			"clear_slots": [Vector2i(3, 2), Vector2i(6, 2), Vector2i(6, 3), Vector2i(3, 6), Vector2i(10, 6), Vector2i(10, 8), Vector2i(12, 3), Vector2i(13, 4)],
			"paths": [
				[Vector2i(0, 1), Vector2i(7, 1), Vector2i(7, 4), Vector2i(2, 4), Vector2i(2, 7), Vector2i(11, 7), Vector2i(11, 5), Vector2i(15, 5)],
				[Vector2i(0, 9), Vector2i(11, 9), Vector2i(11, 2), Vector2i(14, 2), Vector2i(14, 5), Vector2i(15, 5)],
			],
			"obstacles": [
				_obs(4, 2, "crates"), _obs(5, 2, "house"), _obs(4, 5, "crates"),
				_obs(6, 5, "sandbags"), _obs(8, 5, "house"), _obs(9, 4, "crates"),
				_obs(9, 5, "rock"), _obs(9, 2, "crates"), _obs(12, 4, "sandbags"),
				_obs(12, 6, "crates"), _obs(12, 7, "house"), _obs(5, 8, "rock"),
				_obs(8, 8, "crates"), _obs(13, 7, "trees"),
			],
			"waves": [
				[_g("assault", 11, 0.62, 0), _g("jeep", 8, 0.68, 1, 1.0)],
				[_g("apc", 6, 1.08, 0), _g("light_tank", 5, 1.35, 1, 1.0)],
				[_g("light_tank", 7, 1.20, 0), _g("apc", 7, 1.00, 1, 1.0)],
				[_g("medium_tank", 6, 1.55, 0), _g("medium_tank", 6, 1.55, 1, 1.0)],
				[_g("heavy_tank", 4, 2.2, 0), _g("jeep", 14, 0.45, 1, 1.0)],
				[_g("assault", 16, 0.45, 0), _g("heavy_tank", 5, 2.0, 1, 1.0)],
				[_g("medium_tank", 8, 1.35, 0), _g("heavy_tank", 5, 2.0, 1, 1.2)],
				[_g("heavy_tank", 6, 1.85, 0), _g("apc", 10, 0.85, 1, 1.0)],
				[_g("boss_tank", 1, 1.0, 0), _g("medium_tank", 8, 1.30, 1, 1.5)],
				[_g("heavy_tank", 7, 1.75, 0), _g("heavy_tank", 6, 1.85, 1, 1.0)],
				[_g("jeep", 18, 0.38, 0), _g("boss_tank", 1, 1.0, 1, 2.0), _g("apc", 8, 0.90, 0, 3.0)],
				[_g("boss_tank", 1, 1.0, 0), _g("boss_tank", 1, 1.0, 1, 3.5), _g("heavy_tank", 6, 1.70, 0, 2.0)],
			],
		},

		# LEVEL 13: Drei-Fronten-Sturm (3 entry points -> eastern bunker, fair Wave 1 ramp!)
		{
			"id": 13,
			"name": "Tri-Fronten-Sturm",
			"briefing": "Großangriff aus Nord, West und Süd! Bündle deine Feuerkraft rund um den östlichen Verteidigungstrichter.",
			"theme": "winter",
			"start_gold": 430,
			"hp_scale": 2.15,
			"clear_slots": [Vector2i(4, 4), Vector2i(4, 6), Vector2i(6, 3), Vector2i(6, 7), Vector2i(10, 3), Vector2i(10, 4), Vector2i(10, 6), Vector2i(10, 7), Vector2i(12, 4)],
			"paths": [
				[Vector2i(5, 0), Vector2i(5, 2), Vector2i(11, 2), Vector2i(11, 5), Vector2i(15, 5)],
				[Vector2i(0, 5), Vector2i(15, 5)],
				[Vector2i(5, 9), Vector2i(5, 8), Vector2i(11, 8), Vector2i(11, 5), Vector2i(15, 5)],
			],
			"obstacles": [
				_obs(3, 3, "trees"), _obs(3, 7, "trees"), _obs(7, 3, "crates"),
				_obs(7, 4, "sandbags"), _obs(7, 6, "sandbags"), _obs(7, 7, "crates"),
				_obs(9, 3, "house"), _obs(9, 4, "crates"), _obs(9, 6, "crates"),
				_obs(9, 7, "house"), _obs(12, 3, "rock"), _obs(12, 7, "rock"),
				_obs(13, 4, "crates"), _obs(13, 6, "crates"),
			],
			"waves": [
				[_g("infantry", 8, 0.72, 0), _g("infantry", 8, 0.72, 2, 1.2)],
				[_g("jeep", 6, 0.75, 0), _g("assault", 8, 0.70, 1, 1.0), _g("jeep", 6, 0.75, 2, 1.8)],
				[_g("apc", 4, 1.20, 0), _g("light_tank", 4, 1.45, 1, 1.0), _g("apc", 4, 1.20, 2, 1.5)],
				[_g("light_tank", 5, 1.35, 0), _g("assault", 12, 0.55, 1, 0.8), _g("light_tank", 5, 1.35, 2, 1.2)],
				[_g("medium_tank", 4, 1.65, 0), _g("heavy_tank", 2, 2.5, 1, 1.2), _g("medium_tank", 4, 1.65, 2, 1.4)],
				[_g("apc", 8, 0.95, 0), _g("medium_tank", 6, 1.45, 1, 0.8), _g("apc", 8, 0.95, 2, 1.2)],
				[_g("heavy_tank", 3, 2.2, 0), _g("jeep", 14, 0.45, 1, 0.5), _g("heavy_tank", 3, 2.2, 2, 1.4)],
				[_g("medium_tank", 6, 1.40, 0), _g("heavy_tank", 4, 2.0, 1, 0.8), _g("medium_tank", 6, 1.40, 2, 1.0)],
				[_g("heavy_tank", 4, 2.0, 0), _g("heavy_tank", 4, 2.0, 1, 1.0), _g("heavy_tank", 4, 2.0, 2, 1.6)],
				[_g("boss_tank", 1, 1.0, 1), _g("apc", 8, 0.90, 0, 1.2), _g("apc", 8, 0.90, 2, 1.2)],
				[_g("heavy_tank", 5, 1.85, 0), _g("boss_tank", 1, 1.0, 1, 1.5), _g("medium_tank", 7, 1.30, 2, 1.0)],
				[_g("boss_tank", 1, 1.0, 0), _g("heavy_tank", 5, 1.80, 1, 1.0), _g("boss_tank", 1, 1.0, 2, 2.5)],
				[_g("boss_tank", 2, 4.8, 1), _g("heavy_tank", 5, 1.75, 0, 1.2), _g("heavy_tank", 5, 1.75, 2, 1.2)],
			],
		},

		# LEVEL 14: Eiserne Zitadelle (3 paths into central fortress bunker, fair Wave 1!)
		{
			"id": 14,
			"name": "Orbital-Zitadelle",
			"briefing": "Der Kommandokern im Zentrum steht unter Dauerbeschuss. Chrono-Teleport & Luftschlag entscheiden!",
			"theme": "concrete",
			"start_gold": 465,
			"hp_scale": 2.40,
			"clear_slots": [Vector2i(3, 2), Vector2i(3, 7), Vector2i(5, 3), Vector2i(5, 5), Vector2i(7, 3), Vector2i(8, 3), Vector2i(7, 7), Vector2i(11, 3), Vector2i(11, 6)],
			"paths": [
				[Vector2i(0, 1), Vector2i(4, 1), Vector2i(4, 4), Vector2i(8, 4)],
				[Vector2i(0, 8), Vector2i(4, 8), Vector2i(4, 6), Vector2i(8, 6), Vector2i(8, 4)],
				[Vector2i(15, 2), Vector2i(12, 2), Vector2i(12, 7), Vector2i(10, 7), Vector2i(10, 4), Vector2i(8, 4)],
			],
			"obstacles": [
				_obs(6, 2, "house"), _obs(6, 3, "crates"), _obs(6, 5, "sandbags"),
				_obs(7, 5, "crates"), _obs(9, 2, "rock"), _obs(9, 3, "crates"),
				_obs(9, 5, "house"), _obs(9, 6, "sandbags"), _obs(11, 4, "crates"),
				_obs(11, 5, "rock"), _obs(2, 3, "trees"), _obs(2, 6, "trees"),
				_obs(14, 5, "house"), _obs(7, 8, "crates"), _obs(11, 1, "trees"),
			],
			"waves": [
				[_g("assault", 7, 0.78, 0), _g("assault", 7, 0.78, 1, 1.4)],
				[_g("apc", 4, 1.20, 0), _g("jeep", 7, 0.72, 1, 1.0), _g("apc", 4, 1.20, 2, 1.6)],
				[_g("light_tank", 5, 1.35, 0), _g("apc", 6, 1.05, 1, 1.0), _g("light_tank", 5, 1.35, 2, 1.2)],
				[_g("medium_tank", 4, 1.65, 0), _g("medium_tank", 4, 1.65, 1, 1.0), _g("apc", 7, 0.95, 2, 1.2)],
				[_g("heavy_tank", 3, 2.2, 0), _g("heavy_tank", 3, 2.2, 1, 1.2), _g("jeep", 12, 0.50, 2, 0.8)],
				[_g("assault", 14, 0.45, 0), _g("heavy_tank", 4, 2.0, 1, 1.0), _g("heavy_tank", 4, 2.0, 2, 1.2)],
				[_g("medium_tank", 7, 1.38, 0), _g("medium_tank", 7, 1.38, 1, 1.0), _g("heavy_tank", 4, 1.95, 2, 1.2)],
				[_g("heavy_tank", 5, 1.85, 0), _g("apc", 9, 0.85, 1, 0.8), _g("heavy_tank", 5, 1.85, 2, 1.2)],
				[_g("boss_tank", 1, 1.0, 0), _g("heavy_tank", 4, 1.90, 1, 1.2), _g("medium_tank", 6, 1.35, 2, 1.0)],
				[_g("heavy_tank", 5, 1.80, 0), _g("boss_tank", 1, 1.0, 1, 1.5), _g("heavy_tank", 5, 1.80, 2, 1.0)],
				[_g("jeep", 14, 0.40, 0), _g("jeep", 14, 0.40, 1, 0.8), _g("boss_tank", 1, 1.0, 2, 1.8)],
				[_g("boss_tank", 1, 1.0, 0), _g("heavy_tank", 6, 1.70, 1, 1.0), _g("boss_tank", 1, 1.0, 2, 2.2)],
				[_g("heavy_tank", 7, 1.65, 0), _g("boss_tank", 2, 4.8, 1, 1.2), _g("heavy_tank", 7, 1.65, 2, 1.2)],
				[_g("boss_tank", 1, 1.0, 0), _g("boss_tank", 1, 1.0, 1, 2.8), _g("boss_tank", 1, 1.0, 2, 5.5), _g("medium_tank", 8, 1.2, 0, 2.0)],
			],
		},

		# LEVEL 15: Operation Endspiel (Final 3-lane fortress assault, 15 waves!)
		{
			"id": 15,
			"name": "Operation Omega",
			"briefing": "Finale Entscheidungsschlacht! Alle feindlichen Divisionen stürmen deinen Orbital-Kommandokern.",
			"theme": "ruins",
			"start_gold": 510,
			"hp_scale": 2.75,
			"clear_slots": [Vector2i(3, 4), Vector2i(3, 6), Vector2i(5, 4), Vector2i(5, 6), Vector2i(2, 2), Vector2i(9, 3), Vector2i(11, 3), Vector2i(13, 4), Vector2i(12, 4)],
			"paths": [
				[Vector2i(0, 1), Vector2i(6, 1), Vector2i(6, 4), Vector2i(11, 4), Vector2i(11, 5), Vector2i(15, 5)],
				[Vector2i(0, 5), Vector2i(4, 5), Vector2i(4, 3), Vector2i(8, 3), Vector2i(8, 7), Vector2i(12, 7), Vector2i(12, 5), Vector2i(15, 5)],
				[Vector2i(0, 8), Vector2i(6, 8), Vector2i(6, 6), Vector2i(11, 6), Vector2i(11, 5), Vector2i(15, 5)],
			],
			"obstacles": [
				_obs(2, 3, "crates"), _obs(2, 6, "crates"), _obs(5, 2, "sandbags"),
				_obs(5, 7, "sandbags"), _obs(7, 2, "house"), _obs(7, 5, "crates"),
				_obs(9, 2, "crates"), _obs(9, 5, "house"), _obs(10, 2, "rock"),
				_obs(10, 5, "crates"), _obs(10, 8, "house"), _obs(13, 3, "sandbags"),
				_obs(13, 7, "sandbags"), _obs(14, 3, "crates"), _obs(14, 7, "crates"),
			],
			"waves": [
				[_g("assault", 9, 0.68, 0), _g("assault", 9, 0.68, 2, 1.2)],
				[_g("apc", 5, 1.12, 0), _g("jeep", 8, 0.65, 1, 0.8), _g("apc", 5, 1.12, 2, 1.4)],
				[_g("light_tank", 6, 1.28, 0), _g("medium_tank", 4, 1.60, 1, 1.0), _g("light_tank", 6, 1.28, 2, 1.2)],
				[_g("medium_tank", 5, 1.50, 0), _g("apc", 8, 0.92, 1, 0.8), _g("medium_tank", 5, 1.50, 2, 1.2)],
				[_g("heavy_tank", 4, 2.0, 0), _g("heavy_tank", 4, 2.0, 1, 1.2), _g("jeep", 14, 0.45, 2, 0.8)],
				[_g("medium_tank", 7, 1.35, 0), _g("heavy_tank", 5, 1.90, 1, 0.8), _g("heavy_tank", 4, 2.0, 2, 1.2)],
				[_g("heavy_tank", 5, 1.85, 0), _g("assault", 16, 0.42, 1, 0.6), _g("heavy_tank", 5, 1.85, 2, 1.2)],
				[_g("boss_tank", 1, 1.0, 1), _g("medium_tank", 7, 1.35, 0, 1.0), _g("medium_tank", 7, 1.35, 2, 1.0)],
				[_g("heavy_tank", 6, 1.75, 0), _g("heavy_tank", 6, 1.75, 1, 1.0), _g("apc", 10, 0.80, 2, 1.2)],
				[_g("boss_tank", 1, 1.0, 0), _g("heavy_tank", 6, 1.70, 1, 1.0), _g("boss_tank", 1, 1.0, 2, 2.2)],
				[_g("jeep", 18, 0.38, 0), _g("boss_tank", 2, 4.8, 1, 1.5), _g("jeep", 18, 0.38, 2, 0.6)],
				[_g("heavy_tank", 7, 1.60, 0), _g("heavy_tank", 7, 1.60, 1, 1.0), _g("heavy_tank", 7, 1.60, 2, 1.2)],
				[_g("boss_tank", 1, 1.0, 0), _g("boss_tank", 1, 1.0, 1, 2.2), _g("heavy_tank", 7, 1.60, 2, 1.2)],
				[_g("boss_tank", 2, 4.5, 0), _g("heavy_tank", 7, 1.55, 1, 1.0), _g("boss_tank", 2, 4.5, 2, 2.2)],
				[_g("boss_tank", 2, 4.5, 0), _g("boss_tank", 2, 4.5, 1, 1.8), _g("boss_tank", 2, 4.5, 2, 3.6), _g("heavy_tank", 6, 1.55, 1, 2.5)],
			],
		},
	]


func _populate_dense_terrain() -> void:
	for lvl_val in levels:
		var lvl: Dictionary = lvl_val
		var road_set: Dictionary = get_road_tile_set(lvl)
		var clear_set: Dictionary = {}
		for slot_val in lvl.get("clear_slots", []):
			var slot: Vector2i = slot_val
			clear_set[slot] = true

		var obstacles_arr: Array = lvl["obstacles"]
		var occupied: Dictionary = {}
		for obs_val in obstacles_arr:
			var obs: Dictionary = obs_val
			var pos: Vector2i = obs["pos"]
			occupied[pos] = true

		var lvl_id: int = int(lvl["id"])
		var theme: String = str(lvl.get("theme", "mud"))
		var rock_bias: float = 0.34 if (theme == "mud" or theme == "winter") else 0.54

		var rng := RandomNumberGenerator.new()
		rng.seed = lvl_id * 7919 + 1337

		for y in range(GameData.GRID_ROWS):
			for x in range(GameData.GRID_COLS):
				var tile := Vector2i(x, y)
				if road_set.has(tile) or clear_set.has(tile) or occupied.has(tile):
					continue

				# Check if tile is directly adjacent to a road (prime build spot!)
				var near_road: bool = (
					road_set.has(tile + Vector2i(1, 0))
					or road_set.has(tile + Vector2i(-1, 0))
					or road_set.has(tile + Vector2i(0, 1))
					or road_set.has(tile + Vector2i(0, -1))
				)

				# Organic clustering wave so woods & boulders form natural Tactical-War formations
				var cluster := sin(float(x) * 0.72 + float(lvl_id) * 1.1) * cos(float(y) * 0.85 - float(lvl_id) * 0.6)
				var fill_prob := 0.92 if near_road else 0.82
				if rng.randf() > fill_prob:
					continue

				var rock_threshold := rock_bias + cluster * 0.24
				var obs_type: String = "rock" if rng.randf() < rock_threshold else "trees"
				obstacles_arr.append(_obs(x, y, obs_type))
				occupied[tile] = true
