extends GdUnitTestSuite
## 이만주 얼음 (12-21 원소표): 그림은 그대로(모양·크기·시간), 색만 갈색 → 회청 사본(메인 12-21 승인), 나타남은 붓 결. 얼음은 원소 획·얼음 조각으로 더한다.
## 바닥 자국 없음. 4군 여진 중장·정예도 같은 얼음 (무대 원소로 빌려 씀). 스위치 지금이면 아무것도 바뀌지 않는다.

const KEPT := ["cut", "ground", "leap", "hounds"]

var _was := false


func before_test() -> void:
	_was = BossElementSwitch.is_on()


func after_test() -> void:
	BossElementSwitch.set_on(_was)


func _fx() -> EnemyFxSet:
	return load("res://data/vfx/enemy/limanju_fx.tres") as EnemyFxSet


func _old(name: String) -> Texture2D:
	return load("res://assets/vfx/enemy/limanju_hero/%s.png" % name) as Texture2D


func _ice(name: String) -> Texture2D:
	return load("res://assets/vfx/enemy/limanju_hero/ice/%s_ice.png" % name) as Texture2D


func _vfx(tex: Texture2D) -> SkillVfxData:
	var v := SkillVfxData.new()
	v.decal = tex
	v.decal_size = 333.0
	v.decal_time = 0.77
	return v


func test_set_is_ice() -> void:
	var e := _fx().element
	assert_object(e).is_not_null()
	assert_str(String(e.element)).is_equal("ice")
	for k in [EnemyAttackData.Kind.CONE, EnemyAttackData.Kind.SLAM]:
		assert_object(e.strike_for(k)).is_not_null()
	assert_object(e.gather).is_not_null()
	assert_object(e.mark_art).is_null()
	# 칼 베기 덩어리 = 지금 초승달의 회청 사본 (같은 모양·크기)
	assert_object(e.cone_art.decal).is_same(_ice("cut"))
	assert_float(e.cone_art.decal_size).is_equal(560.0)
	# 둥근 베기 = 새 얼음 획 고리 1장 (12-21 enemy_art_rules, 초승달 3겹 돌리기 대신), 크기 그대로
	assert_object(e.ring_art.decal).is_same(_ice("spin"))
	assert_float(e.ring_art.decal_size).is_equal(440.0)
	assert_int(e.ring_art.decal_layers).is_equal(1)


## 남기는 그림: 같은 그림의 회청 사본 + 결, 크기·시간 그대로. 먼 돌진 띠도 같은 띠 사본.
func test_kept_art_same_picture_drawn_on() -> void:
	BossElementSwitch.set_on(true)
	var fx := _fx()
	for n in KEPT:
		var v := BossElementFx.swap(fx, EnemyFxSet.Slot.STRIKE, _vfx(_old(n)))
		assert_object(v).override_failure_message(n).is_not_null()
		assert_object(v.decal).override_failure_message(n).is_same(_ice(n))
		assert_vector(Vector2(_ice(n).get_size())).override_failure_message(n).is_equal(Vector2(_old(n).get_size()))
		assert_float(v.paint_sweep).override_failure_message(n).is_greater(0.0)
		assert_float(v.decal_size).is_equal(333.0)
		assert_float(v.decal_time).is_equal(0.77)
	var band := SkillVfxData.new()
	band.strip = _old("far")
	band.strip_width = 140.0
	var b := BossElementFx.swap(fx, EnemyFxSet.Slot.STRIKE, band)
	assert_object(b.strip).is_same(_ice("far"))
	assert_float(b.strip_width).is_equal(140.0)


func test_untouched_when_off_or_windup() -> void:
	var fx := _fx()
	var src := _vfx(_old("ground"))
	BossElementSwitch.set_on(false)
	assert_object(BossElementFx.swap_any(fx, src)).is_same(src)
	assert_bool(BossElementFx.on(fx)).is_false()
	BossElementSwitch.set_on(true)
	assert_object(BossElementFx.swap(fx, EnemyFxSet.Slot.WINDUP, src)).is_same(src)


## 4군 여진 중장·정예: 무대 원소로 빌려 씀 (12-21 메인: 사본 벌 대신 StageTheme.element, north 벌 빌리기는 misc 가지). 부채꼴·둘레는 비움.
func test_troops_share_ice() -> void:
	var th := load("res://data/stages/four_garrisons_1443.tres") as StageTheme
	assert_object(th.element).is_not_null()
	assert_str(th.element.resource_path).contains("limanju_ice_troop")
	assert_str(String(th.element.element)).is_equal("ice")
	assert_object(th.element.cone).is_null()
	assert_object(th.element.ring).is_null()
	assert_object(th.element.gather).is_not_null()


## 색: 얼음 그림·회청 사본에 갈색·보라·빨강이 없고, 순신 쪽빛처럼 짙은 파랑도 없다 (채도 높은 칸 3% 미만).
func test_palette() -> void:
	for p in ["ice/ice_flurry", "ice/ice_shard", "ice/spin_ice", "ice/cut_ice", "ice/far_ice", "ice/ground_ice", "ice/leap_ice", "ice/hounds_ice"]:
		var img := (load("res://assets/vfx/enemy/limanju_hero/%s.png" % p) as Texture2D).get_image()
		img.decompress()
		var bad := 0
		var seen := 0
		for y in range(0, img.get_height(), 2):
			for x in range(0, img.get_width(), 2):
				var c := img.get_pixel(x, y)
				if c.a < 0.3:
					continue
				seen += 1
				if c.s > 0.35 and c.v > 0.25:
					bad += 1
		assert_float(float(bad) / maxf(seen, 1.0)).override_failure_message(p).is_less(0.03)


## 12-22 메인: 이만주 사냥개·도약은 갈색 발톱 바닥 자국을 남기지 않음 (사용자: 바닥 자국 거슬림).
func test_limanju_hounds_leap_leave_no_ground_mark() -> void:
	for p in ["res://data/vfx/enemy/limanju_leap.tres", "res://data/vfx/enemy/limanju_hounds.tres"]:
		var v := load(p) as SkillVfxData
		assert_object(v).override_failure_message(p).is_not_null()
		assert_object(v.ground_art).override_failure_message(p).is_null()
		assert_float(v.ground_time).override_failure_message(p).is_less_equal(0.0)
