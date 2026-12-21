extends GdUnitTestSuite
## 모용희 눈보라 (12-21 원소표): 사임당식 새 그림(회오리·장막·갈고리 띠)으로 갈아 끼우고, 칼 휘두르기 초승달은 그대로 결만.
## keep_art: 원소 획은 그림 위에 더함. 요동 후연 중장·정예도 같은 눈보라. 스위치 지금이면 아무것도 바뀌지 않는다.

var _was := false


func before_test() -> void:
	_was = BossElementSwitch.is_on()


func after_test() -> void:
	BossElementSwitch.set_on(_was)


func _fx() -> EnemyFxSet:
	return load("res://data/vfx/enemy/murongxi_fx.tres") as EnemyFxSet


func _tex(p: String) -> Texture2D:
	return load("res://assets/vfx/enemy/%s.png" % p) as Texture2D


func _vfx(tex: Texture2D) -> SkillVfxData:
	var v := SkillVfxData.new()
	v.decal = tex
	v.decal_size = 333.0
	v.decal_time = 0.77
	return v


func test_set_is_blizzard() -> void:
	var e := _fx().element
	assert_str(String(e.element)).is_equal("blizzard")
	assert_bool(e.keep_art).is_true()
	for k in [EnemyAttackData.Kind.CONE, EnemyAttackData.Kind.PULL, EnemyAttackData.Kind.SLAM]:
		assert_object(e.strike_for(k)).is_not_null()
	assert_object(e.gather).is_not_null()


## 새 그림으로 갈아 끼움 — 크기·시간은 원래 그대로 (판정 끝 = 그림 끝), 결이 있음.
func test_new_art_swapped_same_size() -> void:
	BossElementSwitch.set_on(true)
	var fx := _fx()
	for pair in [["murongxi_hero/storm", "murongxi_hero/blizzard/storm_blizzard"], ["murongxi_hero/wall", "murongxi_hero/blizzard/wall_blizzard"],
			["murongxi_hero/spin", "murongxi_hero/spin"]]:
		var v := BossElementFx.swap(fx, EnemyFxSet.Slot.STRIKE, _vfx(_tex(pair[0])))
		assert_object(v.decal).override_failure_message(pair[0]).is_same(_tex(pair[1]))
		assert_float(v.decal_size).is_equal(333.0)
		assert_float(v.decal_time).is_equal(0.77)
		assert_float(v.paint_sweep).override_failure_message(pair[0]).is_greater(0.0)
	# 갈고리 당기기 띠 = 아틀라스 조각 열쇠
	var band := (fx.strike[EnemyAttackData.Kind.PULL] as SkillVfxData)
	var b := BossElementFx.swap(fx, EnemyFxSet.Slot.STRIKE, band)
	assert_object(b.strip).is_same(_tex("murongxi_hero/blizzard/hook_blizzard"))
	assert_float(b.strip_width).is_equal(band.strip_width)


func test_untouched_when_off() -> void:
	var fx := _fx()
	var src := _vfx(_tex("murongxi_hero/storm"))
	BossElementSwitch.set_on(false)
	assert_object(BossElementFx.swap_any(fx, src)).is_same(src)
	assert_bool(BossElementFx.on(fx)).is_false()


func test_troops_share_blizzard() -> void:
	for pair in [["yodong_fx", "north_fx"], ["yodong_mid_fx", "north_mid_fx"]]:
		var j := load("res://data/vfx/enemy/%s.tres" % pair[0]) as EnemyFxSet
		var n := load("res://data/vfx/enemy/%s.tres" % pair[1]) as EnemyFxSet
		assert_str(String(j.element.element)).is_equal("blizzard")
		assert_object(j.element.cone).is_null()
		assert_int(j.strike.size()).is_equal(n.strike.size())
		assert_float(j.hit_boost).is_equal(n.hit_boost)
	for e in ["yodong_archer", "yodong_elite_captain", "yodong_horn", "yodong_rider"]:
		var d := load("res://data/enemies/%s.tres" % e) as EnemyData
		assert_str(d.attack_fx.resource_path).override_failure_message(e).contains("/yodong_")


## 색: 새 그림에 보라·빨강·짙은 파랑 없음 (채도 높은 칸 3% 미만).
func test_palette() -> void:
	for p in ["storm_blizzard", "wall_blizzard", "hook_blizzard", "chop_blizzard"]:
		var img := _tex("murongxi_hero/blizzard/" + p).get_image()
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
