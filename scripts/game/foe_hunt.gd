class_name FoeHunt
extends RefCounted
## 적장 사냥 (곁 모드 &"hunt"): 중장과 대장만, 한 판으로 끝없이. 쓰러질 때까지, 다시 하면 처음부터.
## 사용자 12-26: "적장사냥 이어싸우게 보통 쭉 나오고 어려움 지옥으로 계속 이어지게" — 장면을 다시 열지 않고 같은 벌판에서 잇는다.
##  - 차례와 난이도는 FoeHuntCourse, 이어짐은 FoeHuntRun, 앞 적장 치우기는 FoeHuntSweep, 난이도·적 자료 바꾸기는 FoeHuntLevel.
##  - 열두 전장을 모두 섞는다. 대장도 중장도 한 바구니를 다 돌 때까지 되풀이 없이 = 난이도마다 열두 대장이 한 번씩.
##  - 빼는 대장 없이 그냥 무작위. 큰 대장은 줄이고 필살은 끈다 (FoeHuntBody).
## 졸병 없음 (FoeHuntOnly), 지도는 공통 벌판 하나 (FoeHuntPlan.on_field). 켬은 저장하지 않는다.
## 들어가는 화면·기록·결과·잠금은 SideMode (data/modes/hunt.tres가 이 스크립트를 가리킨다: start · result · on).

const PATH := "res://data/runs/foe_hunt.tres"

static var _active := false
static var hero_id: StringName = &""
## 지금 싸움의 난이도 (차례가 정한다, _aim).
static var difficulty_id: StringName = &""
## 지나온·지나갈 싸움: FoeHuntCourse.fight의 값 + {"host": 주인 전장 id, "bosses": 대장을 낼 전장 id들 (첫째가 주인), "mids": 중장 자료의 경로들}.
static var rungs: Array[Dictionary] = []
## 지금 싸움 (0부터) = 이긴 싸움 수.
static var stage_index := 0
## 섞을 전장 모두.
static var _pool: Array[StringName] = []
static var _boss_bag: Array[StringName] = []
static var _mid_bag: Array[String] = []
## 중장 경로 → 제 전장 id.
static var _mid_home := {}
static var _rng := RandomNumberGenerator.new()


static func data() -> FoeHuntData:
	return load(PATH) as FoeHuntData


static func on(_m: Node = null) -> bool:
	return _active


## 사냥 시작: 차례를 정한다. 이어서 StartFlow.next(). 난이도는 늘 보통에서 시작해 싸우면서 오른다 (12-26, 단추는 사냥 자리에서 숨긴다).
static func start(m: Node, hero: HeroData) -> bool:
	var have: Array = m.stages.map(func(st: StageTheme) -> StringName: return st.id if st else &"")
	_rng.randomize()
	return setup(hero, m.heroes, have, _rng.randi())


## 바구니 채우기 (순수에 가까움, 시뮬도 부른다): have = 열 수 있는 전장 id들. 모든 영웅의 전장을 한 바구니에.
static func setup(hero: HeroData, heroes: Array, have: Array, seed_: int) -> bool:
	stop()
	if hero == null:
		return false
	var index := FoeHuntIndex.get_default()
	for h: HeroData in heroes:
		if h and h.campaign:
			for s in h.campaign.slots:
				if have.has(s.id) and not _pool.has(s.id) and index.has(s.id):
					_pool.append(s.id)
	for id in _pool:
		for e in index.mids(id):
			_mid_home[e] = id
	_rng.seed = seed_
	hero_id = hero.id
	_active = not _pool.is_empty()
	if _active:
		_aim()
	return _active


static func stop() -> void:
	_active = false
	hero_id = &""
	difficulty_id = &""
	rungs = []
	stage_index = 0
	_pool = []
	_boss_bag = []
	_mid_bag = []
	_mid_home = {}
	FoeHuntAhead.clear()


## 다음 싸움으로.
static func advance() -> void:
	stage_index += 1
	_aim()


static func _aim() -> void:
	GameSettings.stage_id = stage_id()
	GameSettings.stage_picked = true
	GameSettings.want_stage_list = false
	var list := DifficultyList.get_default()
	for e in list.entries:
		if e and e.level == int(rung(stage_index).get("level", 0)):
			difficulty_id = e.id


## 지금 싸움의 대장마다 추가 기술 수 (StageApply.boss_kit).
static func draws() -> int:
	return int(rung(stage_index).get("draws", -1))


## 지금 칸의 주인 전장.
static func stage_id() -> StringName:
	return StringName(rung(stage_index).get("host", &""))


## i번째 칸. 차례가 모자라면 지어서 덧붙인다.
static func rung(i: int) -> Dictionary:
	while _active and not _pool.is_empty() and i >= rungs.size():
		rungs.append(_make(rungs.size()))
	return rungs[i] if i >= 0 and i < rungs.size() else {}


static func _make(step: int) -> Dictionary:
	var out := FoeHuntCourse.fight(step, data())
	var bosses: Array[StringName] = []
	for k in int(out["bosses"]):
		var id := _draw_boss(bosses)
		if id == &"":
			break
		bosses.append(id)
	var mids: Array[String] = []
	for k in int(out["mids"]):
		var e := _draw_mid(bosses, mids)
		if e != "":
			mids.append(e)
	var host: StringName = bosses[0] if not bosses.is_empty() else StringName(_mid_home.get(mids[0], _pool[0]) if not mids.is_empty() else _pool[0])
	out.merge({"host": host, "bosses": bosses, "mids": mids}, true)
	return out


## 바구니에서 대장 하나 (전장 id): 그냥 무작위, 이 칸에 이미 있는 것만 건너뛴다. 없으면 빈 이름.
static func _draw_boss(taken: Array[StringName]) -> StringName:
	for again in 2:
		if _boss_bag.is_empty():
			_boss_bag.assign(_shuffled(_pool))
		for i in _boss_bag.size():
			var id := _boss_bag[i]
			if taken.has(id):
				continue
			_boss_bag.remove_at(i)
			return id
		_boss_bag = []  # 남은 것으로는 못 채운다: 새 바구니에서
	return &""


## 바구니에서 중장 하나: 이 칸에 이미 있는 것은 건너뛰고, 될 수 있으면 이 칸 대장과 다른 전장에서.
static func _draw_mid(boss_stages: Array[StringName], taken: Array[String]) -> String:
	for again in 3:
		if _mid_bag.is_empty():
			_mid_bag.assign(_shuffled(_mid_home.keys()))
		for i in _mid_bag.size():
			var e := _mid_bag[i]
			if taken.has(e) or (again < 2 and boss_stages.has(_mid_home.get(e, &""))):
				continue
			_mid_bag.remove_at(i)
			return e
		_mid_bag = []
	return ""


static func _shuffled(list: Array) -> Array:
	var bag := list.duplicate()
	for k in range(bag.size() - 1, 0, -1):
		var j := _rng.randi_range(0, k)
		var t: Variant = bag[k]
		bag[k] = bag[j]
		bag[j] = t
	return bag


## 같이 싸울 영웅 (부르기 단추)을 고르는 전장: 차례에서 처음 나오는 '고른 영웅의 전장이 아닌' 대장의 것 — 한 판 내내 한 영웅.
static func ally_stage(m: Node) -> StringName:
	var here: StringName = m.run_stage_id()
	var hero: HeroData = m.player.hero if m.player else null
	if not on() or hero == null or hero.campaign == null:
		return here
	for i in _pool.size() + data().warm.size():
		for id: StringName in rung(i).get("bosses", []):
			if not hero.campaign.has(id):
				return id
	return here


## 이번 판 전장: 사냥이면 이 칸의 적장만 남긴 사본, 아니면 그대로.
static func stage_for(st: StageTheme) -> StageTheme:
	if not on():
		return st
	var h := FoeHuntPlan.stage(st, rung(stage_index), data())
	return h if h else st


## 이번 싸움의 적 배율 (끝없는 구간에서 추가 기술이 다 나온 뒤부터, 그 밖엔 빈 값 = 그대로). StageApply가 능력치 배율 표(StatBands)와 같이 곱한다 —
## 우두머리가 쫓는 속도·필살·표시·성질 공격까지 닿게. 예고 시간·기꺾·필살 푸는 시간은 그대로.
static func round_mult() -> Dictionary:
	var d := data()
	var r := int(rung(stage_index).get("over", 0)) if on() else 0
	if r <= 0:
		return {}
	return {"hp": pow(d.hp_growth, r), "damage": pow(d.damage_growth, r), "move": pow(d.speed_growth, r)}


## 살아 있는 적장 수 (중장·대장). except는 세지 않는다 (막 쓰러진 것).
static func commanders_left(sp: Node, except: Enemy = null) -> int:
	var n := 0
	for c in sp.get_children() if sp else []:
		var e := c as Enemy
		if e and e != except and e.data and (e.data.is_boss or e.data.boss_feel != null) and e.health and not e.health.is_dead():
			n += 1
	return n


## 판 시작 (Main.begin_run): 싸움 진행을 붙인다. 사냥이 아니면 false.
static func begin(m: Node) -> bool:
	if not on():
		return false
	FoeHuntRun.attach(m)
	return true


## 다음 칸이 전체판에서만 열리는지.
static func next_locked() -> bool:
	return SideMode.step_locked(SideMode.HUNT, stage_index + 1)


## 이긴 칸 수 (한도 없음): 앞 칸들 + 이 칸을 깼으면 하나.
static func steps_won(_runner: WaveRunner, rung_down: bool) -> int:
	return stage_index + (1 if rung_down else 0)


## step번째 칸(0부터) 이름: "구루시마 미치후사 · 대장", "사발로 외 1 · 중장" (벌판이라 전장 이름 대신 적장 이름).
static func step_name(step: int, _all_stages: Array = []) -> String:
	var g := rung(step)
	var d := data()
	var kind := Loc.t(d.step_names[0 if (g.get("bosses", []) as Array).is_empty() else 1])
	var who := FoeHuntPlan.title(g, d)
	return "%s · %s" % [who, kind] if who != "" else kind


## 판 끝 값 (SideMode.on_run_end가 부른다): n 이긴 칸 · t 초 · difficulty, 덤 locked · next · note.
static func result(m: Node) -> Dictionary:
	var run := FoeHuntRun.of(m)
	var done := run != null and run.won_stage
	var n := steps_won(m.spawner.waves if m.spawner else null, done)
	var shut := done and next_locked()
	var next := step_name(n, m.stages)
	return {"mode": SideMode.HUNT, "hero": hero_id, "difficulty": maxi(int(m.run_config.difficulty_level), 0) if m.run_config else 0,
		"n": n, "t": snappedf(m.state.elapsed, 0.01), "locked": shut, "next": next, "note": "" if shut else Loc.t(data().fell_format) % next}
