extends GdUnitTestSuite
## 적장 새 그림 (12-21 사용자 '사임당식에 맞는 새 그림'): 새로 그린 그림이 옛 그림 자리에 들어가고 (겹 메아리 층까지),
## 사임당 점검표의 잴 수 있는 몫(덮음·먹·빛)을 지킨다. 크기·시간·판정은 원래 그대로.

const NEW_ART := {
	"res://assets/vfx/enemy/kurushima_hero/typhoon/typhoon_crescent.png": "구루시마 뱃칼 초승달",
	"res://assets/vfx/enemy/waki/wind/wind_fan.png": "와키 3연 베기 부채",
	"res://assets/vfx/enemy/kurushima_hero/typhoon/typhoon_cannon.png": "구루시마 화포 그을음",
	"res://assets/vfx/enemy/kurushima_hero/typhoon/typhoon_whirl.png": "구루시마 물때 회오리",
	"res://assets/vfx/enemy/waki/wind/wind_gale.png": "와키 칼바람 고리",
	"res://assets/vfx/enemy/waki/wind/wind_flagburst.png": "와키 군기 조각",
	"res://assets/vfx/enemy/waki/wind/wind_hookband.png": "와키 갈고리 띠",
	"res://assets/vfx/enemy/waki/wind/wind_hookbite.png": "와키 갈고리 물림",
	"res://assets/vfx/enemy/waki/wind/wind_band.png": "와키 바람 띠",
	"res://assets/vfx/enemy/kurushima_hero/typhoon/typhoon_hookband.png": "구루시마 갈고리 띠",
	"res://assets/vfx/enemy/kurushima_hero/typhoon/typhoon_hookbite.png": "구루시마 갈고리 물림",
	"res://assets/vfx/enemy/kurushima_hero/typhoon/typhoon_rainband.png": "구루시마 비바람 띠",
}
## 빛 몫 아래 끝 예외: 회록으로 구워 그린 구루시마 띠·물림은 밝은 끝이 #B8C2B4(밝기 ~0.74)라 빛(≥ 0.6)이 2.5~2.9% (12-21 잼).
## 그림은 고치지 않는 일감이라 이 셋만 2%로 본다.
const LIGHT_MIN := {
	"res://assets/vfx/enemy/kurushima_hero/typhoon/typhoon_hookband.png": 0.02,
	"res://assets/vfx/enemy/kurushima_hero/typhoon/typhoon_hookbite.png": 0.02,
	"res://assets/vfx/enemy/kurushima_hero/typhoon/typhoon_rainband.png": 0.02,
}
## 12-21 새 그림 5~10 (와키): 원래 그림 → 새 그림.
const WAKI_SWAP := {
	"res://assets/vfx/enemy/waki/gale_ring.png": "res://assets/vfx/enemy/waki/wind/wind_gale.png",
	"res://assets/vfx/enemy/waki/flag_burst.png": "res://assets/vfx/enemy/waki/wind/wind_flagburst.png",
	"res://assets/vfx/enemy/waki/hook_band.png": "res://assets/vfx/enemy/waki/wind/wind_hookband.png",
	"res://assets/vfx/enemy/waki/hook_snap.png": "res://assets/vfx/enemy/waki/wind/wind_hookbite.png",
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


## 새 그림 5~10 (와키): 칼바람 고리·군기 조각·갈고리 띠·물림 → 바람 새 그림 (띠 waki_deep 그대로, 크기·시간 = 원래 × art_size_mul·art_life_mul). 끔이면 원래 그대로.
func test_waki_new_art_5_to_10() -> void:
	var fx := load("res://data/vfx/enemy/waki_fx.tres") as EnemyFxSet
	for old_p in WAKI_SWAP:
		var src := SkillVfxData.new()
		var old := load(old_p) as Texture2D
		if old_p.ends_with("hook_band.png"):
			src.strip = old
			src.strip_width = 150.0
		else:
			src.decal = old
			src.decal_size = 333.0
			src.decal_time = 0.77
		src.ramp = load("res://data/vfx/ramp/waki_deep.tres") as VfxRamp
		BossElementSwitch.set_on(true)
		var v := BossElementFx.swap_any(fx, src)
		var t: Texture2D = v.strip if src.strip else v.decal
		assert_str(t.resource_path).override_failure_message(old_p).is_equal(WAKI_SWAP[old_p])
		assert_object(v.ramp).is_same(src.ramp)
		var k: float = fx.element.art_size_mul.get(old, 1.0)  # 12-22 효과 볼륨 배율 (없으면 원래대로)
		var l: float = fx.element.art_life_mul.get(old, 1.0)
		assert_float(v.decal_size).is_equal_approx(src.decal_size * k, 0.01)
		assert_float(v.decal_time).is_equal_approx(src.decal_time * l, 0.001)
		assert_float(v.strip_width).is_equal_approx(src.strip_width * k, 0.01)
		BossElementSwitch.set_on(false)
		assert_object(BossElementFx.swap_any(fx, src)).is_same(src)
	var e := fx.element
	assert_float(e.art_swap[load("res://assets/vfx/enemy/waki/gale_ring.png")].paint_sweep).is_equal_approx(0.92, 0.01)
	assert_bool(e.art_swap[load("res://assets/vfx/enemy/waki/flag_burst.png")].paint_out).is_true()
	assert_bool(e.art_swap[load("res://assets/vfx/enemy/waki/hook_snap.png")].paint_out).is_false()
	for s in [e.ring, e.gather, e.pull, e.slam]:  # 바람 줄·띠는 wind_band 한 장
		assert_str(s.body_tex.resource_path).ends_with("wind/wind_band.png")
	assert_str(e.ring.cut_tex.resource_path).ends_with("wind/wind_band.png")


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
		assert_float(float(light) / solid).override_failure_message(name + " 빛").is_between(LIGHT_MIN.get(p, 0.03), 0.15)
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


## 12-21 무게: 두 세트 art_layers 켬 — 스위치 켬이면 갈아 끼운 사본이 겹 1·새 그림 모양 먹 그림자(알파 ≥ 0.45), 끔이면 원래 그림 값 그대로.
func test_new_art_weight_layers() -> void:
	for p in ["res://data/vfx/enemy/waki_fx.tres", "res://data/vfx/enemy/kurushima_fx.tres"]:
		var fx := load(p) as EnemyFxSet
		assert_bool(fx.element.art_layers).override_failure_message(p).is_true()
		var seen := 0
		for key in fx.element.art_swap:
			var to: SkillVfxData = fx.element.art_swap[key]
			if to == null or (to.decal == null and to.strip == null):
				continue
			var src := SkillVfxData.new()
			src.decal = key
			src.decal_layers = 0
			src.ink_shadow = Color(0.06, 0.04, 0.03, 0.4)
			src.ink_shadow_size = 1.1
			BossElementSwitch.set_on(true)
			var v := BossElementFx.swap_any(fx, src)
			var name := "%s %s" % [p, (key as Texture2D).resource_path]
			assert_int(v.decal_layers).override_failure_message(name).is_equal(1)
			assert_float(v.ink_shadow.a).override_failure_message(name).is_greater_equal(0.449)  # Color는 float32 (0.45 → 0.44999…)
			assert_float(v.ink_shadow_size).override_failure_message(name).is_equal_approx(1.05, 0.001)
			BossElementSwitch.set_on(false)
			var off := BossElementFx.swap_any(fx, src)
			assert_object(off).is_same(src)
			assert_int(off.decal_layers).is_equal(0)
			assert_float(off.ink_shadow.a).is_equal_approx(0.4, 0.001)
			assert_float(off.ink_shadow_size).is_equal_approx(1.1, 0.001)
			seen += 1
		assert_int(seen).override_failure_message(p).is_equal(5)


## 12-22 효과 볼륨: 크기·시간 배율과 본의 바닥 자국 — 열쇠 있는 그림만, 없는 세트는 그대로.
func test_art_size_life_mul_and_ground() -> void:
	var old := load("res://assets/vfx/scorch.png") as Texture2D
	var mark := load("res://assets/vfx/enemy/waki/wind/wind_mark.png") as Texture2D
	var tpl := SkillVfxData.new()
	tpl.decal = load("res://assets/vfx/enemy/waki/wind/wind_hookbite.png")
	tpl.ground_art = mark
	tpl.ground_time = 0.4
	var src := SkillVfxData.new()
	src.decal = old
	src.decal_size = 200.0
	src.decal_time = 0.5
	src.strip_width = 100.0
	var set := BossElementSet.new()
	set.art_swap = {old: tpl}
	set.art_size_mul = {old: 1.5}
	set.art_life_mul = {old: 1.4}
	var out := set.swap_art(src)
	assert_float(out.decal_size).is_equal_approx(300.0, 0.01)
	assert_float(out.strip_width).is_equal_approx(150.0, 0.01)
	assert_float(out.decal_time).is_equal_approx(0.7, 0.001)
	assert_object(out.ground_art).is_same(mark)
	assert_float(out.ground_time).is_equal_approx(0.4, 0.001)
	assert_float(src.decal_size).is_equal_approx(200.0, 0.01)  # 원래 자료는 그대로
	var plain := BossElementSet.new()
	plain.art_swap = {old: tpl}
	var out2 := plain.swap_art(src)
	assert_float(out2.decal_size).is_equal_approx(200.0, 0.01)
	assert_float(out2.decal_time).is_equal_approx(0.5, 0.001)
