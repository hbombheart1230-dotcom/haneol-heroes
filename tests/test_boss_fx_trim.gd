extends GdUnitTestSuite
## 대장 효과 덜어 내기 (12-23 사용자 '허접한 건 과감히 잘라'): 겹쳐 있던 군더더기만 빠지고 맞는 자리 그림은 남는다. 목록에 없는 기술은 그대로.


func _fx(id: String) -> EnemyFxSet:
	return (load("res://data/enemies/%s.tres" % id) as EnemyData).attack_fx


func _move(kind: int, name: String, res := "") -> EnemyAttackData:
	var d := EnemyAttackData.new()
	d.kind = kind
	d.move_name = name
	d.resource_name = res
	d.length = 300.0
	d.width = 90.0
	d.radius = 120.0
	return d


## 갈다합 도끼 휘두르기: 틀의 잔향만 빠지고 본 그림과 밝은 심은 그대로. 다른 기술은 같은 객체.
func test_echo_dropped_only_for_listed_move() -> void:
	var fx := _fx("jurchen_chieftain")
	var v := fx.frame.staged_for(BossElementFx.art(fx, _move(EnemyAttackData.Kind.CONE, "")), 3, fx)
	assert_int(v.stack.layers.size()).is_equal(2)
	var out := BossElementFx.drop_echo(fx, _move(EnemyAttackData.Kind.CONE, "도끼 휘두르기"), v)
	assert_int(out.stack.layers.size()).is_equal(1)
	assert_object(out.stack.layers[0]).is_same(v.stack.layers[0])
	assert_object(out.decal).is_same(v.decal)
	assert_int(v.stack.layers.size()).is_equal(2)
	assert_object(BossElementFx.drop_echo(fx, _move(EnemyAttackData.Kind.CONE, "다른 기술"), v)).is_same(v)


## 획을 뺀 기술: 이름이 없으면 resource_name으로 찾는다. 나머지 내려찍기 획은 그대로.
func test_no_stroke_lists() -> void:
	var ku := _fx("myeongnyang_kurushima").element_set()
	assert_bool(ku.no_stroke.has("화포 한 방")).is_true()
	assert_object(ku.slam).is_not_null()
	var oi := _fx("cc_frog").element_set()
	assert_bool(oi.no_stroke.has(BossElementFx.move_id(_move(0, "", "beat_leap")))).is_true()
	assert_bool(oi.no_stroke.has(BossElementFx.move_id(_move(0, "끈끈이 침", "x")))).is_false()


## 갈다합 갈고리 창: 길을 따라 찍던 자국이 없다. 다른 대장 당기기는 그대로.
func test_pull_marks_off_for_galdahap_only() -> void:
	var pull := _move(EnemyAttackData.Kind.PULL, "갈고리 창")
	assert_bool(BossElementFx.no_mark(_fx("jurchen_chieftain"), pull)).is_true()
	assert_bool(BossElementFx.no_mark(_fx("waegun_commander"), pull)).is_false()


## 대장 내려찍기: 부챗살 갈라짐 없음, 땅 눌림·먼지·흔들림은 그대로.
func test_boss_slam_has_no_spokes() -> void:
	var w := load("res://data/combat/slam_weight_boss.tres") as SlamWeightData
	var base := load("res://data/combat/slam_weight.tres") as SlamWeightData
	assert_int(w.cracks).is_equal(0)
	assert_int(base.cracks).is_greater(0)  # 정예·중장은 아직 그대로
	assert_float(w.press_time).is_equal(base.press_time)
	assert_object(w.dust).is_same(base.dust)
	assert_float(w.trauma).is_equal(base.trauma)
	assert_int((load("res://data/combat/slam_pole.tres") as SlamWeightData).cracks).is_equal(0)
