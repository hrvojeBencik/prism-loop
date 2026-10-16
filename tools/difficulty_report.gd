extends SceneTree
## Prints how hard each prototype level is for an average player.
## Run: godot --headless --path . -s tools/difficulty_report.gd -- [runs]

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var runs := int(args[0]) if args.size() > 0 else 200
	print("level  win%  stars0/1/2/3      mean★  minFree  time")
	for level in PrototypeLevels.all():
		var r := DifficultySim.evaluate(level, runs, 1000)
		var stars: Array[int] = r["stars"]
		print("%5d  %4.0f  %3d/%3d/%3d/%3d  %5.2f  %7.1f  %5.1f" % [
			level.number, float(r["win_rate"]) * 100.0, stars[0], stars[1], stars[2], stars[3],
			float(r["mean_stars"]), float(r["mean_min_free"]), float(r["mean_time_s"])])
	quit()
