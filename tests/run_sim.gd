class_name RunSim
extends StageSim
## 한 판 전체 헤드리스 시뮬레이션 (tests/test_hero_difficulty_sim.gd): 무대 주인 영웅이 세 물결(중간 보스 포함)을 깨고
## 이어서 보스까지 — 체력은 이어진다. 결정성·조작은 StageSim·BossSim 그대로 (피하며 치기, miss_rate = 서툰 사람).
## 보스·중간 보스 체력은 게임처럼 영웅 배율(BossHpScale)을 받는다. 물결 상한은 caps로 바꿔 볼 수 있다 (잡몹 떼 크기).
## 잡몹(정예·보스 빼고)에 대해 매 틱 센다:
##   disabled  = 살아 있는 시간 중 경직·넘어짐·기절·날아가는 중인 비율 (스턴 가동률)
##   starts    = 공격 예고를 시작한 횟수 (적 1마리 1초당으로도), strikes = 예고를 끝까지 쳐낸 횟수
## 결과 사전: won, lost, total (판 길이), wave_time (보스 등장 시각), cleared, mid_time, boss_time,
## damage (판 전체), wave_damage, disabled, starts_per_s, strikes_per_s.

## 전/후 비교: true면 무대 근접 잡몹 공격 시작 거리를 예전 130px로 (판마다 새로 읽은 데이터만 바꾼다).
static var legacy_reach := false
const REACH_IDS := ["chaser", "jurchen_soldier", "cc_mouse"]
var _alive_t := 0.0
## 판 안 성장 (레벨·패·기술 성장, tests/run_growth.gd). null이면 성장 없이.
var growth: RunGrowth
## 물결별 받은 피해 ("w1"… "boss")와 그때 체력.
var _by_wave := {}
var _hp_prev := 0
var _dis_t := 0.0
var _starts := 0
var _strikes := 0
var _last := {}
## 묶인 까닭별 시간 (stagger, down, stun, launch, slow) — 무엇이 적을 못 움직이게 하는지.
var _why := {}
## 공격 거리 밖(trigger_range 너머)에 있던 시간.
var _far_t := 0.0
## 영웅 가까이(NEAR px 안)에 있던 잡몹: 그 시간과 그중 묶인 시간 (화면에서 보이는 "아무것도 못 하는 적").
const NEAR := 260.0
var _near_t := 0.0
var _near_dis := 0.0
## 가장 가까운 잡몹까지 거리 합·틱 수 (평균 싸움 거리).
var _dist_sum := 0.0
var _dist_n := 0
## 물결 동안 화면에 살아 있는 적 수 (최대·평균): 몹 수 배율 비교용.
var _crowd_max := 0
var _crowd_sum := 0.0
var _crowd_n := 0


## 무대 꾸리기 (await 필요). caps가 비어 있지 않으면 물결별 상한을 바꾼다 (예: [8, 11, 14]).
## 판 안 성장(경지·패) 기본값: 켬 (기본 균형 봇, 메인 OK 2026-12-02). HH_GROW=0이면 예전처럼 끔 (첫 판 하한 보고).
static var DEFAULT_GROW: bool = OS.get_environment("HH_GROW") != "0"


## grow: null이면 DEFAULT_GROW, true·false면 그대로.
func setup_run(st: StageTheme, s: int, caps: Array = [], grow: Variant = null) -> void:
	var grows: bool = DEFAULT_GROW if grow == null else bool(grow)
	SimSkilled.counters = 0  # 반격 수는 판마다 (count()를 안 부르는 시험도)
	var stage_copy := st
	if not caps.is_empty():
		stage_copy = st.duplicate() as StageTheme
		var ws := st.waves.duplicate() as WaveSetData
		var list: Array[WaveData] = []
		for i in ws.waves.size():
			var w := ws.waves[i].duplicate() as WaveData
			w.max_alive = caps[mini(i, caps.size() - 1)]
			w.first_count = maxi(w.first_count, w.max_alive)
			list.append(w)
		ws.waves = list
		ws.max_alive = maxi(ws.max_alive, caps.max())
		stage_copy.waves = ws
	if legacy_reach:
		for w in stage_copy.waves.waves:
			for e: EnemyData in w.enemies:
				if REACH_IDS.has(String(e.id)) and e.attack:
					e.attack.trigger_range = 130.0
	await setup_stage(stage_copy, s)
	if grows:
		growth = RunGrowth.new()
		growth.begin(player, caster, atk, spawner, s, func() -> float: return _t)
	_by_wave.clear()
	_hp_prev = player.health.current
	spawner.boss_data = BossDraw.apply(BossHpScale.for_hero(stage_copy.boss, player.hero), s, -1, smarts(), level)  # 게임 StageApply 차례 (보통은 그대로)
	spawner.elite_data = BossHpScale.for_hero(stage_copy.elite, player.hero)
	var h := player.hero  # 게임 StageApply처럼 단계 0에서도 중간 우두머리 무리·광폭 부르기에 영웅 체력 배율 (점검 세션 2026-12-02: 빠져 있었음)
	spawner.elite_scaler = func(e: EnemyData) -> EnemyData: return BossHpScale.for_hero(e, h)
	_alive_t = 0.0
	_dis_t = 0.0
	_starts = 0
	_strikes = 0
	_last.clear()
	_why.clear()
	_far_t = 0.0
	_near_t = 0.0
	_near_dis = 0.0
	_dist_sum = 0.0
	_dist_n = 0
	_crowd_max = 0
	_crowd_sum = 0.0
	_crowd_n = 0


## 무대를 비우고 성장 판의 시계 고리를 푼다 (RunGrowth.end).
func free_all() -> void:
	if growth:
		growth.end()
	super.free_all()


## 많이 깬 영웅: 판 밖 성장 n (GrowthApply, 깬 전장 n개)과 난이도 단계 tier를 건다 (게임의 StageApply.difficulty와 같은 배율).
## setup_run(grow = true) 뒤, run_full 전에 부른다. 성장 판(growth)이 없으면 영웅 사본 없이 피해 배율·기술 단계만.
func veteran(n: int, tier: int, g: HeroGrowth = null) -> void:
	var curve := ResourceLoader.load("res://data/difficulty/curve.tres", "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as DifficultyCurve
	var tab: Array[EnemyData] = []
	for e in spawner.spawn_table:
		tab.append(curve.scaled(e, tier))
	spawner.spawn_table = tab
	spawner.elite_data = curve.scaled(spawner.elite_data, tier)
	spawner.boss_data = curve.scaled(spawner.boss_data, tier)
	spawner.interval_start *= curve.interval(tier)
	spawner.interval_min *= curve.interval(tier)
	spawner.max_alive += curve.alive_add(tier)
	var h := player.hero
	spawner.data_scaler = func(e: EnemyData) -> EnemyData: return curve.scaled(e, tier)
	spawner.elite_scaler = func(e: EnemyData) -> EnemyData: return curve.scaled(BossHpScale.for_hero(e, h), tier)
	GrowthApply.apply(growth.build if growth else null, n, g)  # g가 없으면 데이터 (지금 판 밖 성장 꺼짐)
	_hp_prev = player.health.current


## 지금 어느 물결인지 ("w1"…, 보스 기다림·보스는 "boss").
func _wave_key() -> String:
	var w := spawner.waves if spawner else null
	if w == null or w.phase == WaveRunner.Phase.BOSS_WAIT or w.phase == WaveRunner.Phase.BOSS or spawner.boss_spawned_once:
		return "boss"
	return "w%d" % (maxi(w.index, 0) + 1)


func _sample(list: Array) -> void:
	var hp := player.health.current
	if hp < _hp_prev:
		var k := _wave_key()
		_by_wave[k] = int(_by_wave.get(k, 0)) + _hp_prev - hp
	_hp_prev = hp
	var near := INF
	for e: Enemy in list:
		if e.data and not e.data.is_boss and not e.health.is_dead():
			near = minf(near, e.global_position.distance_to(player.global_position))
	if near < INF:
		_dist_sum += near
		_dist_n += 1
	if _wave_key() != "boss":
		var crowd := list.filter(func(e: Enemy) -> bool: return e.data != null and not e.health.is_dead()).size()
		_crowd_max = maxi(_crowd_max, crowd)
		_crowd_sum += crowd
		_crowd_n += 1
	for e: Enemy in list:
		if e.data == null or e.data.is_boss or e.data.is_elite or e.data.boss_feel:
			continue
		_alive_t += DT
		var r := e.reaction
		var dis := (r and (r.is_staggered() or r.is_down())) or e.is_stunned() or e.launch.active()
		if dis:
			_dis_t += DT
		if e.global_position.distance_to(player.global_position) <= NEAR:
			_near_t += DT
			_near_dis += DT if dis else 0.0
		for k in ["stagger", "down", "stun", "launch", "slow"]:
			var on: bool = (k == "stagger" and r != null and r.is_staggered()) or (k == "down" and r != null and r.is_down()) 				or (k == "stun" and e.is_stunned()) or (k == "launch" and e.launch.active()) or (k == "slow" and e._slow_left > 0.0)
			if on:
				_why[k] = float(_why.get(k, 0.0)) + DT
		if e.attack and e.global_position.distance_to(player.global_position) > e.attack.data.trigger_range:
			_far_t += DT
		var st: int = e.attack.state if e.attack else -1
		var was: int = _last.get(e, -1)
		if st == EnemyAttack.State.WINDUP and was != EnemyAttack.State.WINDUP:
			_starts += 1
		if st == EnemyAttack.State.RECOVER and was == EnemyAttack.State.WINDUP:
			_strikes += 1
		_last[e] = st


## 물결 → 보스까지 한 판. miss = 놓치는 예고 비율 (BossSim.SLOPPY_MISS = 서툰 사람).
func run_full(miss: float = 0.0) -> Dictionary:
	miss_rate = miss
	SimSkilled.count(caster)  # 반격 수: 모든 판에서 세기 (0이면 정말 0)
	var w := run_waves()
	var out := {"wave_time": w["time"], "cleared": w["cleared"], "mid_time": w["mid_time"],
		"wave_damage": w["damage"], "boss_time": 0.0, "won": false, "lost": w["lost"], "by": (w["by"] as Dictionary).duplicate()}
	if w["boss"] and not player.is_dead():
		for c in spawner.get_children():
			if c is Enemy and (c as Enemy).data.is_boss:
				boss = c
		if boss:
			var b := run(Bot.DODGE, 200.0)
			out["boss_time"] = b["time"]
			out["boss_stun"] = float(b.get("boss_stun", 0.0)) / maxf(b["time"], 0.1)  # 우두머리 무력화(휘청·기절) 몫
			out["boss_stun_count"] = int(b.get("stun_count", 0))
			out["boss_cut_count"] = int(b.get("cut_count", 0))
			for k in ["big", "death", "killer_big", "frenzy_at"]:  # 탐침
				if b.has(k):
					out[k] = b[k]
			out["won"] = b["won"]
			out["lost"] = b["lost"]
			for k in b["by"]:  # 받은 피해 까닭 (물결 + 우두머리, 키: arrow·contact·minion_<종류>·boss_<종류>)
				out["by"][k] = int(out["by"].get(k, 0)) + int(b["by"][k])
	out["total"] = snappedf(out["wave_time"] + out["boss_time"], 0.1)
	out["damage"] = player.health.max - player.health.current
	out["by_wave"] = _by_wave.duplicate()
	out["charges"] = charge.casts  # 봇 4번 쓴 횟수 (SimCharge)
	out["counters"] = SimSkilled.counters  # 반격 수 (SimSkilled.count로 판 시작에 0)
	out["died_in"] = _wave_key() if player.is_dead() else ""
	out["level"] = growth.progress.level if growth else 1
	out["picks"] = growth.picks.duplicate() if growth else []
	out["max_hp"] = player.health.max
	out["disabled"] = _dis_t / maxf(_alive_t, 0.01)
	out["starts_per_s"] = _starts / maxf(_alive_t, 0.01)
	out["strikes_per_s"] = _strikes / maxf(_alive_t, 0.01)
	var why := {}
	for k in _why:
		why[k] = snappedf(_why[k] / maxf(_alive_t, 0.01), 0.01)
	why["far"] = snappedf(_far_t / maxf(_alive_t, 0.01), 0.01)
	out["near_disabled"] = _near_dis / maxf(_near_t, 0.01)
	out["why"] = why
	out["avg_dist"] = _dist_sum / maxf(_dist_n, 1)
	out["crowd_max"] = _crowd_max
	out["formations"] = spawner.formation_counts.duplicate()  # 대형 묶음 기록 (나옴·버림·다시 시도)
	out["crowd_avg"] = _crowd_sum / maxf(_crowd_n, 1)
	return out


## 결과 한 줄 (로그용).
static func run_line(name: String, r: Dictionary) -> String:
	return "[run-sim] %s: %s total %.1fs (waves %.1f, mid %.1f, boss %.1f), damage %d (waves %d), trash disabled %.0f%% (near %.0f%%), starts %.3f/s, strikes %.3f/s, why %s" % [
		name, "WIN" if r["won"] else ("LOSE" if r["lost"] else "TIMEOUT"), r["total"], r["wave_time"], r["mid_time"],
		r["boss_time"], r["damage"], r["wave_damage"], r["disabled"] * 100.0, r.get("near_disabled", 0.0) * 100.0, r["starts_per_s"], r["strikes_per_s"], str(r.get("why", {}))]


## 성장 판 한 줄: 결과·진 물결·물결별 피해·레벨·고른 패.
static func growth_line(name: String, r: Dictionary) -> String:
	return "[run-growth] %s: %s%s total %.1fs (waves %.1f, boss %.1f, dist %.0f, crowd %d/%.1f), hp %d, level %d, damage by wave %s, picks %s" % [
		name, "WIN" if r["won"] else ("LOSE" if r["lost"] else "TIMEOUT"),
		(" in " + r["died_in"]) if r["died_in"] != "" else "", r["total"], r["wave_time"], r["boss_time"], r.get("avg_dist", 0.0), r.get("crowd_max", 0), r.get("crowd_avg", 0.0), r["max_hp"], r["level"],
		str(r["by_wave"]), ", ".join(r["picks"])]


## 받은 피해 합 (물결별 합: 회복이 있어도 받은 만큼).
static func taken(r: Dictionary) -> int:
	var n := 0
	for k in r.get("by_wave", {}):
		n += int(r["by_wave"][k])
	return n
