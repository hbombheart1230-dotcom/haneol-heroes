class_name SimZoneHop
extends RefCounted
## 시뮬 구역 넘기 (게임 ZoneHop, 2026-12-02 시뮬 맞추기 #3 — build/plan/learned_bands_2026-12-02.md): 그 전에는 물결 1~6을
## 구역 1 설정(걸을 곳·막는 것·장치)으로 돌았다. 게임처럼 구역 끝 물결을 깨면 다음 물결을 붙잡고(hold_check), 봇이 가장 가까운
## 난간까지 걸어가 뛰어넘는 시간(거리/걷기 속도 + 넘기 동작)이 지나면 다음 구역을 입힌다: 걸을 곳·막는 것·우두머리 자리·
## 무대 장치(ZoneData.hazards_in)·날아가던 탄 지우기·착지 자리·넘는 동안 무적. 게임 ZoneHop._apply와 같은 차례.
## 빠진 것: 소품 막힘(Obstacles.from_props — 시뮬에는 Arena 소품이 없다), 그림·빛.

const DEFAULT_FEEL := preload("res://data/stages/zones/zone_hop_feel.tres")

var sim: StageSim
var st: StageTheme
var plan: ZonePlan
var feel: ZoneHopFeel
## 넘기까지 남은 시간 (음수 = 넘는 중 아님).
var travel := -1.0
## 넘은 횟수 (보고).
var hops := 0
## 넘는 동작 길이 (난간 앞에서부터, 게임 ZoneHop._hop의 무적과 같은 몫) / 이번 넘기에 무적을 줬는지.
var _hop_time := 0.0
var _invuln_given := false


## 구역이 둘 이상인 무대면 붙여 첫 구역을 입히고 돌려준다 (아니면 null).
static func attach(p_sim: StageSim, p_st: StageTheme) -> SimZoneHop:
	var z := SimZoneHop.new()
	z.sim = p_sim
	z.st = p_st
	z.plan = ZonePlan.new(p_st.zones)
	if not z.plan.active():
		return null
	z.feel = p_st.zone_hop if p_st.zone_hop else DEFAULT_FEEL
	var sp := p_sim.spawner
	var prev: Callable = sp.hold_check
	sp.hold_check = func() -> bool: return (prev.is_valid() and bool(prev.call())) or z.holding()
	z._apply(z.plan.zone(), false)
	return z


## 다음 물결을 붙잡는 중 (게임 ZoneHop.holding: 넘는 중이거나 구역 끝 물결을 깼다).
func holding() -> bool:
	return plan.active() and (travel >= 0.0 or _zone_cleared())


func _zone_cleared() -> bool:
	var w := sim.spawner.waves if sim and sim.spawner else null
	return w != null and w.index >= 0 and (w.phase == WaveRunner.Phase.GAP or w.phase == WaveRunner.Phase.BOSS_WAIT) \
		and plan.ends_zone(w.index)


## 판 시각 한 틀 (StageSim._tick_hazards).
func tick(dt: float) -> void:
	if sim == null or not plan.active():
		return
	if travel < 0.0 and _zone_cleared() and plan.next_zone() != null:
		var p := sim.player
		var e := plan.nearest_exit(p.global_position)
		var walk := 0.0 if e == Vector2.INF else p.global_position.distance_to(e) / maxf(p.move_speed, 1.0)
		_hop_time = feel.approach_max + feel.rise_time + feel.cover_time + feel.land_time
		travel = walk + _hop_time
		_invuln_given = false
	if travel >= 0.0:
		if not _invuln_given and travel <= _hop_time:  # 난간에 닿아 뛰기 시작: 게임처럼 넘는 내내 + 0.6초 무적
			_invuln_given = true
			sim.player.grant_invulnerability(_hop_time + 0.6)
		travel -= dt
		if travel < 0.0:
			_hop()


func _hop() -> void:
	plan.advance()
	hops += 1
	var p := sim.player
	p.global_position = plan.zone().entry  # 무적은 뛰기 시작할 때 (tick)
	_apply(plan.zone(), true)


## 게임 ZoneHop._apply 중 싸움에 닿는 것만.
func _apply(z: ZoneData, clear_shots: bool) -> void:
	var area: PackedVector2Array = z.walk_area if z.walk_area.size() >= 3 else st.walk_area
	sim.player.walk_area = area
	var sp := sim.spawner
	sp.zone_gen += 1
	sp.walk_area = area
	sp.boss_point = z.boss_at if z.has_boss_at else Vector2.INF
	if sim.obstacles:
		var list := (st.map_blockers if z.background_path == "" else z.blockers).duplicate()
		if StageSim.BODY and z.props:
			list.append_array(StageSim.prop_blockers(st))  # 탐침: 소품 막힘 (게임 ZoneLook)
		sim.obstacles.build(list)
	if clear_shots:  # 게임 ZoneHop._apply처럼 아래 전체(재귀): 적 화살은 생성기 밑에 붙는다 (enemy_actions.gd)
		for n in sim.suite.find_children("*", "Node2D", true, false):
			if n is Projectile or n is EnemyArrow:
				n.queue_free()
			elif n is BossMark:
				(n as BossMark).struck = true  # 늦게 터질 표시가 옛 구역 자리에 남지 않게 (게임과 같게)
				n.queue_free()
	if sim.hazards:
		sim.hazards.level = maxi(sim.level, 0)  # 난이도 장치 박자 (게임 StageApply), 구역마다 다시 세울 때도
		sim.hazards.setup(z.hazards_in(st))


## 판 정리: 시뮬과 서로 붙든 고리를 끊는다.
func end() -> void:
	sim = null
