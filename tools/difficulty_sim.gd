class_name DifficultySim
extends RefCounted
## Plays a level headless with HumanBot and reports how hard it is.

const DT := 1.0 / 60.0
const MAX_S := 300.0


static func play_once(data: LevelData, bot: HumanBot) -> Dictionary:
	var sim := GameSim.new(data)
	var now := 0.0
	while sim.state == GameSim.State.PLAYING and now < MAX_S:
		for i in bot.update(sim, now):
			sim.tap(bot.direction)
		sim.step(DT)
		now += DT
	var won := sim.state == GameSim.State.WON
	return {
		"won": won,
		"stars": GameSim.stars_for_misses(sim.misses, sim.total_items()) if won else 0,
		"min_free": sim.min_free,
		"time_s": now,
	}


static func evaluate(data: LevelData, runs: int, seed: int, reaction_s := 0.25,
		mistap_chance := 0.10, hesitate_chance := 0.10) -> Dictionary:
	var wins := 0
	var stars: Array[int] = [0, 0, 0, 0]
	var star_sum := 0
	var free_sum := 0
	var time_sum := 0.0
	for i in runs:
		var bot := HumanBot.new(seed + i, reaction_s, mistap_chance, hesitate_chance)
		var result := play_once(data, bot)
		var won: bool = result["won"]
		var run_stars: int = result["stars"]
		var run_free: int = result["min_free"]
		var run_time: float = result["time_s"]
		if won:
			wins += 1
		stars[run_stars] += 1
		star_sum += run_stars
		free_sum += run_free
		time_sum += run_time
	return {
		"runs": runs,
		"win_rate": float(wins) / runs,
		"stars": stars,
		"mean_stars": float(star_sum) / runs,
		"mean_min_free": float(free_sum) / runs,
		"mean_time_s": time_sum / runs,
	}
