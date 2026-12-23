# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

---

## [Unreleased]

### Added
- None

### Changed
- None

### Deprecated
- None

### Removed
- None

### Fixed
- None

### Security
- None

---

## [0.6.0] - 2026-12-23

### Added
- Curated 3.7 MB CC0 3D asset library under `assets/models/` (with original `License.txt` files) combining **Quaternius**, **KayKit** (`Space Base Bits`, `Resource Bits`), and **Kenney** (`Space`, `Factory`, `Station`, `Nature`, `Mini Characters`).
- Switchable `AssetCatalog` (`src/systems/asset_catalog.gd`) supporting `"mixed"` (default), `"kenney"`, and `"procedural"` themes via `PC_ASSET_THEME`, with automatic XZ-centering, Y-grounding, `max_footprint` clamping, and procedural fallback.
- Real red panda anatomical proportions on the animated Quaternius astronaut (`Astronaut_RaeTheRedPanda.gltf`) via persistent skeleton bone pose scales (`target_height = 1.52`, `y_offset = -0.02`).
- Articulated 7-segment fluffy ringed red panda tail (`RedPandaTail`) mounted to the player avatar with traveling sinusoidal wag waves across Idle, Walk, and Sprint states.
- Split-surface deposit crystal shader (`AssetCatalog.apply_crystal_material`) keeping basalt rock dark while giving crystal veins crisp element-colored emissive glow.
- `src/tests/test_asset_themes.gd` (3 tests covering theme loading, runtime switching/fallback, red panda bone scales, and 7-segment tail animation; 95 tests total).

### Changed
- Default `"mixed"` theme combines KayKit industrial extractors/reactors/hubs & props, Quaternius animated Red Panda Chemist & Geodesic Dome core, Kenney split-surface glowing crystal deposits, and Kenney dark angular basalt spires (`rock_tallA`/`B`/`D`) unified with the terrain shader.

### Deprecated
- None

### Removed
- None

### Fixed
- None

### Security
- None

---

## [0.5.0] - 2026-12-23

### Added
- 1080p (`1920×1080`) base display resolution with `canvas_items`/`expand` stretch mode and 4x 3D MSAA (`msaa_3d=2`).
- `F11` fullscreen toggle keybind and `[F11] Full` button in the Top Bar.
- `test_display_1080p_configuration()` verifying 1080p settings and `SubViewport` MSAA (82 tests total).
- **Milestone A — Economy Balance, Deadlock Prevention & Power Telemetry:**
  - Separated steady-state power telemetry from lump-sum transactions (`count_as_power` parameter on `EnergySystem.add_energy`/`consume_energy`).
  - Fair-share per-element capacity reservation in `AutoExtractor` when multiple extractor element types run concurrently, eliminating shared-inventory factory deadlocks, plus `PlayerInventory.dump_element()`.
  - Added escalating machine build costs (`1.22^owned`), `paid_cost_joules` tracking (75% refund of actual paid cost), rebalanced reactor costs, `reactor_methane_burner` for `methane_combustion`, `GameState.is_power_blackout()`, and global alien hub reaction yield multipliers (`+0.25x` per minor hub, `+1.0x` for Central Core).
  - Added 6 tests in `test_economy_fixes.gd` (88 tests total).
- **Milestone B — 3D Collision, Custom Terrain Shader, Visible Sky Spectacle & Visual Overhaul:**
  - Added deterministic `TerrainMath.get_rock_positions()` shared by rendering and collision, with richer darker alien basalt biome colors (~28% darker) for high emissive contrast.
  - Added `PlanetGrid.resolve_walk_position()`, `move_player_collided()`, and `find_clear_placement()` preventing character and machine clipping through crystals, hubs, rocks, and existing machines while preserving synergy range.
  - Added custom procedural `src/shaders/alien_terrain.gdshader` with world-space micro-grain rock noise, topographic elevation contours, and faint tactical pad grid shimmer.
  - Repositioned `RingedGasGiant`, `IceMoon`, and 90 stars into the visible northern horizon (`UNSHADED`, `disable_fog=true`), tuned lighting/fog contrast, upgraded particles to additive glowing diamond motes, expanded conduits to 24 segments with junction rings, added distance-aware `Label3D` culling (`3.5m..28m`), and added helmet collar/rear band, shoulder pauldrons, boots, and handheld mining extractor rifle.
  - Added 3 tests in `test_collision_and_shaders.gd` (91 tests total).
- **Milestone C — Horizon Compass, Resource Strip, Streamlined Automation & UX Polish:**
  - Added `CompassBar` (`src/scenes/compass_bar.gd`) scrolling cardinal headings + Alien Hub/nearby deposit markers centered below TopBar.
  - Added always-visible color-coded `ResourceStrip` above Quick-Craft row, live ingredient affordability tinting on Quick-Craft buttons (`1`–`5`), and `BlackoutBanner` with `[Solar Jump +15 kJ]` recovery.
  - Merged duplicate `Automation` tab `Build` / `Place` lists into single-row cards (`Build <Name> (<Dynamic Cost>)` + `[3D]`), added Lab `[Vent Excess Raw Elements]` button and exploration yield hint.
  - Hid `NewExpeditionButton` when no save exists, enlarged `MissionPanel` (`scroll_active=false`), added `"Expedition Log"` header inside `LogPanel`, and enabled `MOUSE_MODE_CAPTURED` 360° RMB camera orbit (restoring cursor on release/focus-out).
  - Added `test_ux_fixes.gd` (92 tests total).

### Changed
- Scaled HUD panels, typography, `MinimapControl` (`230×230`), `CommandDeck` (`500px`), and modals proportionally for 1080p.

### Deprecated
- None

### Removed
- None

### Fixed
- Fixed two-letter intercardinal label clipping (`NE`/`NW`/`SE`/`SW`) in `CompassBar`.

### Security
- None

---

## [0.4.0] - 2026-12-23

### Added
- Initial project governance and operating guidelines ([PROJECT_GUIDELINES.md](file:///c:/Users/Hyun/Desktop/project_chemical/PROJECT_GUIDELINES.md)).
- Contribution guidelines and developer checklist ([CONTRIBUTING.md](file:///c:/Users/Hyun/Desktop/project_chemical/CONTRIBUTING.md)).
- Changelog tracking system ([CHANGELOG.md](file:///c:/Users/Hyun/Desktop/project_chemical/CHANGELOG.md)).
- Bilingual policy (English for code/docs, Korean for interactive conversation) in [PROJECT_GUIDELINES.md](file:///c:/Users/Hyun/Desktop/project_chemical/PROJECT_GUIDELINES.md).
- Selected **Godot Engine 4** (GDScript) as primary platform with 2-phase headless roadmap in [README.md](file:///c:/Users/Hyun/Desktop/project_chemical/README.md).
- Comprehensive Game Design Document ([GAME_DESIGN.md](file:///c:/Users/Hyun/Desktop/project_chemical/GAME_DESIGN.md)) defining "Element Synthesis & Energy Generation" core loop and planetary exploration progression.
- Phase 1 Core Modules:
  - `src/core/element_data.gd`: Element tiers, properties, and reaction recipes.
  - `src/core/energy_system.gd`: Stored Joules, power rate (W), and engineering unit formatters.
  - `src/core/player_inventory.gd`: Elemental ledger with atomic add/consume operations and limits.
  - `src/core/reaction_chamber.gd`: Synthesis reactor loop converting elements into energy and outputs.
- Phase 1 Test Harness:
  - `src/scenes/main.tscn` & `src/scenes/main.gd`: Interactive simulator demonstrating real-time mining, reaction progress, energy generation, and log stream.
- Headless test framework (`src/tests/`) with 19 unit tests covering energy, inventory, and reaction chamber logic.
- Test runner script `tools/run_tests.ps1` (detects parse errors and failures; exits non-zero on failure).
- **Stage 1 — Automation Core:**
  - `Machine` base class with status reporting (Running / No Power / No Input / Storage Full / Disabled).
  - `AutoExtractor` (continuous element extraction with power draw) and `ReactorMachine` (repeating recipe reactor).
  - `MachineCatalog` data definitions and factory (H/O/C extractors, water/methane reactors).
  - `GameState` aggregate root (energy, storage, machines, build costs).
  - `SimulationLoop` deterministic fixed-timestep (0.1s) driver, frame-rate independent.
  - Automation column in the test scene: build buttons and live machine status list.
- Scene integration test that instantiates `main.tscn` and drives it through UI handlers.
- Test runner now attributes runtime script errors to the failing test (custom `Logger`).
- **Stage 2 — Progression & Tech Tree:**
  - `TechTree` (`src/systems/tech_tree.gd`) with repeatable scaling upgrades (`mining_laser`, `storage_expansion`, `extractor_overclock`, `reactor_catalysts`) and tier gates (`unlock_tier_3_nuclear`, `unlock_tier_4_exotic`).
  - Expanded `MachineCatalog` with Tier 3 Nuclear (`extractor_u`, `reactor_fusion`, `reactor_fission`) and Tier 4 Exotic (`extractor_ex119`, `reactor_astral`) machines.
  - Automatic propagation of tech multipliers to inventory capacity, existing/newly deployed machines, and handheld reactions in `GameState`.
  - Tech Tree & Upgrades UI column in `main.tscn` / `main.gd` + 7 new unit tests in `test_tech_tree.gd` (45 tests total).
- **Stage 3 — Persistence & Offline Progress:**
  - `SaveSystem` (`src/systems/save_system.gd`) providing JSON state serialization (`to_dict` / `from_dict`), file persistence (`user://savegame.json`), and bounded deterministic offline progress calculation (up to 24h cap).
  - Save / Load / Simulate +60s Offline controls in `main.tscn` / `main.gd` + 4 new tests in `test_save_system.gd` (49 tests total).
- **Stage 4 — Planetary Grid & Dormant Alien Hubs:**
  - `PlanetGrid` (`src/systems/planet_grid.gd`) managing 3D planetary coordinates, rich element deposits (`H`, `O`, `C`, `U`, `EX_119`), proximity-based mining, and Dormant Alien Power Hubs (`hub_alpha`, `hub_beta`, `planetary_core`).
  - Integrated passive hub power generation into `SimulationLoop` and full planet state persistence in `SaveSystem`.
  - Dormant Alien Power Hub controls in `main.tscn` / `main.gd` + 5 unit tests in `test_planet_grid.gd` (54 tests total).
- **Stage 5 — 3D Third-Person Prototype:**
  - `PlanetWorld3D` (`src/scenes/world_3d.gd` & `src/scenes/world_3d.tscn`) rendering a 3D planetary surface, third-person chemist avatar with visor, over-the-shoulder camera rig (`WASD` move, `Q`/`E` camera yaw, `F`/`Space` context interaction), glowing 3D element deposits, alien monoliths, and deployed 3D machine meshes.
  - Embedded live 3D `SubViewport` and proximity status prompt inside `main.tscn` / `main.gd` + 4 integration tests in `test_world_3d.gd` (58 tests total).
- **Milestone 1 — Deep Chemistry, Spatial Synergy & Catalytic Surge:**
  - Extended `ElementData` with `COMPOUNDS` dictionary, substance lookup/color helpers, and 5 new recipes (`methane_combustion`, `sulfuric_acid`, `thermite_ignition`, `helium_breeder`, `zero_point_catalysis`).
  - Extended `EnergySystem` with `peak_power_watts`, `current_draw_watts`, `net_power_watts`, and `EJ`/`ZJ` formatting.
  - Added 6 new machines (`extractor_s`, `extractor_fe`, `reactor_acid`, `reactor_thermite`, `reactor_breeder`, `reactor_zeropoint`) and descriptions across `MachineCatalog`.
  - Added spatial deposit synergy (`DEPOSIT_SYNERGY_RANGE = 6.5`), 2 Tier 2 deposits (`dep_s_volcano`, `dep_fe_ridge`), `hub_gamma` Acid-Thermal Spire, and biome classification in `PlanetGrid`.
  - Added Catalytic Surge overdrive (`GameState`), `movement_thrusters` and `surge_capacitor` upgrades (`TechTree`), machine toggle/dismantle (75% refund), and live element flow telemetry (`get_element_rates`).
  - Added 7 unit tests in `test_deep_chemistry.gd` (65 tests total).
- **Milestone 2 — Guided Missions, Star-Forge Prestige & Save v2:**
  - Added `MissionSystem` (`src/systems/mission_system.gd`) with 10 sequential milestone missions guiding progression from first harvest through planetary awakening with one-time energy rewards.
  - Added `PrestigeSystem` (`src/systems/prestige_system.gd`) for Star-Forge Ascension, awarding permanent Dark Catalysts (`+50%` energy yield & `+20%` extraction rate per catalyst) and resetting run state cleanly.
  - Upgraded `SaveSystem` to v2 (backward compatible with v1) persisting missions, prestige, surge charge/timer, peak power, and extractor synergy links.
  - Note: `MissionSystem.evaluate()` is invoked by the game controller (`main.gd`) rather than inside `SimulationLoop.step_dt()` to keep physics-step energy accounting strictly deterministic.
  - Added 4 unit tests in `test_missions_prestige.gd` (69 tests total).
- **Milestone 3 — Sculpted 3D Terrain, Atmosphere, Animated Models & Build Ghost Mode:**
  - Added `TerrainMath` (`src/systems/terrain_math.gd`) providing deterministic alien terrain height, unit normals, and evolving biome colors with flat landing/deposit/hub pads.
  - Upgraded `PlanetWorld3D` (`src/scenes/world_3d.gd`) with `WorldEnvironment` (`ProceduralSkyMaterial`, fog, ACES tonemap, glow/bloom), 64×64 vertex-colored `ArrayMesh` terrain, procedural basalt spires, dynamic sky/fog transitions as hubs ignite, and terrain-hugging plasma energy conduits.
  - Added articulated animated chemist avatar (limbs, helmet/visor, inventory-tinted backpack tanks, sprint jetpack thruster cone), 3D mining laser beam + `CPUParticles3D` sparks, floating 3D popups, and interactive 3D Build Ghost mode with deposit synergy tethers.
  - Upgraded all deposits, auto-extractors (rotating drills + synergy tether), reactors (pulsing core + dual rotating containment rings), and alien hubs (stepped monolith, floating octahedron, rotating halo, sky-beacon beam).
  - Added 5 unit/integration tests in `test_terrain_and_visuals.gd` (74 tests total).
- **Milestone 4 — Procedural Sci-Fi Synthesizer Audio Engine:**
  - Added `SynthAudio` (`src/systems/synth_audio.gd`) synthesizing 9 16-bit mono PCM `AudioStreamWAV` clips (`22050 Hz`) in memory (`mine_ping`, `reaction_complete`, `build_deploy`, `upgrade_buy`, `hub_ignite`, `planet_awaken`, `surge_activate`, `ui_click`, `ui_error`) with an 8-voice polyphonic pool, mute toggle, and headless playback guard.
  - Added 2 tests in `test_synth_audio.gd` (76 tests total).
- **Milestone 5 — Full-Screen 3D HUD, Live Minimap Radar & Tabbed Command Deck:**
  - Added `MinimapControl` (`src/scenes/minimap.gd`) rendering a 180×180 live planetary radar with deposits, alien hub diamonds, deployed machines, and rotating player arrow.
  - Redesigned `src/scenes/main.tscn` & `src/scenes/main.gd` as a full-screen 3D experience with translucent dark-glass HUD overlay: Top Bar (Energy, Output/Draw/Net/Peak Power, Catalytic Surge overdrive, quick toggles), Mission & Awakening tracker, bottom-left Activity Log, bottom-center context prompt & handheld chamber strip, and collapsible 5-tab Command Deck (`Lab`, `Automation`, `Tech`, `Planet`, `System`).
  - Added mouse right-drag orbit, wheel zoom, left-click 3D interact / ghost placement, keyboard shortcuts (`Tab`, `M`, `R`, `B`, `Esc`), `SynthAudio` integration, autosave/auto-load (disabled in headless mode), and Welcome-Back / Awakening modals.
  - Added per-machine toggle/dismantle (+75% refund) controls, deposit compass radar directory, and Star-Forge Ascension UI.
  - Expanded `test_main_scene.gd` and added `test_end_to_end.gd` simulating the full progression arc (78 tests total).
- **Milestone 6 — Cinematic 3D Polish, Ambient Synth, UX Fixes & Codex:**
  - Added alien sky spectacle in `PlanetWorld3D` (ringed gas giant, glowing ice moon, 60-star upper hemisphere), traveling cyan energy pulse orbs along online conduits, golden Catalytic Surge player aura ring, smooth `lerp_angle` character turning, throttled reactor floating `+Energy` popups, and cinematic title orbit mode.
  - Added seamlessly loopable 3.0s sci-fi `ambient_drone` harmonic fifth pad in `SynthAudio` (`LOOP_FORWARD`, mute & ambient toggles, headless guard).
  - Fixed Minimap/Command Deck overlap (radar shifts left dynamically when deck opens), handled `KEY_TAB` in `_input()` with `set_input_as_handled()`, added hold-LMB continuous mining, quick-craft hotbar (`1`–`5`), live button affordability tinting, 2-column ghost placement `GridContainer`, 6th `Codex` tab (expedition telemetry + elements/compounds/recipes reference), and cinematic `TitleOverlay` (interactive sessions only).
  - Added 3 tests in `test_polish_features.gd` (81 tests total).

### Changed
- Inventory capacity now applies only to raw elements; reaction compounds (e.g. `H2O`, `CH4`) are stored uncapped.

### Deprecated
- None

### Removed
- None

### Fixed
- Stored Energy / Output Power labels never updated due to incorrect node paths in `main.gd`.
- Reaction byproducts filling inventory capacity and permanently blocking manual mining.
- Float drift (10 x 0.1s = 0.9999999s) made 1s reactions take 1.1s and delayed power readings; excess time now carries over between auto-repeated reactions.

### Security
- None
