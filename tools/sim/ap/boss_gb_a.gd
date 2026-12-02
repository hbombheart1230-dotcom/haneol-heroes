extends "res://tools/sim/game_autopilot.gd"
## 보스 세션 장면 (2026-12-02, probe/tune-v1 바탕): gyeongbokgung_1433 보통, 배우는 봇, 씨앗 [2000, 2007, 2014, 2021, 2028, 2035], 놓침 [0.1, 0.2], 빠르기 x4.


func plan() -> Dictionary:
	return {"stage": "gyeongbokgung_1433", "difficulty": "normal", "learned": true, "seeds": [2000, 2007, 2014, 2021, 2028, 2035], "miss": [0.1, 0.2], "speed": 4}
