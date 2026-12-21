extends GdUnitTestSuite
## 적장 새 그림 (12-21 사용자 '사임당식에 맞는 새 그림'): 새로 그린 그림이 옛 그림 자리에 들어가고 (겹 메아리 층까지),
## 사임당 점검표의 잴 수 있는 몫(덮음·먹·빛)을 지킨다. 크기·시간·판정은 원래 그대로.

const NEW_ART := {
	"res://assets/vfx/enemy/kurushima_hero/typhoon/typhoon_crescent.png": "구루시마 뱃칼 초승달",
	"res://assets/vfx/enemy/waki/wind/wind_fan.png": "와키 3연 베기 부채",
	"res://assets/vfx/enemy/kurushima_hero/typhoon/typhoon_cannon.png": "구루시마 화포 그을음",
	"res://assets/vfx/enemy/kurushima_hero/typhoon/typhoon_whirl.png": "구루시마 물때 회오리",
}

var _was := false


func before_test() -> void:
	_was = BossElementSwitch.is_on()


func after_test() -> void:
	BossElementSwitch.set_on(_was)


## 와키 3연 베기: 옛 보라 초승달(본 + 메아리 겹) → 바람 한 획 부채, 크기·시간·색 띠는 원래 그대로.
func test_waki_slash_to_fan_with_echo() -> void:
	BossElementSwitch.set_on(true)
	var fx := load("res://data/vfx/enemy/waki_fx.tres") as EnemyFxSet
	var src: SkillVfxData = fx.strike[3]
	assert_str(src.decal.resource_path).contains("waki/slash.png")
	var v := BossElementFx.swap(fx, EnemyFxSet.Slot.STRIKE, src)
	assert_str(v.decal.resource_path).contains("wind_fan")
	assert_float(v.decal_size).is_equal(src.decal_size)
	assert_float(v.decal_time).is_equal(src.decal_time)
	assert_object(v.ramp).is_same(src.ramp)
	assert_float(v.paint_sweep).is_greater(0.0)
	for l in v.stack.layers:
		if l.decal:
			assert_str(l.decal.resource_path).not_contains("waki/slash.png")
	assert_str(src.stack.layers[0].decal.resource_path).contains("waki/slash.png")  # 원본은 그대로
	BossElementSwitch.set_on(false)
	assert_object(BossElementFx.swap(fx, EnemyFxSet.Slot.STRIKE, src)).is_same(src)


## 점검표 잴 몫: 덮음 ≤ 0.40, 먹(밝기 < 0.25) ≥ 25%, 빛(≥ 0.6) 3~15%, 보라·빨강 3% 미만.
func test_new_art_checklist() -> void:
	for p in NEW_ART:
		var img := (load(p) as Texture2D).get_image()
		img.decompress()
		var seen := 0
		var solid := 0
		var dark := 0
		var light := 0
		var bad := 0
		var total := 0
		for y in range(0, img.get_height(), 4):
			for x in range(0, img.get_width(), 4):
				total += 1
				var c := img.get_pixel(x, y)
				if c.a > 0.05:
					seen += 1
				if c.a <= 0.5:
					continue
				solid += 1
				var l := c.r * 0.299 + c.g * 0.587 + c.b * 0.114
				dark += int(l < 0.25)
				light += int(l >= 0.6)
				bad += int(c.s > 0.35 and c.v > 0.25 and (c.h < 0.06 or c.h > 0.7))
		var name: String = NEW_ART[p]
		assert_float(float(seen) / total).override_failure_message(name + " 덮음").is_less_equal(0.40)
		assert_float(float(dark) / solid).override_failure_message(name + " 먹").is_greater_equal(0.25)
		assert_float(float(light) / solid).override_failure_message(name + " 빛").is_between(0.03, 0.15)
		assert_float(float(bad) / solid).override_failure_message(name + " 보라·빨강").is_less(0.03)


## 그림 없는 본(결만): 그림·빛은 원래 그대로, 결만 옮기고 원래 크기 표시 (다른 대장 세션이 쓰는 공용 길).
func test_grain_only_template_keeps_art() -> void:
	var set := BossElementSet.new()
	var old := load("res://assets/vfx/scorch.png") as Texture2D
	var tpl := SkillVfxData.new()
	tpl.paint_sweep = 1.0
	tpl.paint_spiral = 0.6
	set.art_swap = {old: tpl}
	var src := SkillVfxData.new()
	src.decal = old
	src.glow = 0.6
	var v := set.swap_art(src)
	assert_object(v.decal).is_same(old)
	assert_float(v.glow).is_equal(0.6)
	assert_float(v.paint_spiral).is_equal(0.6)
	assert_bool(v.has_meta(BossElementSet.KEEP_SIZE)).is_true()
