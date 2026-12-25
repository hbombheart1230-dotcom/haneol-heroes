extends "res://tools/sim/game_autopilot.gd"
## 적이 몰리는 정도 재기 (CrowdTally): 환경은 game_autopilot 그대로 (HH_AP_STAGE, HH_AP_RUSH=1 …).
## HH_AP_CROWD = 쉬는 적 고리 값 바꿔 재기 (메모리만): off = 끔 (전), 아니면 글자+값을 _로 (h150_l0.8), 비면 자료 그대로.

var _crowd: CrowdTally


## 글자 → 값: h 고리 거리 · r 뒷줄 · b 물러나는 몫 · l 공격권 앞당김 · t 공격권 수 · g 고리 간격 · w 기다리는 걸음 · s 졸병 예고 사이 · k 맞은 뒤 머무는 초.
const KEYS := {"h": &"hold_radius", "r": &"rest_row", "b": &"rest_back_k", "l": &"token_lead", "t": &"max_melee_tokens", "g": &"ring_gap", "w": &"wait_speed_k", "s": &"grunt_start_gap", "k": &"rest_hit_stay"}


func _initialize() -> void:
	var v := OS.get_environment("HH_AP_CROWD")
	var ai: EnemyAIData = Enemy.AI
	if v == "off":
		ai.rest_ring_level = -1
		ai.grunt_start_gap = 0.0
	else:
		for kv in v.split("_", false):
			if not KEYS.has(kv[0]):
				push_error("[crowd] 없는 값 %s" % kv)
				quit(1)
				return
			var num := float(kv.substr(1))
			ai.set(KEYS[kv[0]], int(num) if kv[0] == "t" else num)
	print("[crowd-set] '%s' ring %d hold %.0f row %.0f back %.2f lead %.2f tokens %d walk %.2f gap %.2f" % [v, ai.rest_ring_level, ai.hold_radius, ai.rest_row,
		ai.rest_back_k, ai.token_lead, ai.max_melee_tokens, ai.wait_speed_k, ai.grunt_start_gap])
	super()


func _one(st: StageTheme, hero_path: String, s: int, miss: float) -> Dictionary:
	_crowd = null
	var r: Dictionary = await super(st, hero_path, s, miss)
	if _crowd:
		_crowd.finish("%s/%s %s" % [_stage, hero_path.get_file().get_basename(), r["result"]], s, float(r["total"]), int(current_scene.state.kills))
	return r


func _tick(m: Node, bot: StageSim, zh: ZoneHop, tally: VsTally, tap: Array, miss: float, r: Dictionary) -> void:
	if _crowd == null:
		_crowd = CrowdTally.begin(self, bot.player)
	super(m, bot, zh, tally, tap, miss, r)
