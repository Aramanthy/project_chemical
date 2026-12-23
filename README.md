# Project Chemical: Planet Harvester

A **3D third-person planetary exploration, chemical synthesis, and energy-generation idle game** built with **Godot Engine 4.7** using a **logic-first, headless-decoupled architecture**.

Synthesize elements across 4 chemical & exotic tiers (`kW` → `MW` → `GW` → `TW` → `ZW`), place synergy-linked automated facilities on sculpted alien terrain, ignite dormant Alien Power Hubs to awaken the **Central Planetary Core**, and ascend via **Star-Forge Prestige** for permanent Dark Catalysts.

---

## Tech Stack & Engine

* **Engine:** Godot Engine 4.7.2-stable (`Forward Plus`, `1920×1080`, 4x 3D MSAA)
* **Language:** GDScript (headless pure simulation core + procedural 3D world & synth audio)
* **Architecture:** Model-View decoupled (`src/core` & `src/systems` are 100% testable without rendering)

---

## Key Features (`v0.4.0`)

* **4-Tier Chemistry & Reaction Engine:** 8 elements (`H`, `He`, `C`, `O`, `S`, `Fe`, `U`, `EX_119`), 6 compounds (`H2O`, `CH4`, `CO2`, `H2SO4`, `Fe2O3`, `QUANTUM_CORE`), and 10 exothermic/nuclear/exotic recipes.
* **Automation & Spatial Deposit Synergy:** 16 deployable extractors and reactors with fixed-timestep (`0.1s`) simulation, `On/Off` toggling, 75% dismantle refunds, deposit richness synergy tethers (`x1.5`–`x3.0`), and live element flow (`/s`) telemetry.
* **Catalytic Surge Overdrive:** Build charge through mining & reactions, then press **`R`** to trigger a temporary x2.0+ speed/output overdrive with a golden 3D player aura.
* **Guided Missions & Star-Forge Ascension:** 10 sequential milestone missions with energy rewards, plus a prestige loop granting permanent Dark Catalysts (`+50%` energy yield & `+20%` extraction rate per catalyst).
* **Sculpted 3D Third-Person World:** Deterministic vertex-colored `ArrayMesh` terrain (`TerrainMath`), ringed alien gas giant & starfield sky spectacle, dynamic atmosphere evolving as hubs ignite, articulated animated chemist avatar, mining laser + `CPUParticles3D` sparks, floating popups, traveling conduit plasma pulses, and interactive 3D Build Ghost mode.
* **Procedural Sci-Fi Synthesizer Audio:** 9 in-memory PCM `AudioStreamWAV` sound effects (`22050 Hz`) + seamlessly loopable `ambient_drone` pad with zero external asset files.
* **Full-Screen Glass HUD & Command Deck:** Live 180×180 Minimap Radar (shifts dynamically with deck), quick-craft hotbar (`1`–`5`), collapsible 6-tab Command Deck (`Lab`, `Automation`, `Tech`, `Planet`, `System`, `Codex`), cinematic Title screen, and Save v2 with 24h bounded offline progress replay.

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

Run the full automated headless test suite (**82 tests**):

```powershell
powershell -ExecutionPolicy Bypass -File .\tools\run_tests.ps1
```

Set `$env:GODOT_BIN` if your Godot executable is not located at `%USERPROFILE%\Desktop\Godot_v4.7.2-stable_win64.exe`.

---

## Project Structure

```
project_chemical/
├── project.godot               # Godot 4.7 project configuration (1920x1080, 4x MSAA, v0.4.0)
├── src/
│   ├── core/                   # ElementData, EnergySystem, PlayerInventory, ReactionChamber, Machines
│   ├── systems/                # GameState, SimulationLoop, TechTree, MissionSystem, PrestigeSystem,
│   │                           # PlanetGrid, TerrainMath, SaveSystem (v2), SynthAudio
│   ├── scenes/                 # main.tscn/.gd, world_3d.tscn/.gd, minimap.gd
│   └── tests/                  # 81 headless unit, scene integration & E2E tests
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

* **Status:** Playable Full 3D Release (`v0.4.0`) — 82/82 Headless Tests Passing
* **Version:** 0.4.0
