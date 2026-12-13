extends GdUnitTestSuite
## 적 다양화 4묶음 (명량·한산, 12-08): 해골 자객 표창 부채, 검은 자객 그림자 걸음, 명량 십자·한산 세 줄 대형,
## 그림자 중간 영웅 사본. 졸병 능력치는 그대로이고 다른 전장 자료(waegun_soldier 등)는 바뀌지 않는다.

const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")
const SKULL := preload("res://data/enemies/myeong_skull_ninja.tres")
const DARK := preload("res://data/enemies/myeong_dark_ninja.tres")
const SHADOW := preload("res://data/enemies/myeong_shadow.tres")
const HANSAN_LINE := preload("res://data/formations/hansan_gunner_line.tres")
const HANSAN_W1 := preload("res://data/formations/hansan_gunner_line_w1.tres")
const CROSS := preload("res://data/formations/myeong_gunner_cross.tres")
const CROSS_W1 := preload("res://data/formations/myeong_gunner_cross_w1.tres")
const MYEONG := "res://data/stages/myeongnyang_1597.tres"


func _same_stats(e: EnemyData) -> void:
	assert_int(e.max_hp).is_equal(SOLDIER.max_hp)
	assert_float(e.move_speed).is_equal(SOLDIER.move_speed)
	assert_int(e.xp).is_equal(SOLDIER.xp)


func test_soldier_template_is_untouched() -> void:
	assert_int(SOLDIER.attack.kind).is_equal(EnemyAttackData.Kind.THRUST)
	assert_bool(SOLDIER.attack.leap).is_false()
	assert_int(SOLDIER.attack.shot_count).is_equal(1)


func test_skull_ninja_throws_a_short_three_way_fan() -> void:
	_same_stats(SKULL)
	var a := SKULL.attack
	assert_int(a.kind).is_equal(EnemyAttackData.Kind.SHOOT)
	assert_int(a.shot_count).is_equal(3)
	assert_float(a.windup).is_equal_approx(0.6, 0.001)  # 공통 예고 바닥 min_windup 0.6 (18.8 고침)
	assert_int(a.damage).is_equal(SOLDIER.attack.damage)
	assert_float(a.projectile_range).is_less_equal(320.0)  # 사거리 짧음
	assert_bool(a.projectile_to_edge).is_false()
	assert_object(a.shot_look).is_not_null()
	assert_object(a.shot_look.texture()).is_not_null()  # 구운 붓 표창 그림


func test_dark_ninja_steps_behind_then_thrusts() -> void:
	_same_stats(DARK)
	var step := DARK.attack
	assert_bool(step.leap).is_true()
	assert_float(step.leap_behind_px).is_greater(0.0)
	assert_float(step.radius).is_equal(0.0)  # 옮김 자체는 치지 않는다 (예고 고리 없음)
	assert_int(step.damage).is_equal(0)
	assert_object(step.smoke_vfx).is_null()  # 연기 대신 검은 잔상 (EnemyLeap: leap_behind_px → AfterImage, Codex 12-09 '재주 모양 하나씩')
	var th := step.follow_up
	assert_object(th).is_not_null()
	assert_int(th.kind).is_equal(EnemyAttackData.Kind.THRUST)
	assert_int(th.damage).is_equal(SOLDIER.attack.damage)
	assert_float(th.windup).is_equal(SOLDIER.attack.windup)
	assert_bool(th.chain_restart).is_true()  # 찌른 뒤 다시 그림자 걸음부터


func test_back_spot_is_opposite_the_look() -> void:
	var at := ReadMoves.back_spot(Vector2(100, 100), Vector2.RIGHT, 95.0)
	assert_vector(at).is_equal_approx(Vector2(5, 100), Vector2(0.01, 0.01))


func test_line_rows_one_is_the_old_single_line() -> void:
	var d := FormationData.new()
	d.count = 5
	d.spacing = 70.0
	var o := FormationLayout.offsets(d, 5, Vector2.DOWN)
	for i in 5:
		assert_vector(o[i]).is_equal_approx(Vector2.DOWN.orthogonal() * (i - 2) * 70.0, Vector2(0.01, 0.01))


func test_line_rows_stack_away_from_the_hero() -> void:
	var o := FormationLayout.offsets(HANSAN_LINE, HANSAN_LINE.count, Vector2.DOWN)
	assert_int(o.size()).is_equal(HANSAN_LINE.count)
	assert_float(o[0].y).is_equal_approx(0.0, 0.01)  # 앞줄
	assert_float(o[HANSAN_LINE.count - 1].y).is_equal_approx(-2.0 * HANSAN_LINE.row_gap, 0.01)  # 셋째 줄은 영웅에게서 먼 쪽


func test_hansan_fires_three_rows_in_turn() -> void:
	for f: FormationData in [HANSAN_LINE, HANSAN_W1]:
		assert_int(f.rows).is_equal(3)
		assert_int(f.fire_groups).is_equal(3)
		assert_str(String(f.group_sfx)).is_not_empty()
		var per := ceili(float(f.count) / f.rows)
		for s in f.count:
			assert_int(FormationLayout.group_of(f, s)).is_equal(s / per)  # 줄 = 무리


func test_cross_second_half_stands_square_to_the_first() -> void:
	var o := FormationLayout.offsets(CROSS, CROSS.count, Vector2.DOWN)
	var na := (CROSS.count + 1) / 2
	var a := (o[na - 1] - o[0]).normalized()
	var b := (o[CROSS.count - 1] - o[na]).normalized()
	assert_float(absf(a.dot(b))).is_less(0.01)  # 두 줄이 직각
	assert_int(FormationLayout.group_of(CROSS, 0)).is_equal(0)
	assert_int(FormationLayout.group_of(CROSS, CROSS.count - 1)).is_equal(1)


func test_myeongnyang_uses_its_own_cross_not_hansan() -> void:
	var text := FileAccess.get_file_as_string(MYEONG)
	assert_bool(text.contains("myeong_gunner_cross.tres")).is_true()
	assert_bool(text.contains("hansan_gunner_line")).is_false()
	assert_int(CROSS_W1.fire_groups).is_equal(2)
	assert_int(CROSS_W1.when_left).is_equal(HANSAN_W1.when_left)


func test_volley_holds_back_later_groups() -> void:
	var d := FormationData.new()
	d.count = 6
	d.fire_groups = 3
	d.group_gap = 0.5
	var es: Array = []
	for i in 6:
		var e: Enemy = auto_free(Enemy.new())
		e.formation_slot = i
		es.append(e)
	var v := FormationVolley.new()
	var now := v.split(d, es)
	assert_int(now.size()).is_equal(2)
	assert_bool(v.pending()).is_true()
	assert_int(v.due(0.4).size()).is_equal(0)
	assert_int(v.due(0.11).size()).is_equal(2)  # 둘째 무리 0.5초
	assert_int(v.due(0.5).size()).is_equal(2)  # 셋째 무리 1.0초
	assert_bool(v.pending()).is_false()


func test_volley_one_group_is_all_at_once() -> void:
	var d := FormationData.new()
	d.count = 4
	var es: Array = []
	for i in 4:
		var e: Enemy = auto_free(Enemy.new())
		e.formation_slot = i
		es.append(e)
	var v := FormationVolley.new()
	assert_int(v.split(d, es).size()).is_equal(4)
	assert_bool(v.pending()).is_false()


func test_volley_front_group_gone_next_goes_now() -> void:
	var d := FormationData.new()
	d.count = 6
	d.fire_groups = 3
	d.group_gap = 0.5
	var es: Array = []
	for i in [2, 3, 4, 5]:  # 앞 무리(0·1)가 다 쓰러짐
		var e: Enemy = auto_free(Enemy.new())
		e.formation_slot = i
		es.append(e)
	var v := FormationVolley.new()
	assert_int(v.split(d, es).size()).is_equal(2)


func test_shadow_has_a_mirror_copy_and_same_hp() -> void:
	assert_object(SHADOW.mirror_copy).is_not_null()
	assert_int(SHADOW.max_hp).is_equal(1000)
	assert_float(SHADOW.mirror_copy.delay).is_equal_approx(0.5, 0.001)
	assert_float(SHADOW.mirror_copy.color.r).is_less(0.3)  # 먹빛 (빨강은 예고 전용)


func test_mirror_echo_hits_only_near_the_old_spot() -> void:
	assert_bool(ShadowMirror.hits(Vector2.ZERO, Vector2(60, 0), 70.0)).is_true()
	assert_bool(ShadowMirror.hits(Vector2.ZERO, Vector2(180, 0), 70.0)).is_false()


func test_volley_next_group_moves_up_when_front_is_blocked() -> void:
	var d := FormationData.new()
	d.count = 6
	d.fire_groups = 3
	d.group_gap = 0.5
	var es: Array = []
	for i in 6:
		var e: Enemy = auto_free(Enemy.new())
		e.formation_slot = i
		es.append(e)
	var v := FormationVolley.new()
	v.split(d, es)
	assert_int(v.next_group().size()).is_equal(2)  # 둘째 무리가 바로
	assert_int(v.due(0.49).size()).is_equal(0)
	assert_int(v.due(0.02).size()).is_equal(2)  # 셋째 무리는 그만큼 당겨 0.5초 뒤


func test_volley_key_differs_per_fire_group() -> void:
	var d := FormationData.new()
	d.count = 4
	d.fire_groups = 2
	var f := FormationBrain.new(d, null, Vector2.ZERO, Vector2.DOWN)
	var a: Enemy = auto_free(Enemy.new())
	var b: Enemy = auto_free(Enemy.new())
	var c: Enemy = auto_free(Enemy.new())
	for x in [[a, 0], [b, 1], [c, 3]]:
		(x[0] as Enemy).formation = f
		(x[0] as Enemy).formation_slot = x[1]
	assert_str(VolleyBeat.key_for(a)).is_equal(VolleyBeat.key_for(b))  # 같은 무리
	assert_str(VolleyBeat.key_for(a)).is_not_equal(VolleyBeat.key_for(c))  # 다른 줄은 따로 상한
