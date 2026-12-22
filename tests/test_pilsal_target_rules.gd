extends GdUnitTestSuite
## 필살 답 물체 규칙 (12-17 소다 화약통): 난이도별 타 수, 번지는 불 반지름, 소다 데이터·스위치.


func test_hits_by_level() -> void:
	var d := load("res://data/combat/pilsal_answer/soda_keg.tres") as PilsalAnswerData
	assert_int(PilsalTargetRules.hits_for(d, 2)).is_equal(0)  # 12-22: 소다 통은 타 수가 아니라 치는 시간 (break_seconds)
	assert_float(d.break_seconds).is_greater(0.0)
	var h := PilsalAnswerData.new()
	h.hits_by_level = PackedInt32Array([1, 1, 2])
	assert_int(PilsalTargetRules.hits_for(h, 1)).is_equal(1)
	assert_int(PilsalTargetRules.hits_for(h, 2)).is_equal(2)
	assert_int(PilsalTargetRules.hits_for(PilsalAnswerData.new(), 2)).is_equal(0)


func test_fire_grows_then_holds() -> void:
	var d := load("res://data/combat/pilsal_answer/soda_keg.tres") as PilsalAnswerData
	assert_int(d.fire_from_level).is_equal(1)
	assert_float(PilsalTargetRules.fire_radius(d, 0.0)).is_equal(0.0)
	assert_float(PilsalTargetRules.fire_radius(d, d.fire_grow * 0.5)).is_equal_approx(d.fire_px * 0.5, 0.01)
	assert_float(PilsalTargetRules.fire_radius(d, d.fire_grow * 3.0)).is_equal(d.fire_px)


func test_keg_counts_hits() -> void:
	var d := load("res://data/combat/pilsal_answer/soda_keg.tres") as PilsalAnswerData
	var w := auto_free(load("res://scenes/enemy.tscn").instantiate()) as Enemy
	w.data = d.target
	add_child(w)
	d = d.duplicate()
	d.hits_by_level = PackedInt32Array([1, 1, 2])
	PilsalTargetRules.attach(w, d, 2)
	w.health.damage(5)
	assert_bool(w.health.is_dead()).is_false()
	assert_int(int(w.get_meta(PilsalTargetRules.HITS))).is_equal(1)
	w.health.damage(5)
	assert_bool(w.health.is_dead()).is_true()


## 12-20 사용자 고름: 소다 필살 = 화약통이 원본 틀 (스위치·설정 묶음 지움).
func test_soda_frame_is_keg() -> void:
	assert_object(BossModePick.set_for(&"tsushima_pirate_chief")).is_null()
	var f := (load("res://data/enemies/tsushima_pirate_chief.tres") as EnemyData).boss_feel.frame
	assert_float(f.check_time).is_equal(0.0)
	assert_bool(f.pilsal_must_hit).is_true()
	assert_str(f.pilsal_answer.hint).is_equal("화약통을 터뜨려라")
