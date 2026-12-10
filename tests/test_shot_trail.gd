extends GdUnitTestSuite
## 적 탄 보이기 (ShotTrailData·ShotTrailLayer·CannonLob, 사용자 12-08 "대포알도 안 보인다"): 탄은 기술 효과 위 z,
## 전장 층 하나가 자취·그림자를 모아 그림, 포탄은 예고 끝 flight초 동안 쏜 자리 → 떨어질 자리 포물선으로 닿는다.

const HANSAN_CANNON := preload("res://data/stages/hazards/hansan_cannon.tres")
const MYEONG_CANNON := preload("res://data/enemies/draw/myeongnyang/cannon.tres")


func test_data_defaults() -> void:
	var d := ShotTrailData.default()
	assert_bool(d.enabled).is_true()
	assert_int(d.shot_z).is_greater(7)  # 기술 효과 층(5~7) 위
	assert_int(d.shot_z).is_less(Enemy.ai_data().telegraph_rim_z)  # 예고 테두리 밑
	for c: Color in [d.trail_color, d.halo_color, d.shadow_color]:
		assert_bool(c.r > c.g + 0.2).override_failure_message("빨강은 예고에만").is_false()


func test_arrow_rises_and_layer_attaches() -> void:
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.set_process(false)
	sp.set_physics_process(false)
	add_child(sp)
	var a := EnemyArrow.new()
	a.set_physics_process(false)
	sp.add_child(a)
	assert_int(a.z_index).is_equal(ShotTrailData.default().shot_z)
	assert_bool(a.z_as_relative).is_false()
	await get_tree().process_frame
	var l := sp.get_meta(ShotTrailLayer.META) as ShotTrailLayer
	assert_object(l).is_not_null()
	assert_bool(l.is_inside_tree()).is_true()
	assert_bool(l._any()).is_true()
	assert_int(l.z_index).is_equal(ShotTrailData.default().shot_z - 1)
	a.free()
	l._process(0.0)
	assert_bool(l._any()).is_false()


func test_late_hold_keeps_ball_landed() -> void:  # 지옥 속임수 한 박자: 닿은 공이 다시 뜨지 않음 (독립 검토)
	var e: Enemy = auto_free(preload("res://scenes/enemy.tscn").instantiate())
	add_child(e)
	e.set_physics_process(false)
	e.attack.state = EnemyAttack.State.WINDUP
	e.attack._timer = 0.3
	e.attack._holding = true
	assert_float(ShotTrailLayer.left(e.attack)).is_equal(0.0)
	e.attack._holding = false
	assert_float(ShotTrailLayer.left(e.attack)).is_equal_approx(0.3, 0.001)


func test_one_layer_per_field() -> void:
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.set_process(false)
	sp.set_physics_process(false)
	add_child(sp)
	for i in 3:
		var a := EnemyArrow.new()
		a.set_physics_process(false)
		sp.add_child(a)
	await get_tree().process_frame
	var n := 0
	for c in sp.get_children():
		if c is ShotTrailLayer:
			n += 1
	assert_int(n).is_equal(1)


func test_lob_path() -> void:
	var d := ShotLobData.new()
	d.flight = 0.8
	d.height = 200.0
	assert_float(CannonLob.progress(1.0, d)).is_equal(-1.0)  # 아직 안 날아옴
	assert_float(CannonLob.progress(0.8, d)).is_equal_approx(0.0, 0.001)
	assert_float(CannonLob.progress(0.0, d)).is_equal_approx(1.0, 0.001)
	var from := Vector2(0, 0)
	var to := Vector2(400, 0)
	assert_vector(CannonLob.at(from, to, 0.0, d)).is_equal(from)
	assert_vector(CannonLob.at(from, to, 1.0, d)).is_equal(to)  # 원이 터질 때 떨어질 자리에
	assert_float(CannonLob.at(from, to, 0.5, d).y).is_equal_approx(-200.0, 0.01)  # 가운데서 가장 높이


func test_cannons_have_lobs() -> void:
	assert_object(HANSAN_CANNON.lob).is_not_null()
	assert_int(HANSAN_CANNON.lob_count).is_greater(0)
	assert_object(MYEONG_CANNON.lob).is_not_null()
	assert_float(MYEONG_CANNON.lob.flight).is_less_equal(MYEONG_CANNON.windup)  # 예고 안에 날아옴
	assert_float(HANSAN_CANNON.lob.flight).is_less_equal(HANSAN_CANNON.warn_time)


func test_paint_adds_ink() -> void:
	var b := ShotInk.new()
	CannonLob.paint(b, Vector2.ZERO, Vector2(300, 0), 0.5, ShotLobData.new())
	assert_int(b._wash.indices.size()).is_greater(0)
	assert_int(b._tail.indices.size()).is_greater(0)
	assert_int(b._dot.indices.size()).is_greater(0)
	var c := ShotInk.new()
	CannonLob.paint(c, Vector2.ZERO, Vector2(300, 0), -1.0, ShotLobData.new())
	assert_int(c._dot.indices.size()).is_equal(0)
