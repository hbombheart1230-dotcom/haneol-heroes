extends "res://tools/sim/game_autopilot.gd"
## 진짜 게임 판 자동 조작 묶음 (game_autopilot.gd, 보스 세션 부탁 2026-12-02): chochungdo normal 씨앗 [11, 23, 37, 41, 53, 67], 놓침 0·20%, 빠르기 x4.


func plan() -> Dictionary:
	return {"stage": "chochungdo", "difficulty": "normal", "seeds": [11, 23, 37, 41, 53, 67], "miss": [0.0, 0.2], "speed": 4}
