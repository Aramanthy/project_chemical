class_name MissionSystem
extends RefCounted

## Sequential milestone mission tracker that guides the player from their first
## elemental harvest through planetary awakening and exotic synthesis.

signal mission_completed(mission_id: String, title: String, reward_joules: float)

const MISSIONS: Array[Dictionary] = [
	{
		"id": "first_harvest",
		"title": "First Harvest",
		"description": "Collect at least 4 Hydrogen (H) or Oxygen (O) from the surface.",
		"reward_joules": 50000.0
	},
	{
		"id": "first_combustion",
		"title": "Exothermic Spark",
		"description": "Synthesize at least 1 Water (H2O) to generate chemical energy.",
		"reward_joules": 150000.0
	},
	{
		"id": "first_automation",
		"title": "Hands-Off Chemistry",
		"description": "Deploy your first automated machine (extractor or reactor).",
		"reward_joules": 250000.0
	},
	{
		"id": "self_sustaining_chain",
		"title": "Industrial Chain",
		"description": "Have at least 3 machines deployed simultaneously.",
		"reward_joules": 500000.0
	},
	{
		"id": "tier2_chemist",
		"title": "Refined Acid Chemist",
		"description": "Produce at least 1 Sulfuric Acid (H2SO4) or Iron Oxide (Fe2O3).",
		"reward_joules": 1500000.0
	},
	{
		"id": "first_hub",
		"title": "Awaken a Conduit",
		"description": "Ignite any dormant Alien Power Hub on the planet.",
		"reward_joules": 3000000.0
	},
	{
		"id": "nuclear_age",
		"title": "Enter the Nuclear Age",
		"description": "Unlock Tier 3: Nuclear Physics in the Tech Tree.",
		"reward_joules": 10000000.0
	},
	{
		"id": "megawatt_grid",
		"title": "Megawatt Grid",
		"description": "Reach a peak output power of 1.00 MW.",
		"reward_joules": 50000000.0
	},
	{
		"id": "exotic_horizon",
		"title": "Island of Stability",
		"description": "Unlock Tier 4: Island of Stability in the Tech Tree.",
		"reward_joules": 250000000.0
	},
	{
		"id": "awaken_planet",
		"title": "Heart of the Planet",
		"description": "Ignite the Central Planetary Core to awaken the world.",
		"reward_joules": 1000000000.0
	}
]

var completed_ids: Array[String] = []

func reset() -> void:
	completed_ids.clear()

func is_completed(mission_id: String) -> bool:
	return completed_ids.has(mission_id)

func get_completed_count() -> int:
	return completed_ids.size()

func get_total_count() -> int:
	return MISSIONS.size()

func is_all_completed() -> bool:
	return completed_ids.size() >= MISSIONS.size()

## Returns the first incomplete mission, or an empty Dictionary if all are done.
func get_active_mission() -> Dictionary:
	for m in MISSIONS:
		if not completed_ids.has(str(m["id"])):
			return m
	return {}

## Checks whether the given mission's objective is currently met.
func is_objective_met(mission_id: String, state: GameState) -> bool:
	match mission_id:
		"first_harvest":
			return (state.inventory.get_amount("H") + state.inventory.get_amount("O")) >= 4.0
		"first_combustion":
			return state.inventory.get_amount("H2O") >= 1.0
		"first_automation":
			return state.machines.size() >= 1
		"self_sustaining_chain":
			return state.machines.size() >= 3
		"tier2_chemist":
			return state.inventory.get_amount("H2SO4") >= 1.0 or state.inventory.get_amount("Fe2O3") >= 1.0
		"first_hub":
			return _count_activated_hubs(state) >= 1
		"nuclear_age":
			return state.tech_tree.get_level("unlock_tier_3_nuclear") >= 1
		"megawatt_grid":
			return maxf(state.energy.peak_power_watts, state.energy.current_power_watts) >= 1_000_000.0
		"exotic_horizon":
			return state.tech_tree.get_level("unlock_tier_4_exotic") >= 1
		"awaken_planet":
			return state.planet.is_planet_awakened
	return false

## Evaluates incomplete missions in sequence. Grants rewards once per mission.
## Returns array of mission IDs completed during this call.
func evaluate(state: GameState) -> Array[String]:
	var newly_completed: Array[String] = []
	for m in MISSIONS:
		var m_id: String = str(m["id"])
		if completed_ids.has(m_id):
			continue
		if is_objective_met(m_id, state):
			completed_ids.append(m_id)
			var reward: float = float(m.get("reward_joules", 0.0))
			if reward > 0.0:
				state.energy.add_energy(reward, false)
			newly_completed.append(m_id)
			mission_completed.emit(m_id, str(m["title"]), reward)
		else:
			# Sequential progression: stop at the first unmet mission
			break
	return newly_completed

## Returns a concise progress readout string for the active mission.
func get_progress_text(state: GameState) -> String:
	var active: Dictionary = get_active_mission()
	if active.is_empty():
		return "All %d missions complete!" % MISSIONS.size()
	var m_id: String = str(active["id"])
	match m_id:
		"first_harvest":
			var have: float = state.inventory.get_amount("H") + state.inventory.get_amount("O")
			return "H+O: %.0f / 4" % min(have, 4.0)
		"first_combustion":
			return "H2O: %.0f / 1" % min(state.inventory.get_amount("H2O"), 1.0)
		"first_automation":
			return "Machines: %d / 1" % state.machines.size()
		"self_sustaining_chain":
			return "Machines: %d / 3" % state.machines.size()
		"tier2_chemist":
			var have_t2: float = state.inventory.get_amount("H2SO4") + state.inventory.get_amount("Fe2O3")
			return "H2SO4/Fe2O3: %.0f / 1" % min(have_t2, 1.0)
		"first_hub":
			return "Hubs Online: %d / 1" % _count_activated_hubs(state)
		"nuclear_age":
			return "Tier 3: %d / 1" % state.tech_tree.get_level("unlock_tier_3_nuclear")
		"megawatt_grid":
			var peak: float = maxf(state.energy.peak_power_watts, state.energy.current_power_watts)
			return "Peak: %s / 1.00 MW" % EnergySystem.format_watts(peak)
		"exotic_horizon":
			return "Tier 4: %d / 1" % state.tech_tree.get_level("unlock_tier_4_exotic")
		"awaken_planet":
			return "Core: %s" % ("AWAKENED" if state.planet.is_planet_awakened else "Dormant")
	return ""

static func _count_activated_hubs(state: GameState) -> int:
	var count: int = 0
	for h in state.planet.hubs.values():
		if bool(h.get("activated", false)):
			count += 1
	return count

func to_dict() -> Dictionary:
	return {
		"completed_ids": completed_ids.duplicate()
	}

func from_dict(data: Dictionary) -> void:
	completed_ids.clear()
	var list: Array = data.get("completed_ids", [])
	for raw_id in list:
		var m_id: String = str(raw_id)
		if not completed_ids.has(m_id):
			completed_ids.append(m_id)
