extends GdUnitTestSuite
## 지휘관 공격 이펙트 (EnemyAttackFx · EnemyFxSet): 칸 고르기, 꼴마다 그릴 자리, 겉모습만 (판정 데이터는 그대로).

const WAEGUN := "res://data/vfx/enemy/waegun_fx.tres"
const NORTH := "res://data/vfx/enemy/north_fx.tres"
const GARDEN := "res://data/vfx/enemy/garden_fx.tres"
const KIND := EnemyAttackData.Kind
const SLOT := EnemyFxSet.Slot


func after_test() -> void:
	Feedback.instance = null


func _vfx() -> SkillVfxData:
	var v := SkillVfxData.new()
	v.decal = PlaceholderTexture2D.new()
	v.strip = PlaceholderTexture2D.new()
	return v


func _attack(kind: int) -> EnemyAttackData:
	var d := EnemyAttackData.new()
	d.kind = kind
	d.radius = 200.0
	d.length = 400.0
	d.width = 60.0
	return d


func test_own_slot_wins_over_faction_set() -> void:
	var own := _vfx()
	var faction := _vfx()
	var fx := EnemyFxSet.new()
	fx.strike.assign([null, null, null, faction, null, null, null])
	var d := _attack(KIND.CONE)
	assert_object(EnemyAttackFx.pick(d, fx, SLOT.STRIKE)).is_same(faction)
	d.strike_vfx = own
	assert_object(EnemyAttackFx.pick(d, fx, SLOT.STRIKE)).is_same(own)
	assert_object(EnemyAttackFx.pick(d, null, SLOT.IMPACT)).is_null()
	assert_object(EnemyAttackFx.pick(_attack(KIND.CHARGE), fx, SLOT.STRIKE)).is_null()  # 빈 칸
	assert_object(fx.get_slot(SLOT.WINDUP, 99)).is_null()  # 배열 밖


func test_line_attacks_strip_along_hit_path() -> void:
	for k in [KIND.CHARGE, KIND.THRUST, KIND.PULL]:
		var p := EnemyAttackFx.plan(SLOT.STRIKE, _attack(k), Vector2(10, 0), Vector2.ZERO, Vector2.DOWN)
		assert_bool(bool(p["strip"])).is_true()
		assert_vector(p["a"]).is_equal(Vector2(10, 0))
		assert_vector(p["b"]).is_equal(Vector2(10, 400))  # 판정 길이 그대로
		assert_float(float(p["w"])).is_equal(60.0 * EnemyAttackFx.STRIP_WIDTH_K)


func test_slam_lands_on_tell_and_cone_faces_aim() -> void:
	var slam := EnemyAttackFx.plan(SLOT.IMPACT, _attack(KIND.SLAM), Vector2.ZERO, Vector2(300, 0), Vector2.RIGHT)
	assert_vector(slam["pos"]).is_equal(Vector2(300, 0))
	assert_float(float(slam["fit"])).is_equal(200.0)  # 예고 원 반지름에 맞춤
	var empty := _attack(KIND.SLAM)
	empty.radius = 0.0  # 판정 없는 내려찍기 (함께 터질 표시만)
	assert_bool(EnemyAttackFx.plan(SLOT.IMPACT, empty, Vector2.ZERO, Vector2.ZERO, Vector2.UP).is_empty()).is_true()
	var cone := EnemyAttackFx.plan(SLOT.STRIKE, _attack(KIND.CONE), Vector2.ZERO, Vector2.ZERO, Vector2.UP)
	assert_vector(cone["pos"]).is_equal(Vector2(0, -200.0 * EnemyAttackFx.FAN_CENTER_K))
	assert_vector(cone["dir"]).is_equal(Vector2.UP)
	assert_bool(EnemyAttackFx.plan(SLOT.IMPACT, _attack(KIND.SHOOT), Vector2.ZERO, Vector2.ZERO, Vector2.UP).is_empty()).is_true()


func test_windup_ring_is_a_short_flash() -> void:
	var fx := load(WAEGUN) as EnemyFxSet
	for v: SkillVfxData in fx.windup:
		assert_float(v.decal_time).is_less_equal(0.2)  # 예고 읽힘 우선 (메인 12-10)


func test_line_strip_stops_before_hero() -> void:
	var d := _attack(KIND.PULL)
	var p := EnemyAttackFx.plan(SLOT.STRIKE, d, Vector2.ZERO, Vector2(0, 200), Vector2.DOWN)
	assert_vector(p["b"]).is_equal(Vector2(0, 200 - EnemyAttackFx.STRIP_HERO_GAP))
	var far := EnemyAttackFx.plan(SLOT.STRIKE, d, Vector2.ZERO, Vector2(0, 900), Vector2.DOWN)
	assert_vector(far["b"]).is_equal(Vector2(0, 400))  # 영웅이 판정 밖이면 판정 길이 그대로


func test_windup_ring_follows_body_size() -> void:
	var small := EnemyAttackFx.plan(SLOT.WINDUP, _attack(KIND.CONE), Vector2.ZERO, Vector2.ZERO, Vector2.UP, 1.0, 26.0)
	var big := EnemyAttackFx.plan(SLOT.WINDUP, _attack(KIND.CONE), Vector2.ZERO, Vector2.ZERO, Vector2.UP, 1.0, 70.0)
	assert_float(float(big["fit"])).is_equal(70.0 * EnemyAttackFx.AURA_BODY_K)
	assert_float(float(small["fit"])).is_less(float(big["fit"]))


func test_play_draws_on_enemy_layer_above_bodies() -> void:
	var fb: Feedback = auto_free(Feedback.new())
	fb.fx = FxLayer.new()
	fb.add_child(fb.fx)
	add_child(fb)
	var v := _vfx()
	EnemyAttackFx.play(v, EnemyAttackFx.plan(SLOT.STRIKE, _attack(KIND.CHARGE), Vector2.ZERO, Vector2.ZERO, Vector2.RIGHT), 1.0)
	var dec := EnemyAttackFx.layer()
	assert_object(dec).is_not_same(fb.decals)  # 몸 위 층 (기술 그림은 몸 아래)
	assert_object(dec.get_parent()).is_same(fb.fx)
	assert_bool(dec.z_as_relative).is_true()
	assert_int(dec.strip_count()).is_equal(1)
	assert_int(fb.decals.strip_count()).is_equal(0)
	EnemyAttackFx.play(v, EnemyAttackFx.plan(SLOT.IMPACT, _attack(KIND.SLAM), Vector2.ZERO, Vector2.ZERO, Vector2.RIGHT), 1.0)
	assert_int(dec.count()).is_greater_equal(1)
	assert_object(EnemyAttackFx.layer()).is_same(dec)  # 한 번만 만든다
	EnemyAttackFx.play(null, {}, 1.0)  # 빈 칸·빈 계획은 아무것도 안 함
	# 뛰어내려 찍기: 맞닿음은 몸 아래 바닥 층 (제 몸을 덮지 않게)
	var leap := _attack(KIND.SLAM)
	leap.leap = true
	assert_bool(EnemyAttackFx.lands_on_self(leap)).is_true()
	assert_bool(EnemyAttackFx.lands_on_self(_attack(KIND.SLAM))).is_false()
	var before := fb.decals.count()
	EnemyAttackFx.play(v, EnemyAttackFx.plan(SLOT.IMPACT, leap, Vector2.ZERO, Vector2.ZERO, Vector2.RIGHT), 1.0, true)
	assert_int(fb.decals.count()).is_greater(before)


## 군대 벌마다: 모든 꼴에 휘두름 또는 맞닿음, 빨강·금 없음 (빨강 = 예고, 금 = 무력화).
func test_faction_sets_cover_shapes_without_red_or_gold() -> void:
	for path in [WAEGUN, NORTH, GARDEN, "res://data/vfx/enemy/kurushima_fx.tres"]:
		_check_set(load(path) as EnemyFxSet)


func _check_set(fx: EnemyFxSet) -> void:
	assert_object(fx).is_not_null()
	for k in KIND.values():
		var any := fx.get_slot(SLOT.STRIKE, k) != null or fx.get_slot(SLOT.IMPACT, k) != null
		assert_bool(any).override_failure_message("꼴 %d 비었음" % k).is_true()
	for arr in [fx.windup, fx.strike, fx.impact, [fx.landing]]:
		for v: SkillVfxData in arr:
			if v == null:
				continue
			assert_bool(v.gold_ring).is_false()
			for c: Color in [v.color, v.glow_color, v.ground_color, v.gather_color]:
				var redish := c.a > 0.05 and c.r > 0.6 and c.g < 0.35 and c.b < 0.35
				assert_bool(redish).override_failure_message("빨강 %s" % c).is_false()


func test_boss_uses_set_and_attack_data_untouched() -> void:
	var boss := load("res://data/enemies/myeongnyang_kurushima.tres") as EnemyData
	assert_object(boss.attack_fx).is_same(load("res://data/vfx/enemy/kurushima_fx.tres"))  # 제 기술 세트 (12-13, test_kurushima_fx)


## 왜군 정예·중장 (1단계 넓힘): 모두 같은 벌. 우두머리 셋(시마즈·쓰시마 해적왕·왜군 대장)은 우두머리 작업과 맞춘 뒤.
func test_waegun_elites_share_the_set() -> void:
	var fx := load(WAEGUN)
	for id in ["waegun_elite", "waegun_captain", "waegun_gunner_captain", "my_ronin_elite", "my_vice_admiral",
			"ny_flagship_captain", "ny_ironclad_elite", "tsushima_elite_captain", "noryang_ninja"]:
		var e := load("res://data/enemies/%s.tres" % id) as EnemyData
		assert_bool(e.is_elite or e.is_boss).override_failure_message(id).is_true()
		assert_object(e.attack_fx).override_failure_message(id).is_same(_army(e, fx))
	# 신라 구원의 정예는 왜 (이와와케·사키노 스쿠네…) — 왜군 벌
	for id in ["silla_elite_captain", "silla_spear", "silla_archer", "silla_shaman"]:
		var s := load("res://data/enemies/%s.tres" % id) as EnemyData
		assert_object(s.attack_fx).override_failure_message(id).is_same(_army(s, fx))


## 북방 (거란·여진·후연, 객귀 포함) 정예·중장 (2단계): 얼음 청록 벌. 우두머리는 각 boss-frame 뒤.
func test_north_elites_share_the_north_set() -> void:
	var fx := load(NORTH)
	for id in ["yodong_elite_captain", "yodong_rider", "elite_warrior_captain", "khitan_shaman", "jurchen_elite_captain",
			"fg_clan_chief", "fg_forest_brave", "gu_khitan_chief", "gu_yan_wall_archer"]:
		var e := load("res://data/enemies/%s.tres" % id) as EnemyData
		assert_bool(e.is_elite).override_failure_message(id).is_true()
		assert_object(e.attack_fx).override_failure_message(id).is_same(_army(e, fx))
	for id in ["yodong_murongxi", "boss_general", "four_garrisons_chief", "jurchen_chieftain"]:  # 대장은 제 세트 (test_boss_fx_sets) 또는 없음, 정예 벌은 아님
		assert_object((load("res://data/enemies/%s.tres" % id) as EnemyData).attack_fx).override_failure_message(id).is_not_same(fx)


## 그림 속 무리 (초충도·묵포도 곤충·머구리·먹 짐승, 객귀 포함) 정예·중장 (3단계): 잎 초록 벌. 발 불꽃이 없는 무리라 원화 잎 색. 우두머리는 각 boss-frame 뒤.
func test_garden_elites_share_the_garden_set() -> void:
	var fx := load(GARDEN)
	assert_object((fx as EnemyFxSet).landing).is_not_null()  # 머구리 장군 땅파기 내려찍기: 몸 둘레 풀 고리
	for id in ["cc_mantis_captain", "cc2_old_frog", "cc_beetle_drummer", "mk_mantis_chief", "mk_beast", "gu_painted_toad"]:
		var e := load("res://data/enemies/%s.tres" % id) as EnemyData
		assert_bool(e.is_elite).override_failure_message(id).is_true()
		assert_object(e.attack_fx).override_failure_message(id).is_same(_army(e, fx))
	for id in ["cc_frog", "chochungdo2_mantis", "mukpodo_squirrel"]:  # 대장은 제 세트 (test_boss_fx_sets) 또는 없음, 정예 벌은 아님
		assert_object((load("res://data/enemies/%s.tres" % id) as EnemyData).attack_fx).override_failure_message(id).is_not_same(fx)


## 중장(무리 우두머리, boss_feel 있음)은 군대 벌의 '강하게' 짝 (메인 12-13): 같은 그림·색, 맞는 순간 세기만. 정예는 군대 벌 그대로.
func _army(e: EnemyData, fx: EnemyFxSet) -> EnemyFxSet:
	return load(fx.resource_path.replace("_fx.tres", "_mid_fx.tres")) if e.boss_feel else fx


func test_mid_sets_are_the_army_art_only_stronger() -> void:
	for army in ["waegun", "north", "garden"]:
		var base := load("res://data/vfx/enemy/%s_fx.tres" % army) as EnemyFxSet
		var mid := load("res://data/vfx/enemy/%s_mid_fx.tres" % army) as EnemyFxSet
		assert_float(base.boost()).is_equal(1.0)
		assert_float(mid.boost()).override_failure_message(army).is_greater(1.0)
		assert_int(mid.grade).is_equal(EnemyFxSet.Grade.STRONG)
		for slot in ["windup", "strike", "impact"]:
			var a: Array = base.get(slot)
			var b: Array = mid.get(slot)
			assert_int(b.size()).is_equal(a.size())
			for i in a.size():
				if a[i] == null:
					assert_object(b[i]).is_null()
				else:
					var ta: Texture2D = a[i].decal if a[i].decal else a[i].strip
					var tb: Texture2D = b[i].decal if b[i].decal else b[i].strip
					assert_str((tb as AtlasTexture).atlas.resource_path).is_equal((ta as AtlasTexture).atlas.resource_path)
					assert_float(b[i].decal_size).is_equal(a[i].decal_size)


## 12-22 사용자 승인: 왜군 벌·중장 벌은 맞은 자리 바닥 먹 자국을 남기지 않음 (대마도와 같게).
func test_waegun_leaves_no_ground_mark() -> void:
	for path in [WAEGUN, "res://data/vfx/enemy/waegun_mid_fx.tres"]:  # 중장 벌도 (대마도 중간 적 포함)
		var fx := load(path) as EnemyFxSet
		for arr in [fx.windup, fx.strike, fx.impact, [fx.landing]]:
			for v: SkillVfxData in arr:
				if v == null:
					continue
				assert_float(v.ground_time).override_failure_message(path).is_less_equal(0.0)
				assert_object(v.ground_art).override_failure_message(path).is_null()


## 그려진 띠의 폭까지 (33): 원소를 빌리는 중장은 세기 1.3에도 판정 폭 그대로, 제 원소가 있는 대장은 굵어진다.
func test_drawn_strip_keeps_hit_width_only_for_borrowers() -> void:
	var fb: Feedback = auto_free(Feedback.new())
	fb.fx = FxLayer.new()
	fb.add_child(fb.fx)
	add_child(fb)
	EnemyFxSet.stage_now = BossElementSet.new()
	var mid := load("res://data/vfx/enemy/north_mid_fx.tres") as EnemyFxSet
	var boss := mid.duplicate() as EnemyFxSet
	boss.element = BossElementSet.new()
	var d := _attack(KIND.THRUST)
	for fx: EnemyFxSet in [mid, boss]:
		var p := EnemyAttackFx.plan(SLOT.STRIKE, d, Vector2.ZERO, Vector2.ZERO, Vector2.RIGHT)
		var v := BorrowedMoveLook.snug(fx, d, SLOT.STRIKE, _vfx(), p)
		EnemyAttackFx.play(v, p, 1.0, false, 1.3)
		var want := d.width * EnemyAttackFx.STRIP_WIDTH_K * (1.3 if fx == boss else 1.0)
		assert_float(float(EnemyAttackFx.layer()._strips[-1]["w"])).is_equal_approx(want, 0.01)
	EnemyFxSet.stage_now = null
