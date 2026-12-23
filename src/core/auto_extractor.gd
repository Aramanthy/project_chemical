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
	var is_limited: bool = PlayerInventory.is_capacity_limited(element_id)
	if is_limited and inv.get_capacity_usage() >= inv.max_capacity - PlayerInventory.EPSILON:
		status = Status.OUTPUT_BLOCKED
		return

	# Fair-share per-element reservation prevents one fast extractor from starving others
	var share_cap: float = inv.max_capacity
	if is_limited:
		var distinct_count: int = state.get_distinct_extractor_element_count()
		if distinct_count >= 2:
			share_cap = inv.max_capacity / float(distinct_count)
			if inv.get_amount(element_id) >= share_cap - PlayerInventory.EPSILON:
				status = Status.OUTPUT_BLOCKED
				return

	if not _draw_power(dt, state):
		return

	var surge_mult: float = state.get_active_surge_multiplier()
	var produced: float = rate_per_sec * rate_multiplier * deposit_bonus_multiplier * surge_mult * dt
	if is_limited and share_cap < inv.max_capacity:
		produced = min(produced, max(0.0, share_cap - inv.get_amount(element_id)))
	inv.add_element(element_id, produced)
	status = Status.RUNNING
