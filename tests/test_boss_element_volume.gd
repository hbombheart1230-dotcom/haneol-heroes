extends GdUnitTestSuite
## 대장 원소 효과 볼륨 (12-22 메인 '효과 볼륨': 시마즈·갈로한·오시와케가 영웅 3단계보다 좁고 짧았음).
## 돌진(CHARGE)에 띠 안 획 (몸 → 끝), 획이 판정 띠 밖으로 나가지 않음, 칼 베기 옆 칸 채우기, 친 뒤 머무는 시간.

const SETS := ["shimazu", "galohan", "oshiwake"]


func _el(boss: String) -> BossElementSet:
	return (load("res://data/vfx/enemy/%s_fx.tres" % boss) as EnemyFxSet).element


## 돌진이 있는 대장은 돌진 획이 있고, 가장 굵을 때(4단계·grow)도 흔들림까지 띠 반폭 안 (가장 좁은 돌진 띠 100px).
func test_charge_stroke_inside_band() -> void:
	for boss: String in ["shimazu", "galohan"]:
		var c := _el(boss).strike_for(EnemyAttackData.Kind.CHARGE)
		assert_object(c).override_failure_message(boss).is_not_null()
		var band := 100.0
		var half_w := c.width_at(4) * maxf(c.grow, 1.0) * 0.5
		assert_float(half_w + band * 0.5 * c.twist_amp_k).override_failure_message(boss).is_less_equal(band * 0.5)
		assert_int(c.strokes(4)).is_greater(c.strokes(3))


## 돌진 획은 몸 쪽에서 시작해 띠 끝으로 그어진다 (twist 길을 거꾸로 놓음).
func test_charge_draws_from_body() -> void:
	var c := _el("shimazu").charge
	var fx := ElementStrokeFx.new()
	fx.data = c
	var aim := Vector2.RIGHT
	var length := 460.0
	var tip := aim * length * c.radius_k  # BossElementFx.strike: 원점(몸) + aim × length × radius_k
	fx.dir = -aim
	fx.line_len = length * c.radius_k
	assert_float((tip + fx.point(0.0)).distance_to(Vector2.ZERO)).is_less(1.0)
	assert_float((tip + fx.point(1.0)).distance_to(tip)).is_less(1.0)
	fx.free()


## 친 뒤 남는 시간 (그어진 뒤 머묾 + 마름) ≥ 0.6초 — 칼 베기·내려찍기·돌진 (영웅 3단계 본 그림 0.6초).
func test_linger() -> void:
	for boss: String in SETS:
		var e := _el(boss)
		for s: ElementStrokeData in [e.cone, e.slam, e.charge]:
			if s == null:
				continue
			assert_float(s.hold + s.dry).override_failure_message(boss).is_greater_equal(0.6)


## 칼 베기 옆 칸 채우기 (시마즈·오시와케): 보통 + 어려움 한 겹 더.
func test_cut_fan_fill() -> void:
	for boss: String in ["shimazu", "oshiwake"]:
		var e := _el(boss)
		assert_int(e.fan_fill.size()).override_failure_message(boss).is_greater(0)
		assert_int(e.fan_fill_hard.size()).override_failure_message(boss).is_greater(0)


## 친 뒤 바닥 자국(late)은 판정 안: 내려찍기·둘레 = 반지름 × late_k, 부채꼴 = 부채 가운데에서 몸 뒤로 넘지 않음 (late_cone_k ≤ FAN_CENTER_K).
func test_late_inside_judgement() -> void:
	for boss: String in ["shimazu", "galohan"]:
		var e := _el(boss)
		assert_object(e.late).override_failure_message(boss).is_not_null()
		var big := 0.0
		for i in e.late.layers.size():
			var v: SkillVfxData = e.late.layers[i]
			var sz := e.late.sizes[i] if i < e.late.sizes.size() else 1.0
			big = maxf(big, sz * v.art_fill * maxf(v.decal_grow, 1.0))
		assert_float(e.late_k * big).override_failure_message(boss).is_less_equal(1.0)
		assert_float(e.late_cone_k * big).override_failure_message(boss).is_less_equal(EnemyAttackFx.FAN_CENTER_K)
		assert_float(e.late_cone_k).is_greater(0.0)
