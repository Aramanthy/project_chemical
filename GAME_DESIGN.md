# Game Design Document (GDD)

## 1. Executive Summary

* **Project Name:** Project Chemical (Working Title: *Planet Harvester: Element & Energy*)
* **Genre:** 3D Planetary Exploration + Chemical Synthesis + Energy Generation / Idle Automation
* **Engine:** Godot Engine 4.x (Forward+ / 3D)
* **Language Policy:** GDScript for implementation, English for code/docs, Korean for interactive design discussions.
* **Core Philosophy:** Logic-First Architecture (Phase 1 headless core mechanics $\rightarrow$ Phase 2 3D visual integration).

---

## 2. Core Vision: "Synthesize Elements, Generate Energy"

The player is an experimental chemist traversing a dormant alien planet. The fundamental driving force is **Energy ($J$ / Watts)**:

```
[1. Gather Light Elements] ➔ [2. Synthesize Heavier Elements] ➔ [3. Trigger High-Energy Reactions] ➔ [4. Produce Massive Watts (W/s)]
            ▲                                                                                                    │
            └──────────────────────── Reinvest Energy into Reactors & Planetary Grid ───────────────────────────┘
```

### Energy Scaling
* **Tier 1 (Chemical Combustion):** $H_2 + O \rightarrow H_2O$ + Small thermal energy ($kW$).
* **Tier 2 (Concentrated Synthesis):** Exothermic acid/fuel reactions ($MW$).
* **Tier 3 (Nuclear / Fusion):** $H \rightarrow He$, heavy fission elements ($GW$).
* **Tier 4 (Exotic Superheavies):** Fictional stable superheavy elements ("Island of Stability") releasing cosmic power ($TW$).

---

## 3. Planetary Exploration Hook

* **Camera:** Third-person over-the-shoulder view (Astroneer / Palworld style). The camera follows behind the player character, emphasizing horizon views and 3D spatial exploration.
The planet contains dormant alien power stations, containment towers, and energy conduits.
* The player explores the planet to discover raw catalyst vents and dormant reactors.
* By synthesizing and injecting the required elemental mixtures, reactors come online, expanding the global power grid.
* The ultimate milestone is fully powering the planet's Central Core.

---

## 4. System Architecture (`v0.4.0`)

All core simulation logic is headless and completely independent of Godot rendering nodes:

```
src/
├── core/
│   ├── element_data.gd        # 8 elements, 6 compounds, 10 chemical/exotic recipes
│   ├── energy_system.gd       # Joules, net/draw/peak Watts, J..ZJ formatting
│   ├── reaction_chamber.gd    # Exothermic reaction runner with float-safe carry-over
│   ├── player_inventory.gd    # Raw-element capacity ledger (uncapped compounds)
│   ├── machine.gd             # Base deployable machine + 75% dismantle refund
│   ├── auto_extractor.gd      # Continuous extraction + deposit synergy + Surge boost
│   ├── reactor_machine.gd     # Repeating recipe reactor feeding the energy grid
│   └── machine_catalog.gd     # 16 machine definitions across Tiers 1–4
├── systems/
│   ├── game_state.gd          # Aggregate root + Catalytic Surge + element rate telemetry
│   ├── simulation_loop.gd     # Deterministic fixed-timestep (0.1s) driver
│   ├── planet_grid.gd         # 8 rich deposits, 4 alien hubs, synergy & biome lookup
│   ├── terrain_math.gd        # Deterministic alien heights, normals & biome colors
│   ├── tech_tree.gd           # 8 scaling upgrades & Tier 3/4 unlock gates
│   ├── mission_system.gd      # 10 sequential milestone missions + rewards
│   ├── prestige_system.gd     # Star-Forge Ascension & permanent Dark Catalysts
│   ├── save_system.gd         # Save v2 JSON persistence (v1 compatible) + 24h offline replay
│   └── synth_audio.gd         # 9 procedural PCM SFX + loopable ambient drone
├── scenes/
│   ├── main.tscn / main.gd    # Full-screen 3D HUD, 6-tab Command Deck, Title & Modals
│   ├── world_3d.tscn / .gd    # Sculpted 3D terrain, sky spectacle, animated rigs & Ghost Build
│   └── minimap.gd             # Live 180x180 planetary radar widget
└── tests/                     # 81 headless unit, scene integration & E2E tests
```


---

## 4. Phase 2 Visual Integration (Preview)

* 3D low-poly or stylized planetary terrain with atmospheric scattering.
* Animated deployable buildings (rotating drills, bubbling liquid chambers, glowing heat exhausts).
* Overhead HUD showing resource flow rates, inventory meters, and pinned crafting recipes.
