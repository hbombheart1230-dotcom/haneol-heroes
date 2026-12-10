extends "res://tools/sim/game_autopilot.gd"
## 후속 (메인 2026-12-02): 한산 세로 폰 화면 720×1280, 보통, 씨앗 [11, 23, 37, 41, 53, 67, 71, 83, 97, 101, 113, 127], 놓침 20%, 빠르기 x4.


func plan() -> Dictionary:
	return {"stage": "hansan_1592", "difficulty": "normal", "portrait": true, "seeds": [11, 23, 37, 41, 53, 67, 71, 83, 97, 101, 113, 127], "miss": [0.2], "speed": 4}
