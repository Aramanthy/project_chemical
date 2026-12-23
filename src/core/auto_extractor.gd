class_name AutoExtractor
extends Machine

## Continuously extracts one raw element into storage at a fixed rate,
## consuming power while running. Stalls (without drawing power) when storage is full.

var element_id: String = ""
var rate_per_sec: float = 1.0
var rate_multiplier: float = 1.0
var deposit_bonus_multiplier: float = 1.0
var linked_deposit_id: String = ""

func step(dt: float, state: GameState) -> void:
	if not enabled:
		status = Status.DISABLED
		return

	var inv: PlayerInventory = state.inventory
	if PlayerInventory.is_capacity_limited(element_id) \
			and inv.get_capacity_usage() >= inv.max_capacity - PlayerInventory.EPSILON:
		status = Status.OUTPUT_BLOCKED
		return

	if not _draw_power(dt, state):
		return

	var surge_mult: float = state.get_active_surge_multiplier()
	inv.add_element(element_id, rate_per_sec * rate_multiplier * deposit_bonus_multiplier * surge_mult * dt)
	status = Status.RUNNING
