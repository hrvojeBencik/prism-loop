extends SceneTree
## Gives each level its designed belt speed, checks it is winnable with DifficultySim (slowing it
## when it is not), records the measured stars and writes data/levels/level_NNN.tres.
## Run: godot --headless --path . -s tools/build_levels.gd

const RUNS := 40
const SEED := 2000
const MIN_SPEED := 1.2
const SPEED_STEP := 0.1
const FEED_INTERVAL := 0.4
const TIMED_SLACK := 1.3


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://data/levels"))
	for n in range(1, LevelCatalog.COUNT + 1):
		var best: LevelData = null
		var best_result := {}
		if n == 1:
			best = LevelCatalog.make(1, 1.6, 0.9)
			best_result = DifficultySim.evaluate(best, RUNS, SEED)
		else:
			# Speed follows the designed curve; the simulator only slows a level that is not winnable.
			var speed := LevelCatalog.belt_speed(n)
			best = LevelCatalog.make(n, speed, FEED_INTERVAL)
			best_result = DifficultySim.evaluate(best, RUNS, SEED)
			while float(best_result["win_rate"]) < 0.6 and speed > MIN_SPEED:
				speed -= SPEED_STEP
				best = LevelCatalog.make(n, speed, FEED_INTERVAL)
				best_result = DifficultySim.evaluate(best, RUNS, SEED)
			if LevelCatalog.entry(n)["timed"]:
				var seconds := ceilf(float(best_result["mean_time_s"]) * TIMED_SLACK)
				best.timed_bins = {n % best.colors.size(): seconds}
				best_result = DifficultySim.evaluate(best, RUNS, SEED)
		best.measured_stars = best_result["mean_stars"]
		best.measured_win_rate = best_result["win_rate"]
		ResourceSaver.save(best, LevelLoader.path(n))
		print("level %2d speed %.1f target %.2f stars %.2f win %3.0f%%" % [n, best.belt_speed, best.target_stars, best.measured_stars, best.measured_win_rate * 100.0])
	quit()
