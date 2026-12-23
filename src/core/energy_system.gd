class_name EnergySystem
extends RefCounted

## EnergySystem manages global and local energy reserves, production rates,
## and provides human-readable formatting (J -> kJ -> MJ -> GJ -> TJ).

signal energy_changed(current_energy: float, delta: float)
signal power_rate_updated(watts: float)

const TIME_EPSILON: float = 0.000001

var current_energy_joules: float = 0.0
var total_lifetime_energy: float = 0.0
var current_power_watts: float = 0.0  # Real-time power output per second
var peak_power_watts: float = 0.0
var current_draw_watts: float = 0.0
var net_power_watts: float = 0.0

# Rolling window for calculating real-time power rate (W = J/s)
var _energy_produced_this_second: float = 0.0
var _energy_consumed_this_second: float = 0.0
var _second_timer: float = 0.0

func add_energy(joules: float, count_as_power: bool = true) -> void:
	if joules <= 0.0:
		return
	current_energy_joules += joules
	total_lifetime_energy += joules
	if count_as_power:
		_energy_produced_this_second += joules
	energy_changed.emit(current_energy_joules, joules)

func consume_energy(joules: float, count_as_power: bool = true) -> bool:
	if current_energy_joules >= joules:
		current_energy_joules -= joules
		if count_as_power and joules > 0.0:
			_energy_consumed_this_second += joules
		energy_changed.emit(current_energy_joules, -joules)
		return true
	return false

func has_energy(joules: float) -> bool:
	return current_energy_joules >= joules

func update_tick(delta_time: float) -> void:
	_second_timer += delta_time
	# Epsilon guards against float drift (e.g. 10 x 0.1 = 0.9999999).
	if _second_timer >= 1.0 - TIME_EPSILON:
		current_power_watts = _energy_produced_this_second / _second_timer
		current_draw_watts = _energy_consumed_this_second / _second_timer
		net_power_watts = current_power_watts - current_draw_watts
		peak_power_watts = max(peak_power_watts, current_power_watts)
		power_rate_updated.emit(current_power_watts)
		_energy_produced_this_second = 0.0
		_energy_consumed_this_second = 0.0
		_second_timer = 0.0

## Formats Joules into engineering notation: J, kJ, MJ, GJ, TJ, PJ, EJ, ZJ
static func format_joules(joules: float) -> String:
	var sign_prefix: String = "-" if joules < 0.0 else ""
	var abs_val: float = absf(joules)
	if abs_val < 1_000.0:
		return "%s%.1f J" % [sign_prefix, abs_val]
	elif abs_val < 1_000_000.0:
		return "%s%.2f kJ" % [sign_prefix, abs_val / 1_000.0]
	elif abs_val < 1_000_000_000.0:
		return "%s%.2f MJ" % [sign_prefix, abs_val / 1_000_000.0]
	elif abs_val < 1_000_000_000_000.0:
		return "%s%.2f GJ" % [sign_prefix, abs_val / 1_000_000_000.0]
	elif abs_val < 1_000_000_000_000_000.0:
		return "%s%.2f TJ" % [sign_prefix, abs_val / 1_000_000_000_000.0]
	elif abs_val < 1.0e18:
		return "%s%.2f PJ" % [sign_prefix, abs_val / 1.0e15]
	elif abs_val < 1.0e21:
		return "%s%.2f EJ" % [sign_prefix, abs_val / 1.0e18]
	else:
		return "%s%.2f ZJ" % [sign_prefix, abs_val / 1.0e21]

## Formats Watts into engineering notation: W, kW, MW, GW, TW, PW, EW, ZW
static func format_watts(watts: float) -> String:
	var sign_prefix: String = "-" if watts < 0.0 else ""
	var abs_val: float = absf(watts)
	if abs_val < 1_000.0:
		return "%s%.1f W" % [sign_prefix, abs_val]
	elif abs_val < 1_000_000.0:
		return "%s%.2f kW" % [sign_prefix, abs_val / 1_000.0]
	elif abs_val < 1_000_000_000.0:
		return "%s%.2f MW" % [sign_prefix, abs_val / 1_000_000.0]
	elif abs_val < 1_000_000_000_000.0:
		return "%s%.2f GW" % [sign_prefix, abs_val / 1_000_000_000.0]
	elif abs_val < 1_000_000_000_000_000.0:
		return "%s%.2f TW" % [sign_prefix, abs_val / 1_000_000_000_000.0]
	elif abs_val < 1.0e18:
		return "%s%.2f PW" % [sign_prefix, abs_val / 1.0e15]
	elif abs_val < 1.0e21:
		return "%s%.2f EW" % [sign_prefix, abs_val / 1.0e18]
	else:
		return "%s%.2f ZW" % [sign_prefix, abs_val / 1.0e21]
