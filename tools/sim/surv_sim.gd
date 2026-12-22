extends "res://tools/sim/game_autopilot.gd"
## 끝없는 싸움 버틴 시간 (메인 12-22: 네 영웅 모두 사람 봇으로 5~8분인지). game_autopilot 판 그대로 + 판마다 [vs-surv] 한 줄.
## Actions: scripts=res://tools/sim/surv_sim.gd, hh_env HH_AP_STAGE=survival_field,HH_AP_HERO=<영웅 id>,HH_AP_LIMIT=900,
##   HH_HUMAN=1,HH_AP_LEARNED=1,HH_AP_PORTRAIT=1,HH_AP_SEED_BASE=…,HH_AP_SEED_N=12,HH_AP_MISS=0.2
## 줄 모으기: tools/sim/surv_report.py (영웅별 버틴 시간 중앙값·5~8분 안 몫).


func _one(st: StageTheme, hero_path: String, s: int, miss: float) -> Dictionary:
	SurvivalSpawn.last = null
	var r: Dictionary = await super(st, hero_path, s, miss)
	var q := SurvivalSpawn.last
	print("[vs-surv] hero %s seed %d miss %d result %s survived %.1f killed %d spawned %d recalled %d level %s" % [
		hero_path.get_file().get_basename(), s, roundi(miss * 100.0), r.get("result", "?"), float(r.get("total", 0.0)),
		q.killed if q else -1, q.spawned if q else -1, q.recalled if q else -1, str(r.get("level", "?"))])
	return r
