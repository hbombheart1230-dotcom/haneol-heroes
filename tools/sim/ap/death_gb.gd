extends "res://tools/sim/game_autopilot.gd"
## 후속 (메인 2026-12-02): 경복궁 죽음 기록 (보스 세션 조건, 배우는 봇), 보통, 씨앗 [2000, 2007, 2014, 2021, 2028, 2035, 2042, 2049, 2056, 2063, 2070, 2077], 놓침 20%, 빠르기 x4.


func plan() -> Dictionary:
	return {"stage": "gyeongbokgung_1433", "difficulty": "normal", "learned": true, "seeds": [2000, 2007, 2014, 2021, 2028, 2035, 2042, 2049, 2056, 2063, 2070, 2077], "miss": [0.2], "speed": 4}
