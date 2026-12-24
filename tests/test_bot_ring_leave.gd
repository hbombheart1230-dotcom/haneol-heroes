extends GdUnitTestSuite
## 손 봇 7판 (BotRingLeave, 12-23): 광폭 외침 고리를 사람처럼 비키는 규칙의 시험 — 순수 계산과, 같은 규칙으로 걷는 점 하나를 7초 굴려 본 것.
## 점 굴리기는 게임이 아니다 (걸음은 곧장 최고 속도, 내닫기는 0.15초에 제 거리): 규칙이 '제때 나가고 · 다시 안 들어가는가'만 본다. 실제 피해는 판 로그(stage:frenzy_ring)로 잰다.
## 고리 반지름은 빌드 24 값: 보통 대장 300, 초대형 420.

const DT := 1.0 / 60.0
const BODY := 18.0
const BIG := Rect2(-4000, -4000, 8000, 8000)
const NORMAL := 300.0
const GIANT := 420.0


## 대장 곁에 선 손을 외침 secs초 굴린다: 대장은 170px/초로 따라온다. [처음 고리 밖에 선 때(초), 그 뒤 다시 들어간 수, 내닫은 수, 끝 거리 − 안전 거리]
func _roll(r: float, react: float, speed: float, dash_px: float, arena: Rect2, hero := Vector2(90, 0), stock := 2, secs := 7.0) -> Array:
	var boss := Vector2.ZERO
	var safe := r + BODY
	var going := false
	var side := 0.0
	var first := -1.0
	var back := 0
	var dashes := 0
	var dash_left := 0.0
	var dash_dir := Vector2.ZERO
	var was_out := false
	var t := 0.0
	while t < secs:
		var to := hero - boss
		if to.length() > 70.0:
			boss += to.normalized() * 170.0 * DT
		to = hero - boss
		var d := to.length()
		if dash_left > 0.0:
			dash_left -= DT
			hero += dash_dir * dash_px / 0.15 * DT
		elif t >= react:
			going = BotRingLeave.going(d, safe, going)
			if going:
				var at := hero
				var pd := BotRingLeave.pick_dir(to.normalized(), func(v: Vector2) -> bool: return arena.has_point(at + v * BotRingLeave.STEP), side)
				side = pd[1]
				var dir: Vector2 = pd[0]
				if dashes < stock and dash_px > 0.0 and dir != Vector2.ZERO and BotRingLeave.want_dash(d, safe, speed):
					dashes += 1
					dash_left = 0.15
					dash_dir = dir
				else:
					hero += dir * speed * DT
		var is_out := hero.distance_to(boss) >= safe
		if is_out and first < 0.0:
			first = t
		if was_out and not is_out:
			back += 1
		was_out = is_out
		t += DT
	return [first, back, dashes, hero.distance_to(boss) - safe]


func test_taught_hands_only() -> void:
	assert_array(BotRingLeave.HANDS).contains_exactly(["human", "newcomer", "reader", "dashsave", "good"])
	assert_bool(BotRingLeave.HANDS.has("dashfirst")).is_false()  # 낭비하는 손은 그대로


func test_going_keeps_a_margin() -> void:
	var safe := NORMAL + BODY
	assert_bool(BotRingLeave.going(100.0, safe, false)).is_true()  # 고리 안
	assert_bool(BotRingLeave.going(safe + BotRingLeave.NEAR - 1.0, safe, false)).is_true()  # 가장자리에 붙어 있지 않는다
	assert_bool(BotRingLeave.going(safe + BotRingLeave.NEAR + 1.0, safe, false)).is_false()  # 밖에서 쉬는 중이면 그대로
	assert_bool(BotRingLeave.going(safe + BotRingLeave.NEAR + 1.0, safe, true)).is_true()  # 물러나던 중이면 FAR까지
	assert_bool(BotRingLeave.going(safe + BotRingLeave.FAR, safe, true)).is_false()


func test_dash_only_when_walking_is_too_slow() -> void:
	var safe := NORMAL + BODY
	assert_bool(BotRingLeave.want_dash(90.0, safe, 380.0)).is_true()  # 대장 곁: 따라오는 대장에게서 걸어서는 1초 넘게 → 내닫는다
	assert_bool(BotRingLeave.want_dash(270.0, safe, 380.0)).is_false()  # 0.23초면 걷는다
	assert_bool(BotRingLeave.want_dash(340.0, safe, 380.0)).is_false()  # 이미 밖


func test_pick_dir_turns_at_a_wall_and_keeps_its_side() -> void:
	var open := func(_v: Vector2) -> bool: return true
	assert_that(BotRingLeave.pick_dir(Vector2.RIGHT, open, 0.0)[0]).is_equal(Vector2.RIGHT)
	var wall := func(v: Vector2) -> bool: return v.x <= 0.2  # 오른쪽이 벽
	var a := BotRingLeave.pick_dir(Vector2.RIGHT, wall, 0.0)
	assert_bool((a[0] as Vector2).x <= 0.2 and a[0] != Vector2.ZERO).is_true()
	var b := BotRingLeave.pick_dir(Vector2.RIGHT, wall, -float(a[1]))  # 먼저 고른 옆을 지킨다
	assert_float(float(b[1])).is_equal(-float(a[1]))
	var none := func(_v: Vector2) -> bool: return false
	assert_that(BotRingLeave.pick_dir(Vector2.RIGHT, none, 1.0)[0]).is_equal(Vector2.ZERO)


func test_leaves_in_time_and_stays_out() -> void:
	# 대장 곁(90px)에 서 있던 손, 알아채는 시간 0.3초, 내닫기 200px 두 번. 대장이 170px/초로 따라와 걸음만으로는 늦다: 보통 대장 0.75초, 초대형 0.95초 안에 밖.
	for row: Array in [[NORMAL, 0.75], [GIANT, 0.95]]:
		for speed: float in [342.0, 393.0]:
			var got := _roll(float(row[0]), 0.3, speed, 200.0, BIG)
			assert_float(float(got[0])).override_failure_message("고리 %s 걸음 %s: 밖에 선 때 %s" % [row[0], speed, got[0]]).is_between(0.0, float(row[1]))
			assert_int(int(got[1])).override_failure_message("고리 %s: 외침 동안 다시 들어감 %s" % [row[0], got[1]]).is_equal(0)
			assert_int(int(got[2])).is_between(1, 2)
			assert_float(float(got[3])).is_greater_equal(BotRingLeave.NEAR - 5.0)  # 대장이 따라와도 여유를 둔다


func test_walks_when_there_is_time() -> void:
	var got := _roll(NORMAL, 0.3, 380.0, 200.0, BIG, Vector2(330, 0))  # 고리 가장자리: 내닫기를 아끼고 걸어서 벌린다
	assert_int(int(got[2])).is_equal(0)
	assert_float(float(got[3])).is_greater_equal(BotRingLeave.NEAR - 5.0)
	var no_dash := _roll(NORMAL, 0.3, 380.0, 0.0, BIG)  # 내닫기가 없어도 걸어서 나가고 (1.6초 안) 다시 안 들어간다
	assert_float(float(no_dash[0])).is_between(0.0, 1.6)
	assert_int(int(no_dash[1])).is_equal(0)


func test_slides_along_a_wall() -> void:
	# 오른쪽 250px쯤에 벽: 곧장 못 물러나면 옆으로 돌아 나간다
	var got := _roll(NORMAL, 0.3, 380.0, 200.0, Rect2(-3000, -3000, 3340, 6000))
	assert_bool(float(got[0]) >= 0.0).is_true()
	assert_int(int(got[1])).is_less_equal(1)


func test_adds_outside_the_ring_are_fought() -> void:
	var spots := PackedVector2Array([Vector2(100, 0), Vector2(440, 0), Vector2(0, 600)])
	var safe := NORMAL + BODY
	assert_int(BotRingLeave.pick_spot(spots, Vector2.ZERO, Vector2(450, 30), safe)).is_equal(1)  # 고리 밖, 가장 가까운 졸개
	assert_int(BotRingLeave.pick_spot(spots, Vector2.ZERO, Vector2(0, 500), safe)).is_equal(2)
	assert_int(BotRingLeave.pick_spot(PackedVector2Array([Vector2(100, 0), Vector2(350, 0)]), Vector2.ZERO, Vector2(450, 0), safe)).is_equal(-1)  # 고리 안·가장자리 졸개는 외침이 끝난 뒤에


func test_version_is_nine() -> void:
	assert_int(BotFloorSee.VER).is_equal(111 if BotFloorSee.ON else 11)
