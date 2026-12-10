extends GdUnitTestSuite
## 밀도 변형 (WaveSetData.alive_cap_add)과 중간 우두머리 물결 뒤 회복 (elite_clear_heal, WaveBreath): 기본 꺼짐.

const STAGES := ["hansan_1592", "manchuria_395", "gyeongbokgung_1433", "chochungdo"]


func _wave_set(caps: Array, elite_at: int) -> WaveSetData:
	var ws := WaveSetData.new()
	ws.max_alive = 14
	var list: Array[WaveData] = []
	for i in caps.size():
		var w := WaveData.new()
		w.max_alive = caps[i]
		w.elite_last = i == elite_at
		list.append(w)
	ws.waves = list
	return ws


## 사용자 결정 (D안): 동시 상한 +8, 등장 간격 0.06초. 무리 물결 뒤 회복은 꺼짐.
func test_every_stage_uses_plan_d_density() -> void:
	for id in STAGES:
		var st := load("res://data/stages/%s.tres" % id) as StageTheme
		assert_int(st.waves.alive_cap_add).override_failure_message(id).is_equal(8)
		assert_float(st.waves.spawn_stagger).override_failure_message(id).is_equal_approx(0.06, 0.0001)
		assert_float(st.waves.elite_clear_heal).override_failure_message(id).is_equal(0.0)
		assert_float(st.waves.wave_clear_heal).override_failure_message(id).is_equal_approx(0.1, 0.0001)  # 물결마다 10% (테스터 의견)


func test_cap_add_raises_wave_and_stage_cap() -> void:
	var ws := _wave_set([8, 14, 0], -1)
	var r := WaveRunner.new(ws)
	r.index = 0
	assert_int(r.wave_cap(14)).is_equal(8)
	ws.alive_cap_add = 4
	assert_int(r.wave_cap(14)).is_equal(12)
	r.index = 1
	assert_int(r.wave_cap(14)).is_equal(18)
	r.index = 2  # 물결 값 없음 → 무대 상한 + 더하기
	assert_int(r.wave_cap(14)).is_equal(18)
	r.index = 1  # 난이도 추가분(cap 16)도 그대로 얹힌다
	assert_int(r.wave_cap(16)).is_equal(20)


func test_heal_only_after_elite_wave_and_only_when_on() -> void:
	var ws := _wave_set([8, 8], 1)
	var r := WaveRunner.new(ws)
	var h := Health.new()
	h.max = 100
	h.current = 40
	r.index = 1
	ws.wave_clear_heal = 0.0
	assert_int(WaveBreath.on_cleared(r, h)).is_equal(0)  # 꺼짐
	ws.elite_clear_heal = 0.25
	r.index = 0
	assert_int(WaveBreath.on_cleared(r, h)).is_equal(0)  # 정예 물결 아님
	r.index = 1
	assert_int(WaveBreath.on_cleared(r, h)).is_equal(25)
	assert_int(h.current).is_equal(65)
	h.free()


func test_every_cleared_wave_heals_a_tenth_and_elite_wave_adds_its_own() -> void:
	var ws := _wave_set([8, 8], 1)
	var r := WaveRunner.new(ws)
	var h := Health.new()
	h.max = 100
	h.current = 50
	r.index = 0
	assert_int(WaveBreath.on_cleared(r, h)).is_equal(10)  # 기본 10%
	assert_int(h.current).is_equal(60)
	ws.elite_clear_heal = 0.25
	r.index = 1
	assert_int(WaveBreath.on_cleared(r, h)).is_equal(35)  # 10% + 중간 우두머리 몫 25%
	h.current = 95
	assert_int(WaveBreath.on_cleared(r, h)).is_equal(5)  # 넘치는 만큼은 안 센다
	h.free()


func test_no_heal_for_a_dead_hero_or_without_a_target() -> void:
	var ws := _wave_set([8], -1)
	var r := WaveRunner.new(ws)
	var h := Health.new()
	h.max = 100
	h.current = 50
	h.kill()  # 쓰러짐 (결과 화면 쪽)
	assert_int(WaveBreath.on_cleared(r, h)).is_equal(0)
	assert_int(WaveBreath.on_cleared(r, null)).is_equal(0)
	h.free()


func test_last_wave_clear_heals_once_and_the_boss_phase_never_clears() -> void:
	var ws := _wave_set([8], -1)
	var r := WaveRunner.new(ws, 0.0)
	var h := Health.new()
	h.max = 100
	h.current = 50
	var healed := 0
	for i in 400:
		var ev := r.tick(0.1, 0, false)
		if ev == WaveRunner.Event.CLEARED:
			healed += WaveBreath.on_cleared(r, h)
	assert_int(r.phase).is_equal(WaveRunner.Phase.BOSS)  # 마지막 물결을 깨면 우두머리 쪽으로
	assert_int(healed).is_equal(10)  # 마지막 물결은 한 번만 회복, 우두머리 단계에서는 더 없음
	h.free()


class _Target extends Node2D:
	var health: Health


func test_spawner_emits_wave_healed_with_the_applied_amount() -> void:
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	var t: _Target = auto_free(_Target.new())
	t.health = auto_free(Health.new())
	t.health.max = 100
	t.health.current = 70
	sp.target = t
	add_child(sp)
	add_child(t)
	sp.set_waves(_wave_set([8, 8], -1))
	var got: Array[int] = []
	sp.wave_healed.connect(func(n: int) -> void: got.append(n))
	for i in 200:
		sp.tick(0.1)
	assert_array(got).is_not_empty()
	assert_int(got[0]).is_equal(10)
	assert_int(t.health.current).is_equal(100 if got.size() >= 3 else mini(70 + 10 * got.size(), 100))
