class_name SteamModel
extends RefCounted
## A deliberately simple steam locomotive: boiler pressure, water and fuel.
##
## The regulator (the power notches of the main handle) and the cutoff set how
## much steam the cylinders take. Long cutoff gives strong pulling at low speed
## but uses a lot of steam; short cutoff is economical at speed. The boiler
## makes steam from the fire; if the cylinders use more than the boiler makes,
## pressure falls and so does pulling power. The fireman (automatic by default)
## fires to hold pressure and works the injector to keep water in the boiler,
## using fuel and tender water.

const CUTOFFS := [0.75, 0.65, 0.55, 0.45, 0.35, 0.25]   ## fraction of the piston stroke

var max_pressure := 1.0          ## kPa, safety valve setting
var pressure := 1.0              ## kPa, now
var steam_rate_max := 1.0        ## kg/s the boiler can make at full firing
var boiler_capacity := 1.0       ## kg of steam per kPa of pressure (how fast pressure moves)
var water := 1.0                 ## 0..1 of a full glass in the boiler
var boiler_water_kg := 1.0       ## kg of water between empty and full glass
var tender_water_kg := 1.0
var tender_water_max := 1.0
var fuel_kg := 1.0
var fuel_max := 1.0
var steam_per_fuel := 6.0        ## kg of steam per kg of fuel
var power_w := 1.0               ## at full pressure, regulator and steam supply
var starting_te_n := 1.0         ## at full pressure, regulator and longest cutoff
var cutoff_index := 0
var auto_fireman := true
var firing := 0.0                ## 0..1 how hard the fire is being fed
var injector_on := false
var steam_used := 0.0            ## kg/s, last step (for gauges and sound)


static func from_dict(d: Dictionary) -> SteamModel:
	var m := SteamModel.new()
	var s: Dictionary = d["steam"]
	m.max_pressure = float(s["boiler_pressure_kpa"])
	m.pressure = m.max_pressure
	m.steam_rate_max = float(s["steam_rate_kg_s"])
	m.boiler_capacity = float(s["boiler_capacity_kg_per_kpa"])
	m.boiler_water_kg = float(s["boiler_water_kg"])
	m.tender_water_max = float(s["tender_water_kg"])
	m.tender_water_kg = m.tender_water_max
	m.fuel_max = float(s["fuel_kg"])
	m.fuel_kg = m.fuel_max
	m.steam_per_fuel = float(s.get("steam_per_fuel", 6.0))
	m.power_w = float(d["power_kw"]) * 1000.0
	m.starting_te_n = float(d["max_tractive_effort_kn"]) * 1000.0
	return m


## Several locomotives working together: everything scales with the count.
func scale(units: int) -> void:
	for k in ["steam_rate_max", "boiler_capacity", "boiler_water_kg", "tender_water_kg", "tender_water_max",
			"fuel_kg", "fuel_max", "power_w", "starting_te_n"]:
		set(k, get(k) * units)


static func validate(d: Dictionary) -> PackedStringArray:
	var errors := PackedStringArray()
	if not d.has("steam") or typeof(d["steam"]) != TYPE_DICTIONARY:
		errors.append("steam locomotives need a 'steam' block")
		return errors
	for key in ["boiler_pressure_kpa", "steam_rate_kg_s", "boiler_capacity_kg_per_kpa", "boiler_water_kg", "tender_water_kg", "fuel_kg"]:
		if not d["steam"].has(key) or float(d["steam"][key]) <= 0.0:
			errors.append("steam.%s must be a positive number" % key)
	return errors


## Taking water at a tank fills the tender.
func refill_tender() -> void:
	tender_water_kg = tender_water_max


func cutoff() -> float:
	return CUTOFFS[cutoff_index]


func set_cutoff_index(i: int) -> void:
	cutoff_index = clampi(i, 0, CUTOFFS.size() - 1)


func pressure_fraction() -> float:
	return clampf(pressure / max_pressure, 0.0, 1.0)


## No steam to the cylinders when the boiler water is gone (the crew would drop the fire).
func can_pull() -> bool:
	return water > 0.0 and pressure > 0.1 * max_pressure


## Pulling force (N, magnitude) for a regulator opening 0..1 at speed m/s.
func tractive_effort(regulator: float, speed: float) -> float:
	if regulator <= 0.0 or not can_pull():
		return 0.0
	# Longer cutoff lets more steam in per stroke: more force, mostly at low speed.
	var cutoff_force := 0.45 + 0.75 * cutoff()
	var low_speed := starting_te_n * cutoff_force / (0.45 + 0.75 * CUTOFFS[0])
	var by_power := power_w / maxf(speed, 0.5)
	return regulator * pressure_fraction() * minf(low_speed, by_power)


## Advance the boiler by dt. work_w is the power the cylinders delivered.
func step(dt: float, work_w: float, regulator: float) -> void:
	# Steam used: proportional to work, worse with long cutoff (less expansion),
	# plus a little for brakes, blower and leaks.
	var expansion_penalty := 0.6 + 0.9 * cutoff()
	steam_used = steam_rate_max * (absf(work_w) / power_w) * expansion_penalty + 0.03 * steam_rate_max
	if auto_fireman:
		_fireman()
	var made := 0.0
	if fuel_kg > 0.0 and water > 0.0:
		made = steam_rate_max * firing
		fuel_kg = maxf(0.0, fuel_kg - made / steam_per_fuel * dt)
	# Above the safety valve setting the extra steam blows off (wasted fuel).
	pressure = clampf(pressure + (made - steam_used) / boiler_capacity * dt, 0.0, max_pressure)
	# Water boils off as steam; the injector refills the boiler from the tender.
	water -= steam_used * dt / boiler_water_kg
	if injector_on and tender_water_kg > 0.0:
		var feed := minf(steam_rate_max * 1.2 * dt, tender_water_kg)
		tender_water_kg -= feed
		water += feed / boiler_water_kg
		pressure = maxf(0.0, pressure - 0.15 * feed / boiler_capacity)   # cold feed water cools the boiler a little
	water = clampf(water, 0.0, 1.0)
	if regulator <= 0.0 and water <= 0.0:
		firing = 0.0


## The automatic fireman holds pressure near the top and the water glass near 3/4.
func _fireman() -> void:
	var target := 0.95 * max_pressure
	var demand := steam_used / steam_rate_max
	firing = clampf(demand + (target - pressure) / (0.1 * max_pressure), 0.0, 1.0)
	if water < 0.65:
		injector_on = true
	elif water > 0.85:
		injector_on = false
