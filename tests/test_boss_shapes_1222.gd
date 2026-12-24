extends GdUnitTestSuite
## 12-22 대장 부채 몫 줄이기 (사용자 OK, 빌드 23): 부채(CONE)였던 칸을 있는 꼴(돌진 띠·찌르기 띠·넓은 부채)로.
## 칸마다 꼴·크기·예고·몸 동작 클립을 박고, 박자(예고 + max(회복, 틈 또는 쿨))는 바꾸기 전과 같은지 본다 (피해 그대로).


static func _boss(id: String) -> EnemyData:
	return load("res://data/enemies/%s.tres" % id) as EnemyData


static func _has_clip(id: String, key: StringName) -> bool:
	var d := load("res://data/live3d/%s.tres" % id) as Live3DHeroData
	return d != null and d.clip(String(key)).has("strike_i")


## 이 공격 한 번 몫 (test_boss_tempo_ratio._beat과 같은 셈).
static func _beat(a: EnemyAttackData) -> float:
	return a.windup + maxf(a.recovery, a.follow_gap if a.follow_up else a.cooldown)


func _band(a: EnemyAttackData, kind: EnemyAttackData.Kind, length: float, width: float, windup: float) -> void:
	assert_int(int(a.kind)).is_equal(int(kind))
	assert_float(a.length).is_equal_approx(length, 0.01)
	assert_float(a.width).is_equal_approx(width, 0.01)
	assert_float(a.windup).is_equal_approx(windup, 0.001)


## 묵포공: 할퀴기 둘째 타·그 피함 읽기·도토리 벼락 뒤 첫 타 → 덮치기 돌진 띠 300×110 예고 .61 (l_leap, 12-22 리드: 빠질 길 막기 뺀 뒤 도구 여유 +.09).
func test_mukpo_claw_second_hit_is_a_pounce_band() -> void:
	var d := _boss("mukpodo_squirrel")
	var claw: EnemyAttackData = d.patterns[0]
	assert_str(claw.move_name).is_equal("앞발 할퀴기")
	# 29: 부채 대신 앞발이 찍는 작은 원 둘 (왼, 오른), 피해는 둘을 합쳐 예전 한 타
	var right := claw.follow_up
	for paw: EnemyAttackData in [claw, right]:
		assert_int(int(paw.kind)).is_equal(int(EnemyAttackData.Kind.SLAM))
		assert_int(paw.damage).is_equal(10)
	assert_float(claw.track.side_px).is_equal(-right.track.side_px)
	var b := right.follow_up
	var read: EnemyAttackData = b.level_up.follow_by_level[1]
	var acorn: EnemyAttackData = d.patterns[2]
	assert_str(acorn.move_name).is_equal("도토리 벼락")
	var lead := acorn.follow_up
	for a: EnemyAttackData in [b, read, lead]:
		_band(a, EnemyAttackData.Kind.CHARGE, 300.0, 110.0, 0.61)
		assert_str(String(a.live_anim)).is_equal("l_leap")
		assert_int(a.damage).is_equal(20)
		assert_bool(d.sprite_sheet.has_anim(a.anim)).is_true()
	assert_bool(_has_clip("mukpodo_squirrel", &"l_leap")).is_true()
	assert_object(lead.follow_up).is_same(b)  # 도토리 → 덮치기 → 덮치기 (할퀴기 첫 타 자리를 덮치기로)
	# 박자: 할퀴기 → 둘째 타 1.20초, 사슬 합 3.65초 / 도토리 사슬 4.95초 (예고 .85 → .61을 틈으로 돌려줌)
	assert_float(maxf(right.recovery, right.follow_gap) + b.windup).is_equal_approx(1.2, 0.001)
	assert_float(_beat(right) + _beat(b)).is_equal_approx(3.6, 0.001)
	assert_float(maxf(acorn.recovery, acorn.follow_gap) + lead.windup).is_equal_approx(1.25, 0.001)
	assert_float(_beat(acorn) + _beat(lead) + _beat(b)).is_equal_approx(4.95, 0.001)


## 갈로한: 말 위 활 세 발 뒤 좁은 부채 28°/640 → 찌르기 띠(화살 줄) 640×90 예고 .65 (클립 그대로 l1_attack2).
## 활 → 둘째 타 틈은 이미 바닥(.30)이라 +.05, 사슬 합은 둘째 타 쿨 2.20 → 2.15로 그대로.
func test_galohan_bow_follow_is_a_thrust_band() -> void:
	var d := _boss("boss_general")
	for list: Array in [(d.phases[0] as BossPhaseData).patterns, (d.phases[1] as BossPhaseData).patterns, d.boss_feel.extra_phase.patterns]:  # 바탕 묶음엔 활 없음 (말 돌진 칸)
		var bow: EnemyAttackData = null
		for a: EnemyAttackData in list:
			if a.kind == EnemyAttackData.Kind.SHOOT:
				bow = a
		assert_object(bow).is_not_null()
		var b2 := bow.follow_up
		_band(b2, EnemyAttackData.Kind.THRUST, 640.0, 90.0, 0.65)
		assert_str(String(b2.live_anim)).is_equal("l1_attack2")
		assert_int(b2.damage).is_equal(12)
		assert_bool(d.sprite_sheet.has_anim(b2.anim)).is_true()
		assert_object(b2.follow_up).is_null()
		assert_float(_beat(bow) + _beat(b2)).is_equal_approx(0.8 + 0.3 + 0.6 + 2.2, 0.001)
	assert_bool(_has_clip("boss_general", &"l1_attack2")).is_true()


## 구루시마: (a) 갈고리 뒤 뱃칼과 그 피함 읽기 → 찌르기 띠 320×110 예고 .74 (l_thrust, 12-22 리드: 빠질 길 막기 뺀 뒤 도구 여유 .24/.14) — 갈고리 뒤는 새 칸 K_thrust (홑 뱃칼과 칸을 나눔).
## (b) 홑 뱃칼 → 180° 반원 쓸기 예고 .90, 회복 1.0 → .95, 쿨 1.6 → 1.55 (박자 2.45초 그대로), 닿는 거리 = 반지름 − 20 (전 306 → 286과 같은 셈).
##     반지름 280 (안 260에서 올림): 실제 몸 판정 = 111 × boss_size_mult 1.6 = 178이라 260이면 몸 밖 82px — test_giant_threats 규칙(몸 밖 100px 넘게).
func test_kurushima_blade_after_hook_is_a_thrust_and_lone_blade_a_half_circle() -> void:
	var d := _boss("myeongnyang_kurushima")
	var cone: EnemyAttackData = d.patterns[0]
	var hook: EnemyAttackData = d.patterns[2]
	assert_str(cone.move_name).is_equal("뱃칼 베기")
	assert_str(hook.move_name).is_equal("뱃전 갈고리")
	assert_int(int(cone.kind)).is_equal(int(EnemyAttackData.Kind.CONE))
	assert_float(cone.angle_degrees).is_equal_approx(180.0, 0.01)
	assert_float(cone.radius).is_equal_approx(280.0, 0.01)
	assert_float(cone.trigger_range).is_equal_approx(260.0, 0.01)
	assert_float(cone.windup).is_equal_approx(0.9, 0.001)
	assert_float(cone.recovery).is_equal_approx(0.95, 0.001)
	assert_float(cone.cooldown).is_equal_approx(1.55, 0.001)
	assert_float(_beat(cone)).is_equal_approx(0.85 + 1.6, 0.001)  # 전 뱃칼 박자
	assert_str(String(cone.live_anim)).is_equal("l_slash")
	var t := hook.follow_up
	assert_object(t).is_not_same(cone)
	var read: EnemyAttackData = t.level_up.follow_by_level[1]
	assert_object(cone.level_up.follow_by_level[1]).is_same(read)
	for a: EnemyAttackData in [t, read]:
		_band(a, EnemyAttackData.Kind.THRUST, 320.0, 110.0, 0.74)
		assert_str(String(a.live_anim)).is_equal("l_thrust")
		assert_int(a.damage).is_equal(20)
		assert_float(a.frame_hp_frac).is_equal_approx(0.12, 0.001)
		assert_bool(d.sprite_sheet.has_anim(a.anim)).is_true()
	assert_bool(_has_clip("myeongnyang_kurushima", &"l_thrust")).is_true()
	assert_bool(_has_clip("myeongnyang_kurushima", &"l_slash")).is_true()
	# 박자: 갈고리 → 뱃칼 1.35초 그대로 (틈 .35 → .61 = 회복 .50 넘어 틈이 정함), 갈고리 사슬 합 3.85초 그대로
	assert_float(maxf(hook.recovery, hook.follow_gap) + t.windup).is_equal_approx(1.35, 0.001)
	assert_float(_beat(hook) + _beat(t)).is_equal_approx(3.85, 0.001)
	# 180°는 몸 뒤로 안 넘음: 지름선 뒤(겨눈 쪽 반대)는 판정 밖
	var at := EnemyAttack.new(cone)
	at.aim_origin = Vector2.ZERO
	at.aim_dir = Vector2.RIGHT
	assert_bool(EnemyAttackHit.contains(at, Vector2(1.0, 270.0))).is_true()
	assert_bool(EnemyAttackHit.contains(at, Vector2(-5.0, 200.0))).is_false()
	assert_bool(EnemyAttackHit.contains(at, Vector2(275.0, 0.0))).is_true()
	assert_bool(EnemyAttackHit.contains(at, Vector2(285.0, 0.0))).is_false()


## 우두머리가 쓸 수 있는 줄 공격 (돌진·찌르기): 바탕·단계·지옥·뽑기, 이어치기·피함 읽기까지.
static func _lines(d: EnemyData) -> Array[EnemyAttackData]:
	var lists: Array = [d.patterns]
	for ph in d.phases:
		lists.append((ph as BossPhaseData).patterns)
	if d.boss_feel.extra_phase:
		lists.append(d.boss_feel.extra_phase.patterns)
	if d.boss_feel.draw_pool:
		lists.append(d.boss_feel.draw_pool.skills)
	var seen: Array[EnemyAttackData] = []
	var todo: Array = []
	for l in lists:
		todo.append_array(l)
	while not todo.is_empty():
		var a: EnemyAttackData = todo.pop_back()
		if a == null or seen.has(a):
			continue
		seen.append(a)
		todo.append(a.follow_up)
		if a.level_up:
			todo.append_array(a.level_up.follow_by_level)
	return seen.filter(func(a: EnemyAttackData) -> bool: return a.kind == EnemyAttackData.Kind.CHARGE or a.kind == EnemyAttackData.Kind.THRUST)


## 바꾼 좁은 띠에는 빠질 길 막기(lane_flanks, 양옆 320 띠)가 안 붙는다 — 사용자가 고른 것은 좁은 띠 (12-22 리드).
## 원래 줄 공격은 그대로 붙는다. 묵포공·구루시마는 원래 줄 공격이 없다 (줄 공격 = 바꾼 띠뿐).
func test_new_bands_get_no_lane_flanks_old_lines_keep_them() -> void:
	var want_old := {"mukpodo_squirrel": 0, "boss_general": 1, "myeongnyang_kurushima": 0}
	for id: String in want_old:
		var d := _boss(id)
		assert_object(d.boss_feel.lane_flanks).override_failure_message(id).is_not_null()
		var olds := 0
		var news := 0
		for a: EnemyAttackData in _lines(d):
			if a.no_lane_flanks:
				news += 1
				assert_object(BossMark.flanks_for(d.boss_feel, a)).override_failure_message("%s 새 띠" % id).is_null()
			else:
				olds += 1
				assert_object(BossMark.flanks_for(d.boss_feel, a)).override_failure_message("%s 원래 줄" % id).is_same(d.boss_feel.lane_flanks)
		assert_int(news).override_failure_message(id).is_greater(0)
		if want_old[id] > 0:
			assert_int(olds).override_failure_message(id).is_greater_equal(want_old[id])
		else:
			assert_int(olds).override_failure_message(id).is_equal(0)
