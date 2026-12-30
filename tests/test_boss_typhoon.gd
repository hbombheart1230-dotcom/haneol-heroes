extends GdUnitTestSuite
## 구루시마 태풍 (12-20 사용자 '물결을 바람으로'): 물결 그림은 바람으로 갈아 끼우고, 남기는 그림은 붓으로 그어지며 나타난다.
## 크기·시간·판정은 원래 그림 그대로, 스위치 지금이면 아무것도 바뀌지 않는다.

const WATER := ["geyser", "atlas_sea", "slash"]
const KEPT := ["hook_band", "hook_bite"]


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
	assert_str(e.gather.body_tex.resource_path).contains("typhoon/typhoon_rainband")  # 12-21 비바람 띠 새 그림
	assert_str(e.pull.body_tex.resource_path).contains("typhoon/typhoon_rainband")


## 물결 그림은 하나도 남지 않는다: 물기둥 → 회오리, 물결 초승달 → 말리는 한 획, 바다 아틀라스 → 뺌.
func test_no_water_left() -> void:
	var fx := _fx()
	var whirl := BossElementFx.swap_any(fx, _vfx(_old("geyser")))
	assert_object(whirl).is_not_null()
	assert_str(whirl.decal.resource_path).contains("typhoon_whirl")
	var atl := AtlasTexture.new()
	atl.atlas = _old("atlas_sea")
	assert_object(BossElementFx.swap(fx, EnemyFxSet.Slot.IMPACT, _vfx(atl))).is_null()
	assert_object(BossElementFx.swap(fx, EnemyFxSet.Slot.STRIKE, _vfx(_old("slash")))).is_null()  # 초승달은 뺌 (12-22)


## 화포 (12-21 새 그림): 포 터짐 → 그을음 한 획 (크기·시간 = 원래 × 12-22 배율, 둘레 결), 구덩이는 뺌 (한 순간 큰 그림 1장).
func test_cannon_new_scorch() -> void:
	var fx := _fx()
	var src := _vfx(_old("cannon"))
	var v := BossElementFx.swap_any(fx, src)
	assert_str(v.decal.resource_path).contains("typhoon_cannon")
	assert_float(v.decal_size).is_equal_approx(333.0 * 1.1, 0.01)  # 39: 그림 끝 = 맞는 원 끝 (12-22의 1.7배는 원의 두 배까지 나갔다)
	assert_float(v.decal_time).is_equal_approx(0.77 * 1.4, 0.001)
	assert_float(v.paint_sweep).is_greater(0.0)
	assert_object(BossElementFx.swap_any(fx, _vfx(_old("cannon_ground")))).is_null()


## 남기는 그림: 회록으로 다시 칠한 같은 그림 + 결(paint_*) — 붓으로 그어지며 나타남. 크기·시간은 원래 × 12-22 배율.
func test_kept_art_drawn_on() -> void:
	var fx := _fx()
	for n in ["hook_bite"]:
		var src := _vfx(_old(n))
		var v := BossElementFx.swap_any(fx, src)
		assert_str(v.decal.resource_path).is_equal("res://assets/vfx/enemy/kurushima_hero/typhoon/typhoon_hookbite.png")  # 12-21 새 그림
		assert_float(v.paint_sweep).is_greater(0.0)
		assert_bool(v.paint_out).is_true()
		assert_float(v.decal_size).is_equal_approx(333.0, 0.01)  # 크기·시간 배율 없음 (12-22 물림 작게)
		assert_float(v.decal_time).is_equal_approx(0.77, 0.001)
		assert_object(BossElementFx.swap_any(fx, src)).is_same(v)  # 사본은 한 번만
	var band := SkillVfxData.new()
	band.strip = _old("hook_band")
	band.strip_width = 150.0
	var b := BossElementFx.swap(fx, EnemyFxSet.Slot.STRIKE, band)
	assert_str(b.strip.resource_path).contains("typhoon/typhoon_hookband")
	assert_float(b.strip_width).is_equal_approx(150.0 * 1.5, 0.01)


## 스위치 지금·예고 칸·모르는 그림은 그대로.
func test_untouched_when_off_or_windup() -> void:
	var fx := _fx()
	var src := _vfx(_old("geyser"))
	assert_object(BossElementFx.swap(fx, EnemyFxSet.Slot.WINDUP, src)).is_same(src)
	var other := _vfx(load("res://assets/vfx/scorch.png") as Texture2D)
	assert_object(BossElementFx.swap_any(fx, other)).is_same(other)
	var waki := load("res://data/vfx/enemy/waki_fx.tres") as EnemyFxSet
	assert_object(BossElementFx.swap_any(waki, src)).is_same(src)  # 와키 벌엔 갈아 끼우기 없음


## 색: 다시 칠한 남기는 그림·새 그림에 청록·보라·빨강이 없다 (불투명한 칸의 3% 미만).
func test_palette() -> void:
	for p in ["typhoon/typhoon_hookband", "typhoon/typhoon_hookbite", "typhoon/typhoon_rainband",
			"typhoon/typhoon_whirl"]:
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


## 12-22 멈춰 있던 큰 초승달(판정 끝의 1.40배, 0.8초 넘게)을 뺌: 뱃칼 베기에는 큰 초승달이 없다 — 예전 물결 그림도 기본 베기도 다시 나오지 않고,
## 비바람 획 한 번만 짧게, 몸 아래에, 판정 끝까지.
func test_boat_blade_is_one_quick_sweep() -> void:
	var fx := _fx()
	var d := EnemyAttackData.new()
	d.kind = EnemyAttackData.Kind.CONE
	d.radius = 306.0
	d.angle_degrees = 110.0
	d.move_name = "뱃칼 베기"
	assert_object(EnemyAttackFx.pick(d, fx, EnemyFxSet.Slot.STRIKE)).is_null()
	assert_object(BossElementFx.art(fx, d)).is_null()
	var e := fx.element
	assert_object(e.late).is_null()
	assert_object(e.fan_late).is_null()
	assert_int(e.fan_fill.size()).is_equal(0)
	assert_float(e.cone.life()).is_less_equal(0.35)
	assert_bool(e.cone.under_bodies and e.cone.fit_edge).is_true()
	var parent: Node2D = auto_free(Node2D.new())
	add_child(parent)
	for size_k: float in [1.0, 2.5]:  # 거인 몸 배율이라도 판정 밖으로 안 나감
		for f: ElementStrokeFx in ElementStrokeFx.cone(parent, e.cone, Vector2.ZERO, Vector2.RIGHT, 306.0, 110.0, 1.0, 3, size_k):
			assert_float(f.radius + f.width * maxf(e.cone.grow, 1.0) * 0.5).is_less_equal(306.01)


## 갈고리 끝은 작은 물림만 (예전엔 띠 폭의 여섯 배 넘게 잎사귀처럼 퍼졌다).
func test_hook_tip_is_a_small_bite() -> void:
	var fx := _fx()
	var bite := fx.hero_slot(EnemyFxSet.Slot.IMPACT, EnemyAttackData.Kind.PULL)
	assert_bool(bite.fit_to_hit).is_false()
	assert_float(bite.decal_size).is_less_equal(90.0)
	assert_int(bite.piece_count + bite.count).is_equal(0)
	assert_float(bite.decal_time).is_less_equal(0.35)
