class_name TitleRules
extends RefCounted
## 칭호 고르는 셈 (순수 로직, 12-24 사용자 '중간 안'): 이긴 판의 기록(ctx)에서 되는 칭호를 가리고, 판 끝에 한 줄로 보일 것·다음에 노릴 것을 정한다.
## 새로 재는 것 없음 — RunRecords·HitLog·DefeatLesson·hero_cleared 값을 RunEnd가 ctx에 담아 준다. 능력치 없음.
## ctx: level, f(쓰러짐), x(맞음), rank(-1 밖), nofall, nohit, first_win, prev_t(앞 최고 시간, 0 없음), t, heroes(이긴 영웅 수),
##      stages(한 영웅이 이긴 전장 가장 많은 수), hero(StringName), hero_hell(그 영웅이 지옥 전장을 다 이김).


static func met(d: TitleDef, ctx: Dictionary) -> bool:
	var lv := int(ctx.get("level", 0))
	match d.kind:
		&"first_carve":
			return int(ctx.get("rank", -1)) >= 0
		&"first_win":
			return bool(ctx.get("first_win", false))
		&"rose":
			return int(ctx.get("f", 0)) >= 1
		&"falls":
			return int(ctx.get("f", 0)) >= d.amount
		&"at_once":
			return bool(ctx.get("nofall", false))
		&"no_hit":
			return bool(ctx.get("nohit", false)) and lv == d.level
		&"first_place":
			return int(ctx.get("rank", -1)) == 0
		&"beat_self":
			var p := float(ctx.get("prev_t", 0.0))
			return p > 0.0 and p - float(ctx.get("t", 0.0)) >= float(d.amount)
		&"heroes":
			return int(ctx.get("heroes", 0)) >= d.amount
		&"stages":
			return int(ctx.get("stages", 0)) >= d.amount
		&"hell_win":
			return lv >= 2
		&"hero_hell":
			return lv >= d.level and d.hero == StringName(ctx.get("hero", &"")) and bool(ctx.get("hero_hell", false))  # 지옥 판에서만 (나중 보통 판에 다시 뜨지 않게)
	return false


## 이 판에서 되는 칭호들 (목록 순서).
static func satisfied(list: TitleList, ctx: Dictionary) -> Array[TitleDef]:
	var out: Array[TitleDef] = []
	if list == null:
		return out
	for d in list.titles:
		if met(d, ctx):
			out.append(d)
	return out


## 판 끝에 보일 하나: 새로 딴 것 중 가장 귀한 것, 새것이 없으면 된 것 중 가장 귀한 것 (조용히). 없으면 null. {"def", "is_new"}.
static func pick(list: TitleList, ctx: Dictionary, earned: Array) -> Dictionary:
	var ok := satisfied(list, ctx)
	var best: TitleDef = null
	var fresh := false
	for d in ok:
		var is_new := not earned.has(String(d.id))
		if best == null or (is_new and not fresh) or (is_new == fresh and d.rank > best.rank):
			best = d
			fresh = is_new
	return {} if best == null else {"def": best, "is_new": fresh}


## 다음에 노릴 것 하나: 목록 순서로 처음 못 딴 것. 닫힌 난이도(전체판이 아닐 때)의 칭호는 권하지 않는다. locked = 칭호 -> 지금 닿을 수 없음(닫힘).
static func next_goal(list: TitleList, earned: Array, locked: Callable) -> TitleDef:
	if list == null:
		return null
	for d in list.titles:
		if earned.has(String(d.id)):
			continue
		if bool(locked.call(d)):
			continue
		return d
	return null
