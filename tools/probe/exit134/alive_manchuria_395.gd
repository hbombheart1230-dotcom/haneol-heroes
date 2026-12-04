extends "res://tools/sim/game_autopilot.gd"
## 탐침 (게임 쪽 확인): 진짜 판을 하다 장면을 내리지 않고, 시험 시계만 풀고 바로 끝낸다 (폰에서 판 중 종료와 같은 모양)


func _run() -> void:
	_stage = "manchuria_395"
	_limit = 60.0
	SimDodge.LEARNED = true
	var theme := load("res://data/stages/manchuria_395.tres") as StageTheme
	await _one(theme, StageSim.hero_of(theme), 2000, 0.0)
	GameTime.clock = Callable()
	EnemyAttack.clock = Callable()
	DashStyleRunner.clock = Callable()
	print("[probe] alive quit, scene %s hops %s" % [current_scene != null, "?"])
	quit(0)
