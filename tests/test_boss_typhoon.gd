extends GdUnitTestSuite
## 구루시마 태풍 (12-20 사용자 '물결을 바람으로'): 물결 그림은 바람으로 갈아 끼우고, 남기는 그림은 붓으로 그어지며 나타난다.
## 크기·시간·판정은 원래 그림 그대로, 스위치 지금이면 아무것도 바뀌지 않는다.

const WATER := ["geyser", "atlas_sea", "slash"]
const KEPT := ["hook_band", "hook_bite"]

var _was := false


func before_test() -> void:
	_was = BossElementSwitch.is_on()


func after_test() -> void:
	BossElementSwitch.set_on(_was)


func _fx() -> EnemyFxSet:
	return load("res://data/vfx/enemy/kurushima_fx.tres") as EnemyFxSet


func _old(name: String) -> Texture2D:
	return load("res://assets/vfx/enemy/kurushima_hero/%s.png" % name) as Texture2D


func _vfx(tex: Texture2D) -> SkillVfxData:
	var v := SkillVfxData.new()
	v.decal = tex
	v.decal_size = 333.0
	v.decal_time = 0.77
	return v


func test_set_is_typhoon() -> void:
	var e := _fx().element
	assert_object(e).is_not_null()
	assert_str(String(e.element)).is_equal("typhoon")
	assert_object(e.strike_for(EnemyAttackData.Kind.CONE)).is_not_null()  # 뱃칼 베기 = 비바람 쓸기
	assert_object(e.strike_for(EnemyAttackData.Kind.PULL)).is_not_null()
	assert_object(e.strike_for(EnemyAttackData.Kind.SLAM)).is_not_null()
	assert_object(e.gather).is_not_null()


## 물결 그림은 하나도 남지 않는다: 물기둥 → 회오리, 물결 초승달 → 말리는 한 획, 바다 아틀라스 → 뺌.
func test_no_water_left() -> void:
	BossElementSwitch.set_on(true)
	var fx := _fx()
	var whirl := BossElementFx.swap_any(fx, _vfx(_old("geyser")))
	assert_object(whirl).is_not_null()
	assert_str(whirl.decal.resource_path).contains("typhoon_vortex")
	var atl := AtlasTexture.new()
	atl.atlas = _old("atlas_sea")
	assert_object(BossElementFx.swap(fx, EnemyFxSet.Slot.IMPACT, _vfx(atl))).is_null()
	var cres := BossElementFx.swap(fx, EnemyFxSet.Slot.STRIKE, _vfx(_old("slash")))  # 물결 초승달 → 말리는 한 획 (12-21)
	assert_str(cres.decal.resource_path).contains("typhoon_crescent")


## 화포 (사용자 12-21 '다'): 원래 포 터짐 그림 그대로 — 모양·색·크기 유지, 나선으로 그어지며 나타남만.
func test_cannon_art_kept_spiral() -> void:
	BossElementSwitch.set_on(true)
	var fx := _fx()
	for n in ["cannon", "cannon_ground"]:
		var src := _vfx(_old(n))
		src.glow = 0.6
		src.glow_color = Color(1, 0.96, 0.9)
		src.decal_spin = 0.4
		var v := BossElementFx.swap_any(fx, src)
		assert_object(v).is_not_null()
		assert_object(v.decal).is_same(src.decal)
		assert_float(v.glow).is_equal(0.6)
		assert_object(v.glow_color).is_equal(Color(1, 0.96, 0.9))
		assert_float(v.decal_spin).is_equal(0.4)
		assert_float(v.decal_size).is_equal(src.decal_size)
		StrokeReveal.adopt(v, BossBrush.KEY)
		assert_bool(v.duplicate().has_meta(BossElementSet.KEEP_SIZE)).is_true()  # 겹 사본도
		assert_float(BossBrush.grow_of(v, 1.2)).is_equal(1.2)  # 붓 커지기 대신 원래 커지기
		assert_float(v.paint_spiral).is_greater(0.0)
		assert_float(v.paint_sweep).is_greater(0.0)


## 남기는 그림: 회록으로 다시 칠한 같은 그림 + 결(paint_*) — 붓으로 그어지며 나타남. 크기·시간은 원래 그대로.
func test_kept_art_drawn_on() -> void:
	BossElementSwitch.set_on(true)
	var fx := _fx()
	for n in ["hook_bite"]:
		var src := _vfx(_old(n))
		var v := BossElementFx.swap_any(fx, src)
		assert_str(v.decal.resource_path).is_equal("res://assets/vfx/enemy/kurushima_hero/typhoon/%s.png" % n)
		assert_float(v.paint_sweep).is_greater(0.0)
		assert_bool(v.paint_out).is_true()
		assert_float(v.decal_size).is_equal(333.0)
		assert_float(v.decal_time).is_equal(0.77)
		assert_object(BossElementFx.swap_any(fx, src)).is_same(v)  # 사본은 한 번만
	var band := SkillVfxData.new()
	band.strip = _old("hook_band")
	band.strip_width = 150.0
	var b := BossElementFx.swap(fx, EnemyFxSet.Slot.STRIKE, band)
	assert_str(b.strip.resource_path).contains("typhoon/hook_band")
	assert_float(b.strip_width).is_equal(150.0)


## 스위치 지금·예고 칸·모르는 그림은 그대로.
func test_untouched_when_off_or_windup() -> void:
	var fx := _fx()
	var src := _vfx(_old("geyser"))
	BossElementSwitch.set_on(false)
	assert_object(BossElementFx.swap_any(fx, src)).is_same(src)
	BossElementSwitch.set_on(true)
	assert_object(BossElementFx.swap(fx, EnemyFxSet.Slot.WINDUP, src)).is_same(src)
	var other := _vfx(load("res://assets/vfx/scorch.png") as Texture2D)
	assert_object(BossElementFx.swap_any(fx, other)).is_same(other)
	var waki := load("res://data/vfx/enemy/waki_fx.tres") as EnemyFxSet
	assert_object(BossElementFx.swap_any(waki, src)).is_same(src)  # 와키 벌엔 갈아 끼우기 없음


## 색: 다시 칠한 남기는 그림·새 그림에 청록·보라·빨강이 없다 (불투명한 칸의 3% 미만).
func test_palette() -> void:
	for p in ["typhoon/hook_band", "typhoon/hook_bite", "typhoon/typhoon_rain",
			"typhoon/typhoon_vortex", "typhoon/typhoon_crescent"]:
		var img := (load("res://assets/vfx/enemy/kurushima_hero/%s.png" % p) as Texture2D).get_image()
		img.decompress()
		var bad := 0
		var seen := 0
		for y in range(0, img.get_height(), 6):
			for x in range(0, img.get_width(), 6):
				var c := img.get_pixel(x, y)
				if c.a < 0.3:
					continue
				seen += 1
				if c.s > 0.35 and c.v > 0.25 and (c.h < 0.06 or c.h > 0.7 or (c.h > 0.42 and c.h < 0.58)):
					bad += 1
		assert_float(float(bad) / maxf(seen, 1.0)).override_failure_message(p).is_less(0.03)
