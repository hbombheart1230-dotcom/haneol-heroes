class_name UnsavedProgress
extends RefCounted
## 진행 파일을 잠깐 못 읽은 실행(GameSettings.save_blocked)에서 그사이 쌓인 기록을, 파일이 다시 읽혔을 때 파일 값과 합친다 (12-24).
## 전에는 다시 읽는 순간 파일 값이 메모리를 덮어, 그 실행에서 이긴 전장이 사라졌다.
## 늘기만 하는 것(이긴 전장·가장 좋은 기록·본 안내)만 합치고, 설정(소리 크기 등)은 파일 것을 쓴다.
## 앱을 켠 채 못 읽은 것이면 메모리와 파일이 같은 기록이라, 몇 번 합쳐도 결과가 같다.

const LISTS := [&"cleared_stages", &"lesson_skip_wins", &"seen_stories", &"tutorial_seen_heroes", &"tips_seen", &"hero_unlock_seen"]
const LIST_DICTS := [&"hero_cleared", &"level_cleared"]


## 지금 메모리의 기록 (GameSettings.load_settings가 파일 값을 넣기 전에 부른다).
static func take() -> Dictionary:
	var gs: Script = GameSettings
	var out := {}
	for k: StringName in LISTS:
		out[k] = PackedStringArray(gs.get(k))
	for k: StringName in LIST_DICTS + [&"stage_records", &"run_records"]:
		out[k] = (gs.get(k) as Dictionary).duplicate(true)
	out[&"hero_id"] = GameSettings.hero_id if GameSettings.hero_picked else &""
	out[&"stage_id"] = GameSettings.stage_id if GameSettings.stage_picked else &""
	out[&"unlock_pending"] = GameSettings.hero_unlock_pending
	return out


## 파일 값이 들어간 메모리에 kept를 합친다 (저장은 부른 쪽).
static func merge(kept: Dictionary) -> void:
	var gs: Script = GameSettings
	for k: StringName in LISTS:
		gs.set(k, joined(PackedStringArray(gs.get(k)), kept[k]))
	for hero: String in kept[&"hero_cleared"]:  # 깬 수는 파일에 없던 전장만큼만 는다 (RunEnd.apply와 같은 셈)
		var had := PackedStringArray(GameSettings.hero_cleared.get(hero, PackedStringArray()))
		var more := joined(had, PackedStringArray(kept[&"hero_cleared"][hero])).size() - had.size()
		if more > 0:
			GameSettings.hero_clears[hero] = int(GameSettings.hero_clears.get(hero, 0)) + more
	for k: StringName in LIST_DICTS:
		var into: Dictionary = gs.get(k)
		for key: Variant in kept[k]:
			into[key] = joined(PackedStringArray(into.get(key, PackedStringArray())), PackedStringArray(kept[k][key]))
	for key: String in kept[&"stage_records"]:
		var r: Dictionary = kept[&"stage_records"][key]
		var at := key.split("/")
		var t := float(r.get("time", 0.0))
		GameSettings.record_run(StringName(at[0]), StringName(at[1] if at.size() > 1 else ""), int(r.get("level", 0)), t > 0.0, t)
	_merge_runs(GameSettings.run_records, kept[&"run_records"])
	if kept[&"hero_id"] != &"":  # 이번 실행에서 고른 영웅·전장은 그대로 이어 간다
		GameSettings.hero_id = kept[&"hero_id"]
	if kept[&"stage_id"] != &"":
		GameSettings.stage_id = kept[&"stage_id"]
	if GameSettings.hero_unlock_pending == "" and not GameSettings.heroes_all_open:  # 파일 쪽이 이미 다 열렸으면 새 영웅이 아니다
		GameSettings.hero_unlock_pending = kept[&"unlock_pending"]


## 순수: a 뒤에 b의 새것만 붙인다.
static func joined(a: PackedStringArray, b: PackedStringArray) -> PackedStringArray:
	var out := a.duplicate()
	for s in b:
		if not out.has(s):
			out.append(s)
	return out


## 순수: 깬 시간 기록(RunRecords 꼴)과 곁 모드 기록(SideRecords 꼴)을 into에 합친다.
static func _merge_runs(into: Dictionary, more: Dictionary) -> void:
	for part: String in ["board", "best", SideRecords.ROOT]:
		if not (into.get(part) is Dictionary):
			into[part] = {}
	var boards: Dictionary = more.get("board", {})
	for key: String in boards:
		into["board"][key] = _top(into["board"].get(key, []), boards[key])
	var bests: Dictionary = more.get("best", {})
	for key: String in bests:
		into["best"][key] = _best(into["best"].get(key, {}), bests[key])
	var sides: Dictionary = more.get(SideRecords.ROOT, {})
	for key: String in sides:
		var d := SideMode.data(StringName(key.get_slice("/", 0)))
		if d and d.better(sides[key], into[SideRecords.ROOT].get(key, {})):
			into[SideRecords.ROOT][key] = sides[key]
	if more.has("initials"):
		into["initials"] = more["initials"]


## 으뜸 다섯: 같은 판(영웅·시간·쓰러짐·맞음이 같음)은 하나로 — 이니셜은 나중에 새긴 쪽(b).
static func _top(a: Array, b: Array) -> Array:
	var out := b.duplicate(true)
	for e: Dictionary in a:
		if not b.any(func(x: Dictionary) -> bool: return _same_run(x, e)):
			var at := RunRecords.rank_in(out, float(e.get("t", INF)))
			if at >= 0:
				out = RunRecords.inserted(out, e, at)
	return out


static func _same_run(x: Dictionary, y: Dictionary) -> bool:
	return x.get("h") == y.get("h") and x.get("f") == y.get("f") and x.get("x") == y.get("x") \
		and is_equal_approx(float(x.get("t", 0.0)), float(y.get("t", 0.0)))


## 개인 기록: 빠른 시간, 안 맞음은 어느 쪽이든. '첫 도전에 이김'은 앞 기록(파일)이 있으면 그것을 따른다 (못 읽은 실행은 처음인지 모른다).
static func _best(file: Dictionary, now: Dictionary) -> Dictionary:
	if file.is_empty():
		return now
	return {"t": minf(float(file.get("t", INF)), float(now.get("t", INF))), "nofall": bool(file.get("nofall", false)),
		"nohit": bool(file.get("nohit", false)) or bool(now.get("nohit", false))}
