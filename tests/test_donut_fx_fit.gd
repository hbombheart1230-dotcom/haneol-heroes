extends GdUnitTestSuite
## 도넛 판정 기술의 그림이 안전한 안쪽이 아니라 맞는 띠에 그려진다 (12-22 메인): 나팔·방울·징 다섯 + 오시와케 둘째 물결.
## 세로 화면(너비 660)에서 상한에 깎이면 고리가 통째로 줄어 안쪽에 들어갔다.

const VIEW_W := 660.0
const HORNS := ["jurchen_horn", "khitan_shaman", "silla_shaman", "yodong_horn", "fg_horn_driver"]


func _donuts(path: String) -> Array:
	var out: Array = []
	var seen := {}
	var todo: Array = [load(path)]
	while not todo.is_empty():
		var r: Variant = todo.pop_back()
		if r is Array:
			todo.append_array(r)
			continue
		if not r is Resource or seen.has(r):
			continue
		seen[r] = true
		if r is EnemyAttackData and r.kind == EnemyAttackData.Kind.SHOCKWAVE and r.ring_inner > 0.0:
			out.append(r)
		for pr in (r as Resource).get_property_list():
			if pr["usage"] & PROPERTY_USAGE_STORAGE:
				var v: Variant = (r as Resource).get(pr["name"])
				if v is Array or (v is Resource and (v as Resource).get_script() != null):
					todo.append(v)
	return out


## EnemyAttackFx.strike → play → VfxDecals.burst와 같은 셈: 그림 반지름(px).
func _radius(fx: EnemyFxSet, d: EnemyAttackData) -> float:
	var k := fx.boost()
	var v := BossElementFx.donut_fit(EnemyAttackFx.pick(d, fx, EnemyFxSet.Slot.IMPACT), d, k)
	var p := {"strip": false, "fit": d.radius}
	v = BorrowedMoveLook.snug(fx, d, EnemyFxSet.Slot.IMPACT, v, p)
	var pl := FxCoverage.plan(v, 0, float(p["fit"]) * (1.0 if p.get("keep_size", false) else maxf(k, 1.0)), SkillStageFeel.get_default(), VIEW_W)
	return float(pl["size"]) * 0.5 * BossBrush.grow_of(v, float(pl["grow"]))


func test_horn_rings_in_the_hit_band() -> void:
	for n: String in HORNS:
		var e := load("res://data/enemies/%s.tres" % n) as EnemyData
		var ds := _donuts("res://data/enemies/%s.tres" % n)
		assert_int(ds.size()).override_failure_message(n).is_greater_equal(1)
		for d: EnemyAttackData in ds:
			var r := _radius(e.attack_fx, d)
			assert_float(r * 0.89).override_failure_message(n).is_equal_approx(d.radius, 2.0)
			assert_float(r * 0.52).override_failure_message(n).is_greater(d.ring_inner)


## 그림을 판정 크기로 묶는 무대 원소(snug)에서도 고리는 맞는 띠 끝까지 (12-27 검토: 세기를 두 번 나눠 320이 246이 됐다).
func test_silla_shaman_ring_with_the_stage_element() -> void:
	EnemyFxSet.stage_now = (load("res://data/stages/silla_relief_400.tres") as StageTheme).element
	assert_bool(EnemyFxSet.stage_now.snug).is_true()
	var e := load("res://data/enemies/silla_shaman.tres") as EnemyData
	for d: EnemyAttackData in _donuts("res://data/enemies/silla_shaman.tres"):
		assert_float(_radius(e.attack_fx, d) * 0.89).is_equal_approx(d.radius, 2.0)
	EnemyFxSet.stage_now = null


func test_oshiwake_second_ripple_in_the_hit_band() -> void:
	var e := load("res://data/enemies/silla_relief_chief.tres") as EnemyData
	var ds := _donuts("res://data/enemies/silla_relief_chief.tres")
	assert_int(ds.size()).is_equal(1)
	var d: EnemyAttackData = ds[0]
	assert_str(EnemyAttackFx.pick(d, e.attack_fx, EnemyFxSet.Slot.IMPACT).resource_name).is_equal("oshiwake ripple ring")
	var r := _radius(e.attack_fx, d)
	assert_float(r * 0.88).is_equal_approx(d.radius, 2.0)
	assert_float(r * 0.69).is_greater(d.ring_inner)
	assert_bool(BossElementFx.clears_donut(e.attack_fx, d)).is_true()


## 도넛 가운데엔 무대 원소의 바닥 자국도 안 깐다 (거란 무당 방울 울림: 만주 흙 할퀸 자국이 안전한 가운데에 남았다).
func test_donut_with_shared_ring_clears_center() -> void:
	var d := EnemyAttackData.new()
	d.kind = EnemyAttackData.Kind.SHOCKWAVE
	d.ring_inner = 160.0
	var ring := MoveVfxTable.data().vfx(&"지2")
	assert_bool(BossElementFx.clears_donut(null, d, ring)).is_true()
	assert_bool(BossElementFx.clears_donut(null, d, SkillVfxData.new())).is_false()  # 다른 그림의 도넛은 그대로


## 같은 서랍 그림이라도 꽉 찬 원 기술에는 그대로 (북 박자 등은 이번에 안 바꿈).
func test_full_circles_untouched() -> void:
	var d := EnemyAttackData.new()
	d.kind = EnemyAttackData.Kind.SLAM
	d.move_tag = &"지2"
	var v := MoveVfxTable.data().vfx(&"지2")
	assert_float(v.donut_out).is_greater(0.0)
	assert_object(BossElementFx.donut_fit(v, d, 1.0)).is_same(v)
	assert_bool(BossElementFx.clears_donut(null, d, v)).is_false()
