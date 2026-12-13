# Tactical Defense (Godot 4.8 Klon)

Ein lokales 2D-Top-Down-Militär-Tower-Defense für **Godot 4.8 (GDScript)**, inspiriert von *Tactical War: Tower Defense* (`com.magenta.TacticDefense`).

## Starten mit Godot

1. **Godot 4.8** (Standard-GDScript-Version, kein .NET nötig) von [godotengine.org](https://godotengine.org/download) laden oder per Homebrew installieren:
   ```bash
   brew install --cask godot
   ```
2. Godot öffnen → **Importieren** → `project.godot` in diesem Ordner auswählen → **Ausführen (F5)**.
   Alternativ direkt im Terminal:
   ```bash
   /Applications/Godot.app/Contents/MacOS/Godot --path "/Users/thomaskritzinger/Projects/Tactical Defense"
   ```

## Features

- **15 handgebaute Kampagnen-Level** inkl. Zweifronten-, Kreuzungs-, Kessel- und Dreifronten-Karten.
- **Zerstörbare Hindernisse:** Klicke auf Bäume, Munitionskisten, Sandsäcke, Felsen oder Ruinen, um sie mit dem Fadenkreuz als Ziel zu markieren. Türme in Reichweite räumen das Feld frei und geben Bonus-Budget.
- **4 klassische Verteidigungstürme (je 4 Stufen):** MG-Stellung, Artillerie-Kanone (Flächenschaden), Panzerabwehr/Sniper (hohe Reichweite & Panzerbruch), Stör-Radar (Verlangsamung). 70-%-Verkaufserstattung & Zielpriorität (Erster / Stärkster / Nächster).
- **8 Boden-Gegnertypen & Rüstungsmatrix:** Infanterie, Sturmtrupp, Spähwagen, Schützenpanzer, leichter/mittlerer/schwerer Panzer und Boss-Superpanzer *Goliath*.
- **3 Spezialfähigkeiten (Cooldown):** Panzermine (`Q`), Chrono-Teleport (`W`), Artillerie-Luftschlag (`E`).
- **3 Schwierigkeitsgrade & lokales Speichern:** *Rekrut*, *Taktiker*, *Hardcore* mit 3-Sterne-Wertung je Level (keine Meta-Upgrades).
- **Desktop-Komfort & Audio:** 1x/2x/3x-Tempo, Bauen/Upgraden während Pause, nächste Welle früh rufen (+Bonus), Wellen-Vorschau, Hotkeys und 18 prozedurale Militär-WAV-Soundeffekte.

## Hotkeys

| Taste | Aktion |
| --- | --- |
| `1` – `4` | Turm zum Bauen wählen (MG, Kanone, Sniper/PaK, Stör-Radar) |
| `Q` / `W` / `E` | Spezialfähigkeit wählen (Mine, Teleport, Luftschlag) |
| `U` | Ausgewählten Turm upgraden |
| `S` / `Entf` | Ausgewählten Turm verkaufen (70 % Erstattung) |
| `N` | Nächste Welle früh rufen (+Bonus-Geld) |
| `F` | Spielgeschwindigkeit umschalten (`1x` / `2x` / `3x`) |
| `Leertaste` | Pause (Bauen & Upgraden bleibt aktiv) |
| `H` | Feldhandbuch öffnen/schließen |
| `Esc` / Rechtsklick | Aktuelle Auswahl / Baumodus abbrechen |
