extends "res://tools/sim/game_autopilot.gd"
## 탐침 (합치지 않음)


func plan() -> Dictionary:
	return {"seeds": [2000, 2007], "miss": [0.4], "portrait": true, "learned": true}


func _run() -> void:
	_limit = 10.0
	super._run()
