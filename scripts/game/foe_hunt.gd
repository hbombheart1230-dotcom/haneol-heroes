class_name FoeHunt
extends RefCounted
## 적장 사냥 (전체판의 덤 싸움): 영웅의 전장 셋을 이어 정예 → 중장 → 대장 아홉 칸. 지면 거기서 끝, 다시 하면 첫 칸부터.
## 전장을 넘어갈 때는 '다시 하기'와 같이 장면을 새로 연다 (앞 대장의 장치·예고·정적 상태가 남지 않게).
## 그 사이 영웅의 경지·패·체력·시간은 carry에 담아 넘긴다 (FoeHuntCarry). 켬은 저장하지 않는다.
## 들어가는 화면이 start(), 결과 화면이 result()를 부른다.

const PATH := "res://data/runs/foe_hunt.tres"
const MODE := &"hunt"

static var _active := false
static var hero_id: StringName = &""
static var difficulty_id: StringName = &""
static var stages: Array[StringName] = []
static var stage_index := 0
static var carry := {}
static var last_result := {}
## 판이 끝나 결과가 정해진 때 (기록 저장이 듣는다): func(result: Dictionary).
static var on_result: Callable


static func data() -> FoeHuntData:
	return load(PATH) as FoeHuntData


static func on() -> bool:
	return _active


## 사냥 시작: 첫 전장과 난이도를 정한다 (난이도는 첫 전장에서 열린 것, 끝까지 그대로). 이어서 StartFlow.next().
static func start(m: Node, hero: HeroData) -> bool:
	stop()
	if hero == null or hero.campaign == null or hero.campaign.slots.is_empty():
		return false
	for s in hero.campaign.slots:
		stages.append(s.id)
	hero_id = hero.id
	_active = true
	_aim()
	difficulty_id = RunPick.open_difficulty_id(m)
	return true


static func stop() -> void:
	_active = false
	hero_id = &""
	difficulty_id = &""
	stages = []
	stage_index = 0
	carry = {}


## 다시 하기: 첫 칸부터 (난이도·영웅은 그대로).
static func again() -> void:
	stage_index = 0
	carry = {}
	_aim()


## 다음 전장으로: 담은 것을 들고.
static func advance(p_carry: Dictionary) -> void:
	stage_index += 1
	carry = p_carry
	_aim()


static func _aim() -> void:
	GameSettings.stage_id = stages[stage_index]
	GameSettings.stage_picked = true
	GameSettings.want_stage_list = false


## 이번 판 전장: 사냥이면 세 칸으로 줄인 사본, 아니면 그대로.
static func stage_for(st: StageTheme) -> StageTheme:
	if not on():
		return st
	var h := FoeHuntPlan.stage(st, data(), stage_index)
	return h if h else st


## 판 시작 (Main.begin_run): 넘겨받은 것을 입히고 칸 진행을 붙인다. 사냥이 아니면 false.
static func begin(m: Node) -> bool:
	if not on():
		return false
	FoeHuntRun.attach(m)
	return true


## 대장 처치 연출이 끝난 뒤 부를 것: 사냥이면 다음 전장으로, 아니면 이김.
static func after_boss(m: Node) -> Callable:
	var run := FoeHuntRun.of(m) if on() else null
	return run.boss_down if run else m.state.boss_defeated


static func stage_id() -> StringName:
	return stages[stage_index] if stage_index < stages.size() else &""


static func is_last_stage() -> bool:
	return stage_index >= stages.size() - 1


## 다음 전장이 전체판에서만 열리는지.
static func next_locked() -> bool:
	return not is_last_stage() and stage_index + 1 >= data().free_stages and FullUnlock.enforcing()


## 이긴 칸 수: 앞 전장들 + 이 전장에서 깬 물결 + 대장.
static func steps_won(runner: WaveRunner, boss_down: bool) -> int:
	return stage_index * FoeHuntPlan.STEPS + (FoeHuntPlan.STEPS if boss_down else mini(WaveTrack.cleared_count(runner), FoeHuntPlan.STEPS - 1))


static func total_steps() -> int:
	return stages.size() * FoeHuntPlan.STEPS


## step번째 칸(0부터) 이름: "명량 · 중장".
static func step_name(step: int, all_stages: Array) -> String:
	if step < 0 or step >= total_steps():
		return ""
	var id := stages[step / FoeHuntPlan.STEPS]
	var kind := data().step_names[step % FoeHuntPlan.STEPS]
	for st in all_stages:
		if st and st.id == id:
			return "%s · %s" % [st.title, kind]
	return kind


## 판이 끝남 (RunEnd.record): 결과를 남긴다.
static func finish(m: Node) -> void:
	last_result = result(m)
	if on_result.is_valid():
		on_result.call(last_result)


static func result(m: Node) -> Dictionary:
	var run := FoeHuntRun.of(m)
	var steps := steps_won(m.spawner.waves if m.spawner else null, run != null and run.won_stage)
	return {"mode": MODE, "hero": hero_id, "difficulty": maxi(int(m.run_config.difficulty_level), 0) if m.run_config else 0,
		"steps": steps, "secs": snappedf(m.state.elapsed, 0.01), "won": steps >= total_steps(),
		"locked": run != null and run.won_stage and next_locked(), "next": step_name(steps, m.stages)}
