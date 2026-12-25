extends GdUnitTestSuite
## 물결의 숨 (WaveTide·SpawnTide, 12-25): 수는 그대로, 밀물로 나눠 한 방향에서, 6 이하로 줄면 다음 밀물, 정점에 대형 하나.

const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")
const DT := 0.05
const ON := ["hansan_1592", "chochungdo"]


func _st(id: String) -> StageTheme:
	return load("res://data/stages/%s.tres" % id) as StageTheme


func _runner(units: int, tide: int, forms: PackedInt32Array = PackedInt32Array()) -> WaveRunner:
	var ws := WaveSetData.new()
	ws.max_alive = 14
	ws.alive_cap_add = 8
	ws.refill_each = true
	ws.spawn_stagger = 0.0
	var w := WaveData.new()
	for i in units:
		w.enemies.append(SOLDIER)
	for i in forms:
		var f := FormationData.new()
		f.count = 10
		w.formations.append(f)
	w.formation_after = forms
	w.tide = tide
	ws.waves = [w]
	var r := WaveRunner.new(ws, 0.0)
	r.tick(DT, 0, false)
	return r


## 지금 낼 수 있는 만큼 낸다: [졸병 수, 대형 수].
func _drain(r: WaveRunner, alive: int) -> Array:
	var n := [0, 0]
	while true:
		var x := r.next_spawn(alive + n[0] + n[1] * 10, 14)
		if x.is_empty():
			return n
		n[1 if x[0] is FormationData else 0] += 1
	return n


func test_off_by_default_and_on_for_late_waves_of_two_stages() -> void:
	assert_int(WaveData.new().tide).is_equal(0)
	for id in ON:
		var got := _st(id).waves.waves.map(func(w: WaveData) -> bool: return w.tide > 0)
		assert_array(got).override_failure_message(id).is_equal([false, false, false, true, true, true])
	assert_object(_runner(10, 0).tide).is_null()


## 다시 묶어도 나올 적과 대형이 하나도 빠지거나 늘지 않고 (경험치·패 수), 밀물은 한산 14·초충도 20까지 고르게 나눔 (초충도는 14면 봇 이김 +6/24라 키움, 20이면 27 대 28/40).
func test_same_enemies_and_formations_in_every_difficulty() -> void:
	for id in ON:
		var ws := _st(id).waves
		for i in [3, 4, 5]:
			for smart in [0, 2, 4]:
				var r := WaveRunner.new(ws, 0.0)
				r.smarts = smart
				r._start(i)
				var w: WaveData = ws.waves[i]
				var want := WaveSwarm.expand(w.enemies, ws.melee_count_mult)
				var forms := w.formations_at(smart)
				var msg := "%s 물결 %d 똑똑함 %d %s" % [id, i + 1, smart, r.tide.sizes]
				var units := r._queue.filter(func(x: Variant) -> bool: return x is EnemyData)
				assert_array(units).override_failure_message(msg).is_equal(want)  # 졸병 차례도 그대로
				assert_int(r._queue.size() - units.size()).override_failure_message(msg).is_equal(forms.size())
				for n in r.tide.sizes:
					assert_int(n).override_failure_message(msg).is_between(w.tide - 6, w.tide)
				var row := 0
				for x: Variant in r._queue:  # 한 밀물에 대형 하나 (대형이 밀물보다 많지 않은 동안)
					row = row + 1 if x is FormationData else 0
					assert_int(row).override_failure_message(msg).is_less_equal(1 if forms.size() <= r.tide.sizes.size() else 2)


func test_one_tide_at_a_time_then_waits_for_the_ebb() -> void:
	var r := _runner(28, 14)
	assert_array(_drain(r, 0)).is_equal([14, 0])
	assert_int(r.tide.index).is_equal(0)
	assert_bool(r.in_first_group()).is_true()
	assert_array(_drain(r, 7)).is_equal([0, 0])  # 일곱 남음: 아직
	assert_array(_drain(r, 6)).is_equal([14, 0])  # 여섯: 다음 밀물이 한꺼번에
	assert_bool(r.in_first_group()).is_false()
	assert_int(r.tick(DT, 1, false)).is_equal(WaveRunner.Event.NONE)
	assert_int(r.tick(DT, 0, false)).is_equal(WaveRunner.Event.CLEARED)


func test_formation_stands_at_the_crest() -> void:
	var r := _runner(28, 14, PackedInt32Array([8, 9]))
	assert_array(_drain(r, 0)).is_equal([14, 0])
	assert_array(_drain(r, 7)).is_equal([0, 0])  # 정점 전
	r.tick(r.data.tide_crest_time, 14, false)
	assert_array(_drain(r, r.data.tide_crest_left + 1)).is_equal([0, 0])
	assert_array(_drain(r, r.data.tide_crest_left)).is_equal([0, 1])  # 대형 하나, 둘째 대형은 다음 밀물 몫
	assert_array(_drain(r, 6)).is_equal([14, 0])
	r.tick(r.data.tide_crest_time, 14, false)
	assert_array(_drain(r, 0)).is_equal([0, 1])


## 밀물을 3초 안에 쓸어버리면 빈 바닥에서 기다리지 않고 대형이 바로 선다. 그래도 대형을 건너뛰어 다음 밀물이 먼저 오지는 않는다.
func test_formation_comes_early_when_the_tide_is_swept() -> void:
	var r := _runner(28, 14, PackedInt32Array([8]))
	_drain(r, 0)
	assert_float(r.tide.age).is_less(r.data.tide_crest_time)
	assert_array(_drain(r, r.data.tide_next_left)).is_equal([0, 1])


## 정예 자리(null)와 when_left 대형은 맨 뒤, 졸병이 없으면 밀물도 없음 (적장 사냥 칸).
func test_elite_and_waiting_formation_stay_last() -> void:
	var late := FormationData.new()
	late.when_left = 1
	var laid := WaveTide.arrange([SOLDIER, late, SOLDIER, null], 1)
	assert_array(laid[0]).is_equal([SOLDIER, SOLDIER, late, null])
	assert_array(Array(laid[1])).is_equal([1, 1])
	assert_int((WaveTide.arrange([null], 14)[1] as PackedInt32Array).size()).is_equal(0)


## 자리: 한 밀물은 부채 안에 모이고, 다음 밀물은 다른 쪽에서. 화면이 없으면 walk_in_dist 밖.
func test_a_tide_comes_from_one_side_and_the_next_from_another() -> void:
	var hero: Node2D = auto_free(Node2D.new())
	add_child(hero)
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.target = hero
	add_child(sp)
	sp.set_physics_process(false)
	for s in 12:
		sp.rng.seed = s
		sp.waves = _runner(42, 14)
		var last := INF
		for k in 3:
			for i in 14:
				var x := sp.waves.next_spawn(0, 14)
				var w: WaveData = sp.waves.data.waves[0]
				var p := SpawnTide.rise_point(sp, Vector2.ZERO) if k == 0 else SpawnTide.walk_point(sp, Vector2.ZERO, w, x[0])
				var off := absf(angle_difference(p.angle(), sp.waves.tide.dir))
				assert_float(off).override_failure_message("밀물 %d %s" % [k, p]).is_less_equal(deg_to_rad(46.0))
				if k > 0:
					assert_float(p.length()).is_greater(w.walk_in_dist - 1.0)
			if last < INF:
				assert_float(absf(angle_difference(last, sp.waves.tide.dir))).is_greater(PI * 0.48)
			last = sp.waves.tide.dir


## 벽을 등진 쪽으로는 밀물이 오지 않는다 (왼쪽이 막힌 곳: 첫 밀물은 오른쪽 셋 가운데).
func test_first_tide_picks_the_open_side() -> void:
	var hero: Node2D = auto_free(Node2D.new())
	add_child(hero)
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.target = hero
	sp.arena_rect = Rect2(-40, -700, 900, 1400)
	add_child(sp)
	sp.set_physics_process(false)
	for s in 8:
		sp.rng.seed = s
		sp.waves = _runner(14, 14)
		sp.waves.next_spawn(0, 14)
		SpawnTide.rise_point(sp, Vector2.ZERO)
		assert_float(absf(angle_difference(0.0, sp.waves.tide.dir))).is_less_equal(PI * 0.25 + 0.01)


## 북 신호수(한산 4물결)의 밀물에는 조총 줄이 있다 (12-22 결정: 북에 맞춰 줄이 쏜다), 모든 난이도.
func test_hansan_drum_shares_its_tide_with_a_gunner_line() -> void:
	for smart in [0, 2, 4]:
		var r := WaveRunner.new(_st("hansan_1592").waves, 0.0)
		r.smarts = smart
		r._start(3)
		var after_drum := false
		var units_between := 0
		for x: Variant in r._queue:
			if x is EnemyData and String((x as EnemyData).id) == "hs_drum_signal":
				after_drum = true
			elif after_drum and x is FormationData:
				break
			elif after_drum:
				units_between += 1
		assert_bool(after_drum).is_true()
		assert_int(units_between).override_failure_message("똑똑함 %d: 북 뒤 %d마리" % [smart, units_between]).is_less(14)


## 진짜 등장 길 (SpawnWaves.tick, 카메라·막는 원): 첫 밀물은 화면 안에서 솟고, 다음 밀물은 화면 밖에서, 막힌 자리엔 없다.
func test_real_spawns_rise_first_then_walk_in_from_outside() -> void:
	var hero: Node2D = auto_free(Node2D.new())
	add_child(hero)
	var cam := Camera2D.new()
	hero.add_child(cam)
	cam.make_current()
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.enemy_scene = load("res://scenes/enemy.tscn")
	sp.target = hero
	add_child(sp)
	sp.set_physics_process(false)
	sp.set_process(false)
	var half := sp.view_half()
	assert_float(half.x).is_less(INF)
	var rock := Vector2(half.x + 60.0, 0.0)  # 오른쪽 화면 바로 밖의 바위
	sp.blocked_check = func(p: Vector2, m: float) -> bool: return p.distance_to(rock) < 120.0 + m
	for s in 6:
		for c in sp.get_children():
			c.free()
		sp.rng.seed = s
		sp.set_waves(_runner(28, 14).data)
		for i in 60:
			SpawnWaves.tick(sp, DT)
		var first := sp.get_children().filter(func(c: Node) -> bool: return c is Enemy)
		assert_int(first.size()).is_equal(14)
		for e: Enemy in first:
			assert_bool(SpawnEntry.rising(e)).is_true()
			assert_bool(SpawnEntry.outside(sp, Vector2.ZERO, e.global_position)).is_false()
			e.free()
		for i in 20:
			SpawnWaves.tick(sp, DT)
		var next := sp.get_children().filter(func(c: Node) -> bool: return c is Enemy)
		assert_int(next.size()).is_equal(14)
		for e: Enemy in next:
			var msg := "씨앗 %d %s" % [s, e.global_position]
			assert_bool(SpawnEntry.rising(e)).override_failure_message(msg).is_false()
			assert_bool(SpawnEntry.outside(sp, Vector2.ZERO, e.global_position)).override_failure_message(msg).is_true()
			assert_bool(bool(sp.blocked_check.call(e.global_position, sp.spawn_clearance - 1.0))).override_failure_message(msg).is_false()
