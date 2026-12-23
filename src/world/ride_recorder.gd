class_name RideRecorder
extends Node
## Records a cab ride as numbered PNG frames for the video mode: moves the
## train a fixed distance per frame (constant speed), with every overlay
## hidden, and writes ride.json mapping each frame to its track position s.
##   --record=<dir> --record_from=<m> --record_to=<m> [--record_mph=10] [--record_fps=24]

var main: Node
var out_dir := ""
var s_from := 0.0
var s_to := 0.0
var mph := 10.0
var fps := 24.0


func start() -> void:
	DirAccess.make_dir_recursive_absolute(out_dir)
	var train: Train = main.train
	train.set_physics_process(false)        # the recorder moves the train, not the sim
	train.set_process_unhandled_input(false)
	for layer in [main.cab, main.approach, main.history_card, main.stop_card, main.captions, main.perf]:
		layer.visible = false
	main.history_card.layer = -100
	main.vignette.camera = null             # the cab frame shading is added in the game, not baked in
	main.film_grade.visible = false
	main.film_grade.set_process(false)
	var step := mph * 0.44704 / fps
	var n := int((s_to - s_from) / step) + 1
	# Let the world settle (shader compile, streaming) before the first frame.
	train.sim.s = s_from
	train._place()
	for i in 4:
		await RenderingServer.frame_post_draw
	var frames := []
	for i in n:
		var s := s_from + i * step
		train.sim.s = s
		train._place()
		await RenderingServer.frame_post_draw          # the frame drawn with the train moved
		main.get_viewport().get_texture().get_image().save_png("%s/frame_%05d.png" % [out_dir, i])
		frames.append(snappedf(s, 0.001))
		if i % 100 == 0:
			print("recorded %d / %d (s = %.1f m)" % [i, n, s])
	var meta := {"era": Game.selected_era, "s_from": s_from, "s_to": s_from + (n - 1) * step,
		"mph": mph, "fps": fps, "meters_per_frame": step, "frames": n, "s": frames,
		"note": "Frame i shows the cab view with the front of the train at s[i]."}
	var f := FileAccess.open(out_dir + "/ride.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(meta, " "))
	f.close()
	print("ride recorded: %d frames in %s" % [n, out_dir])
	main.get_tree().quit()
