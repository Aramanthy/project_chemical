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

## 4. System Architecture (`v0.6.0`)

All core simulation logic is headless and completely independent of Godot rendering nodes:

```
assets/models/                # Curated 3.7 MB CC0 3D library (Quaternius, KayKit, Kenney)
src/
├── core/
│   ├── element_data.gd        # 8 elements, 6 compounds, 10 chemical/exotic recipes
│   ├── energy_system.gd       # Joules, isolated steady-state net/draw/peak Watts, J..ZJ formatting
│   ├── reaction_chamber.gd    # Exothermic reaction runner with float-safe carry-over
│   ├── player_inventory.gd    # Raw-element capacity ledger + dump_element() (uncapped compounds)
│   ├── machine.gd             # Base deployable machine + paid-cost 75% dismantle refund
│   ├── auto_extractor.gd      # Continuous extraction + fair-share anti-deadlock + synergy + Surge
│   ├── reactor_machine.gd     # Repeating recipe reactor feeding the energy grid
│   └── machine_catalog.gd     # 17 rebalanced machine definitions across Tiers 1–4
├── shaders/
│   └── alien_terrain.gdshader # Procedural rock grain noise, contours & tactical pad grid
├── systems/
│   ├── game_state.gd          # Aggregate root + escalating costs + blackout + Surge + element rates
│   ├── simulation_loop.gd     # Deterministic fixed-timestep (0.1s) driver
│   ├── planet_grid.gd         # 8 deposits, 4 hubs (+yield multipliers), collision & clear placement
│   ├── terrain_math.gd        # Deterministic alien heights, normals, biome colors & shared rocks
│   ├── tech_tree.gd           # 8 scaling upgrades & Tier 3/4 unlock gates
│   ├── mission_system.gd      # 10 sequential milestone missions + rewards
│   ├── prestige_system.gd     # Star-Forge Ascension & permanent Dark Catalysts
│   ├── save_system.gd         # Save v2 JSON persistence (v1 compatible) + 24h offline replay
│   ├── synth_audio.gd         # 9 procedural PCM SFX + loopable ambient drone
│   └── asset_catalog.gd       # Switchable CC0 3D themes, grounding, crystal shader & panda rig
├── scenes/
│   ├── main.tscn / main.gd    # 1080p full-screen HUD, 6-tab Command Deck, Title & Modals
│   ├── world_3d.tscn / .gd    # Sculpted 3D terrain, sky spectacle, animated rigs & Ghost Build
│   ├── compass_bar.gd         # Scrolling horizon compass tape with hub/deposit markers
│   └── minimap.gd             # Live 230x230 planetary radar widget
└── tests/                     # 95 headless unit, scene integration & E2E tests
```


---

## 4. Phase 2 Visual Integration (Preview)

* 3D low-poly or stylized planetary terrain with atmospheric scattering.
* Animated deployable buildings (rotating drills, bubbling liquid chambers, glowing heat exhausts).
* Overhead HUD showing resource flow rates, inventory meters, and pinned crafting recipes.
