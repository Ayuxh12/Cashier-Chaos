extends RefCounted

# Local leaderboard. No autoload or scene node needed.
const SAVE_PATH := "user://high_scores.cfg"
const LIMIT := 5


static func load_scores() -> Array[Dictionary]:
	var scores: Array[Dictionary] = []
	var config := ConfigFile.new()
	if not FileAccess.file_exists(SAVE_PATH):
		return scores
	if config.load(SAVE_PATH) != OK:
		push_warning("Could not read the local leaderboard.")
		return scores
	var stored: Variant = config.get_value("leaderboard", "entries", [])
	if not (stored is Array):
		return scores
	for entry in stored:
		if not (entry is Dictionary):
			continue
		var valid := true
		for field in ["score", "served", "cancelled", "revenue"]:
			if typeof(entry.get(field)) != TYPE_INT:
				valid = false
				break
			if int(entry[field]) < 0:
				valid = false
				break
		if valid:
			scores.append({
				"score": int(entry["score"]),
				"served": int(entry["served"]),
				"cancelled": int(entry["cancelled"]),
				"revenue": int(entry["revenue"])
			})
	return rank_scores(scores)


static func rank_scores(scores: Array[Dictionary]) -> Array[Dictionary]:
	# Stable insertion order for exact ties. Score is primary, revenue secondary.
	var ranked: Array[Dictionary] = []
	for entry in scores:
		var insert_at := ranked.size()
		for i in range(ranked.size()):
			var other := ranked[i]
			if int(entry["score"]) > int(other["score"]) or (int(entry["score"]) == int(other["score"]) and int(entry["revenue"]) > int(other["revenue"])):
				insert_at = i
				break
		ranked.insert(insert_at, entry)
		if ranked.size() > LIMIT:
			ranked.pop_back()
	return ranked


static func record_shift(score: int, served: int, cancelled: int, revenue: int) -> Dictionary:
	var scores := load_scores()
	var new_best := scores.is_empty()
	if not scores.is_empty():
		new_best = score > int(scores[0]["score"])
	var entry := {
		"score": maxi(0, score),
		"served": maxi(0, served),
		"cancelled": maxi(0, cancelled),
		"revenue": maxi(0, revenue)
	}
	scores.append(entry)
	scores = rank_scores(scores)
	var config := ConfigFile.new()
	config.set_value("leaderboard", "entries", scores)
	var error := config.save(SAVE_PATH)
	if error != OK:
		push_warning("Could not save high scores: " + str(error))
	return {"saved": error == OK, "new_best": new_best and error == OK, "best": int(scores[0]["score"])}
