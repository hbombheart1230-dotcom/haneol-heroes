extends GdUnitTestSuite
## 세종 성좌진 별비 (사용자 2026-12-03 "유성이랑 너무 비슷해 — 별 떨어지는 걸로"): 별자리 별마다 작은 별 여럿이 위에서 수직으로
## 그 별의 터짐 반경 안에 나눠 떨어지고 닿은 자리마다 작은 별빛. 피해·반경·타수·맞는 때는 그대로 (그림만).

const HERO := "res://data/heroes/sejong.tres"


func _skill() -> ConstellationSkill:
	return (load(HERO) as HeroData).kit.charge.duplicate() as ConstellationSkill


func _rig(sk: ConstellationSkill) -> Array:
	var ctx := SkillContext.new()
	ctx.skill = sk
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	add_child(p)
	ctx.player = p
	var fx: FxLayer = auto_free(FxLayer.new())
	add_child(fx)
	ctx.fx = fx
	return [ctx, fx]


func _falls(fx: FxLayer) -> Array:
	return fx._fx.filter(func(f: Dictionary) -> bool: return f["kind"] == "fall")


func test_rain_is_on_and_grows_by_stage() -> void:
	var sk := _skill()
	assert_object(sk.rain_art).is_not_null()
	assert_object(sk.rain_land_vfx).is_not_null()
	var last := 0
	var last_size := 0.0
	for lv in [0, 1, 3, 6, 9]:  # 성장 단계 0~4
		sk.vfx_level = lv
		assert_int(sk.rain_count()).is_greater_equal(last)
		assert_float(sk.rain_size()).is_greater_equal(last_size)
		last = sk.rain_count()
		last_size = sk.rain_size()
	sk.vfx_level = 0
	assert_int(last).is_greater(sk.rain_count())  # 4단계가 처음보다 많다
	assert_float(last_size).is_greater(sk.rain_size())


func test_small_stars_fall_straight_down_inside_the_splash() -> void:
	var sk := _skill()
	sk.vfx_level = 9
	var r := _rig(sk)
	var fx: FxLayer = r[1]
	var sh := StarShower.new(sk, r[0], 1.0)
	sh.add_star(Vector2(100, 50), 0)
	var falls := _falls(fx)
	var tail := roundi(sk.rain_count() * sk.rain_tail_k) if sk.rain_linger > 0.0 and sk.rain_art else 0  # 꼬리 별비 (2026-12-04)
	assert_int(falls.size()).is_in([sk.rain_count(), sk.rain_count() + tail])
	var spread := sk.splash_radius * sh.radius_mult * sk.rain_scatter
	for f: Dictionary in falls:
		var a: Vector2 = f["a"]
		var b: Vector2 = f["b"]
		assert_float(a.x).is_equal_approx(b.x, 0.01)  # 수직 (유성처럼 비스듬하지 않음)
		assert_float(b.y - a.y).is_equal_approx(sk.rain_height, 0.01)
		var head := b + Vector2(0, float(f.get("base_size", f["size"])) * sk.rain_head_k)  # 그림은 머리가 닿게 올려 떨어짐
		assert_float(head.distance_to(Vector2(100, 50))).is_less_equal(spread + 0.01)
		var late := sk.rain_linger if falls.find(f) >= sk.rain_count() else 0.0  # 꼬리 별비는 맞는 때 뒤 rain_linger초 안 (그림만)
		assert_float(float(f["dur"])).is_less_equal(sk.fall_delay + late + 0.001)  # 피해 별비는 맞는 때보다 늦게 닿지 않음
		var c: Color = f.get("base_color", f["color"])  # 세종 별은 먹빛에서 스며 나옴 (SejongBrush.fall_in 12-20)
		assert_float(c.r - maxf(c.g, c.b)).is_less(0.3)  # 금빛 (붉은 인주 아님)
		assert_float(c.g).is_greater(0.6)


func test_rain_keeps_damage_timing_and_core_is_vertical() -> void:
	var sk := _skill()
	sk.vfx_level = 9
	var r := _rig(sk)
	var sh := StarShower.new(sk, r[0], 1.0)
	sh.add_star(Vector2.ZERO, 0)
	sh.tick(sk.fall_delay * 0.5)
	assert_bool(sh.done()).is_false()
	sh.tick(sk.fall_delay * 0.6)
	assert_bool(sh.done()).is_true()  # 피해(별 자리 한 번)와 작은 별 닿음이 모두 fall_delay 안에 끝
	sh.add_core(Vector2(0, 0))
	var core: Dictionary = _falls(r[1] as FxLayer).back()
	assert_float((core["a"] as Vector2).x).is_equal_approx(0.0, 0.01)  # 큰 별도 수직
	assert_float(float(core.get("base_size", core["size"]))).is_greater(sk.rain_size())
