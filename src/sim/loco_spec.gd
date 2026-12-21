class_name LocoSpec
extends RefCounted
## Locomotive and consist numbers in SI units, read from data/locomotives/*.json.

const T_TO_KG := 1000.0
const MPH_TO_MPS := 0.44704

var id := ""
var mass_kg := 0.0
var max_tractive_n := 0.0
var power_w := 0.0
var max_speed_mps := 0.0
var power_notches := 5
var brake_notches := 8
var service_brake_mps2 := 1.0
var emergency_brake_mps2 := 1.3
var rolling_resistance := 0.002
var aero_drag := 8.0
var units := 1              ## locomotives in the train
var cars := 0               ## cars behind them
var unit_length_m := 18.0
var car_length_m := 15.0
var kind := "diesel"
var raw: Dictionary = {}    ## the locomotive's data, for models that need more (steam)
var loco_model := "hood_unit"
var car_model := "tank_car"


static func from_dict(d: Dictionary) -> LocoSpec:
	var s := LocoSpec.new()
	s.id = d.get("id", "")
	s.mass_kg = (float(d["mass_t"]) + float(d.get("consist_mass_t", 0))) * T_TO_KG
	s.max_tractive_n = float(d["max_tractive_effort_kn"]) * 1000.0
	s.power_w = float(d["power_kw"]) * 1000.0
	s.max_speed_mps = float(d["max_speed_mph"]) * MPH_TO_MPS
	s.power_notches = int(d["power_notches"])
	s.brake_notches = int(d["brake_notches"])
	s.service_brake_mps2 = float(d["max_service_brake_mps2"])
	s.emergency_brake_mps2 = float(d["emergency_brake_mps2"])
	s.rolling_resistance = float(d.get("rolling_resistance", 0.002))
	s.aero_drag = float(d.get("aero_drag_n_per_mps2", 8.0))
	s.kind = d.get("kind", "diesel")
	s.loco_model = d.get("model", "hood_unit")
	s.raw = d
	return s


## A whole train: `units` locomotives working together plus `cars` cars.
## Pulling power and tractive effort add up; braking is per tonne (every car is braked).
static func from_consist(loco: Dictionary, n_units: int, car: Dictionary, n_cars: int) -> LocoSpec:
	var s := from_dict(loco)
	var loco_t := float(loco["mass_t"])
	var car_t := float(car.get("gross_t", 0.0)) if n_cars > 0 else 0.0
	s.units = n_units
	s.cars = n_cars
	s.mass_kg = (loco_t * n_units + car_t * n_cars) * T_TO_KG
	s.max_tractive_n *= n_units
	s.power_w *= n_units
	s.unit_length_m = float(loco.get("length_m", 18.0))
	s.car_length_m = float(car.get("length_m", 15.0)) if n_cars > 0 else 0.0
	s.car_model = car.get("model", "tank_car") if n_cars > 0 else ""
	# Air drag grows slowly with train length; the lead unit takes most of it.
	s.aero_drag *= 1.0 + 0.1 * (n_units - 1 + n_cars)
	return s


static func validate_car(d: Dictionary) -> PackedStringArray:
	var errors := PackedStringArray()
	for key in ["id", "name", "gross_t", "length_m"]:
		if not d.has(key):
			errors.append("missing '%s'" % key)
	if d.has("gross_t") and float(d["gross_t"]) <= 0.0:
		errors.append("'gross_t' must be positive")
	return errors


func train_length_m() -> float:
	return units * unit_length_m + cars * car_length_m


static func validate(d: Dictionary) -> PackedStringArray:
	var errors := PackedStringArray()
	for key in ["id", "name", "kind", "mass_t", "max_tractive_effort_kn", "power_kw", "max_speed_mph",
			"power_notches", "brake_notches", "max_service_brake_mps2", "emergency_brake_mps2"]:
		if not d.has(key):
			errors.append("missing '%s'" % key)
	for key in ["mass_t", "max_tractive_effort_kn", "power_kw", "max_speed_mph",
			"power_notches", "brake_notches", "max_service_brake_mps2", "emergency_brake_mps2"]:
		if d.has(key) and (typeof(d[key]) not in [TYPE_INT, TYPE_FLOAT] or float(d[key]) <= 0.0):
			errors.append("'%s' must be a positive number" % key)
	if d.get("kind", "") == "steam":
		errors.append_array(SteamModel.validate(d))
	return errors
