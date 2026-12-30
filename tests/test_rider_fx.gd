extends GdUnitTestSuite
## 말 탄 중장의 발굽·돌진 (35, RiderFx·RiderPose·RiderFxData): 그림만 바뀌고, 몸짓이 간 거리와 맞고, 기술 그림이 걸려 있다.

const RIDERS := ["fg_rider", "gu_yan_rider", "yodong_rider"]
## 요동 기마는 마른 흙, 객귀 후연 기병은 눈·얼음 원소를 쓰는 전장(경복궁·4군)에만 나와 다라치의 언 땅을 같이 쓴다 (38).
const SHARED := {"yodong_rider": "gu_yan_rider", "gu_yan_rider": "fg_rider"}


func _enemy(id: String) -> EnemyData:
	return load("res://data/enemies/%s.tres" % id)


## 돌진 그림 한 벌.
func _fx(id: String) -> RiderFxData:
	return load("res://data/vfx/rider/%s.tres" % SHARED.get(id, id))


## 예고는 몸을 모은 자세에서 멎고, 달리는 동안은 간 거리만큼만 뻗고, 멈춘 뒤 버티는 자세로 선다. 거꾸로 돌지 않는다.
func test_the_charge_pose_follows_the_ground_covered() -> void:
	var d := _fx("fg_rider")
	assert_float(RiderPose.at(d, 1.0, -1.0, 0.0)).is_equal_approx(d.pose.x, 0.001)
	assert_float(RiderPose.at(d, d.paw_span.y, -1.0, 0.0)).is_equal_approx(d.pose.x, 0.001)  # 긁기가 끝나면 멎는다
	assert_float(RiderPose.at(d, 1.0, 0.0, 0.0)).is_equal_approx(d.pose.y, 0.001)
	assert_float(RiderPose.at(d, 1.0, 1.0, 0.0)).is_equal_approx(d.pose.z, 0.001)
	assert_float(RiderPose.at(d, 1.0, 1.0, d.brake)).is_equal_approx(d.pose.w, 0.001)
	var was := 0.0
	for i in 21:
		var now := RiderPose.at(d, 1.0, i / 20.0, 0.0)
		assert_float(now).is_greater_equal(was)
		was = now


## 발굽은 한 걸음에 앞발 한 번, 뒷발 한 번 — 한 바퀴를 넘어가도 빠뜨리거나 두 번 차지 않는다.
func test_each_hoof_beat_kicks_once() -> void:
	var d := _fx("fg_rider")
	for beat: float in [d.beats.x, d.beats.y]:
		var n := 0
		var p := 0.0
		for i in 130:
			var next := fposmod(p + 0.0377, 1.0)
			if RiderFx.passed(p, next, beat):
				n += 1
			p = next
		assert_int(n).is_between(4, 5)


## 발굽과 몸짓이 세는 한 바퀴 = 3D 동작이 정말 늘려 쓰는 길이 (원본 파일 길이가 아니다, 독립 검토 12-28).
func test_the_run_loop_length_matches() -> void:
	for id: String in RIDERS:
		var e := _enemy(id)
		var l := load("res://data/live3d/%s.tres" % id) as Live3DHeroData
		assert_float(RiderPose.loop(e)).is_greater(0.5)
		assert_float(RiderPose.loop(e)).is_equal_approx(float(EnemySprite3D.durations(e.sprite_sheet, l)["run"]), 0.001)


## 기술 그림: 밟기·내려찍기는 제 땅의 답, 돌진은 눈길과 멈춘 자리. 보라는 없다 (사임당만).
func test_each_move_has_its_own_ground() -> void:
	var fx := _enemy("fg_rider").attack_fx
	for m: String in ["fg_hoof", "fg_rider_slam"]:
		var a := load("res://data/enemies/draw/sejong_saimdang_mid/%s.tres" % m) as EnemyAttackData
		assert_bool(fx.hits.has("%s@fg_rider" % BossElementFx.move_id(a))).is_true()
	for id: String in RIDERS:
		var d := _fx(id)
		assert_object(d.stop).is_not_null()
		for c: Color in [d.palette.hot, d.palette.core, d.palette.body, d.palette.deep, d.palette.ink]:
			assert_bool(c.r > c.g + 0.02 and c.b > c.g + 0.02).is_false()


## 말발굽 눈길 셰이더는 그 그림을 건 적이 나오는 판에서만 데운다.
func test_the_snow_road_is_warmed_with_the_rider() -> void:
	assert_bool(FxWarmup.collect([_enemy("fg_rider")])["flow"].has(SnowWake.SNOW)).is_true()
	assert_bool(FxWarmup.collect([_enemy("fg_soldier")])["flow"].has(SnowWake.SNOW)).is_false()


## 버틴 발굽의 흙은 돌진 그림이 꺼져 있어도 말 탄 적이 나오는 판에서 데운다.
func test_the_brace_dust_is_warmed_without_the_charge_art() -> void:
	assert_bool(FxWarmup.collect([_enemy("yodong_ring_rider")])["flow"].has(BossHitFx.JET)).is_true()


## 돌진 그림은 말 탄 중장에만 걸려 있다.
func test_only_the_heavy_riders_have_it() -> void:
	for id: String in RIDERS:
		assert_object(_enemy(id).rider).is_same(_fx(id))
	assert_object(_enemy("fg_soldier").rider).is_null()


## 예고 동안 앞발을 두 번 내밀었다 긁어 당기고, 끝 무렵에는 멎는다 (37).
func test_the_hoof_paws_twice_then_holds_still() -> void:
	var d := _fx("fg_rider")
	var digs := 0
	var was := 0.0
	for i in 101:
		var now := RiderPose.paw(d, i / 100.0)
		assert_float(now).is_between(0.0, 1.0)
		digs += int(was >= 0.6 and now < 0.6)
		was = now
	assert_int(digs).is_equal(d.paws)
	for id: String in RIDERS:
		for a: EnemyAttackData in _enemy(id).patterns:
			if a.kind == EnemyAttackData.Kind.CHARGE:
				assert_float((1.0 - d.paw_span.y) * a.windup).is_greater_equal(0.095)
