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


## 죽림공 뛰어 덮치기(돌진)만 칼끝 띠를 안 그린다 (12-22 메인: 곧은 주황 막대가 예고 위에 떠 보임). 다른 기술·다른 대장은 그대로.
func test_no_trail_on_mantis_pounce_only() -> void:
	var on: Array = []
	for id: String in _data().enemies:
		if (_data().enemies[id] as Dictionary).get("no_charge", false):
			on.append(id)
	assert_array(on).is_equal(["chochungdo2_mantis"])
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


## 칼붓 한 획 (12-22): 날 방향 그대로 떨어진 칼도 폭이 남고, 내려찍기는 꼭대기부터 아래로만.
func test_slash_path_starts_at_the_top_and_falls() -> void:
	var pts: Array[Dictionary] = []
	for p: Vector2 in [Vector2(0, -80), Vector2(20, -120), Vector2(10, -100), Vector2(-10, -85), Vector2(-15, -92), Vector2(5, -60), Vector2(10, -20)]:
		pts.append({"tip": p, "base": p + Vector2(0, -40), "t": 0.0})
	var way := BladeSlashFx.path(pts, 0.0, true)
	assert_vector(way[0]).is_equal(Vector2(20, -120))
	assert_vector(way[way.size() - 1]).is_equal(Vector2(10, -20))
	for i in range(1, way.size()):
		assert_float(way[i].y).is_greater_equal(way[i - 1].y)
	assert_int(BladeSlashFx.path(pts, 0.0, false).size()).is_equal(pts.size())
	assert_float(BladeSlashFx.thick(0.0)).is_less(0.3)
	assert_float(BladeSlashFx.thick(0.9)).is_greater(0.95)
	assert_float(BladeSlashFx.thick(1.0)).is_between(0.3, 0.6)


## 친 뒤에는 더 자라지 않고 마른다. 새 휘두름은 새 획.
func test_slash_stops_growing_then_dries() -> void:
	var f: BladeSlashFx = auto_free(BladeSlashFx.new())
	f.data = _data()
	f.setup({"dry": 0.3})
	f.begin(false)
	f._pts.append({"tip": Vector2.ZERO, "base": Vector2.ONE, "t": 0.0})
	f._pts.append({"tip": Vector2(50, 0), "base": Vector2(50, 9), "t": 0.0})
	f._process(1.0)
	assert_int(f.point_count()).is_equal(2)  # 긋는 동안은 마르지 않음
	assert_float(f.wet()).is_equal(1.0)
	f.finish()
	f._process(0.2)
	assert_float(f.wet()).is_between(0.01, 0.99)
	f._process(0.2)
	assert_int(f.point_count()).is_equal(0)


func test_slash_only_on_shimazu() -> void:
	var with: Array[String] = []
	for id: String in _data().enemies:
		if (_data().enemies[id] as Dictionary).has("slash"):
			with.append(id)
	with.sort()
	assert_array(with).is_equal(["noryang_shimazu"])


## 평타 칼붓 (12-22 메인): 옛 시안 절반 아래 굵기, 친 뒤 .12초 안에 사라짐, 폭은 몸 바깥으로. 기술엔 안 그리고 평타에만.
func test_basic_slash_is_thin_quick_outside_and_only_on_swings() -> void:
	var c: Dictionary = _data().enemies["noryang_shimazu"]["slash"]
	assert_float(float(c["width_px"])).is_less_equal(37.0)
	assert_bool(c["trail"]).is_true()
	assert_float(float(c["dry"])).is_less_equal(0.121)
	assert_bool(c["outward"]).is_true()
	var fx := (load("res://data/enemies/noryang_shimazu.tres") as EnemyData).attack_fx
	var swing := (CommanderBasic.table().row(&"noryang_shimazu").swings[0]).duplicate() as EnemyAttackData
	assert_bool(EnemyBladeTrail.has_art(swing, fx)).is_true()  # 표시 없는 부채꼴이면 불 획이 그린다
	swing.set_meta(CommanderBasic.MARK, true)
	assert_bool(EnemyBladeTrail.has_art(swing, fx)).is_false()


## 획 앞머리는 늘 맞는 부채 안이고 (붓 폭까지), 한쪽 끝에서 다른 쪽 끝으로 간다.
func test_sweep_stays_inside_the_fan() -> void:
	var w := float((_data().enemies["noryang_shimazu"]["slash"] as Dictionary)["width_px"])
	var d: EnemyAttackData = CommanderBasic.table().row(&"noryang_shimazu").swings[0]
	var aim := Vector2(0.6, 0.8)
	for k in 11:
		var p := EnemyBladeTrail.sweep_at(Vector2(10, 20), aim, d.radius, d.angle_degrees, -1.0, k * 0.1) - Vector2(10, 20)
		assert_float(p.length() + w).is_less_equal(d.radius)
		assert_float(absf(aim.angle_to(p))).is_less(deg_to_rad(d.angle_degrees * 0.5))
	var a := aim.angle_to(EnemyBladeTrail.sweep_at(Vector2.ZERO, aim, d.radius, d.angle_degrees, 1.0, 0.0))
	var b := aim.angle_to(EnemyBladeTrail.sweep_at(Vector2.ZERO, aim, d.radius, d.angle_degrees, 1.0, 1.0))
	assert_float(a).is_greater(0.7)
	assert_float(b).is_less(-0.7)


## 멈춘 초승달이 없다: 긋는 동안에도 꼬리부터 사라진다.
func test_trail_stroke_dries_from_the_tail_while_drawing() -> void:
	var f: BladeSlashFx = auto_free(BladeSlashFx.new())
	f.data = _data()
	f.setup({"dry": 0.08, "trail": true})
	f.begin(false)
	f._pts.append({"tip": Vector2.ZERO, "base": Vector2.ONE, "t": 0.0})
	f._pts.append({"tip": Vector2(50, 0), "base": Vector2(50, 9), "t": 0.05})
	f._process(0.1)
	assert_int(f.point_count()).is_equal(1)  # 먼저 그은 점만 사라짐, 아직 긋는 중
	f._process(0.05)
	assert_int(f.point_count()).is_equal(0)
