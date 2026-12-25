class_name StageSim
extends BossSim
## 물결 무대 헤드리스 시뮬레이션 (tests/test_stage_sim.gd): 무대의 영웅 한 명이 StageTheme.waves를 처음부터 끝까지
## 깨고 보스가 나올 때까지. 결정성·영웅 굴리기는 BossSim 그대로 (같은 씨앗 = 같은 [stage-sim] 줄).
## 무대 지도의 장애물(map_blockers)은 등장 자리 검사(blocked_check)에 쓴다. 난이도 단계는 없다.
## 판 안 성장(RunGrowth: 경지 오름 능력치·기술 단계·회복, 숨 고르기 패·막기 채움)은 게임처럼 켠다 (grow, 2026-12-02 시뮬 맞추기 #1 —
## 그 전에는 성장 없는 영웅으로 판 끝까지 돌아 정예 물결이 크게 늦게 깨졌다). grow = false면 예전처럼 성장 없이.
## 분열 변종 조각은 call_deferred라 한 프레임 안에서 도는 시뮬에는 나오지 않는다.
## 조작: 곧 끝나는 위험한 예고는 대시로 피하고(BossSim._dodge), 아니면 가장 가까운 적에게 붙어 탭 연타.
## 결과 사전: time (보스 등장 시각), boss (보스 나옴), lost, damage, by, cleared (물결 끝 시각들), spawned,
## max_alive (예고 자리 포함 동시 최대), stall (적·예고가 하나도 없는데 물결이 안 끝난 가장 긴 초), blocked (장애물 속 등장).

## 무대 → 영웅 (StageTheme.hero_hint), 붙는 거리, 탭 거리 (test_stage_boss_sim과 같은 값: 원거리 세종은 멀리 서서 쏜다).
const HEROES := {"순신": ["yi_sun_sin", 90.0, 170.0], "광개토": ["gwanggaeto", 110.0, 200.0],
	"세종": ["sejong", 280.0, 520.0], "사임당": ["shin_saimdang", 150.0, 240.0]}

var stage: StageTheme
var obstacles: Obstacles
## 무대 장치(StageTheme.hazards)를 켠다 (tests/test_hazard_sim.gd). 끄면 예전과 똑같다.
var use_hazards: bool = false
## 장치 예고 줄 안에 서 있으면 위아래로 비킨다 (끄면 줄을 무시하고 싸운다 = 가장 많이 맞는 쪽).
var dodge_hazards: bool = true
## 손 봇 3판: 광폭 고리는 BotFloorSee가 맡는다 (여기서는 건너뜀). 기본 꺼짐 = 다른 시뮬은 그대로.
var ring_by_bot: bool = false
var hazards: StageHazards
## 장치마다 마지막으로 센 것 (장치 id → report). 구역을 넘으면 장치가 새로 깔려 앞 구역 것도 합에 남게.
var _hz_reports := {}
## 탕약 항아리 (게임 StageApply: StageTheme.breakable → BreakableField, 2026-12-02 시뮬 맞추기 #2). 봇은 항아리를 일부러 찾지 않는다:
## 싸우다 근접 부채꼴·내닫기에 걸린 것만 깨고, 떨어진 탕약은 밟으면 마신다 (사람이 찾아 깨는 몫은 빠짐 = 하한). 끄면 예전처럼 없음.
var use_jars: bool = true
var jars: BreakableField
var jar_healed := 0
## 구역 넘기 (게임 ZoneHop, tests/sim_zone_hop.gd — 시뮬 맞추기 #3). 끄면 예전처럼 구역 1 설정으로 판 끝까지.
var use_zones: bool = true
var zone_hop: SimZoneHop
## 판 안 성장을 켠다 (게임처럼, 기본). RunSim.setup_run은 제 grow 인자로 덮는다.
var grow: bool = true
## 판 안 성장 (레벨·패·기술 성장, tests/run_growth.gd). null이면 성장 없이.
var growth: RunGrowth
## 판을 꾸리기 전부터 있던 시험 노드 (그 뒤에 world에 붙은 탄·기술 효과만 손으로 굴린다).
var _before: Array = []
## true가 되면 물결 돌리기를 멈춘다 (성장 스냅숏: 중간 보스 등장 순간 등).
var stop_now := false
## 내닫는 봇 (걷기 이득 재기, tests/test_walk_dash_sim.gd): 내닫기가 가득 차 있고 가장 가까운 적이 이 거리 안이면
## 그쪽으로 내닫아 친다 (하나는 피하기용으로 남긴다). false = 걷는 봇 (피할 때만 내닫음, 예전 그대로).
var dash_attack := false
## 내닫기만 마구 쓰는 봇 (dash_attack과 함께): 가득 찰 때를 기다리지 않고 하나라도 있으면 내닫는다 (걷는 틈이 거의 없음).
var dash_spam := false
var dash_attack_range := Vector2(130.0, 320.0)
## 전장 주인 말고 이 영웅으로 (영웅 id, 빈 칸 = 주인). setup_stage 전에 정한다.
var hero_pick := ""


static func hero_of(st: StageTheme, pick: String = "") -> String:
	return "res://data/heroes/%s.tres" % hero_entry(st, pick)[0]


## [영웅 id, 붙는 거리, 탭 거리]. pick(영웅 id)이 있으면 그 영웅 (다른 전장 원정 견주기, build/plan/sim_parity_12-03.md), 없으면 전장 주인.
static func hero_entry(st: StageTheme, pick: String = "") -> Array:
	for v: Array in HEROES.values():
		if v[0] == pick:
			return v
	return HEROES.get(st.hero_hint, HEROES["순신"])


## 전장의 지도 차례 (RunPick.step_of, 영웅 넷의 캠페인에서).
static func map_step_of(st: StageTheme) -> int:
	var hs: Array = []
	for v: Array in HEROES.values():
		hs.append(load("res://data/heroes/%s.tres" % v[0]))
	return RunPick.step_of(hs, st.id)


## 물리 프레임 하나를 기다린 뒤 판을 꾸린다 (await 필요). 이어서 run_waves를 await 없이 부른다.
func setup_stage(st: StageTheme, s: int) -> void:
	stage = st
	var h: Array = hero_entry(st, hero_pick)
	use_hero(hero_of(st, hero_pick), h[1], h[2])
	map_step = map_step_of(st)  # 게임 StageApply와 같은 지도 차례 (똑똑함 덤)
	var hd: HeroData = hero_override if hero_override else load(hero_path) as HeroData
	expedition = expedition or is_away(hd, st.id)  # 원정 덤 (보통 똑똑함 +1, SmartsLadder) — 시뮬 맞추기 #5
	_before = suite.get_children()
	await setup(null, s)
	obstacles = Obstacles.new()
	suite.add_child(obstacles)
	obstacles.build(st.map_blockers)
	spawner.blocked_check = obstacles.blocks
	spawner.arena_rect = Arena.new().rect if not st.background_rect.has_area() else st.background_rect.grow(-st.prop_inset)
	spawner.walk_area = st.walk_area  # 게임과 같은 걸을 수 있는 곳 (StageApply)
	player.walk_area = st.walk_area
	SimWorld.frame_camera(player, st)  # 무대 확대·지도 끝 (게임 Arena.clamp_camera)
	var hero: HeroData = player.hero  # 정예·무리 체력 배율 (게임 StageApply: elite_data·elite_scaler에 BossHpScale.for_hero, 2026-12-02 시뮬 맞추기 #4)
	spawner.elite_data = BossHpScale.for_hero(st.elite, hero) if st.elite else null
	spawner.elite_scaler = func(e: EnemyData) -> EnemyData: return BossHpScale.for_hero(e, hero)
	spawner.boss_data = st.boss
	spawner.max_alive = st.waves.max_alive
	spawner.set_waves(st.waves)
	if use_hazards:
		hazards = StageHazards.new()
		suite.add_child(hazards)
		hazards.player = player
		hazards.spawner = spawner
		hazards.obstacles = obstacles
		hazards.level = level  # 지옥 장치 박자 (게임 StageApply._wire_hazards의 hz.level, 시뮬 점검 2026-12-02: 전엔 늘 0)
		hazards.setup(st.hazards)
	jar_healed = 0
	if use_jars and st.breakable:
		jars = BreakableField.new()
		jars.player = player
		jars.auto_attack = atk  # _ready에서 근접 휘두름을 잇는다 (붙이기 전에)
		jars.obstacles = obstacles
		suite.add_child(jars)
		jars.set_physics_process(false)  # _tick_hazards가 판 시각으로 굴린다
		jars.potion_taken.connect(func(_p: Vector2, healed: int) -> void: jar_healed += healed)
		var rect := Arena.new().rect if not st.background_rect.has_area() else st.background_rect
		jars.setup(st.breakable, rect.grow(-maxf(st.prop_inset, 160.0)), FightRng.fork(BreakableField.SEED_SALT))  # 게임: arena.rect.grow(-max(prop_inset, 160))
	if use_zones:
		zone_hop = SimZoneHop.attach(self, st)  # 장치·막는 것도 첫 구역 것으로 (게임 ZoneHop._reset, 물건은 그 앞에 무대 걸을 곳으로 놓고 첫 구역에서 refit — 게임 순서)
	if grow:
		growth = RunGrowth.new()
		growth.begin(player, caster, atk, spawner, s, func() -> float: return _t)


func free_all() -> void:
	if growth:
		growth.end()  # 점수 시계 람다 고리 끊기 (RunGrowth.end)
	for c in _effects():
		c.free()
	if is_instance_valid(obstacles):
		obstacles.free()
	if is_instance_valid(hazards):
		hazards.free()
	if is_instance_valid(jars):
		jars.free()
	if zone_hop:
		zone_hop.end()
		zone_hop = null
	super.free_all()


## 한 판 시간 한도(초). 300 → 360 (메인 결정 2026-12-02, 사용자 사양 긴 내닫기 1.7배 유지): 긴 내닫기로 판이 9~16% 길어져
## (6씨앗 평균 한산 165→186, 만주 200→220, 경복궁 156→171, 초충도 275→300초 = 모두 한도) 초충도가 4물결을 274~288초에 깨고도
## 한도에 걸렸다 — 못 깨는 것이 아니라 한도 탓. 원인은 거리 1.7배 (거리 1.0 탐침 a1cf85b2는 바탕과 같음).
## 360 → 420 (메인 결정 2026-12-02 (가)): 360에서도 초충도 6씨앗 중 4판이 6물결에서 한도 (5물결은 305~318초). 늘어난 곳은 3물결 정예 무리
## (사마귀·뜀 대장·북 딱정벌레, 바탕 약 101초 → 145~160초). 탐침 (probe/ldash-trio): 사임당의 긴 내닫기는 대부분 옆으로 비키는 피하기
## (씨앗 11: 68번 중 61, 23: 35번 중 21) — 1.7배로 멀리 비켜 되돌아 걷는다 (씨앗 23: 1.0배 67.5초 → 1.7배 102.3초, 걸은 길 약 2배).
## 피하기를 짧게 하는 것은 사양(1.7배) 바꿈이라 사용자 판단으로 남긴다.
const LIMIT := 420.0


func run_waves(limit: float = LIMIT) -> Dictionary:
	var res := {"time": 0.0, "boss": false, "lost": false, "damage": 0, "by": {}, "cleared": [], "spawned": 0,
		"max_alive": 0, "stall": 0.0, "blocked": 0, "mid_at": -1.0, "mid_time": -1.0, "hz_strikes": 0, "hz_enemy_hits": 0,
		"hz_hero_hits": 0, "hz_taken": 0, "hz_ticks": 0, "lane_taken": 0}
	var t0 := _t
	var on_hurt := SimCounters.count_hurt(player, res)
	spawner.breather.connect(func(_slow: bool) -> void: res["cleared"].append(snappedf(_t - t0, 0.1)))
	spawner.child_entered_tree.connect(func(n: Node) -> void:
		if n is SpawnWarning and obstacles.blocks(spawner.global_position + (n as Node2D).position, 0.0):
			res["blocked"] += 1)
	# 중간 우두머리(정예) 첫 등장 시각과 싸운 시간 = 무리 중 하나라도 살아 있던 시간의 합 (2026-12-01: 전엔 나올 때마다 mid_at을
	# 덮어써 셋(한산 정예·조총 대장·북잡이) 중 마지막 하나의 싸움만 쟀다 — test_stage_sim이 "중간 우두머리 싸움을 뺀다"고 적은 뜻대로).
	var mid := {"alive": 0, "open": 0.0, "sum": 0.0}
	spawner.elite_spawned.connect(func(e: Enemy) -> void:
		var now := _t - t0
		if res["mid_at"] < 0.0:
			res["mid_at"] = snappedf(now, 0.1)
		if mid["alive"] == 0:
			mid["open"] = now
		mid["alive"] += 1
		e.killed.connect(func(_e: Enemy) -> void:
			mid["alive"] -= 1
			if mid["alive"] == 0:
				mid["sum"] += _t - t0 - mid["open"]
				res["mid_time"] = snappedf(mid["sum"], 0.1)))
	var tap_t := 0.0
	var stall := 0.0
	var ctr := SimCounters.new()  # B6 칸: 제어 시간, 처치 사이 최장
	floor_bot.reset()
	var walks0 := floor_bot.walks
	while _t - t0 < limit and not player.is_dead() and not spawner.boss_spawned_once and not stop_now:
		_t += DT
		Engine.time_scale = 1.0
		for c in spawner.get_children():
			c.set_physics_process(false)
		var list := enemies()
		var near := _nearest(list)
		var evading := _dodge(list)
		var hz := false if evading else _dodge_hazard()
		if not evading and not hz:
			_approach(near)
			_dash_attack(near)
		var charging := charge.tick(self, list, miss_rate > 0.0, DT, hz or _standing_danger())  # 4번 기 모으기 (SimCharge, 기본 켬 — HH_CHARGE_AI=0이면 끔)
		dash_frame = player.is_dashing()  # 마지막 내닫기 틀도 접촉 무적 (게임 player.gd와 같게)
		player._physics_process(DT)
		caster.tick(DT, _t)
		caster.finisher_cue.tick(caster, DT)  # 발밑 마무리 고리 (게임은 SkillCaster._physics_process): 흩어짐 성질이 본다
		tap_t -= DT
		if near and not charging and tap_t <= 0.0 and player.global_position.distance_to(near.global_position) <= tap_range:
			tap_t = TAP_GAP
			caster.combo_tap()
		atk.tick(DT, list)
		_tick_shots(list)  # 영웅 탄은 BossSim이 손으로 맞춘다
		_tick_world(list, res)
		_sample(list)
		for c in _effects():  # 기술 효과 (글자 고리, 붓 자국 …): 한 프레임 안이라 손으로
			c.set_physics_process(false)
			c._physics_process(DT)
		_tick_hazards(res)
		spawner.tick(DT)
		var alive := spawner.alive_count() + spawner._warnings
		res["max_alive"] = maxi(res["max_alive"], alive)
		stall = stall + DT if alive == 0 and spawner.waves.phase == WaveRunner.Phase.RUN and not spawner.finale_playing() else 0.0  # 중간 우두머리 처치 연출(일부러 기다림)은 막힘이 아니다
		res["stall"] = maxf(res["stall"], stall)
		ctr.tick_hero(player, DT)
		ctr.tick_kills(_spawned - spawner.alive_count(), DT)
		_count_walk(res)
		SimWorld.flush(self)  # 프레임 끝: 지운 노드·트윈 (SimWorld.flush)
	res["time"] = snappedf(_t - t0, 0.1)
	ctr.write(res)
	res["charges"] = charge.casts
	res["floor_walks"] = floor_bot.walks - walks0  # 장판에서 걸어 나간·버틴 틱 (SimFloor)
	charge.stop(self)
	res["boss"] = spawner.boss_spawned_once
	res["lost"] = player.is_dead()
	SimCounters.end_hurt(player, res, on_hurt)
	res["spawned"] = _spawned
	res["kills"] = _spawned - spawner.alive_count()
	return res


## 우두머리전(BossSim.run)에서도 장치를 굴리고 줄을 비킨다.
func _tick_extra(res: Dictionary) -> void:
	for k in ["hz_strikes", "hz_enemy_hits", "hz_hero_hits"]:
		if not res.has(k):
			res[k] = 0
	_tick_hazards(res)


func _extra_dodge() -> bool:
	return _dodge_hazard()


## 무대 장치를 한 틀 굴리고 포격 결과를 센다.
func _tick_hazards(res: Dictionary) -> void:
	if zone_hop:
		zone_hop.tick(DT)
		res["zone_hops"] = zone_hop.hops
	if is_instance_valid(jars):
		jars.tick(DT)
		res["jar_healed"] = jar_healed  # 보고: 탕약으로 채운 체력 합
	if hazards == null:
		return
	for hz in hazards.get_children():
		hz.set_physics_process(false)
		var hp := player.health.current
		if not (hz is LaneStrike):
			hz._physics_process(DT)
			_count_hazard_hurt(res, hp)
			if hz.has_method("report"):
				_hz_reports[hz.get_instance_id()] = hz.report()  # 장치마다 센 것 (엄폐: 막은 수·깨진 수 …)
				_sum_hazard_reports(res)
			continue
		var lane := hz as LaneStrike
		var before := lane.strikes
		lane._physics_process(DT)
		_count_hazard_hurt(res, hp)
		res["lane_taken"] = int(res.get("lane_taken", 0)) + maxi(hp - player.health.current, 0)  # 포격만 (다른 전장 사건 빼고)
		if lane.strikes != before:
			res["hz_strikes"] += 1
			res["hz_enemy_hits"] += lane.last_enemy_hits
			res["hz_hero_hits"] += 1 if lane.last_hero_hit else 0


## 장치가 이 틀에 영웅에게 준 피해 (hz_taken 합, hz_ticks 맞은 틀 수).
func _count_hazard_hurt(res: Dictionary, hp_before: int) -> void:
	var lost := hp_before - player.health.current
	if lost > 0:
		res["hz_taken"] = int(res.get("hz_taken", 0)) + lost
		res["hz_ticks"] = int(res.get("hz_ticks", 0)) + 1


## 판 전체(모든 구역의 장치) 합.
func _sum_hazard_reports(res: Dictionary) -> void:
	var total := {}
	for r: Dictionary in _hz_reports.values():
		for k in r:
			total[k] = total.get(k, 0) + r[k]
	res.merge(total, true)


## 영웅이 지금 밟으면 다치는 장치 위인지 (풀불 GrassFire.step_danger_at): 모으기를 놓고 걸어서 벗어나게 (SimCharge).
func _standing_danger() -> bool:
	if hazards == null:
		return false
	for hz in hazards.get_children():
		if hz.has_method("step_danger_at") and hz.step_danger_at(player.global_position, player.body_radius):
			return true
	return false


## 예고 중인 줄 안이면 가까운 쪽(위·아래)으로 비킨다.
func _dodge_hazard() -> bool:
	if not dodge_hazards:  # 장치를 무시하는 봇 (가장 많이 맞는 쪽 비교, test_hazard_sim)
		return false
	if hazards:
		for lane in hazards.get_children():
			var ls := lane as LaneStrike
			if ls and ls.clock.warning() and ls.row >= 0:
				var r := ls.data.rows[ls.row]
				if LanePlan.in_lane(r, ls.data.half_width + 30.0, player.global_position, player.body_radius):
					player.set_move_input(LanePlan.push_dir(r.x, player.global_position))
					return true
			if ring_by_bot and lane is FrenzyRing:
				continue
			if lane.has_method(&"flee_dir"):  # 전장 사건·화약통: 예고 안이면 바깥으로 (BattleEvent·PowderKegs)
				var fd: Vector2 = BotKegSee.flee(lane as PowderKegs, player.global_position, player.body_radius, EnemyAttack.now_sec()) if BotKegSee.ON and lane is PowderKegs \
					else lane.call(&"flee_dir", player.global_position, player.body_radius)
				if fd != Vector2.ZERO:
					player.set_move_input(fd)
					return true
	if player.is_inside_tree():
		for n in player.get_tree().get_nodes_in_group(FuseBlast.GROUP):  # 우두머리 둘레 폭발 (광폭 도화선, FuseBlast): 남은 시간이 짧으면 원 밖으로
			var fd: Vector2 = n.call(&"flee_dir", player.global_position, player.body_radius)
			if fd != Vector2.ZERO:
				player.set_move_input(fd)
				return true
	return floor_bot.escape(player, DT)  # 보이는 지속 장판(끈끈이 침·타는 칸)에서 걸어 나가기 (SimFloor)


## world(시험 노드)에 새로 붙은 기술 효과 (판 노드·영웅 탄 빼고, 지운 것 빼고).
func _effects() -> Array:
	var own := [player, spawner, caster, obstacles, jars]
	return suite.get_children().filter(func(c: Node) -> bool:
		return not _before.has(c) and not own.has(c) and not (c is Projectile) and not c.is_queued_for_deletion() \
			and c.has_method("_physics_process"))


func _nearest(list: Array) -> Enemy:
	var best: Enemy = null
	for e: Enemy in list:
		if best == null or e.global_position.distance_squared_to(player.global_position) \
				< best.global_position.distance_squared_to(player.global_position):
			best = e
	return best


func _approach(e: Enemy) -> void:
	if e == null:
		player.set_move_input(Vector2.ZERO)
		return
	var to := e.global_position - player.global_position
	if to.length() > want:
		player.set_move_input(to.normalized())
	else:
		player.set_move_input(Vector2.ZERO)
		player.facing = to.normalized()


## 걷기·내닫기 셈 (걷기 이득 재기): 걷는 시간(입력 있고 최고 속도의 10% 넘게, 내닫는 중 아님), 내닫기 수(시작 순간).
func _count_walk(res: Dictionary) -> void:
	var dashing := player.is_dashing()
	if not dashing and player.walk_velocity().length() > player.move_speed * 0.1:
		res["walk_t"] = float(res.get("walk_t", 0.0)) + DT
	if dashing and not bool(res.get("_was_dash", false)):
		res["dashes"] = int(res.get("dashes", 0)) + 1
	res["_was_dash"] = dashing


func _dash_attack(e: Enemy) -> void:
	if not dash_attack or e == null or player.is_dashing() or not (player.dash.can_consume() if dash_spam else player.dash.is_full()):
		return
	var to := e.global_position - player.global_position
	if to.length() >= dash_attack_range.x and to.length() <= dash_attack_range.y:
		player.request_dash(to.normalized())


## 결과 한 줄 (로그용).
static func stage_line(name: String, r: Dictionary) -> String:
	return "[stage-sim] %s: %s at %.1fs, cleared %s, damage %d, spawned %d, alive max %d, stall %.1fs, blocked %d, elite at %.1fs for %.1fs, by %s" % [
		name, "BOSS" if r["boss"] else ("LOSE" if r["lost"] else "TIMEOUT"), r["time"], str(r["cleared"]), r["damage"],
		r["spawned"], r["max_alive"], r["stall"], r["blocked"], r["mid_at"], r["mid_time"], str(r["by"])]
