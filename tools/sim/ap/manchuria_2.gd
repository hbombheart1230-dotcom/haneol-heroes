extends "res://tools/sim/game_autopilot.gd"
## 진짜 게임 판 자동 조작 묶음 (game_autopilot.gd): manchuria_395 씨앗 [71, 83, 97, 101, 113, 127], 놓침 [0.0, 0.2], 빠르기 x4.


func plan() -> Dictionary:
	return {"stage": "manchuria_395", "seeds": [71, 83, 97, 101, 113, 127], "miss": [0.0, 0.2], "speed": 4}
