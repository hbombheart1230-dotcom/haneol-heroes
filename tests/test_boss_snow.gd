extends GdUnitTestSuite
## 갈다합 눈 (12-21 원소표): 그림은 그대로(모양·색·크기·시간), 나타남만 붓 결. 눈은 원소 획·눈 덩이·눈 자국으로 더한다.
## 바닥 눈 자국은 뺌 (맞는 순간 부채 가운데 같이 떠 두 곳 동시). 여진 중장·정예도 같은 눈 (부채꼴은 비움 — 정예 초승달 그대로). 스위치 지금이면 아무것도 바뀌지 않는다.

const KEPT := ["swing", "ring"]

var _was := false


func before_test() -> void:
	_was = BossElementSwitch.is_on()


func after_test() -> void:
	BossElementSwitch.set_on(_was)


func _fx() -> EnemyFxSet:
	return load("res://data/vfx/enemy/galdahap_fx.tres") as EnemyFxSet


func _old(name: String) -> Texture2D:
	return load("res://assets/vfx/enemy/galdahap_hero/%s.png" % name) as Texture2D


func _vfx(tex: Texture2D) -> SkillVfxData:
	var v := SkillVfxData.new()
	v.decal = tex
	v.decal_size = 333.0
	v.decal_time = 0.77
	return v


func test_set_is_snow() -> void:
	var e := _fx().element
	assert_object(e).is_not_null()
	assert_str(String(e.element)).is_equal("snow")
	for k in [EnemyAttackData.Kind.CONE, EnemyAttackData.Kind.PULL, EnemyAttackData.Kind.SLAM]:
		assert_object(e.strike_for(k)).is_not_null()
	assert_object(e.gather).is_not_null()
	assert_object(e.mark_art).is_null()  # 눈 자국은 뺌: 부채 가운데에 맞는 순간 같이 떠 '두 곳 동시' (astra 12-21)
	assert_object(e.cone_art).is_not_null()
	assert_object(e.cone_art.decal).is_same(_old("swing"))  # 휘두르기 덩어리 = 지금 도끼 초승달 그대로
	assert_float(e.cone_art.decal_size).is_equal(560.0)


## 남기는 그림: 같은 그림(갈아 끼우지 않음) + 결 — 크기·시간은 원래 그대로, 아무것도 빼지 않음.
func test_kept_art_same_picture_drawn_on() -> void:
	BossElementSwitch.set_on(true)
	var fx := _fx()
	for n in KEPT:
		var src := _vfx(_old(n))
		var v := BossElementFx.swap(fx, EnemyFxSet.Slot.STRIKE, src)
		assert_object(v).override_failure_message(n).is_not_null()
		assert_object(v.decal).override_failure_message(n).is_same(_old(n))
		assert_float(v.paint_sweep).override_failure_message(n).is_greater(0.0)
		assert_float(v.decal_size).is_equal(333.0)
		assert_float(v.decal_time).is_equal(0.77)
	# 내려찍기 = 새 눈 획 고리 (12-21 enemy_art_rules) — 크기·시간은 원래 그대로 (판정 끝 = 그림 끝)
	var sl := BossElementFx.swap(fx, EnemyFxSet.Slot.STRIKE, _vfx(_old("slam")))
	assert_object(sl.decal).is_same(load("res://assets/vfx/enemy/galdahap_hero/snow/slam_snow.png"))
	assert_float(sl.decal_size).is_equal(333.0)
	assert_float(sl.paint_sweep).is_greater(0.0)
	var band := SkillVfxData.new()
	band.strip = _old("hook")
	band.strip_width = 140.0
	var b := BossElementFx.swap(fx, EnemyFxSet.Slot.STRIKE, band)
	assert_object(b.strip).is_same(_old("hook"))
	assert_float(b.strip_width).is_equal(140.0)


## 스위치 지금·예고 칸은 그대로.
func test_untouched_when_off_or_windup() -> void:
	var fx := _fx()
	var src := _vfx(_old("slam"))
	BossElementSwitch.set_on(false)
	assert_object(BossElementFx.swap_any(fx, src)).is_same(src)
	assert_bool(BossElementFx.on(fx)).is_false()
	BossElementSwitch.set_on(true)
	assert_object(BossElementFx.swap(fx, EnemyFxSet.Slot.WINDUP, src)).is_same(src)


## 여진 중장·정예: 같은 눈, 부채꼴 비움, 벌은 north 벌과 그림이 같다 (원소 한 줄만 다름).
func test_troops_share_snow() -> void:
	for pair in [["jurchen_fx", "north_fx"], ["jurchen_mid_fx", "north_mid_fx"]]:
		var j := load("res://data/vfx/enemy/%s.tres" % pair[0]) as EnemyFxSet
		var n := load("res://data/vfx/enemy/%s.tres" % pair[1]) as EnemyFxSet
		assert_str(String(j.element.element)).is_equal("snow")
		assert_object(j.element.cone).is_null()
		assert_object(n.element).is_null()
		assert_int(j.strike.size()).is_equal(n.strike.size())
		assert_float(j.hit_boost).is_equal(n.hit_boost)
	for e in ["jurchen_elite", "jurchen_bow_captain", "jurchen_horn", "jurchen_elite_captain"]:
		var d := load("res://data/enemies/%s.tres" % e) as EnemyData
		assert_str(d.attack_fx.resource_path).override_failure_message(e).contains("jurchen_")


## 색: 새로 들인 눈 그림에 보라·빨강·쪽빛이 없다 (불투명한 칸의 3% 미만).
func test_palette() -> void:
	for p in ["snow/snow_clump", "snow/snow_flurry", "snow/slam_snow"]:
		var img := (load("res://assets/vfx/enemy/galdahap_hero/%s.png" % p) as Texture2D).get_image()
		img.decompress()
		var bad := 0
		var seen := 0
		for y in range(0, img.get_height(), 4):
			for x in range(0, img.get_width(), 4):
				var c := img.get_pixel(x, y)
				if c.a < 0.3:
					continue
				seen += 1
				if c.s > 0.35 and c.v > 0.25 and (c.h < 0.06 or c.h > 0.6):
					bad += 1
		assert_float(float(bad) / maxf(seen, 1.0)).override_failure_message(p).is_less(0.03)
