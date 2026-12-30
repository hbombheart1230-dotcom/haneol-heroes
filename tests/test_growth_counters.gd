extends GdUnitTestSuite
## 영웅 성장에 맞서는 적 버릇 넷 (GrowthCounters, EnemyTraitData LATE_STRIKE·PUNISH_CHARGE·DASH_END·GUARD_BREAK).

const DT := 1.0 / 60.0


func after_test() -> void:
	EnemyAttack.active_windups = 0


func _hero(at: Vector2) -> Player:
	var p: Player = auto_free(Player.new())
	add_child(p)
	p.global_position = at
	return p


func _slam() -> EnemyAttackData:
	var d := EnemyAttackData.new()
	d.kind = EnemyAttackData.Kind.SLAM
	d.trigger_range = 200.0
	d.windup = 0.6
	d.radius = 80.0
	d.cooldown = 2.0
	return d


## 늦게 치기: 고리가 다 찬 채 late_hold초 더 있다가 친다 (예고 길이는 그대로, 한 박자만 더).
func test_late_hold_waits_full_then_strikes() -> void:
	var p := _hero(Vector2(300, 0))  # 고리 밖: 결과는 빗나감이지만 치는 시각만 본다
	var a := EnemyAttack.new(_slam())
	a.late_hold = 0.3
	a.begin_windup(Vector2.ZERO, p)
	var t := 0.0
	var struck := -1.0
	while t < 1.5 and struck < 0.0:
		t += DT
		if a.tick(DT, Vector2.ZERO, p) != EnemyAttack.Result.NONE:
			struck = t
		elif t > 0.65 and t < 0.85:
			assert_float(a.windup_ratio()).is_equal(1.0)  # 숨 고르는 동안 가득 찬 채
	assert_float(struck).is_between(0.88, 0.95)


func test_late_hold_skips_shots_and_zero_is_old() -> void:
	var p := _hero(Vector2(100, 0))
	var shot := _slam()
	shot.kind = EnemyAttackData.Kind.SHOOT
	for d: EnemyAttackData in [shot, _slam()]:
		var a := EnemyAttack.new(d)
		a.late_hold = 0.3 if d == shot else 0.0
		a.begin_windup(Vector2.ZERO, p)
		var t := 0.0
		while t < 1.5 and a.tick(DT, Vector2.ZERO, p) == EnemyAttack.Result.NONE:
			t += DT
		assert_float(t).is_less(TellShowData.get_default().windup_for(d, 0) + 0.05)  # 보통의 쏘기는 겨눔이 조금 길다 (shot_add), 숨 고르기 0.3은 없음


## 이어치기 다음 타는 숨 고르지 않는다 (콤보마다 한 박자씩 늘지 않게).
func test_late_hold_only_first_hit_of_combo() -> void:
	var p := _hero(Vector2(300, 0))
	var first := _slam()
	var second := _slam()
	first.follow_up = second
	first.follow_gap = 0.1
	var a := EnemyAttack.new(first)
	a.late_hold = 0.3
	a.begin_windup(Vector2.ZERO, p)
	var t := 0.0
	var hits: Array[float] = []
	while t < 3.0 and hits.size() < 2:
		t += DT
		if a.tick(DT, Vector2.ZERO, p) != EnemyAttack.Result.NONE:
			hits.append(t)
	assert_int(hits.size()).is_equal(2)
	assert_float(hits[0]).is_between(0.88, 0.95)  # 첫 타: 0.6 + 0.3
	assert_float(hits[1] - hits[0]).is_less(first.recovery + first.follow_gap + second.windup + 0.1)  # 둘째 타: 숨 고르기 없음


## 노려 쏘기: 쉬는 중일 때만 남은 쉬는 시간을 줄인다.
func test_hurry_only_shortens_rest() -> void:
	var a := EnemyAttack.new(_slam(), 2.0)
	a.hurry(0.25)
	assert_float(a.cooldown_left()).is_equal_approx(0.25, 0.001)
	a.hurry(1.0)
	assert_float(a.cooldown_left()).is_equal_approx(0.25, 0.001)  # 늘리지는 않는다
	var b := EnemyAttack.new(_slam())
	b.begin_windup(Vector2.ZERO, _hero(Vector2(50, 0)))
	b._cooldown = 3.0
	b.hurry(0.25)
	assert_float(b._cooldown).is_equal(3.0)  # 예고 중엔 건드리지 않음


## 끝 자리 내려치기: 긴 내닫기 중 + 쉬는 중 아님 + 내려치기 + 도착 자리가 가까울 때만.
func test_want_dash_end() -> void:
	var a := EnemyAttack.new(_slam())
	assert_bool(GrowthCounters.want_dash_end(a, true, Vector2.ZERO, Vector2(300, 0), 420.0)).is_true()
	assert_bool(GrowthCounters.want_dash_end(a, false, Vector2.ZERO, Vector2(300, 0), 420.0)).is_false()  # 보통 내닫기
	assert_bool(GrowthCounters.want_dash_end(a, true, Vector2.ZERO, Vector2(500, 0), 420.0)).is_false()  # 멀다
	var c := EnemyAttack.new(_slam(), 1.0)
	assert_bool(GrowthCounters.want_dash_end(c, true, Vector2.ZERO, Vector2(300, 0), 420.0)).is_false()  # 쉬는 중
	var th := _slam()
	th.kind = EnemyAttackData.Kind.THRUST
	assert_bool(GrowthCounters.want_dash_end(EnemyAttack.new(th), true, Vector2.ZERO, Vector2(300, 0), 420.0)).is_false()
	var sh := _slam()
	sh.kind = EnemyAttackData.Kind.SHOOT
	assert_bool(GrowthCounters.want_dash_end(EnemyAttack.new(sh), true, Vector2.ZERO, Vector2(300, 0), 420.0)).is_false()  # 사격은 꺼짐이 기본
	assert_bool(GrowthCounters.want_dash_end(EnemyAttack.new(sh), true, Vector2.ZERO, Vector2(300, 0), 420.0, PackedInt32Array([0]), true)).is_true()  # 끝 자리 겨누기 (궁수)
	assert_bool(GrowthCounters.want_dash_end(EnemyAttack.new(th), true, Vector2.ZERO, Vector2(300, 0), 420.0, PackedInt32Array([0]), true)).is_false()  # 찌르기는 그대로


## 잔매: 고리가 있으면 두 번 찌르기, 없으면 원래 공격. 이어치기 중·예고 중엔 안 바꾼다. 남의 공격은 안 건드린다.
func test_want_attack_swaps_by_guard() -> void:
	var base := _slam()
	var jab := load("res://data/enemies/traits/growth_jab.tres") as EnemyAttackData
	var a := EnemyAttack.new(base)
	assert_object(GrowthCounters.want_attack(a, jab, base, true)).is_same(jab)
	assert_object(GrowthCounters.want_attack(a, jab, base, false)).is_null()  # 이미 원래 공격
	a.data = jab.follow_up  # 두 번째 찌르기 뒤
	assert_object(GrowthCounters.want_attack(a, jab, base, false)).is_same(base)
	a.data = EnemyAttackData.new()
	assert_object(GrowthCounters.want_attack(a, jab, base, true)).is_null()  # 모르는 공격
	assert_object(jab.follow_up).is_not_null()
	assert_float(jab.windup).is_greater_equal(0.5)
	assert_float(jab.follow_up.windup).is_greater_equal(0.5)


## 데이터: 전장마다 넷 다 어려움부터 (똑똑함 2), 보통은 쉬운 전장 둘만 물결 5부터 하나씩.
func test_shipped_switches() -> void:
	var roles := {
		EnemyTraitData.Kind.LATE_STRIKE: ["waegun_elite", "elite_warrior", "jurchen_elite", "cc_mantis"],
		EnemyTraitData.Kind.PUNISH_CHARGE: ["waegun_gunner", "archer", "jurchen_archer", "cc_grasshopper"],
		EnemyTraitData.Kind.DASH_END: ["waegun_heavy", "heavy", "jurchen_heavy", "cc_beetle"],
		EnemyTraitData.Kind.GUARD_BREAK: ["waegun_soldier", "chaser", "jurchen_soldier", "cc_mouse"],
	}
	var normal_on: Array[String] = []
	for kind in roles:
		for id: String in roles[kind]:
			var d := load("res://data/enemies/%s.tres" % id) as EnemyData
			var hard := d.active_traits(2, 1).filter(func(t: EnemyTraitData) -> bool: return t.kind == kind)
			assert_int(hard.size()).override_failure_message(id).is_equal(1)
			assert_int(d.active_traits(1, 1).filter(func(t: EnemyTraitData) -> bool: return t.kind == kind).size()).override_failure_message(id).is_equal(0)
			if d.active_traits(0, 5).any(func(t: EnemyTraitData) -> bool: return t.kind == kind):
				normal_on.append(id)
			assert_bool(d.active_traits(0, 4).any(func(t: EnemyTraitData) -> bool: return t.kind == kind)).is_false()
	normal_on.sort()
	assert_array(normal_on).is_equal(["cc_grasshopper", "heavy"])
	for id: String in ["archer", "jurchen_archer", "cc_grasshopper"]:  # 끝 자리 겨누기 (원거리 견제 ④, 메인 2026-12-03): 궁수에 어려움부터
		var d2 := load("res://data/enemies/%s.tres" % id) as EnemyData
		var on := d2.active_traits(2, 1).filter(func(t: EnemyTraitData) -> bool: return t.kind == EnemyTraitData.Kind.DASH_END and t.dash_end_shoot)
		assert_int(on.size()).override_failure_message(id).is_equal(1)
		assert_bool(d2.active_traits(1, 6).any(func(t: EnemyTraitData) -> bool: return t.kind == EnemyTraitData.Kind.DASH_END)).override_failure_message(id).is_false()
		assert_bool(d2.active_traits(0, 6).any(func(t: EnemyTraitData) -> bool: return t.kind == EnemyTraitData.Kind.DASH_END)).override_failure_message(id).is_false()


## 끝 자리 겨누기(사격)는 틱 밖에서 시작해도 대형 박자·시작 조건·동시 예고 상한을 지킨다 (검토 12-03).
func test_dash_end_shot_respects_gates() -> void:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	add_child(p)
	p.set_physics_process(false)
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.enemy_scene = load("res://scenes/enemy.tscn")
	sp.target = p
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)
	var e := sp.spawn_at(load("res://data/enemies/archer.tres"), Vector2(0, -300))
	assert_bool(GrowthCounters.shot_gates_open(e)).is_true()
	EnemyAttack.active_windups = EnemyAttack.max_concurrent
	assert_bool(GrowthCounters.shot_gates_open(e)).is_false()  # 동시 예고 상한
	EnemyAttack.active_windups = 0
	e.attack.start_check = func(_at: Vector2) -> bool: return false
	assert_bool(GrowthCounters.shot_gates_open(e)).is_false()  # 대형·시작 조건이 막음
	e.attack.start_check = Callable()
	e.attack.hush_hold = func() -> bool: return true
	assert_bool(GrowthCounters.shot_gates_open(e)).is_false()  # 우두머리 큰 한 방 숨죽임
