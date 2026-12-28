class_name SurvivalSpawn
extends RefCounted
## 끝없는 싸움의 등장 (EnemySpawner.tick이 survival이 있을 때만 부른다, SurvivalData): 줄(SurvivalQueue)에서 꺼내
## 보이는 화면 가장자리 바로 밖, 걸을 수 있는 곳에 세운다. 뒤처진 졸병은 지우고 줄로 되돌린다 (체력째, 처치 아님).
## 정예·중장·대장·대형 구성원은 건드리지 않는다 (META가 붙은 이 길의 졸병만).
## 무대에 survival이 없으면 setup이 끄고, 지금 등장(물결·시간)은 그대로다.

const META := &"survival_grunt"
const TRIES := 6
const RECALL_EVERY := 15
const RUSH_HOLD := 0.3  # 훑기 간격(0.25초)보다 조금 길게

## 측정 판(tools/bench/bench_loop.gd)만 넣는다. 게임에는 이 값을 바꾸는 곳이 없다.
## bench_cap > 0: 화면 상한을 이 수로 고정. bench_recall 0/1: 되돌리기 끔/켬 (-1 = 데이터). bench_god: 영웅 체력을 늘 가득.
static var bench_cap: int = 0
static var bench_recall: int = -1
static var bench_god: bool = false
## 마지막으로 켠 판의 줄 (시뮬 [vs-surv] 줄이 판 끝에 처치 수를 읽는다, tools/sim/surv_sim.gd).
static var last: SurvivalQueue


## 무대 입히기 (StageApply.stage, 난이도 뒤): 있으면 켜고 상한을 정한다, 없으면 끈다.
static func setup(sp: EnemySpawner, d: SurvivalData, run_seed: int) -> void:
	if sp == null:
		return
	sp.survival_data = d
	sp.survival = SurvivalQueue.new(run_seed) if d else null
	sp.survival_run = SurvivalRounds.new(d, run_seed) if d and not d.pool.is_empty() else null
	sp.survival_scale = SurvivalScale.new() if sp.survival_run else null
	sp.survival_load = SurvivalLoad.new() if sp.survival_run else null
	if d:
		last = sp.survival
		sp.horde_enabled = false
		sp.max_alive = cap_of(d)


## 이 판이 끝없는 싸움인지 (Main: 생성기에 줄이 있으면).
static func on(m: Node) -> bool:
	var sp: EnemySpawner = m.get("spawner") if m else null
	return sp != null and sp.survival != null


## 패 고르기 (RunOffers): 고를 패가 처음 바닥난 시각을 줄에 적는다 (다 익힘 — 기록·시뮬).
static func note_cards(m: Node, empty: bool) -> void:
	var q: SurvivalQueue = m.spawner.survival
	if empty and q.cards_done_at < 0.0:
		q.cards_done_at = m.spawner.elapsed


static func cap_of(d: SurvivalData) -> int:
	return bench_cap if bench_cap > 0 else d.cap


static func recall_on(d: SurvivalData) -> bool:
	return d.recall if bench_recall < 0 else bench_recall == 1


static func tick(sp: EnemySpawner, _delta: float) -> void:
	var q := sp.survival
	var d := sp.survival_data
	var hero := MetaRef.valid(sp.target) as Node2D
	if q == null or d == null or hero == null:
		return
	if bench_god and hero is Player and (hero as Player).health:
		(hero as Player).health.current = (hero as Player).health.max
	var view := _view(sp, hero)
	if recall_on(d) and Engine.get_physics_frames() % RECALL_EVERY == 0:  # 뒤처짐 훑기는 0.25초마다 (매 틱 훑을 까닭 없음)
		recall_far(sp, q, view, d)
	if Engine.get_physics_frames() % RECALL_EVERY == 0:
		rush(sp, view, d.rush_in)
	var cap := cap_of(d)
	var run := sp.survival_run if bench_cap <= 0 else null  # 재기 판(상한 고정)은 바퀴 없이 무대 표로
	if run:
		var k := run.index_at(sp.elapsed)
		if k != q.at_round:
			_enter_round(sp, run, k)
		elif Engine.get_physics_frames() % RECALL_EVERY == 7:  # 다음 바퀴 그림을 뒤에서 읽어 두기 (새 종류 첫 등장 멈춤 방지)
			var nr: Dictionary = run.round_at(k + 1)
			sp.survival_load.warm_step(Array(nr["kinds"]) + [nr["formation"], nr["elite"], nr["element"]])
			sp.survival_load.reap()
			sp.survival_load.drop_step(q.back_data())
		for ev in run.due(sp.elapsed):
			var form := sp.survival_load.get_res(run.round_at(ev[1])["formation"]) as FormationData
			var keep := sp.max_alive
			sp.max_alive = cap_of(d) + d.burst_extra - Enemy.ai_data().horde_extra_alive  # 무리는 상한을 burst_extra만큼만 잠깐 넘김
			SurvivalEvents.run(sp, ev[0], sp.survival_scale.formation(form, ev[1], run))
			sp.max_alive = keep
		if q.elite_round != k and d.elites_at(k) > 0 and sp.elapsed - k * d.round_time >= d.elite_at:
			q.elite_round = k
			_elites(sp, run, k, view)
		if run.breathing(sp.elapsed):
			return
		cap = maxi(ceili(cap * d.cap_scale(k)), 1)
	sp.max_alive = cap
	var alive := sp.alive_count()
	var n := 0
	var packs := d.pack_max > 0
	while alive < cap and n < maxi(d.spawn_per_tick, 1):
		if packs and q.pack_left <= 0:  # 빈자리가 한 무리만큼 나야 다음 무리 (화면이 비면 바로)
			if cap - alive < mini(SurvivalQueue.pack_need(d.pack_min, d.pack_max), cap):
				return
			q.start_pack(d.pack_min, d.pack_max)
		var item := q.next(sp.spawn_table, sp.spawn_weights)
		if item.is_empty():
			return
		var out := body_view(view, item[0])
		var at := pack_point(sp, q, out, d) if packs else spawn_point(sp, q, out, d)
		q.pack_left -= 1
		var t0 := Time.get_ticks_usec()
		var e := sp.spawn_at(item[0], at, func(x: Enemy) -> void: x.set_meta(META, true))
		if e == null:
			q.put_front(item)
			return
		q.on_spawned(Time.get_ticks_usec() - t0)
		if int(item[1]) > 0:
			e.health.current = mini(int(item[1]), e.health.max)
		e.killed.connect(q.on_killed)
		alive += 1
		n += 1


## 새 바퀴: 이번 바퀴 그림을 쥐고 다음 바퀴 것을 뒤에서 읽기 시작, 생성기 표를 이번 바퀴 종류(배율 사본)로.
## 가중치는 약한(체력 낮은) 종류부터 SurvivalData.weights — 화면 수가 적어도 한 번에 여럿 쓸리게 (메인 12-22).
## 줄에 되돌아가 기다리는 졸병은 제 바퀴 사본 그대로 나온다.
static func _enter_round(sp: EnemySpawner, run: SurvivalRounds, k: int) -> void:
	sp.survival.at_round = k
	var cur: Dictionary = run.round_at(k)
	var nxt: Dictionary = run.round_at(k + 1)
	sp.survival_load.hold(Array(cur["kinds"]) + [cur["formation"], cur["elite"], cur["element"]])
	sp.survival_load.prefetch(Array(nxt["kinds"]) + [nxt["formation"], nxt["elite"], nxt["element"]])
	var table: Array[EnemyData] = []
	var w := PackedFloat32Array()
	var got: Array[EnemyData] = []
	for p in cur["kinds"]:
		var e := sp.survival_load.get_res(p) as EnemyData
		if e:
			got.append(e)
	got.sort_custom(func(a: EnemyData, b: EnemyData) -> bool: return a.max_hp < b.max_hp or a.max_hp == b.max_hp and String(a.id) < String(b.id))
	var dw := sp.survival_data.weights
	for i in got.size():
		table.append(sp.survival_scale.enemy(got[i], k, run))
		w.append(dw[mini(i, dw.size() - 1)] if not dw.is_empty() else 1.0)
	if not table.is_empty():
		sp.spawn_table = table
		sp.spawn_weights = w


## 보이는 화면 (카메라가 없으면 영웅 둘레 세로 화면 한 장).
## 이 바퀴의 정예: 화면 가장자리에서 예고 뒤에 (있는 정예 길 SpawnWaves.warn — 정예 배율·이름표·등장 연출 그대로), 수치는 바퀴 배율.
static func _elites(sp: EnemySpawner, run: SurvivalRounds, k: int, view: Rect2) -> void:
	var e := sp.survival_load.get_res(run.round_at(k)["elite"]) as EnemyData
	if e == null:
		return
	var el := sp.survival_load.get_res(run.round_at(k)["element"]) as BossElementSet
	var kit := sp.survival_scale.at_home(sp.survival_scale.enemy(e, k, run), el)
	for i in sp.survival_data.elites_at(k):
		SpawnWaves.warn(sp, kit, spawn_point(sp, sp.survival, body_view(view, e), sp.survival_data), true, 0.4 * i)


static func _view(sp: EnemySpawner, hero: Node2D) -> Rect2:
	var v := CameraView.settled_rect(sp.get_viewport()) if sp.is_inside_tree() else Rect2()
	if v.has_area():
		v = v.merge(CameraView.rect(sp.get_viewport()))  # 카메라는 뛰는 영웅을 늦게 따라온다: 아직 비추는 곳도 화면
	return v if v.has_area() else Rect2(hero.global_position - Vector2(360, 640), Vector2(720, 1280))


## 순수 (시험): 발이 이 밖에 있으면 몸도 화면 밖 (그림은 발에서 위로 선다 — 옆은 반폭, 아래 가장자리는 키만큼 더, OffscreenCatchup.sprite_pad).
static func body_view(view: Rect2, d: EnemyData) -> Rect2:
	var pad := OffscreenCatchup.sprite_pad(d)
	return view.grow_individual(pad.x, 0.0, pad.x, pad.y)


## 가장자리 밖 자리: 화면 가운데에서 무작위 방향으로 나가 (화면 + edge) 테두리에 닿는 곳. 걸을 곳 안으로 당긴 뒤
## 화면 안이 되거나 막힌 자리면 다른 방향으로 (TRIES번). 다 안 되면 마지막 자리 (지도 끝: 화면 안 가장자리일 수 있다).
static func spawn_point(sp: EnemySpawner, q: SurvivalQueue, view: Rect2, d: SurvivalData) -> Vector2:
	var p := view.get_center()
	for _i in TRIES:
		var dir := Vector2.from_angle(q.angle())
		p = sp.bounded(ring_point(view, dir, lerpf(d.edge_min, d.edge_max, q.frac())))
		var blocked := sp.blocked_check.is_valid() and bool(sp.blocked_check.call(p, sp.spawn_clearance))
		if not view.has_point(p) and not blocked:
			return p
	return p


## 무리의 자리: 무리 방향의 가장자리 밖 한 점 둘레 pack_spread 안 (걸을 곳 안으로 당김). 화면 안이거나 막혔으면 다시 흩고,
## 그래도 안 되면 (지도 끝·벽) 무리 방향을 버리고 예전처럼 아무 쪽.
static func pack_point(sp: EnemySpawner, q: SurvivalQueue, view: Rect2, d: SurvivalData) -> Vector2:
	var base := ring_point(view, Vector2.from_angle(q.pack_angle), lerpf(d.edge_min, d.edge_max, q.pack_frac) + d.pack_spread)
	for _i in TRIES:
		var p := sp.bounded(base + q.scatter(d.pack_spread))
		var blocked := sp.blocked_check.is_valid() and bool(sp.blocked_check.call(p, sp.spawn_clearance))
		if not view.has_point(p) and not blocked:
			return p
	q.pack_angle = q.angle()  # 이 쪽은 막혔다: 남은 무리는 다른 쪽에서
	return spawn_point(sp, q, view, d)


## 순수 (시험): 화면 view 가운데에서 dir로 나가 (view를 edge만큼 넓힌) 테두리에 닿는 점.
static func ring_point(view: Rect2, dir: Vector2, edge: float) -> Vector2:
	var half := view.size * 0.5 + Vector2(edge, edge)
	var tx := half.x / absf(dir.x) if absf(dir.x) > 0.0001 else INF
	var ty := half.y / absf(dir.y) if absf(dir.y) > 0.0001 else INF
	return view.get_center() + dir * minf(tx, ty)


## 순수 (시험): 되돌릴 만큼 먼지 — 화면을 (크기 × beyond)만큼 넓힌 사각 밖.
static func too_far(view: Rect2, p: Vector2, beyond: float) -> bool:
	return not view.grow_individual(view.size.x * beyond, view.size.y * beyond, view.size.x * beyond, view.size.y * beyond).has_point(p)


## 화면 밖의 졸병은 들어올 때까지 빨리 걷는다 (Enemy.boost). 들어오면 여기서 바로 푼다: 북·깃발 둘레 (EnemyAura)가 같은 남은 시간을
## 늘려 주어, 두면 그 둘레에 있는 내내 이 빠르기가 남는다. 둘레의 제 배율은 다음 틱에 다시 걸린다.
static func rush(sp: EnemySpawner, view: Rect2, mult: float) -> void:
	for c in sp.get_children():
		var e := c as Enemy
		if e == null or not e.has_meta(META) or e.is_queued_for_deletion():
			continue
		if not view.has_point(e.global_position):
			e.boost(mult, RUSH_HOLD)
		elif is_equal_approx(e._boost, mult):
			e._boost_left = 0.0


## 뒤처진 졸병을 지우고 줄에 (체력째). 이 길로 나온 졸병(META)만, 한 틱 recall_per_tick까지.
static func recall_far(sp: EnemySpawner, q: SurvivalQueue, view: Rect2, d: SurvivalData) -> void:
	var left := maxi(d.recall_per_tick, 0)
	for c in sp.get_children():
		if left <= 0:
			return
		var e := c as Enemy
		if e == null or not e.has_meta(META) or e.is_queued_for_deletion() or e.health == null or e.health.is_dead():
			continue
		if not too_far(view, e.global_position, d.recall_beyond):
			continue
		e.remove_meta(META)
		if e.killed.is_connected(q.on_killed):
			e.killed.disconnect(q.on_killed)
		q.give_back(e.data, e.health.current)
		e.queue_free()
		left -= 1
