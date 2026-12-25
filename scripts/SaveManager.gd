class_name SaveManager
extends RefCounted

const SAVE_PATH := "user://neon_ascent_save.json"

var best_score: int = 0
var best_height: int = 0
var muted: bool = false


func load_data() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var text := f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) == TYPE_DICTIONARY:
		best_score = int(parsed.get("best_score", 0))
		best_height = int(parsed.get("best_height", 0))
		muted = bool(parsed.get("muted", false))


func save_data() -> void:
	var payload := {
		"best_score": best_score,
		"best_height": best_height,
		"muted": muted,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(payload))
	f.close()


func submit_run(score: int, height_m: int) -> bool:
	var is_new_best := false
	if score > best_score:
		best_score = score
		is_new_best = true
	if height_m > best_height:
		best_height = height_m
	save_data()
	return is_new_best
