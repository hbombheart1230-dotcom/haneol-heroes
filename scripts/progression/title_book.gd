class_name TitleBook
extends RefCounted
## 딴 칭호 기록과 판 끝 한 줄 (TitleRules 위에): 딴 목록은 GameSettings.run_records["titles"] (옛 저장엔 칸이 없다 = 빈 목록, 그대로 열린다).
## 판 끝에 RunEnd가 award를 불러 결과 기록(r)에 title·title_new·goal을 넣는다. 봇·시뮬은 RunRecords.recording이 꺼져 있어 부르지 않는다.


static func earned() -> Array:
	var v = GameSettings.run_records.get("titles", [])
	return (v as Array).duplicate() if v is Array else []


static func _add(ids: Array) -> void:
	var cur := earned()
	for id in ids:
		if not cur.has(id):
			cur.append(id)
	GameSettings.run_records["titles"] = cur


## 판 끝: 되는 칭호를 모두 기록하고, 보일 한 줄·다음 목표를 r에 넣는다 (저장은 부른 쪽).
static func award(ctx: Dictionary, r: Dictionary, list: TitleList = null) -> void:
	var l := list if list else TitleList.get_default()
	var had := earned()
	var shown := TitleRules.pick(l, ctx, had)
	_add(TitleRules.satisfied(l, ctx).map(func(d: TitleDef) -> String: return String(d.id)))
	if not shown.is_empty():
		r["title"] = (shown["def"] as TitleDef).title
		r["title_new"] = bool(shown["is_new"])
	var goal := TitleRules.next_goal(l, earned(), unreachable)
	if goal:
		r["goal"] = goal.title


## 지금 노릴 만한 칭호 이름 하나 ("" = 없음). 진 판 결과 화면의 '다음에 노릴 것'.
static func goal_text(list: TitleList = null) -> String:
	var g := TitleRules.next_goal(list if list else TitleList.get_default(), earned(), unreachable)
	return g.title if g else ""


## 지금 닿을 수 없는 칭호 (권하지 않는다): 전체판 전에 닫힌 난이도, 닫힌 원정(한 영웅 열두 전장은 다른 영웅의 전장까지 이겨야 함).
static func unreachable(d: TitleDef) -> bool:
	if d.level > 0 and FullUnlock.difficulty_locked(d.level):
		return true
	return d.kind == &"stages" and d.amount > 3 and FullUnlock.expedition_locked()


## 이긴 판의 기록 r(RunRecords.submit 결과)과 앞 개인 기록 prev로 ctx를 만든다 (판정에 필요한 값만, 새로 재는 것 없음).
static func ctx_for(hero: HeroData, level: int, r: Dictionary, prev: Dictionary) -> Dictionary:
	var stages := 0
	var heroes := 0
	for h in GameSettings.hero_cleared.keys():
		var n := PackedStringArray(GameSettings.hero_cleared[h]).size()
		stages = maxi(stages, n)
		heroes += 1 if n > 0 else 0
	var all_hell := hero.campaign != null and not hero.campaign.ids().is_empty()
	if all_hell:
		var done := DifficultyUnlock.cleared_at(hero.id, 2)
		for id in hero.campaign.ids():
			all_hell = all_hell and done.has(String(id))
	return {"level": level, "f": int(r.get("f", 0)), "x": int(r.get("x", 0)), "rank": int(r.get("rank", -1)),
		"nofall": bool(r.get("nofall", false)), "nohit": bool(r.get("nohit", false)), "first_win": prev.is_empty(),
		"prev_t": float(prev.get("t", 0.0)), "t": float(r.get("t", 0.0)), "heroes": heroes, "stages": stages,
		"hero": hero.id, "hero_hell": all_hell}
