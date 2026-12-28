extends GdUnitTestSuite
## 한산·명량 정예·중장의 제 붓 획 (35, EliteBrush): 어느 기술에 걸리나, 맞는 틀에 다 그어지나, 다른 무대는 그대로인가.

const TROOP := {"hansan": "res://data/vfx/element/waki_dry_troop.tres", "myeongnyang": "res://data/vfx/element/kurushima_typhoon_troop.tres"}
const K := EnemyAttackData.Kind


func _attack(kind: int, title: String = "") -> EnemyAttackData:
	var d := EnemyAttackData.new()
	d.kind = kind
	d.move_name = title
	d.length = 300.0
	d.width = 60.0
	return d


func _brush(stage: String) -> EliteBrushData:
	return (load(TROOP[stage]) as BossElementSet).elite


func test_only_the_two_stages_have_it() -> void:
	assert_object(BossElementSet.new().elite).is_null()
	for f in DirAccess.get_files_at("res://data/vfx/element"):
		var s := load("res://data/vfx/element/" + f) as BossElementSet
		if s:
			assert_bool(s.elite != null).override_failure_message(f).is_equal(TROOP.values().has("res://data/vfx/element/" + f))


## 앞서 긋는 획: 베기는 모두, 둘레 치기는 이름을 적은 것만.
func test_which_moves_are_led() -> void:
	for stage in TROOP:
		assert_object(EliteBrush.led(_brush(stage), _attack(K.CONE))).is_not_null()
		assert_object(EliteBrush.led(_brush(stage), _attack(K.SHOCKWAVE, "개머리판"))).is_null()
		assert_object(EliteBrush.led(_brush(stage), _attack(K.SLAM))).is_null()
	assert_object(EliteBrush.led(_brush("hansan"), _attack(K.SHOCKWAVE, "북채 밀쳐내기"))).is_not_null()
	assert_object(EliteBrush.led(null, _attack(K.CONE))).is_null()


## 맞기 0.12초 앞에 붓끝이 나오고, 맞는 틀에 다 그어진다.
func test_stroke_starts_just_before_the_hit() -> void:
	for stage in TROOP:
		var s := _brush(stage).cone
		assert_float(s.draw_on).is_equal_approx(0.12, 0.001)
		assert_float(EliteBrush.lead_age(s.draw_on, 0.2)).is_less(0.0)
		assert_float(StrokeReveal.progress(EliteBrush.lead_age(s.draw_on, 0.0), s.draw_on)).is_equal_approx(1.0, 0.001)
		assert_float(EliteBrush.lead_age(s.draw_on, -0.1)).is_equal_approx(s.draw_on, 0.001)


## 가로로 쓰는 띠와 미는 찌르기는 일섬이 아니다.
func test_only_straight_thrusts_are_slashes() -> void:
	var d := _attack(K.THRUST)
	assert_bool(EliteBrush.slashes(d)).is_true()
	d.push_distance = 100.0
	assert_bool(EliteBrush.slashes(d)).is_false()
	d = _attack(K.THRUST)
	d.band_tilt_deg = 90.0
	assert_bool(EliteBrush.slashes(d)).is_false()
	assert_bool(EliteBrush.slashes(_attack(K.CHARGE))).is_false()


## 불길 바닥만 불 원소로, 나머지와 다른 무대는 벌 그대로.
func test_fire_move_wears_fire() -> void:
	var fx := EnemyFxSet.new()
	fx.stage_element = true
	fx.home = load(TROOP["myeongnyang"])
	assert_str(String(EliteBrush.dressed(fx, _attack(K.SLAM, "불길 바닥")).element_set().element)).is_equal("fire")
	assert_object(EliteBrush.dressed(fx, _attack(K.SLAM, "내려찍기"))).is_same(fx)
	fx.home = load(TROOP["hansan"])
	assert_object(EliteBrush.dressed(fx, _attack(K.SLAM, "불길 바닥"))).is_same(fx)
