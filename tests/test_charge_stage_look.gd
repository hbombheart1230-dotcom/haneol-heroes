extends GdUnitTestSuite
## 모으기 칸의 모습 (사용자 2026-12-29 "기모으는 차이가 없는데?"): 1칸은 그대로, 2칸과 다 모음은 있는 획의 굵기와 크기로만 갈린다. 새 조각은 없다 ("괜히 지저분하게 만들면 안된다").
## 피해·범위·때는 그대로 (그림 값만).

const HEROES := ["gwanggaeto", "sejong", "shin_saimdang"]


func after_test() -> void:
	Feedback.instance = null


func _kit(id: String) -> SkillDef:
	return (load("res://data/heroes/%s.tres" % id) as HeroData).kit.charge


func _feedback() -> Feedback:
	var f: Feedback = auto_free(Feedback.new())
	f.camera = auto_free(Camera2D.new())
	add_child(f.camera)
	f.fx = auto_free(FxLayer.new())
	add_child(f.fx)
	f.sfx_enabled = false
	add_child(f)
	return f


## 2칸이 차면 고리가 0.1초 만에 한 단계 커져 머물고 다 차면 더 크다. 1칸은 예전 그대로.
func test_the_ring_stays_grown_from_the_second_step() -> void:
	for id: String in HEROES:
		var f := _feedback()
		var m := ChargeMarker.new((load("res://data/heroes/%s.tres" % id) as HeroData).charge_marker)
		m.tick(0.016, true, 0.4, Vector2.ZERO, 1, 3)
		assert_float(m._grown).override_failure_message(id).is_equal(1.0)
		assert_int(f.decals.count()).override_failure_message(id).is_equal(0)
		m.tick(0.05, true, 0.7, Vector2.ZERO, 2, 3)
		assert_float(m._grown).override_failure_message(id + " 툭 바뀌지 않게").is_less(1.2)
		m.tick(0.05, true, 0.7, Vector2.ZERO, 2, 3)
		var two := m._grown
		assert_float(two).override_failure_message(id).is_greater(1.15)
		assert_int(f.decals.count()).override_failure_message(id + " 2칸에 새 조각 없음").is_equal(0)
		m.tick(0.5, true, 0.9, Vector2.ZERO, 2, 3)
		assert_float(m._grown).override_failure_message(id).is_equal(two)
		m.tick(0.1, true, 1.0, Vector2.ZERO, 3, 3)
		assert_float(m._grown).override_failure_message(id).is_greater(two)
		m.tick(0.016, false, 0.0, Vector2.ZERO)
		m.tick(0.016, true, 0.1, Vector2.ZERO, 0, 3)
		assert_float(m._grown).override_failure_message(id + " 다음 모으기는 처음부터").is_equal(1.0)
		m.tick(0.5, true, 1.0, Vector2.ZERO, 3, 3)
		m.tick(0.016, true, 0.4, Vector2.ZERO, 1, 3, 2.0)
		assert_float(m._grown).override_failure_message(id + " 쿨타임 고리는 처음 크기").is_equal(1.0)


## 낙뢰: 1칸은 보통 굵기, 2칸은 마지막 한 줄기만 굵다. 그것도 끝 큰 벼락(기둥)보다 가늘다.
func test_the_bolts_grow_with_the_step() -> void:
	var l := _kit("gwanggaeto") as LightningSkill
	for i in 6:
		assert_float(l.strike_k(i, 6, 0.34)).is_equal(1.0)
	for i in 10:
		assert_float(l.strike_k(i, 11, 0.67)).is_equal(1.0)
	assert_float(l.strike_k(10, 11, 0.67)).is_greater(1.5)
	for v in l.end_by_stage:
		assert_float(v * 9.5).is_less(46.0 * l.big_thick * 0.6)  # 줄기 반 굵기 9.5, 기둥 46 (gw_bolt half_px)


## 실제로 놓으면 그 굵기로 떨어진다: 1칸에는 굵은 것이 없고, 2칸에는 꼭 하나. 줄기 수는 벼락 수 그대로.
func test_the_thick_bolt_really_falls() -> void:
	for c: float in [0.34, 0.67]:
		var f := _feedback()
		Feedback.instance = f
		var p: Player = auto_free(Player.new())
		var h := Health.new()
		h.name = "Health"
		p.add_child(h)
		p.hero = load("res://data/heroes/gwanggaeto.tres")
		add_child(p)
		var ctx := SkillContext.new()
		ctx.player = p
		ctx.world = self
		ctx.fx = f.fx
		ctx.hit_stop_enabled = false
		ctx.enemy_source = func() -> Array: return []
		var l := _kit("gwanggaeto") as LightningSkill
		var s := GwStorm.of(f.fx)
		l.cast(ctx, c)
		for i in 90:
			await get_tree().physics_frame
		var fell := s._bolts.data.slice(0, s._bolts._next)
		var thick := 0
		for d in fell:
			thick += int(d.a > 1.05)
		assert_int(fell.size()).override_failure_message(str(c)).is_equal(l.bolt_count(c))
		assert_int(thick).override_failure_message(str(c)).is_equal(1 if c > 0.5 else 0)


## 성좌진: 별비가 칸마다 굵어진다. 1칸은 그대로.
func test_the_star_rain_thickens_with_the_step() -> void:
	var s := _kit("sejong") as ConstellationSkill
	var ctx := SkillContext.new()
	assert_vector(StarShower.new(s, ctx, 0.34).look).is_equal(Vector2.ONE)
	var two := StarShower.new(s, ctx, 0.67).look
	var full := StarShower.new(s, ctx, 1.0).look
	assert_float(two.x * two.y).is_greater(1.15)
	assert_float(full.x * full.y).is_between(two.x * two.y * 1.15, 1.6)  # 더 굵으면 패 끝에서 영웅과 적을 가린다
