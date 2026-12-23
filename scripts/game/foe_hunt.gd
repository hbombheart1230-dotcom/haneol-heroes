class_name FoeHunt
extends RefCounted
## 적장 사냥 (곁 모드 &"hunt"): 정예 → 중장 → 대장이 끝없이. 쓰러질 때까지, 다시 하면 첫 칸부터 (사용자 12-23 "적장전도 무한").
## 첫 바퀴 = 제 전장 셋 차례대로 (아홉 칸, 적 수치 그대로). 둘째 바퀴부터 네 장의 전장을 섞어서, 바퀴마다 적의 체력·공격·속도가 곱으로.
## 전장을 넘어갈 때는 '다시 하기'와 같이 장면을 새로 연다 (앞 대장의 장치·예고·정적 상태가 남지 않게).
## 그 사이 영웅의 경지·패·체력·시간은 carry에 담아 넘긴다 (FoeHuntCarry). 켬은 저장하지 않는다.
## 들어가는 화면·기록·결과·잠금은 SideMode (data/modes/hunt.tres가 이 스크립트를 가리킨다: start · result · on).

const PATH := "res://data/runs/foe_hunt.tres"

static var _active := false
static var hero_id: StringName = &""
static var difficulty_id: StringName = &""
## 지나온·지나갈 전장 차례 (모자라면 섞어서 덧붙인다).
static var stages: Array[StringName] = []
static var stage_index := 0
static var carry := {}
## 섞을 전장 모두 (네 장).
static var _pool: Array[StringName] = []
static var _own := 0
static var _rng := RandomNumberGenerator.new()


static func data() -> FoeHuntData:
	return load(PATH) as FoeHuntData


static func on(_m: Node = null) -> bool:
	return _active


## 사냥 시작: 첫 전장과 난이도를 정한다 (난이도는 첫 전장에서 열린 것, 끝까지 그대로). 이어서 StartFlow.next().
static func start(m: Node, hero: HeroData) -> bool:
	var have: Array = m.stages.map(func(st: StageTheme) -> StringName: return st.id if st else &"")
	_rng.randomize()
	if not setup(hero, m.heroes, have, _rng.randi()):
		return false
	difficulty_id = RunPick.open_difficulty_id(m)
	return true


## 차례 짜기 (순수에 가까움, 시뮬도 부른다): have = 열 수 있는 전장 id들.
static func setup(hero: HeroData, heroes: Array, have: Array, seed_: int) -> bool:
	stop()
	if hero == null or hero.campaign == null:
		return false
	for s in hero.campaign.slots:
		if have.has(s.id):
			stages.append(s.id)
	_own = stages.size()
	for h: HeroData in heroes:
		if h and h.campaign:
			for s in h.campaign.slots:
				if have.has(s.id) and not _pool.has(s.id):
					_pool.append(s.id)
	_rng.seed = seed_
	hero_id = hero.id
	_active = _own > 0
	if _active:
		_aim()
	return _active


static func stop() -> void:
	_active = false
	hero_id = &""
	difficulty_id = &""
	stages = []
	stage_index = 0
	carry = {}
	_pool = []
	_own = 0


## 다음 전장으로: 담은 것을 들고.
static func advance(p_carry: Dictionary) -> void:
	stage_id_at(stage_index + 1)
	stage_index += 1
	carry = p_carry
	_aim()


static func _aim() -> void:
	GameSettings.stage_id = stages[stage_index]
	GameSettings.stage_picked = true
	GameSettings.want_stage_list = false


static func stage_id() -> StringName:
	return stage_id_at(stage_index)


## i번째 전장. 차례가 모자라면 모든 전장을 한 번씩 섞은 묶음을 덧붙인다 (직전과 같은 전장이 앞에 오지 않게).
static func stage_id_at(i: int) -> StringName:
	while _active and i >= stages.size() and not _pool.is_empty():
		var bag := _pool.duplicate()
		for k in range(bag.size() - 1, 0, -1):
			var j := _rng.randi_range(0, k)
			var t: StringName = bag[k]
			bag[k] = bag[j]
			bag[j] = t
		if bag.size() > 1 and bag[0] == stages[stages.size() - 1]:
			bag.append(bag.pop_front())
		stages.append_array(bag)
	return stages[i] if i >= 0 and i < stages.size() else &""


## 바퀴 (0부터): 전장 셋 = 아홉 칸.
static func round_index() -> int:
	return stage_index / maxi(_own, 1)


## 이번 판 전장: 사냥이면 세 칸으로 줄인 사본, 아니면 그대로.
static func stage_for(st: StageTheme) -> StageTheme:
	if not on():
		return st
	var h := FoeHuntPlan.stage(st, data(), stage_index, maxi(_own, 1))
	return h if h else st


## 이번 바퀴의 배율을 생성기에 입힌다 (StageApply.difficulty 끝). 첫 바퀴·사냥이 아닌 판은 그대로.
## 체력·공격·걷는 속도만 — 예고 시간·기꺾·필살 푸는 시간은 그대로 (SurvivalScale과 같은 길).
static func scale(sp: EnemySpawner) -> void:
	var r := round_index() if on() else 0
	if r <= 0 or sp == null:
		return
	var d := data()
	var curve := SurvivalScale.curve(pow(d.hp_growth, r), pow(d.damage_growth, r), pow(d.speed_growth, r))
	sp.boss_data = curve.scaled(sp.boss_data, 1)
	sp.elite_data = curve.scaled(sp.elite_data, 1)
	sp.data_scaler = _wrap(sp.data_scaler, curve)
	sp.elite_scaler = _wrap(sp.elite_scaler, curve)
	var band := sp.band_scaler
	sp.band_scaler = func(e: EnemyData, only_new: bool) -> EnemyData:  # only_new = 이미 배율을 받은 적에 붙은 공격만: 두 번 곱하지 않는다
		var b: EnemyData = band.call(e, only_new)
		return b if only_new else curve.scaled(b, 1)


static func _wrap(old: Callable, curve: DifficultyCurve) -> Callable:
	return func(e: EnemyData) -> EnemyData: return curve.scaled(old.call(e), 1)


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


## 다음 전장의 첫 칸이 전체판에서만 열리는지.
static func next_locked() -> bool:
	return SideMode.step_locked(SideMode.HUNT, (stage_index + 1) * FoeHuntPlan.STEPS)


## 이긴 칸 수 (한도 없음): 앞 전장들 + 이 전장에서 깬 물결 + 대장.
static func steps_won(runner: WaveRunner, boss_down: bool) -> int:
	return stage_index * FoeHuntPlan.STEPS + (FoeHuntPlan.STEPS if boss_down else mini(WaveTrack.cleared_count(runner), FoeHuntPlan.STEPS - 1))


## step번째 칸(0부터) 이름: "명량 · 중장".
static func step_name(step: int, all_stages: Array) -> String:
	var id := stage_id_at(step / FoeHuntPlan.STEPS)
	var kind := Loc.t(data().step_names[step % FoeHuntPlan.STEPS])
	for st in all_stages:
		if st and st.id == id:
			return "%s · %s" % [Loc.t(st.title), kind]
	return kind


## 판 끝 값 (SideMode.on_run_end가 부른다): n 이긴 칸 · t 초 · difficulty, 덤 locked · next · note.
static func result(m: Node) -> Dictionary:
	var run := FoeHuntRun.of(m)
	var done := run != null and run.won_stage
	var n := steps_won(m.spawner.waves if m.spawner else null, done)
	var shut := done and next_locked()
	var next := step_name(n, m.stages)
	return {"mode": SideMode.HUNT, "hero": hero_id, "difficulty": maxi(int(m.run_config.difficulty_level), 0) if m.run_config else 0,
		"n": n, "t": snappedf(m.state.elapsed, 0.01), "locked": shut, "next": next, "note": "" if shut else Loc.t(data().fell_format) % next}
