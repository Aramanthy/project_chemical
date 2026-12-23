class_name GameState
extends RefCounted

## Aggregate root holding all simulation state: energy, storage, tech tree,
## planetary grid, catalytic surge overdrive, and deployed machines.
## Contains no rendering code; views observe it via signals.

signal machine_added(machine: Machine)
signal machine_removed(machine: Machine)
signal machine_toggled(machine: Machine)
signal surge_changed(charge: float, remaining_sec: float)
signal surge_activated(multiplier: float, duration_sec: float)

const SURGE_MAX_CHARGE: float = 100.0
const MACHINE_COST_SCALE: float = 1.22

var energy: EnergySystem = EnergySystem.new()
var inventory: PlayerInventory = PlayerInventory.new()
var tech_tree: TechTree = TechTree.new()
var planet: PlanetGrid = PlanetGrid.new()
var missions: MissionSystem = MissionSystem.new()
var prestige: PrestigeSystem = PrestigeSystem.new()
var machines: Array[Machine] = []

var surge_charge: float = 0.0
var surge_remaining_sec: float = 0.0

var _next_machine_id: int = 1

func _init() -> void:
	tech_tree.upgrade_purchased.connect(_on_upgrade_purchased)
	planet.hub_activated.connect(_on_hub_state_changed)

func _on_upgrade_purchased(_upgrade_id: String, _new_level: int) -> void:
	apply_tech_modifiers()

func _on_hub_state_changed(_hub_id: String) -> void:
	apply_tech_modifiers()

## Synchronizes inventory capacity and all machine multipliers with current TechTree, Prestige, and Hub levels.
func apply_tech_modifiers() -> void:
	inventory.max_capacity = tech_tree.get_max_storage_capacity()
	var ext_mult: float = tech_tree.get_extractor_rate_multiplier() * prestige.get_extraction_multiplier()
	var spd_mult: float = tech_tree.get_reaction_speed_multiplier()
	var yld_mult: float = tech_tree.get_reaction_yield_multiplier() * prestige.get_energy_multiplier() * planet.get_hub_yield_multiplier()
	for m in machines:
		_apply_modifiers_to_machine(m, ext_mult, spd_mult, yld_mult)

func _apply_modifiers_to_machine(m: Machine, ext_mult: float, spd_mult: float, yld_mult: float) -> void:
	if m is AutoExtractor:
		(m as AutoExtractor).rate_multiplier = ext_mult
	elif m is ReactorMachine:
		var rm := m as ReactorMachine
		rm.chamber.speed_multiplier = spd_mult
		rm.chamber.yield_multiplier = yld_mult

## Applies current reaction speed and yield multipliers (including Prestige & Hubs) to a handheld ReactionChamber.
func sync_chamber_modifiers(chamber: ReactionChamber) -> void:
	chamber.speed_multiplier = tech_tree.get_reaction_speed_multiplier()
	chamber.yield_multiplier = tech_tree.get_reaction_yield_multiplier() * prestige.get_energy_multiplier() * planet.get_hub_yield_multiplier()

## Purchases an upgrade through the TechTree and immediately applies its effects.
func purchase_upgrade(upgrade_id: String) -> bool:
	return tech_tree.purchase(upgrade_id, energy)

# --- CATALYTIC SURGE OVERDRIVE ---

func add_surge_charge(amount: float) -> void:
	if amount <= 0.0 or is_surge_active():
		return
	var updated: float = min(SURGE_MAX_CHARGE, surge_charge + amount)
	if absf(updated - surge_charge) > 0.0001:
		surge_charge = updated
		surge_changed.emit(surge_charge, surge_remaining_sec)

func can_trigger_surge() -> bool:
	return not is_surge_active() and surge_charge >= SURGE_MAX_CHARGE - 0.0001

func trigger_surge() -> bool:
	if not can_trigger_surge():
		return false
	surge_charge = 0.0
	surge_remaining_sec = tech_tree.get_surge_duration()
	var mult: float = tech_tree.get_surge_multiplier()
	surge_activated.emit(mult, surge_remaining_sec)
	surge_changed.emit(surge_charge, surge_remaining_sec)
	return true

func is_surge_active() -> bool:
	return surge_remaining_sec > 0.000001

func get_active_surge_multiplier() -> float:
	if is_surge_active():
		return tech_tree.get_surge_multiplier()
	return 1.0

func step_surge(dt: float) -> void:
	if dt <= 0.0:
		return
	if surge_remaining_sec > 0.0:
		surge_remaining_sec = max(0.0, surge_remaining_sec - dt)
		surge_changed.emit(surge_charge, surge_remaining_sec)

# --- UNLOCK QUERIES ---

func is_element_unlocked(element_id: String) -> bool:
	var elem: Dictionary = ElementData.get_element(element_id)
	if elem.is_empty():
		return false
	return tech_tree.is_tier_unlocked(int(elem.get("tier", ElementData.Tier.TIER_1_LIGHT)))

func is_recipe_unlocked(recipe_id: String) -> bool:
	var recipe: Dictionary = ElementData.get_recipe(recipe_id)
	if recipe.is_empty():
		return false
	return tech_tree.is_tier_unlocked(int(recipe.get("tier", ElementData.Tier.TIER_1_LIGHT)))

func is_machine_unlocked(def_id: String) -> bool:
	var def: Dictionary = MachineCatalog.get_def(def_id)
	if def.is_empty():
		return false
	return tech_tree.is_tier_unlocked(MachineCatalog.get_tier(def_id))

# --- MACHINE MANAGEMENT ---

## Updates spatial deposit synergy for an AutoExtractor based on its world_position.
func sync_machine_synergy(machine: Machine) -> void:
	if not (machine is AutoExtractor):
		return
	var ext := machine as AutoExtractor
	var dep: Dictionary = planet.find_matching_deposit(ext.world_position, ext.element_id)
	if dep.is_empty():
		ext.linked_deposit_id = ""
		ext.deposit_bonus_multiplier = 1.0
	else:
		ext.linked_deposit_id = str(dep["id"])
		ext.deposit_bonus_multiplier = float(dep.get("richness", 1.0))

## Registers an already-constructed machine, applies tech modifiers & synergy, and assigns a unique id.
func add_machine(machine: Machine) -> Machine:
	machine.id = _next_machine_id
	_next_machine_id += 1
	_apply_modifiers_to_machine(
		machine,
		tech_tree.get_extractor_rate_multiplier() * prestige.get_extraction_multiplier(),
		tech_tree.get_reaction_speed_multiplier(),
		tech_tree.get_reaction_yield_multiplier() * prestige.get_energy_multiplier() * planet.get_hub_yield_multiplier()
	)
	sync_machine_synergy(machine)
	machines.append(machine)
	machine_added.emit(machine)
	return machine

func count_machines_of_type(def_id: String) -> int:
	var count: int = 0
	for m in machines:
		if m.def_id == def_id:
			count += 1
	return count

func get_machine_build_cost(def_id: String) -> float:
	var base: float = MachineCatalog.get_build_cost(def_id)
	var owned: int = count_machines_of_type(def_id)
	return round(base * pow(MACHINE_COST_SCALE, float(owned)))

## Counts distinct raw element types currently mined by enabled AutoExtractors.
func get_distinct_extractor_element_count() -> int:
	var seen: Dictionary = {}
	for m in machines:
		if m.enabled and m is AutoExtractor:
			seen[(m as AutoExtractor).element_id] = true
	return seen.size()

## True when stored energy is nearly zero and at least one enabled machine is stalled for power.
func is_power_blackout() -> bool:
	if energy.current_energy_joules >= 100.0:
		return false
	for m in machines:
		if m.enabled and m.status == Machine.Status.NO_POWER:
			return true
	return false

## Pays the build cost in energy and deploys the machine if unlocked and affordable.
## Returns null (and spends nothing) if unknown, locked, or energy is insufficient.
func build_machine(def_id: String) -> Machine:
	if not is_machine_unlocked(def_id):
		return null
	var machine: Machine = MachineCatalog.create(def_id)
	if machine == null:
		return null
	var cost: float = get_machine_build_cost(def_id)
	if not energy.consume_energy(cost, false):
		return null
	machine.paid_cost_joules = cost
	return add_machine(machine)

## Pays the build cost and deploys the machine at a specific 3D position with synergy linking.
func build_machine_at(def_id: String, pos: Vector3) -> Machine:
	if not is_machine_unlocked(def_id):
		return null
	var machine: Machine = MachineCatalog.create(def_id)
	if machine == null:
		return null
	var cost: float = get_machine_build_cost(def_id)
	if not energy.consume_energy(cost, false):
		return null
	machine.paid_cost_joules = cost
	machine.world_position = Vector3(pos.x, 0.0, pos.z)
	return add_machine(machine)

func remove_machine(machine_id: int) -> bool:
	for i in machines.size():
		if machines[i].id == machine_id:
			var removed: Machine = machines[i]
			machines.remove_at(i)
			machine_removed.emit(removed)
			return true
	return false

## Dismantles a machine and refunds 75% of its paid build cost in energy. Returns refund amount.
func dismantle_machine(machine_id: int) -> float:
	var machine: Machine = get_machine(machine_id)
	if machine == null:
		return 0.0
	var refund: float = machine.get_dismantle_refund()
	remove_machine(machine_id)
	if refund > 0.0:
		energy.add_energy(refund, false)
	return refund

## Toggles a machine's enabled state. Returns true if the machine was found.
func toggle_machine(machine_id: int) -> bool:
	var machine: Machine = get_machine(machine_id)
	if machine == null:
		return false
	machine.enabled = not machine.enabled
	if not machine.enabled:
		machine.status = Machine.Status.DISABLED
	elif machine.status == Machine.Status.DISABLED:
		machine.status = Machine.Status.IDLE
	machine_toggled.emit(machine)
	return true

func get_machine(machine_id: int) -> Machine:
	for m in machines:
		if m.id == machine_id:
			return m
	return null

## Total continuous power demand of all enabled machines (W).
func get_total_power_draw() -> float:
	var total: float = 0.0
	for m in machines:
		if m.enabled:
			total += m.power_draw_watts
	return total

## Net theoretical production/consumption rate per second for each element/compound.
func get_element_rates() -> Dictionary:
	var rates: Dictionary = {}
	var surge_mult: float = get_active_surge_multiplier()
	for m in machines:
		if not m.enabled:
			continue
		if m is AutoExtractor:
			var ext := m as AutoExtractor
			if ext.status == Machine.Status.NO_POWER or ext.status == Machine.Status.OUTPUT_BLOCKED:
				continue
			var out_rate: float = ext.rate_per_sec * ext.rate_multiplier * ext.deposit_bonus_multiplier * surge_mult
			rates[ext.element_id] = float(rates.get(ext.element_id, 0.0)) + out_rate
		elif m is ReactorMachine:
			var rm := m as ReactorMachine
			if rm.status == Machine.Status.NO_INPUT or rm.status == Machine.Status.NO_POWER:
				continue
			var recipe: Dictionary = ElementData.get_recipe(rm.recipe_id)
			if recipe.is_empty():
				continue
			var duration: float = max(0.05, float(recipe.get("duration_sec", 1.0)) / rm.chamber.speed_multiplier)
			var runs_per_sec: float = (1.0 / duration) * surge_mult
			var inputs: Dictionary = recipe.get("inputs", {})
			for in_id in inputs.keys():
				rates[in_id] = float(rates.get(in_id, 0.0)) - float(inputs[in_id]) * runs_per_sec
			var outputs: Dictionary = recipe.get("outputs", {})
			for out_id in outputs.keys():
				rates[out_id] = float(rates.get(out_id, 0.0)) + float(outputs[out_id]) * rm.chamber.yield_multiplier * runs_per_sec
	return rates

func serialize_extra() -> Dictionary:
	return {
		"planet": planet.to_dict(),
		"missions": missions.to_dict(),
		"prestige": prestige.to_dict(),
		"surge_charge": surge_charge,
		"surge_remaining_sec": surge_remaining_sec,
		"peak_power_watts": energy.peak_power_watts
	}

func deserialize_extra(extra: Dictionary) -> void:
	if extra.has("planet") and extra["planet"] is Dictionary:
		planet.from_dict(extra["planet"])
	if extra.has("missions") and extra["missions"] is Dictionary:
		missions.from_dict(extra["missions"])
	if extra.has("prestige") and extra["prestige"] is Dictionary:
		prestige.from_dict(extra["prestige"])
	surge_charge = clamp(float(extra.get("surge_charge", 0.0)), 0.0, SURGE_MAX_CHARGE)
	surge_remaining_sec = max(0.0, float(extra.get("surge_remaining_sec", 0.0)))
	energy.peak_power_watts = max(0.0, float(extra.get("peak_power_watts", 0.0)))
	apply_tech_modifiers()
	surge_changed.emit(surge_charge, surge_remaining_sec)
