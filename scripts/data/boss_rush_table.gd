class_name BossRushTable
extends Resource
## 대장 바로 (시험판 전용, BossRush): 전장마다 우두머리가 나오는 순간의 평균 경지와 그때까지 고른 패.
## tests/test_boss_rush_table_sim.gd (HH_RUSH_TABLE=1)가 GrownHeroes로 영웅·전장마다 씨앗 여럿을 돌려 만든다.
## 열쇠 "영웅 id/전장 id" → {"level": 평균 경지(반올림), "stacks": {패 id: 단계 수}(평균에 가장 가까운 씨앗의 패), "seeds": 씨앗 수}.

@export var rows: Dictionary = {}


static func key(hero_id: StringName, stage_id: StringName) -> String:
	return "%s/%s" % [hero_id, stage_id]


## 씨앗들의 [경지, {패 id: 단계}]를 한 줄로: 평균 경지(반올림)와 그 평균에 가장 가까운 씨앗의 패 (실제로 나온 한 벌을 쓴다).
static func summarize(got: Array) -> Dictionary:
	if got.is_empty():
		return {}
	var sum := 0.0
	for g in got:
		sum += float(g[0])
	var avg := sum / got.size()
	var best: Array = got[0]
	for g in got:
		if absf(float(g[0]) - avg) < absf(float(best[0]) - avg):
			best = g
	var stacks := {}
	for id in best[1]:
		stacks[String(id)] = int(best[1][id])
	return {"level": roundi(avg), "stacks": stacks, "seeds": got.size()}


## 그 영웅·전장 줄. 없으면 (원정 조합) 그 전장의 다른 영웅 줄의 경지만 (패는 영웅마다 달라 뺀다), 그것도 없으면 빈 사전.
func row(hero_id: StringName, stage_id: StringName) -> Dictionary:
	var k := key(hero_id, stage_id)
	if rows.has(k):
		return rows[k]
	for other in rows:
		if String(other).ends_with("/" + String(stage_id)):
			return {"level": int((rows[other] as Dictionary).get("level", 1)), "stacks": {}}
	return {}
