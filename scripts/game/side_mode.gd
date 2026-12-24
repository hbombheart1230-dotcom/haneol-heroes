class_name SideMode
extends RefCounted
## 곁 모드 (12-23): 끝없는 싸움(&"endless") · 적장 사냥(&"hunt"). 들어가는 화면·기록·결과·잠금의 한 곳.
## 판 안 흐름은 모드마다 따로: 끝없는 싸움 = SurvivalSpawn (전장의 survival 자료), 적장 사냥 = active를 보고 제 흐름이 켠다.
## 판이 끝나면 finish(main, values)를 한 번 — 기록(SideRecords)과 결과 화면 값(hud.side_result)을 채운다.
## 평소 기록(이긴 전장·연패·가르침 패·으뜸 다섯, RunEnd.record)에는 넣지 않는다.

const ENDLESS := &"endless"
const HUNT := &"hunt"
const ORDER: Array[StringName] = [ENDLESS, HUNT]
const DIR := "res://data/modes/"

## 지금 판의 모드 (평소 판은 &""). 들어가는 화면이 켜고 (start), 전장 목록으로 돌아가면 끈다 (stop).
static var active: StringName = &""
## 결과 화면 "전체판 열기"를 누른 모드: 전장 목록이 열리면 구매 창을 한 번 띄운다 (StageSelectSide.on_open). 없으면 빈 이름.
static var ask_buy: StringName = &""
static var _cache := {}
## 이 판이 도중에 남긴 기록 (checkpoint): {"key", "before": 이 판 전의 기록}. 판이 끝나면 거두고 판 끝 값으로 다시 견준다.
static var _held := {}


static func data(mode: StringName) -> SideModeData:
	if not _cache.has(mode):
		var p := DIR + String(mode) + ".tres"
		_cache[mode] = load(p) as SideModeData if ResourceLoader.exists(p) else null
	return _cache[mode]


## 들어가는 화면에 보일 패 (준비된 것만, 차례대로).
static func shown() -> Array[SideModeData]:
	var out: Array[SideModeData] = []
	for m in ORDER:
		var d := data(m)
		if d and d.ready:
			out.append(d)
	return out


## 이 판의 모드. 켜 둔 값(active)만 믿지 않고 판을 본다 — 도중에 그만두거나 다른 길로 보통 전장에 들어가 active가 남아도
## 그 판이 곁 모드로 잘못 읽히지 않게 (메인 12-23): 끝없는 싸움 = 전장이 그 자료를 가졌나 (시뮬·재기가 전장을 바로 열어도 됨),
## 제 흐름이 있는 모드(적장 사냥) = 켜 뒀고 그 흐름이 on(main)이라고 하나.
static func of(main: Node) -> StringName:
	if main and SurvivalSpawn.on(main):
		return ENDLESS
	var f := flow(active) if active != &"" and active != ENDLESS else null
	return active if f and main and bool(f.on(main)) else &""


## 모드 통째로 잠겼나 (전체판이 없고 맛보기도 없음).
static func locked(mode: StringName) -> bool:
	var d := data(mode)
	return d != null and FullUnlock.enforcing() and not d.free and d.free_steps <= 0


## 이 칸(0부터)이 잠겼나: 전체판이 없으면 앞 free_steps칸까지만.
static func step_locked(mode: StringName, step: int) -> bool:
	var d := data(mode)
	return d != null and FullUnlock.enforcing() and not d.free and step >= d.free_steps


## 이 모드로 판 열기를 건다 (부른 쪽이 판을 다시 시작한다). 준비 안 됐거나 잠겼거나 전장이 없으면 false.
static func start(mode: StringName, hero: HeroData) -> bool:
	var d := data(mode)
	var st := d.stage_for(hero.id) if d and hero else &""
	if d == null or not d.ready or locked(mode) or (st == &"" and flow(mode) == null):
		return false
	active = mode
	_held = {}
	if st == &"":  # 제 흐름이 전장·난이도를 정한다 (부른 쪽이 flow(mode).start(main, hero) → StartFlow.next())
		return true
	GameSettings.stage_id = st
	GameSettings.stage_picked = true
	GameSettings.want_stage_list = false
	GameSettings.replay_start = false
	return true


## 제 흐름 스크립트 (SideModeData.flow_script: static start(main, hero) · result(main)). 없으면 null.
static func flow(mode: StringName) -> Script:
	var d := data(mode)
	return load(d.flow_script) as Script if d and d.flow_script != "" and ResourceLoader.exists(d.flow_script) else null


static func stop() -> void:
	active = &""
	_held = {}


## 켜 둔 모드가 고른 전장(GameSettings.stage_id)을 이번 판의 전장 목록에 넣는다 (RunPick이 판마다 부른다).
## 곁 모드 전장은 영웅 캠페인에 없어 목록에도 없다 — 안 넣으면 그 영웅의 1장으로 되돌아간다 (12-23 촬영에서 잡음).
## 모드가 꺼져 있거나 그 모드의 전장이 아니면 아무것도 안 한다 (보통 전장 그대로).
static func ensure_stage(stages: Array[StageTheme]) -> void:
	var d := data(active)
	var id := GameSettings.stage_id
	if d == null or not GameSettings.stage_picked or id == &"" or HeroRoute.index_of(stages, id) >= 0:
		return
	if d.stage_id != id and not d.stage_by_hero.values().has(String(id)) and d.flow_script == "":
		return
	var p := "res://data/stages/%s.tres" % id
	var st := load(p) as StageTheme if ResourceLoader.exists(p) else null
	if st:
		stages.append(st)


## 결과 화면 "다시 하기": 곁 모드 판이면 덤 패(다시 하기 패) 없이 같은 모드로. 제 흐름이 있으면 그 흐름을 처음부터.
static func replay(main: Node) -> void:
	var mode := of(main)
	if mode == &"":
		return
	GameSettings.replay_start = false
	active = mode
	_held = {}
	var hero: HeroData = main.player.hero if main.player else null
	if flow(mode) and hero:
		flow(mode).start(main, hero)


## 판이 끝났다 (모드 흐름이 한 번 부른다). values는 모드 자료의 order_keys·keep_keys 값 + 덤 ("locked": 잠긴 칸에서 멈춤, "note": 한 줄 더).
## 반환 = hud.side_result에 넣은 것: {"mode", "values", "new", "best", "before"}.
static func finish(main: Node, values: Dictionary) -> Dictionary:
	var mode := of(main)
	var d := data(mode)
	if d == null:
		return {}
	var hero: HeroData = main.player.hero if main and main.player else null
	var guide: bool = main != null and main.get("tutorial_director") != null
	var held := not _held.is_empty()
	if held:  # 도중 기록은 없던 것으로 하고 견준다: 결과 화면의 '새 기록'·앞 기록이 뒤로 갔다 오지 않은 판과 같게
		SideRecords.put_back(_held["key"], _held["before"])
		_held = {}
	var out := {"new": false, "best": {}, "before": {}} if hero == null or guide else SideRecords.submit(d, hero.id, values)
	out["mode"] = mode
	out["values"] = values.duplicate()
	if main and main.get("hud"):
		main.hud.side_result = out
	if bool(out["new"]) or held:
		GameSettings.save_settings()
	return out


## 판 도중에 지금까지의 기록을 남긴다 (전장 나가기 · 앱이 뒤로 감 — 그대로 꺼질 수 있다). 더 좋을 때만 바뀐다. 곁 모드가 아니면 아무것도 안 한다.
static func checkpoint(main: Node) -> void:
	var mode := of(main)
	var d := data(mode)
	var hero: HeroData = main.player.hero if main and main.player else null
	if d == null or hero == null or main.state == null or not main.state.is_playing() or main.tutorial_director != null:
		return
	var values := _values(main, mode)
	if values.is_empty() or float(values.get(d.order_keys[0], 0.0)) <= 0.0:
		return
	var r := SideRecords.submit(d, hero.id, values)
	if not bool(r["new"]):
		return
	if _held.is_empty():
		_held = {"key": SideRecords.key_of(d, hero.id, values), "before": r["before"]}
	GameSettings.save_settings()


## 지금 판의 기록 값. 끝없는 싸움은 여기서 모으고, 제 흐름이 있는 모드(적장 사냥)는 그 흐름의 result(main).
static func _values(main: Node, mode: StringName) -> Dictionary:
	if mode == ENDLESS:
		var q := SurvivalSpawn.last
		return {"t": float(main.state.elapsed), "k": q.killed if q else int(main.state.kills), "r": maxi(q.at_round, 0) + 1 if q else 0}  # 몇째 바퀴에서 쓰러졌나 (첫 바퀴 = 1, 12-23 사진에 "0바퀴")
	return flow(mode).result(main) if flow(mode) else {}


## 판 끝 (RunEnd.record 맨 앞): 곁 모드 판이면 평소 기록 대신 여기서 끝낸다 → true.
static func on_run_end(main: Node) -> bool:
	var mode := of(main)
	if mode == &"":
		return false
	var values := _values(main, mode)
	if not values.is_empty():
		finish(main, values)
	return true
