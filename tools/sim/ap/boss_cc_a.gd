extends "res://tools/sim/game_autopilot.gd"
## 보스 세션 장면 (2026-12-02, probe/tune-v1 바탕): chochungdo 보통, 배우는 봇, 씨앗 [2000, 2007, 2014, 2021, 2028, 2035], 놓침 [0.25, 0.35], 빠르기 x4.


func plan() -> Dictionary:
	return {"stage": "chochungdo", "difficulty": "normal", "learned": true, "seeds": [2000, 2007, 2014, 2021, 2028, 2035], "miss": [0.25, 0.35], "speed": 4}
