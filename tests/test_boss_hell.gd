extends GdUnitTestSuite
## 우두머리 '지옥 수' (BossHell, build/plan/boss_difficulty_tools_12-04.md "지옥 = 함께 싸운다"): 반 박자 늦춤·방향 틀기·호위 합·약점 노리기,
## 둘째 고리(smarts_follow_2)·단계 넘김 중간 부르기(phase_mids_by_mode). 보통·어려움 판은 그대로여야 한다.

const BOSSES := ["waegun_commander", "boss_general", "jurchen_chieftain", "cc_frog"]
const HELL_IDS := [&"boss_feint_late", &"boss_feint_turn", &"boss_escort_pin", &"boss_low_hp_press"]


func _d(id: String) -> EnemyData:
	return ResourceLoader.load("res://data/enemies/%s.tres" % id, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData


func _hell_ids(e: EnemyData, level: int, mode: int) -> Array:
	return e.active_traits(level, 9, mode).map(func(t: EnemyTraitData) -> StringName: return t.id).filter(func(i: StringName) -> bool: return i in HELL_IDS)


func after_test() -> void:
	EnemyAttack.active_windups = 0  # 예고만 열고 끝내는 시험이 남긴 수


## 보통·어려움: 지옥 수가 하나도 안 켜진다 (사다리 칸이 올라도), 중간 부르기도 지옥 칸만.
func test_below_hell_untouched() -> void:
	for id: String in BOSSES:
		var e := _d(id)
		for mode in [0, 1]:
			for level in [0, 1, 2, 3, 5]:
				assert_array(_hell_ids(e, level, mode)).override_failure_message("%s %d/%d" % [id, mode, level]).is_empty()
		var pm := e.boss_feel.phase_mids_by_mode
		assert_bool(pm.is_empty() or (pm[0] == 0 and pm[1] == 0)).is_true()


## 지옥: 우두머리마다 수 3~4개 (지옥 성질 + 둘째 고리 + 중간 부르기).
func test_hell_three_or_four_each() -> void:
	for id: String in BOSSES:
		var e := _d(id)
		var n := _hell_ids(e, 3, 2).size()
		var pm := e.boss_feel.phase_mids_by_mode
		if pm.size() > 2 and pm[2] > 0:
			n += 1
		if e.boss_feel.smarts_follow_2:
			n += 1
		assert_int(n).override_failure_message(id).is_between(3, 4)


## 둘째 고리는 난이도가 지옥일 때만 (똑똑함 칸 3은 보통에서도 나온다).
func test_follow2_only_in_hell() -> void:
	var e := ResourceLoader.load("res://tests/data/galohan_19_2e.tres", "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData  # 옛 갈로한 (지옥 둘째 고리 화살) — 4기술 갈로한은 뽑기뿐
	var f2 := e.boss_feel.smarts_follow_2
	assert_object(f2).is_not_null()
	assert_str(f2.resource_name).is_equal("hell_arrow")
	assert_bool(_has(BossDraw.apply(e, 3, 0, 3, 0), f2)).is_false()
	assert_bool(_has(BossDraw.apply(e, 3, 0, 3, 1), f2)).is_false()
	assert_bool(_has(BossDraw.apply(e, 3, 0, 3, 2), f2)).is_true()


func _has(d: EnemyData, ref: EnemyAttackData) -> bool:
	var lists: Array = [d.patterns]
	for ph in d.phases:
		if ph:
			lists.append((ph as BossPhaseData).patterns)
	for l in lists:
		for a: EnemyAttackData in l:
			var x := a
			var k := 0
			while x and k < 12:
				if x == ref or x.resource_name == ref.resource_name:  # 붙은 사본은 이름으로
					return true
				x = x.follow_up
				k += 1
	return false


func test_want_feint() -> void:
	var t := EnemyTraitData.new()
	t.feint_kinds = PackedInt32Array([0])
	t.feint_every = 3
	var d := EnemyAttackData.new()
	d.kind = EnemyAttackData.Kind.SLAM
	var a := EnemyAttack.new(d)
	assert_bool(BossHell.want_feint(a, t, 1)).is_false()
	assert_bool(BossHell.want_feint(a, t, 3)).is_true()
	d.kind = EnemyAttackData.Kind.CHARGE
	assert_bool(BossHell.want_feint(a, t, 3)).is_false()  # 꼴이 다르면 안 늦춤


## 반 박자 늦춤: 예고 고리가 다 찬 뒤에도 한 박자 더 예고(번쩍임) 상태로 머물다 친다.
func test_feint_hold_keeps_the_tell() -> void:
	var d := EnemyAttackData.new()
	d.windup = 0.9
	d.trigger_range = 999.0
	var a := EnemyAttack.new(d)
	a.late_hold = 0.3
	var p: Player = auto_free(Player.new())
	a.begin_windup(Vector2.ZERO, p)
	for i in 60:  # 1.0초: 고리는 다 찼다
		a.tick(1.0 / 60.0, Vector2(9999, 0), null)
	assert_int(a.state).is_equal(EnemyAttack.State.WINDUP)
	assert_float(a.windup_ratio()).is_equal(1.0)
	for i in 20:
		a.tick(1.0 / 60.0, Vector2(9999, 0), null)
	assert_int(a.state).is_not_equal(EnemyAttack.State.WINDUP)


## 늦춤이 보인다 (33): 치기 0.25초 전에 그림의 시계가 0.3초 멎었다가 마저 찬다. 바닥 예고가 없는 지옥에서도 보이고, 잇달아 두 번은 안 늦춘다.
func test_feint_is_seen_to_stop() -> void:
	assert_float(LateStop.shown_left(0.8, 0.3, 0.25)).is_equal_approx(0.5, 0.001)
	assert_float(LateStop.shown_left(0.5, 0.3, 0.25)).is_equal_approx(0.25, 0.001)
	assert_float(LateStop.shown_left(0.3, 0.3, 0.25)).is_equal_approx(0.25, 0.001)
	assert_float(LateStop.shown_left(0.1, 0.3, 0.25)).is_equal_approx(0.1, 0.001)
	var e := _turner()
	var t := EnemyTraitData.new()
	t.kind = EnemyTraitData.Kind.FEINT_LATE
	t.feint_kinds = PackedInt32Array([4])
	t.feint_every = 1
	e.data.traits = [t] as Array[EnemyTraitData]
	for late: bool in [true, false, true]:  # 매번 늦추라 해도 하나 걸러
		e.attack = EnemyAttack.new(e.attack.data)
		_open(e, e.target as Player)
		LateStop.settle(e)
		assert_bool(e.attack.late_hold > 0.0).is_equal(late)
		assert_bool(TellShowData.get_default().floor_visible(e.attack, 2)).is_equal(late)
		var seen := 0
		var was := -1.0
		while e.attack.state == EnemyAttack.State.WINDUP:
			seen += int(is_equal_approx(e.attack.windup_ratio(), was))
			was = e.attack.windup_ratio()
			e.attack.tick(1.0 / 60.0, Vector2(9999, 0), null)
		assert_int(seen).is_between(17 if late else 0, 19 if late else 0)


func test_turn_angle() -> void:
	var t := EnemyTraitData.new()
	var right := Vector2.RIGHT
	assert_float(BossHell.turn_angle(right, Vector2(100, 100), 0.6, t)).is_equal_approx(deg_to_rad(30.0), 0.001)  # 45° → 30°까지
	assert_float(BossHell.turn_angle(right, Vector2(100, -20), 0.6, t)).is_equal_approx(Vector2(100, -20).angle(), 0.001)
	assert_float(BossHell.turn_angle(right, Vector2(100, 5), 0.6, t)).is_equal(0.0)  # 조금 틀어짐은 그대로
	assert_float(BossHell.turn_angle(right, Vector2(100, 100), 0.3, t)).is_equal(0.0)  # 남은 예고가 짧으면 안 꺾음 (읽히게)


## 꺾기 축 둘레로 줄·겨눈 점이 함께 돈다 (게임에선 축 = 지금 몸 자리, 남은 걸음이 새 줄 시작에 닿게).
func test_turn_pivots_on_start() -> void:
	var a := EnemyAttack.new(EnemyAttackData.new())
	a.aim_dir = Vector2.RIGHT
	a.walkup_px = 100.0
	a.aim_origin = Vector2(100, 0)
	a.target_point = Vector2(400, 0)
	BossHell._rotate(a, [], a.aim_origin - a.aim_dir * a.walkup_px, deg_to_rad(30.0))
	assert_vector(a.aim_origin - a.aim_dir * a.walkup_px).is_equal_approx(Vector2.ZERO, Vector2(0.01, 0.01))
	assert_float(a.aim_dir.angle()).is_equal_approx(deg_to_rad(30.0), 0.001)
	assert_vector(a.target_point).is_equal_approx(Vector2.from_angle(deg_to_rad(30.0)) * 400.0, Vector2(0.01, 0.01))


## 예고 전체 0.8초 밑이면 안 꺾고, 이상이면 꺾는다 (turn_min_total, 메인 규칙 예외 조건). 사격·다른 꼴은 안 꺾음.
func test_may_turn_min_total() -> void:
	var t := EnemyTraitData.new()  # turn_kinds [4] 돌진, turn_min_total 0.8
	var p: Player = auto_free(Player.new())
	for w in [0.7, 0.9]:
		var d := EnemyAttackData.new()
		d.kind = EnemyAttackData.Kind.CHARGE
		d.windup = w
		d.trigger_range = 999.0
		var a := EnemyAttack.new(d)
		a.begin_windup(Vector2.ZERO, p)
		assert_bool(BossHell.may_turn(a, t)).override_failure_message("windup %.1f" % w).is_equal(w >= 0.8)
	var s := EnemyAttackData.new()
	s.kind = EnemyAttackData.Kind.SHOOT
	s.windup = 1.0
	s.trigger_range = 999.0
	var b := EnemyAttack.new(s)
	b.begin_windup(Vector2.ZERO, p)
	t.turn_kinds = PackedInt32Array([1, 4])
	assert_bool(BossHell.may_turn(b, t)).is_false()


## 꺾임은 영웅이 줄에서 비껴날 때까지 기다린다 (33): 줄 위면 차례가 남고, 비껴나면 그 틱에 꺾고, 남은 예고 0.45초 아래면 끝. 한 대장에 turn_max번까지.
func test_turn_waits_for_the_hero() -> void:
	var e := _turner()
	var p := e.target as Player
	_open(e, p)
	assert_bool(bool(e.get_meta(&"hell_turn_armed", false))).is_true()
	_wind(e, 0.42)
	assert_bool(bool(e.get_meta(&"hell_turn_armed", false))).is_true()  # 아직 줄 위: 기다림
	assert_float(e.attack.aim_dir.angle()).is_equal_approx(0.0, 0.001)
	p.global_position = Vector2(300, 48)  # 9도지만 아직 줄 안
	_wind(e, 1.0 / 60.0)
	assert_bool(bool(e.get_meta(&"hell_turn_armed", false))).is_true()
	assert_bool(TellShowData.ringed(e.attack)).is_false()
	p.global_position = Vector2(300, 90)
	_wind(e, 1.0 / 60.0)
	assert_bool(bool(e.get_meta(&"hell_turn_armed", false))).is_false()
	assert_bool(TellShowData.get_default().floor_visible(e.attack, 2)).is_true()  # 꺾인 줄은 바닥 예고가 없는 판에도 보인다
	assert_float(e.attack.aim_dir.angle()).is_equal_approx(Vector2(300, 90).angle(), 0.01)
	assert_float(e.attack.windup_left()).is_greater_equal(0.45)
	assert_int(int(e.get_meta(&"hell_turns", 0))).is_equal(1)


func test_turn_never_late() -> void:
	var e := _turner()
	var p := e.target as Player
	_open(e, p)
	assert_bool(bool(e.get_meta(&"hell_turn_armed", false))).is_true()
	_wind(e, 0.6)  # 남은 예고 0.4초
	p.global_position = Vector2(300, 90)
	_wind(e, 1.0 / 60.0)
	assert_float(e.attack.aim_dir.angle()).is_equal_approx(0.0, 0.001)
	assert_int(int(e.get_meta(&"hell_turns", 0))).is_equal(0)


func test_turn_max_per_boss() -> void:
	var e := _turner()
	for n: int in [2, 3]:
		e.set_meta(&"hell_turns", n)
		_open(e, e.target as Player)
		assert_bool(bool(e.get_meta(&"hell_turn_armed", false))).is_equal(n < 3)


## 대장마다 성질이 찾는 꼴이 지금 머리 기술(또는 뽑는 기술)에 정말 있다 (33: 있는데 안 나오던 것).
func test_feint_kinds_match_moves() -> void:
	for id: String in ["yodong_murongxi", "tsushima_pirate_chief", "chochungdo2_mantis", "silla_relief_chief", "waegun_commander"]:
		var e := _d(id)
		for t in e.active_traits(3, 9, 2):
			if t.kind == EnemyTraitData.Kind.FEINT_LATE:  # 와키 방향 틀기(돌진)는 뽑는 기술이라 머리 목록에 없다
				assert_bool(e.patterns.any(func(d: EnemyAttackData) -> bool: return t.feint_kinds.has(int(d.kind)) and not (t.feint_skip_root and d.root_time > 0.0))).override_failure_message(id).is_true()


## 묶는 기술은 늦추지 않는다 (죽림공 대숲 낫질 되잡기).
func test_feint_skips_root() -> void:
	for root: float in [0.0, 0.8]:
		var e := _turner()
		var t := EnemyTraitData.new()
		t.kind = EnemyTraitData.Kind.FEINT_LATE
		t.feint_kinds = PackedInt32Array([4])
		t.feint_every = 1
		t.feint_skip_root = true
		e.data.traits = [t] as Array[EnemyTraitData]
		e.attack.data.root_time = root
		_open(e, e.target as Player)
		assert_float(e.attack.late_hold).is_equal_approx(0.3 if root == 0.0 else 0.0, 0.001)


func _turner() -> Enemy:
	var d := EnemyAttackData.new()
	d.kind = EnemyAttackData.Kind.CHARGE
	d.windup = 1.0
	d.length = 450.0
	d.width = 110.0
	d.trigger_range = 999.0
	var t := EnemyTraitData.new()
	t.kind = EnemyTraitData.Kind.FEINT_TURN
	t.turn_every = 1
	var e: Enemy = auto_free(Enemy.new())
	e.data = EnemyData.new()
	e.data.is_boss = true
	e.data.traits = [t] as Array[EnemyTraitData]
	e.difficulty_mode = 2
	e.difficulty_level = 3
	e.attack = EnemyAttack.new(d)
	var p: Player = auto_free(Player.new())
	p.position = Vector2(300, 0)
	e.target = p
	return e


func _open(e: Enemy, p: Player) -> void:
	e.attack.begin_windup(Vector2.ZERO, p)
	BossHell.on_windup(e)


func _wind(e: Enemy, secs: float) -> void:
	for i in roundi(secs * 60.0):
		e.attack.tick(1.0 / 60.0, Vector2.ZERO, null)
		BossHell.windup_tick(e)


func test_pinned() -> void:
	var t := EnemyTraitData.new()
	var boss := Vector2(0, 0)
	var hero := Vector2(300, 0)
	assert_bool(BossHell.pinned(boss, hero, [Vector2(420, 10)] as Array[Vector2], t)).is_true()  # 영웅 뒤
	assert_bool(BossHell.pinned(boss, hero, [Vector2(200, 0)] as Array[Vector2], t)).is_false()  # 우두머리 쪽
	assert_bool(BossHell.pinned(boss, hero, [Vector2(300, 140)] as Array[Vector2], t)).is_false()  # 옆
	assert_bool(BossHell.pinned(boss, hero, [Vector2(600, 0)] as Array[Vector2], t)).is_false()  # 멂


func test_low_hp() -> void:
	var t := EnemyTraitData.new()
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	add_child(p)
	p.set_physics_process(false)
	h.current = roundi(h.max * 0.5)
	assert_bool(BossHell.low_hp(p, t)).is_false()
	h.current = roundi(h.max * 0.3)
	assert_bool(BossHell.low_hp(p, t)).is_true()


## 한 타격 동안 열쇠가 그대로라 '한 공격에 한 번'만 센다.
func test_strike_key_steady() -> void:
	var d := EnemyAttackData.new()
	d.cooldown = 2.0
	var a := EnemyAttack.new(d, 2.0)
	var k := BossHell.strike_key(a)
	for i in 30:
		a.tick(1.0 / 60.0, Vector2.ZERO, null)
	assert_float(BossHell.strike_key(a)).is_equal(k)
