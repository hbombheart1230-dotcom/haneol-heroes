class_name BossRushTable
extends Resource
## 대장 바로 (시험판 전용, BossRush): 전장마다 우두머리가 나오는 순간의 평균 경지와 그때까지 고른 패.
## 12-15부터 진짜 게임 자동 조작(tools/sim/game_autopilot.gd, HH_AP_STATE=1)의 우두머리 나오는 순간 상태로 만든다:
## tools/sim/rush_table_from_ap.py (요약은 아래 summarize와 같은 규칙). 예전 길(tests/test_boss_rush_table_sim.gd, GrownHeroes)은
## 시뮬이 고르는 패가 게임과 달라 (순신 막기 패 평균 1.75장 vs 게임 1.1장) 대장 바로가 실제 판보다 셌다.
## 열쇠 "영웅 id/전장 id" → {"level": 평균 경지(반올림), "stacks": {패 id: 단계 수}(패가 씨앗 평균에 가장 가까운 씨앗의 한 벌), "seeds": 씨앗 수, "cards": 진짜 판의 평균 장 수}.

@export var rows: Dictionary = {}


static func key(hero_id: StringName, stage_id: StringName) -> String:
	return "%s/%s" % [hero_id, stage_id]


## 씨앗들의 [경지, {패 id: 단계}]를 한 줄로: 평균 경지(반올림)와 가장 흔한 한 벌 — 패 단계 수가 씨앗 평균에 가장 가까운 씨앗
## (실제로 나온 한 벌을 쓴다). 같으면 경지가 평균에 가까운 씨앗. 예전엔 경지만 봐서 씨앗이 다 같은 경지면 첫 씨앗이 뽑혀
## 드문 한 벌이 들어갔다 (12-15 광개토 요동: 막기·짝 없는 한 벌 → 대장 바로가 실제 판보다 약함).
static func summarize(got: Array) -> Dictionary:
	if got.is_empty():
		return {}
	var sum := 0.0
	var mean := {}
	for g in got:
		sum += float(g[0])
		for id in g[1]:
			mean[String(id)] = float(mean.get(String(id), 0.0)) + float(g[1][id]) / got.size()
	var avg := sum / got.size()
	var best: Array = got[0]
	var best_d := INF
	for g in got:
		var d := 0.0
		for id in mean:
			d += absf(float(_count(g[1], id)) - float(mean[id]))
		if d < best_d - 0.0001 or (absf(d - best_d) <= 0.0001 and absf(float(g[0]) - avg) < absf(float(best[0]) - avg)):
			best = g
			best_d = d
	var stacks := {}
	for id in best[1]:
		stacks[String(id)] = int(best[1][id])
	return {"level": roundi(avg), "stacks": stacks, "seeds": got.size()}


## 그 영웅·전장 줄. 없으면 (원정 조합) 그 전장 주인 줄의 경지에, 패는 그 영웅의 자기 전장 줄 가운데 경지가 가장 가까운 것을 빌린다
## (패는 영웅마다 다르다. 전엔 패 없이 경지만 올라 원정이 모두 턱없이 약했다, 12-26). 그 전장 줄도 없으면 빈 사전.
func row(hero_id: StringName, stage_id: StringName) -> Dictionary:
	var k := key(hero_id, stage_id)
	if rows.has(k):
		return rows[k]
	for other in rows:
		if String(other).ends_with("/" + String(stage_id)):
			var level := int((rows[other] as Dictionary).get("level", 1))
			return {"level": level, "stacks": _own_stacks(hero_id, level)}
	return {}


## 그 영웅의 자기 전장 줄 가운데 경지가 가장 가까운 것의 패 한 벌 (같으면 앞 줄). 줄이 하나도 없으면 빈 벌.
func _own_stacks(hero_id: StringName, level: int) -> Dictionary:
	var best := {}
	var gap := INF
	for k in rows:
		var d := absf(float((rows[k] as Dictionary).get("level", 1)) - level)
		if String(k).begins_with(String(hero_id) + "/") and d < gap:
			gap = d
			best = rows[k]
	return (best.get("stacks", {}) as Dictionary).duplicate()


## 패 사전에서 id (String·StringName 열쇠 둘 다).
static func _count(stacks: Dictionary, id: String) -> int:
	return int(stacks.get(id, stacks.get(StringName(id), 0)))
