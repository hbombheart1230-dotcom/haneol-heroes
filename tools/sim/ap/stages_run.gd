extends "res://tools/sim/game_autopilot.gd"
## 여러 전장을 한 작업에서 (전장 주인 영웅, 또는 HH_AP_HERO로 고른 영웅, 짝 견주기): HH_AP_STAGES=hansan_1592.manchuria_395 (점으로 잇는다). 나머지 환경은 game_autopilot 그대로.
## Actions: scripts=res://tools/sim/ap/stages_run.gd, seed_shards=12, hh_env HH_AP_STAGES=…,HH_AP_SEED_BASE=2000,HH_AP_SEED_N=12,HH_AP_MISS=0,
##   HH_HUMAN=1,HH_AP_LEARNED=1,HH_AP_PORTRAIT=1,HH_FIXED_FPS=240 → 전장마다 씨앗 12판 (물결 → 구역 넘기 → 대장, 진짜 게임).


func _run() -> void:
	if plan().has("learned"):
		SimDodge.LEARNED = bool(plan()["learned"])
	var seeds: Array = plan().get("seeds", _list("HH_AP_SEEDS", [11, 23, 37]))
	for id in OS.get_environment("HH_AP_STAGES").split(".", false):
		_stage = id
		var st := load("res://data/stages/%s.tres" % id) as StageTheme
		var picks := OS.get_environment("HH_AP_HERO").split("-", false)  # 영웅 여럿이면 - 로 (빈 칸 = 전장 주인)
		for pick in (picks if not picks.is_empty() else PackedStringArray([""])):
			await _hero_runs(st, StageSim.hero_of(st, pick), seeds, _list("HH_AP_MISS", [0.0]))
	print("[vs-game] done")
	if current_scene:
		current_scene.queue_free()
	await _wait(5)
	BossSim.reset_globals()
	quit(0)


var _said := 0.0


## 구역을 오래 못 넘으면 까닭을 남긴다 (영웅 자리·난간·닿는 거리·내닫기, 10초마다).
func _tick(m: Node, bot: StageSim, zh: ZoneHop, tally: VsTally, tap: Array, miss: float, r: Dictionary) -> void:
	super(m, bot, zh, tally, tap, miss, r)
	if zh == null or zh.state != ZoneHop.State.AWAIT:
		_said = 0.0
		return
	if float(r.get("_await", 0.0)) < _said + 10.0:
		return
	_said = float(r["_await"])
	var p := bot.player
	print("[hop-wait] %s %.0f초: 영웅 %s 난간 %s 거리 %.0f/%.0f 넘을 뜻 %s 내닫는 중 %s 칸 %d 고르기 %s 주머니 %s 묶임 %s/%s 멈춤 %s" % [_stage, _said, p.global_position.round(),
		zh.plan.nearest_exit(p.global_position), p.global_position.distance_to(zh.plan.nearest_exit(p.global_position)), zh.plan.zone().exit_reach, zh._wants_hop,
		p.is_dashing(), p.dash.charges, m.is_choosing(), m.spawner.pockets.in_pocket(p.global_position), p.cc_guard.rooted(), p.hinder.active(), paused])
