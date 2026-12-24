extends GdUnitTestSuite
## 적장 칼끝 붓 띠 (12-20, 와키 → 대장 11명): blade_trail.tres enemies에 무기 끝이 있는 대장이 다 들어 있고, 뼈가 그 3D 모델에 있으며,
## 원소 색이 규칙(보라 = 사임당 것, 무력화 금빛 띠 밖, 얼음은 순신 먹쪽빛보다 밝게)을 지킨다. 스위치 '대장 원소' 지금이면 붙지 않는다.

## 무기 끝이 있는 대장 (오이당 cc_frog는 맨손 — 손끝 띠는 무기로 안 읽혀 뺌).
const ARMED := ["waegun_commander", "myeongnyang_kurushima", "noryang_shimazu", "boss_general", "silla_relief_chief",
	"yodong_murongxi", "jurchen_chieftain", "tsushima_pirate_chief", "four_garrisons_chief", "chochungdo2_mantis",
	"mukpodo_squirrel"]


func _data() -> BladeTrailData:
	return load(BladeTrailFx.PATH) as BladeTrailData


func test_every_armed_boss_listed_frog_not() -> void:
	var d := _data()
	for id: String in ARMED:
		assert_bool(d.enemies.has(id)).override_failure_message(id).is_true()
		var c: Dictionary = d.enemies[id]
		for k in ["bone", "tip", "color", "edge", "blade_share"]:
			assert_bool(c.has(k)).override_failure_message("%s %s" % [id, k]).is_true()
		assert_float(float(c["blade_share"])).is_between(0.1, 0.7)
		assert_float(float(c.get("lead", 0.12))).is_less_equal(0.15)  # 예고 끝 직전부터만 (예고 중엔 안 그림)
	assert_bool(d.enemies.has("cc_frog")).is_false()


func test_bones_exist_in_boss_models() -> void:
	var d := _data()
	for id: String in d.enemies:
		var l3: Resource = load("res://data/live3d/%s.tres" % id)
		assert_object(l3).override_failure_message(id).is_not_null()
		var m: Node3D = (load(l3.model_path) as PackedScene).instantiate()
		var sk := m.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var bone := String((d.enemies[id] as Dictionary)["bone"])
		assert_int(sk.find_bone(bone)).override_failure_message("%s %s" % [id, bone]).is_greater_equal(0)
		assert_float(((d.enemies[id] as Dictionary)["tip"] as Vector3).length()).is_greater(0.0)
		m.free()


func test_element_colours_follow_rules() -> void:
	var d := _data()
	for id: String in d.enemies:
		var c: Color = (d.enemies[id] as Dictionary)["color"]
		var hue := c.h * 360.0
		var purple := c.s > 0.2 and hue > 255.0 and hue < 330.0  # 보라 = 사임당
		var gold := c.s > 0.4 and c.v > 0.3 and hue > 36.0 and hue < 48.0  # 무력화 금빛 (test_stroke_blade와 같은 띠)
		assert_bool(purple or gold).override_failure_message("%s %s h=%.0f" % [id, c, hue]).is_false()
	var yi: Color = (d.heroes["yi_sun_sin"] as Dictionary)["color"]
	var ice: Color = (d.enemies["four_garrisons_chief"] as Dictionary)["color"]  # 이만주 얼음: 순신 먹쪽빛과 갈리게 차갑고 하얗게
	assert_float(ice.v).is_greater(yi.v + 0.4)
	assert_float(ice.s).is_less(0.2)


func test_null_attaches_nothing() -> void:
	assert_object(EnemyBladeTrail.ensure(null)).is_null()


## 죽림공 뛰어 덮치기(돌진)·묵포공 덮치기(12-22 할퀴기 둘째 타 → 돌진 띠)만 칼끝 띠를 안 그린다 (12-22 메인: 곧은 주황 막대가 예고 위에 떠 보임). 다른 기술·다른 대장은 그대로.
func test_no_trail_on_mantis_pounce_only() -> void:
	var on: Array = []
	for id: String in _data().enemies:
		if (_data().enemies[id] as Dictionary).get("no_charge", false):
			on.append(id)
	assert_array(on).is_equal(["chochungdo2_mantis", "mukpodo_squirrel"])
	var t: EnemyBladeTrail = auto_free(EnemyBladeTrail.new())
	var d := EnemyAttackData.new()
	d.kind = EnemyAttackData.Kind.CHARGE
	assert_bool(t.skips(d)).is_false()
	t.no_charge = true
	assert_bool(t.skips(d)).is_true()
	d.kind = EnemyAttackData.Kind.CONE
	assert_bool(t.skips(d)).is_false()


## 12-22 메인 '한 번에 획 하나': 제 그림이 있는 공격엔 칼끝 띠 없음. 띠를 끈 뒤 휘두르는 획이 하나도 없는 공격(맞닿음 터짐만)은 줄로 남긴다.
func test_trail_only_on_attacks_without_art() -> void:
	assert_bool(_data().enemies_only_plain).is_true()
	assert_bool(EnemyBladeTrail.has_art(null, null)).is_false()
	assert_bool(EnemyBladeTrail.has_art(EnemyAttackData.new(), null)).is_false()
	for id: String in ARMED:
		var d := load("res://data/enemies/%s.tres" % id) as EnemyData
		var fx := d.attack_fx
		var seen: Array = []
		var lists: Array = [d.patterns]
		for ph: BossPhaseData in d.phases:
			lists.append(ph.patterns)
		if d.boss_feel and d.boss_feel.big_beat:
			lists.append([d.boss_feel.big_beat.attack])
		for l: Array in lists:
			for x: EnemyAttackData in l:
				var y := x
				while y and not seen.has(y):
					seen.append(y)
					y = y.follow_up
		var arted := 0
		for x: EnemyAttackData in seen:
			var on := EnemyBladeTrail.has_art(x, fx)
			arted += int(on)
			var stroke := BossElementFx.on(fx) and fx.element_set().strike_for(int(x.kind)) != null and not (x.kind == EnemyAttackData.Kind.SLAM and x.radius <= 1.0)
			var swing := EnemyAttackFx.pick(x, fx, EnemyFxSet.Slot.STRIKE) != null or stroke
			print("[trail] %s|%s|%s|kind %d|%s" % [d.display_name, x.move_name if x.move_name != "" else "-", x.resource_name if x.resource_name != "" else x.resource_path.get_slice("::", 1), x.kind,
				"띠 남음(그림 없음)" if not on else ("휘두름 획 있음" if swing else "맞닿음 터짐만")])
		assert_int(arted).override_failure_message(id).is_greater(0)


## 대장 평타는 칼끝 띠도 획도 없이 몸동작만 (12-22 메인).
func test_no_trail_on_commander_basics() -> void:
	var swing := (CommanderBasic.table().row(&"noryang_shimazu").swings[0]).duplicate() as EnemyAttackData
	swing.set_meta(CommanderBasic.MARK, true)
	assert_bool(EnemyBladeTrail.has_art(swing, null)).is_true()


## 벤 자국이 걸린 공격 (죽림공 낫·갈다합 도끼·이만주 칼)에는 칼끝 띠가 없다: 획은 하나 (12-25 메인: 두 번 벤 것처럼 보임).
func test_no_trail_where_a_blade_cut_is_drawn() -> void:
	var seen := 0
	for id: String in ARMED:
		var d := load("res://data/enemies/%s.tres" % id) as EnemyData
		var s := d.attack_fx.element_set() if d.attack_fx else null
		if s == null:
			continue
		for p: EnemyAttackData in d.patterns:
			var x := p
			while x:
				if s.cut_for(BossElementFx.move_id(x), x):
					seen += 1
					assert_bool(EnemyBladeTrail.has_art(x, d.attack_fx)).override_failure_message("%s %s" % [id, x.move_name]).is_true()
				x = x.follow_up
	assert_int(seen).is_greater_equal(6)
