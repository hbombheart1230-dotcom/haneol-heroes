extends "res://tools/sim/game_autopilot.gd"
## 보스 세션 장면 (2026-12-02, probe/tune-v1 바탕): chochungdo 보통, 배우는 봇, 씨앗 [2042, 2049, 2056, 2063, 2070, 2077], 놓침 [0.25, 0.35], 빠르기 x4.


func plan() -> Dictionary:
	return {"stage": "chochungdo", "difficulty": "normal", "learned": true, "seeds": [2042, 2049, 2056, 2063, 2070, 2077], "miss": [0.25, 0.35], "speed": 4}
