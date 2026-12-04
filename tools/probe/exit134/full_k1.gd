extends "res://tools/sim/game_autopilot.gd"
## 탐침 (합치지 않음)


func plan() -> Dictionary:
	return {"seeds": [2000], "miss": [0.4], "portrait": true, "learned": true, "speed": 1}


func _run() -> void:
	_limit = 100.0
	super._run()
