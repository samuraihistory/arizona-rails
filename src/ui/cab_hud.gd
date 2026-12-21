extends CanvasLayer
## Milestone 1 placeholder HUD: speed and distance. Full cab dashboard in Milestone 2.

const MPS_TO_MPH := 2.236936
const M_TO_MI := 0.000621371

@onready var readout: Label = $Panel/Readout


func show_state(s: float, v: float, length: float) -> void:
	readout.text = "%3d mph     %.2f / %.2f mi     [C] camera" % [
		roundi(v * MPS_TO_MPH), s * M_TO_MI, length * M_TO_MI]
