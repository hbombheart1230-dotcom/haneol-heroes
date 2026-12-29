extends GdUnitTestSuite
## 적장 위협 고치기 1~4 (사용자 12-09 승인): CommanderKit 두 속도·피한 자리 이어치기, Brace 연타 밀쳐내기,
## CommanderBeat 늦게 치기·졸병 고르기, BigHit 정한 몫. 우두머리는 그대로.


func _d() -> CommanderThreatData:
	return (load("res://data/combat/commander_threat.tres") as CommanderThreatData).duplicate()


func _atk(kind: int, windup: float, damage: int) -> EnemyAttackData:
	var a := EnemyAttackData.new()
	a.kind = kind
	a.windup = windup
	a.damage = damage
	a.radius = 120.0
	a.cooldown = 2.5
	a.recovery = 0.6
	return a


func test_data_values_in_brief_bands() -> void:
	var d := _d()
	assert_float(d.big_windup_min).is_between(1.0, 1.3)
	assert_float(d.big_windup_max).is_between(1.0, 1.3)
	assert_float(d.small_windup).is_between(0.45, 0.6)
	assert_float(d.big_frac_by_level[0]).is_between(0.35, 0.45)
	assert_float(d.small_frac_by_level[0]).is_between(0.10, 0.15)
	assert_float(d.late_hold).is_between(0.2, 0.3)
	assert_object(d.brace.attack).is_not_null()
	assert_object(d.read_attack).is_not_null()
	assert_int(int(d.read_attack.kind)).is_equal(int(EnemyAttackData.Kind.SLAM))  # 내닫기 끝 자리를 다시 겨누는 원


## 공격 하나뿐인 정예: [빠른 작은 공격, 느린 큰 공격], 큰 공격만 피한 자리 이어치기. 원본은 그대로.
func test_single_attack_elite_gets_two_speeds() -> void:
	var d := _d()
	var src := _atk(EnemyAttackData.Kind.CONE, 0.8, 25)
	var out := CommanderKit.shape([src], CommanderKit.Tier.ELITE, d)
	assert_int(out.size()).is_equal(2)
	var big := out[0] as EnemyAttackData
	var small := out[1] as EnemyAttackData
	assert_float(small.windup).is_equal(d.small_windup)
	assert_bool(BigHit.is_big(small)).is_false()
	assert_bool(small.has_meta(CommanderKit.BIG)).is_false()
	assert_object(small.follow_up).is_null()
	assert_float(big.windup).is_between(d.big_windup_min, d.big_windup_max)
	assert_bool(big.has_meta(CommanderKit.BIG)).is_true()
	assert_object(big.follow_up).is_not_null()
	assert_bool(big.follow_if_evaded).is_true()
	assert_float(big.recovery).is_less_equal(d.read_base_recovery)
	assert_float(src.windup).is_equal(0.8)  # 원본 그대로
	assert_object(src.follow_up).is_null()


## 이미 빠른 공격이 있으면 그것이 작은 공격 (새로 끼우지 않음). 긴 예고는 1.3초로 줄인다.
func test_existing_quick_move_becomes_small() -> void:
	var d := _d()
	var quick := _atk(EnemyAttackData.Kind.THRUST, 0.55, 12)
	var heavy := _atk(EnemyAttackData.Kind.SLAM, 1.6, 30)
	var out := CommanderKit.shape([quick, heavy], CommanderKit.Tier.ELITE, d)
	assert_int(out.size()).is_equal(2)
	assert_float((out[0] as EnemyAttackData).windup).is_equal(0.55)
	assert_bool((out[0] as EnemyAttackData).has_meta(CommanderKit.FRAC)).is_true()
	assert_float((out[1] as EnemyAttackData).windup).is_equal(d.big_windup_max)


## 중간 우두머리: 큰 근접 공격 모두 피한 자리 이어치기, 이미 이어치기 있는 공격은 그대로. 정예는 큰 공격 하나만.
func test_mid_reads_every_big_melee_elite_one() -> void:
	var d := _d()
	d.two_speed_on = false
	var a := _atk(EnemyAttackData.Kind.SLAM, 1.0, 25)
	var b := _atk(EnemyAttackData.Kind.CONE, 1.0, 22)
	var chained := _atk(EnemyAttackData.Kind.CHARGE, 1.0, 24)
	chained.follow_up = _atk(EnemyAttackData.Kind.SLAM, 0.6, 10)
	var mid := CommanderKit.shape([a, b, chained], CommanderKit.Tier.MID, d)
	assert_object((mid[0] as EnemyAttackData).follow_up).is_not_null()
	assert_object((mid[1] as EnemyAttackData).follow_up).is_not_null()
	assert_object((mid[2] as EnemyAttackData).follow_up).is_same(chained.follow_up)
	var elite := CommanderKit.shape([a, b], CommanderKit.Tier.ELITE, d)
	assert_object((elite[0] as EnemyAttackData).follow_up).is_not_null()
	assert_object((elite[1] as EnemyAttackData).follow_up).is_null()


## 사격만 하는 적장: 사격 예고는 큰 쪽으로, 앞에 빠른 한 발. 사격엔 피한 자리 이어치기 없음.
func test_shooter_gets_snap_shot() -> void:
	var d := _d()
	var shot := _atk(EnemyAttackData.Kind.SHOOT, 0.9, 20)
	shot.shot_count = 3
	var out := CommanderKit.shape([shot], CommanderKit.Tier.ELITE, d)
	assert_int(out.size()).is_equal(2)
	assert_float((out[1] as EnemyAttackData).windup).is_equal(d.small_windup)
	assert_int((out[1] as EnemyAttackData).shot_count).is_equal(1)
	assert_float((out[0] as EnemyAttackData).windup).is_equal(d.big_windup_min)
	assert_object((out[0] as EnemyAttackData).follow_up).is_null()


## 독자 기술(방패 세우기 등)은 큰 공격이 아니고, 짜 둔 사슬이 있으면 작은 공격을 끼우지 않는다.
func test_special_moves_and_chains_kept() -> void:
	var d := _d()
	var plant := _atk(EnemyAttackData.Kind.SLAM, 0.8, 0)
	plant.spawn_on_strike = EnemyData.new()
	var shot := _atk(EnemyAttackData.Kind.SHOOT, 0.9, 12)
	shot.follow_up = _atk(EnemyAttackData.Kind.SHOOT, 0.55, 12)
	var out := CommanderKit.shape([plant, shot], CommanderKit.Tier.MID, d)
	assert_int(out.size()).is_equal(2)
	assert_object(out[0]).is_same(plant)
	assert_object(out[1]).is_same(shot)
	var slam := _atk(EnemyAttackData.Kind.SLAM, 0.9, 25)
	var chain := CommanderKit.shape([slam, shot], CommanderKit.Tier.ELITE, d)
	assert_int(chain.size()).is_equal(2)  # 사슬이 있어 끼우지 않음, 큰 공격만 늦춤
	assert_float((chain[0] as EnemyAttackData).windup).is_equal(d.big_windup_min)
	var jab := _atk(EnemyAttackData.Kind.THRUST, 0.85, 20)
	jab.follow_up = _atk(EnemyAttackData.Kind.CHARGE, 0.8, 20)
	var two := CommanderKit.shape([slam, jab], CommanderKit.Tier.ELITE, d)  # 사슬 정예: 약한 쪽을 제자리에서 빠르게
	assert_int(two.size()).is_equal(2)
	assert_float((two[0] as EnemyAttackData).windup).is_equal(d.big_windup_min)
	assert_float((two[1] as EnemyAttackData).windup).is_equal(d.small_windup)
	assert_object((two[1] as EnemyAttackData).follow_up).is_same(jab.follow_up)
	assert_bool(BigHit.is_big(two[1])).is_false()


func test_none_tier_and_toggles_leave_list() -> void:
	var d := _d()
	var src := [_atk(EnemyAttackData.Kind.SLAM, 0.9, 25)]
	assert_object(CommanderKit.shape(src, CommanderKit.Tier.NONE, d)).is_same(src)


## 두 속도 사본이 배율 표시(band_damage)를 그대로 가져간다 (StatBands 공격력이 큰 한 방에도).
func test_copies_keep_band_meta() -> void:
	var d := _d()
	var src := _atk(EnemyAttackData.Kind.SLAM, 0.9, 25)
	src.set_meta(&"band_damage", 1.2)
	var out := CommanderKit.shape([src], CommanderKit.Tier.ELITE, d)
	for a: EnemyAttackData in out:
		assert_float(float(a.get_meta(&"band_damage", 1.0))).is_equal(1.2)


func test_streak_and_shove_rules() -> void:
	var d := _d()
	assert_float(Brace.streak_start(10.0, 11.0, 11.3, d.brace.streak_gap)).is_equal(10.0)  # 이어 맞음
	assert_float(Brace.streak_start(10.0, 11.0, 12.0, d.brace.streak_gap)).is_equal(12.0)  # 끊겼다 다시
	assert_bool(Brace.should_shove(10.0, -INF, 10.0 + d.brace.streak_time, d.brace)).is_true()
	assert_bool(Brace.should_shove(10.0, -INF, 10.0 + d.brace.streak_time - 0.1, d.brace)).is_false()
	assert_bool(Brace.should_shove(10.0, 11.0, 12.5, d.brace)).is_false()  # 밀쳐낸 지 얼마 안 됨


## 늦게 치기: 적마다 고정 차례, 몫이 late_share 근처.
func test_late_roll_share() -> void:
	var n := 0
	for seed_id in 20:
		for serial in 10:
			n += 1 if CommanderBeat.late_roll(seed_id, serial, 0.4) else 0
	assert_int(n).is_between(60, 100)
	assert_bool(CommanderBeat.late_roll(3, 5, 0.0)).is_false()


## 밀쳐내기 뒤: 미뤄 둔 공격(큰 공격)이 바로 나오고, 큰 공격 없이 피한 자리 이어치기만 나가지 않는다 (독립 검토).
func test_shove_restores_pending_attack() -> void:
	var small := _atk(EnemyAttackData.Kind.SLAM, 0.5, 10)
	var big := _atk(EnemyAttackData.Kind.CONE, 1.1, 25)
	big.follow_up = _atk(EnemyAttackData.Kind.SLAM, 0.4, 8)
	big.follow_if_evaded = true
	var at := EnemyAttack.new(small)
	at.set_patterns([small, big])
	at._next_pattern(INF)
	assert_object(at.data).is_same(big)
	var e: Enemy = auto_free(Enemy.new())
	e.attack = at
	e.set_meta(Brace.BEFORE, big)
	at.data = _d().brace.attack
	Brace.on_strike(e)
	at._next_pattern(INF)
	assert_object(at.data).is_same(big)
	assert_bool(at.is_chaining()).is_false()
	assert_bool(e.has_meta(Brace.BEFORE)).is_false()


## 이어치기 예고는 보통이 가장 길고 어려움이 그다음 (12-28), 지옥은 그대로.
func test_read_tell_is_longer_on_normal_only() -> void:
	var src := EnemyAttackData.new()
	src.damage = 20
	var want := [0.65, 0.55, 0.55]
	for lv in 3:
		var out := CommanderKit.shape([src], CommanderKit.Tier.ELITE, _d(), lv)
		var f := (out[0] as EnemyAttackData).follow_up
		assert_object(f).is_not_null()
		assert_float(f.windup).is_equal_approx(want[lv], 0.001)
		assert_float(f.radius).is_equal(_d().read_attack.radius)
	assert_float(_d().read_attack.windup).is_equal_approx(0.45, 0.001)  # 원본은 그대로


## 게임의 길(apply)로도 적의 난이도가 이어치기 예고까지 닿는다 (난이도를 안 넘기면 조용히 0.45로 돌아간다).
func test_apply_passes_the_enemy_difficulty_to_the_read_tell() -> void:
	var want := [0.65, 0.55, 0.55]
	for lv in 3:
		var e: Enemy = auto_free(Enemy.new())
		e.data = EnemyData.new()
		e.data.is_elite = true
		e.difficulty_mode = lv
		e.attack = EnemyAttack.new(_atk(EnemyAttackData.Kind.SLAM, 1.1, 20))
		CommanderKit.apply(e)
		var reads := e.attack.patterns.filter(func(a: EnemyAttackData) -> bool: return a.follow_up != null and a.follow_up.has_meta(CommanderKit.READ))
		assert_int(reads.size()).is_greater(0)
		for a: EnemyAttackData in reads:
			assert_float(a.follow_up.windup).is_equal_approx(want[lv], 0.001)


## 피한 자리 이어치기: 피하기 무적(1.0초)이 끝나고 조금 뒤 떨어지게 기다린다. 무적이 없으면 원래 틈.
func test_read_waits_for_invuln() -> void:
	assert_float(CommanderBeat.read_wait(0.1, 1.0, 0.45, 0.05)).is_equal_approx(0.6, 0.001)
	assert_float(CommanderBeat.read_wait(0.1, 0.0, 0.45, 0.05)).is_equal(0.1)
	assert_float(_d().read_attack.windup).is_between(0.45, 0.6)  # 읽으면 피할 수 있는 길이 (작은 공격 띠, 보통은 read_windup_by_level이 더 길게)


## 예고 그림 (메인 12-10): 큰 공격은 굵고 덜 끊긴 획, 주인 테는 같은 묶음에 등급 색 띠 하나 더 (그리기 호출 그대로). 색은 빨강 계열 아님.
func test_commander_tell_look() -> void:
	var s := TelegraphStyleData.default()
	var pts := TelegraphPaint._rim_pts(TelegraphPaint.Rim.CIRCLE, 120.0, 0.0, s)
	var plain := TelegraphPaint._brush(pts, s, false, false, 4.0)
	var big := TelegraphPaint._brush(pts, s, false, false, 4.0, true, true, 0)
	var rim := TelegraphPaint._brush(pts, s, false, false, 4.0, true, false, 1)
	assert_int((rim[1] as PackedVector2Array).size()).is_greater((plain[1] as PackedVector2Array).size())
	assert_int((big[1] as PackedVector2Array).size()).is_greater_equal((plain[1] as PackedVector2Array).size())  # 끊김이 적어 획이 더 길다
	assert_float(s.big_width_mult).is_greater(1.2)
	for c: Color in [s.elite_rim, s.mid_rim]:
		assert_bool(c.r > c.g * 1.6).override_failure_message("주인 테가 빨강 계열").is_false()
		assert_bool(c.r > 0.85 and c.g > 0.6 and c.b < 0.4).override_failure_message("주인 테가 금빛 (무력화 몫)").is_false()
	TelegraphPaint.owner(true, 2)
	TelegraphPaint.owner(false, 0)
	assert_bool(TelegraphPaint._big).is_false()
