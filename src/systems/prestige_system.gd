class_name PrestigeSystem
extends RefCounted

## Star-Forge Ascension (Prestige) system.
## Allows resetting planetary progress after awakening the Core or accumulating
## 1 GJ lifetime energy in exchange for permanent Dark Catalysts.

signal ascended(new_count: int, catalysts_gained: int, total_catalysts: int)

const MIN_ASCENSION_ENERGY_JOULES: float = 1_000_000_000.0  # 1 GJ

var ascension_count: int = 0
var dark_catalysts: int = 0
var total_all_time_energy: float = 0.0

func can_ascend(state: GameState) -> bool:
	return state.planet.is_planet_awakened \
		or state.energy.total_lifetime_energy >= MIN_ASCENSION_ENERGY_JOULES

func calculate_pending_catalysts(state: GameState) -> int:
	if not can_ascend(state):
		return 0
	var base: int = max(1, int(floor(pow(max(1.0, state.energy.total_lifetime_energy) / 100_000_000.0, 0.45))))
	var bonus: int = 2 if state.planet.is_planet_awakened else 0
	return base + bonus

## Permanent multiplier applied to reaction energy yields. Equals 1.0 when dark_catalysts == 0.
func get_energy_multiplier() -> float:
	return 1.0 + 0.5 * float(dark_catalysts)

## Permanent multiplier applied to AutoExtractor extraction rates. Equals 1.0 when dark_catalysts == 0.
func get_extraction_multiplier() -> float:
	return 1.0 + 0.2 * float(dark_catalysts)

## Performs Star-Forge Ascension: awards Dark Catalysts, resets run state, preserves prestige.
## Returns the number of Dark Catalysts gained (0 if ineligible).
func perform_ascension(state: GameState) -> int:
	var gained: int = calculate_pending_catalysts(state)
	if gained <= 0:
		return 0

	total_all_time_energy += state.energy.total_lifetime_energy
	ascension_count += 1
	dark_catalysts += gained

	# Reset run state while keeping prestige intact
	state.energy.current_energy_joules = 0.0
	state.energy.total_lifetime_energy = 0.0
	state.energy.current_power_watts = 0.0
	state.energy.current_draw_watts = 0.0
	state.energy.net_power_watts = 0.0
	state.energy.peak_power_watts = 0.0
	state.energy.energy_changed.emit(0.0, 0.0)
	state.energy.power_rate_updated.emit(0.0)

	state.inventory.clear()
	state.tech_tree.levels.clear()

	# Remove machines individually so listeners (e.g. 3D scene) clean up nodes
	var ids_to_remove: Array[int] = []
	for m in state.machines:
		ids_to_remove.append(m.id)
	for m_id in ids_to_remove:
		state.remove_machine(m_id)
	state._next_machine_id = 1

	state.planet.reset()
	state.surge_charge = 0.0
	state.surge_remaining_sec = 0.0
	state.surge_changed.emit(0.0, 0.0)
	state.missions.reset()

	state.apply_tech_modifiers()
	ascended.emit(ascension_count, gained, dark_catalysts)
	return gained

func to_dict() -> Dictionary:
	return {
		"ascension_count": ascension_count,
		"dark_catalysts": dark_catalysts,
		"total_all_time_energy": total_all_time_energy
	}

func from_dict(data: Dictionary) -> void:
	ascension_count = max(0, int(data.get("ascension_count", 0)))
	dark_catalysts = max(0, int(data.get("dark_catalysts", 0)))
	total_all_time_energy = max(0.0, float(data.get("total_all_time_energy", 0.0)))
