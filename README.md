# Project Chemical: Planet Harvester

A **3D third-person planetary exploration, chemical synthesis, and energy-generation idle game** built with **Godot Engine 4.7** using a **logic-first, headless-decoupled architecture**.

Synthesize elements across 4 chemical & exotic tiers (`kW` → `MW` → `GW` → `TW` → `ZW`), place synergy-linked automated facilities on sculpted alien terrain, ignite dormant Alien Power Hubs to awaken the **Central Planetary Core**, and ascend via **Star-Forge Prestige** for permanent Dark Catalysts.

---

## Tech Stack & Engine

* **Engine:** Godot Engine 4.7.2-stable (`Forward Plus`, `1920×1080`, 4x 3D MSAA)
* **Language:** GDScript (headless pure simulation core + procedural 3D world & synth audio)
* **Architecture:** Model-View decoupled (`src/core` & `src/systems` are 100% testable without rendering)

---

## Key Features (`v0.6.0`)

* **CC0 3D Visual Assets & Red Panda Chemist:** Switchable `AssetCatalog` (`mixed` default, `kenney`, `procedural` via `PC_ASSET_THEME`) featuring an animated Quaternius Red Panda astronaut with custom petite proportions and a 7-segment wagging ringed tail, KayKit drills/reactors/hubs/props, Quaternius Geodesic Dome core, Kenney split-surface glowing crystal deposits, and dark angular basalt spires (`3.7 MB` curated library).

* **4-Tier Chemistry & Balanced Economy:** 8 elements (`H`, `He`, `C`, `O`, `S`, `Fe`, `U`, `EX_119`), 6 compounds (`H2O`, `CH4`, `CO2`, `H2SO4`, `Fe2O3`, `QUANTUM_CORE`), and 10 exothermic/nuclear/exotic recipes — including `Methane Combustion Turbine`.
* **Deadlock-Free Automation & Spatial Synergy:** 17 deployable extractors and reactors with fair-share per-element storage reservation, escalating build costs (`1.22^owned`), `On/Off` toggling, 75% paid-cost dismantle refunds, clean steady-state power telemetry, deposit synergy tethers (`x1.5`–`x3.0`), and global Alien Hub reaction yield multipliers (up to `2.75x`).
* **3D Obstacle Collision & Smart Placement:** Smooth circular sliding collision around deposits, hubs, machines, and basalt spires, plus automatic clear-placement snapping preserving deposit synergy range.
* **Custom Terrain Shader & Visible Alien Sky:** Procedural `alien_terrain.gdshader` (micro-grain rock noise, topographic contours, tactical pad grid shimmer), fog-free ringed alien gas giant, ice moon, and 90 stars above the northern horizon, additive glowing energy-mote particles, 24-segment conduits with junction collars, distance-culled `Label3D`, and detailed chemist avatar with mining rifle.
* **1080p Full-Screen Glass HUD & Horizon Compass:** `1920×1080` (`canvas_items`/`expand`, 4x MSAA), live scrolling `CompassBar`, color-coded `ResourceStrip`, smart Quick-Craft hotbar (`1`–`5`), `BlackoutBanner` emergency solar jump-start (`+15 kJ`), streamlined single-row `Automation` cards (`Build` + `[3D]`), captured 360° RMB camera orbit, `MinimapControl` (`230×230`), 6-tab Command Deck, and Save v2 with 24h offline replay.

---

## Controls

| Input | Action |
| :--- | :--- |
| `W / A / S / D` or `Arrows` | Move on the planetary surface |
| `Shift` | Jetpack Sprint (`+65%` speed) |
| `Right-Click Drag` or `Q / E` | Orbit third-person camera |
| `Mouse Wheel` | Zoom camera in / out |
| `F` / `Space` / `Left-Click` (hold) | Mine deposit / Ignite hub / Place 3D ghost |
| `1` – `5` | Quick-Craft (`H2O`, `CH4`, `H2SO4`, `Thermite`, `Fusion`) |
| `R` | Activate Catalytic Surge Overdrive (at 100%) |
| `B` | Cancel 3D Build Ghost mode |
| `Tab` | Toggle Command Deck (shifts radar automatically) |
| `M` | Toggle Minimap Radar |
| `F11` | Toggle Fullscreen |
| `Esc` | Cancel Build Ghost or Close Command Deck |

---

## Running Tests

Run the full automated headless test suite (**95 tests**):

```powershell
powershell -ExecutionPolicy Bypass -File .\tools\run_tests.ps1
```

Set `$env:GODOT_BIN` if your Godot executable is not located at `%USERPROFILE%\Desktop\Godot_v4.7.2-stable_win64.exe`.

---

## Project Structure

```
project_chemical/
├── project.godot               # Godot 4.7 project configuration (1920x1080, 4x MSAA, v0.6.0)
├── assets/models/              # Curated 3.7 MB CC0 .glb/.gltf models (Quaternius, KayKit, Kenney)
├── src/
│   ├── core/                   # ElementData, EnergySystem, PlayerInventory, ReactionChamber, Machines
│   ├── shaders/                # alien_terrain.gdshader (procedural rock noise, contours, pad grid)
│   ├── systems/                # GameState, SimulationLoop, TechTree, MissionSystem, PrestigeSystem,
│   │                           # PlanetGrid, TerrainMath, SaveSystem (v2), SynthAudio, AssetCatalog
│   ├── scenes/                 # main.tscn/.gd, world_3d.tscn/.gd, minimap.gd, compass_bar.gd
│   └── tests/                  # 95 headless unit, scene integration & E2E tests
├── tools/run_tests.ps1         # Automated headless test runner
├── GAME_DESIGN.md              # Game Design Document
├── PROJECT_GUIDELINES.md       # Engineering & change management guidelines
├── CONTRIBUTING.md             # Contributor checklist
└── CHANGELOG.md                # Release history (Keep a Changelog)
```

---

## Documentation & Governance

* **[GAME_DESIGN.md](file:///c:/Users/Hyun/Desktop/project_chemical/GAME_DESIGN.md)**: Game concept, core loop, mechanics, and architecture overview.
* **[PROJECT_GUIDELINES.md](file:///c:/Users/Hyun/Desktop/project_chemical/PROJECT_GUIDELINES.md)**: Operating rules, branching strategy, commit conventions, and quality gates.
* **[CONTRIBUTING.md](file:///c:/Users/Hyun/Desktop/project_chemical/CONTRIBUTING.md)**: Developer workflow and PR checklist.
* **[CHANGELOG.md](file:///c:/Users/Hyun/Desktop/project_chemical/CHANGELOG.md)**: Version & patch history.

---

## Project Status

* **Status:** Playable Full 3D 1080p Release (`v0.6.0`) — 95/95 Headless Tests Passing
* **Version:** 0.6.0
