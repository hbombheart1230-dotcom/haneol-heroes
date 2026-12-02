extends "res://tools/sim/game_autopilot.gd"
## 진짜 게임 판 자동 조작 묶음 (game_autopilot.gd): hansan_1592 씨앗 [131, 139, 149, 151, 157, 163], 놓침 [0.0, 0.2], 빠르기 x4.


func plan() -> Dictionary:
	return {"stage": "hansan_1592", "seeds": [131, 139, 149, 151, 157, 163], "miss": [0.0, 0.2], "speed": 4}
