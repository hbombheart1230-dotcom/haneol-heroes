extends GdUnitTestSuite
## 필살 답 물체 규칙 (12-17 소다 화약통): 난이도별 타 수, 번지는 불 반지름, 소다 데이터·스위치.


func test_hits_by_level() -> void:
	var d := load("res://data/combat/pilsal_answer/soda_keg.tres") as PilsalAnswerData
	assert_int(PilsalTargetRules.hits_for(d, 0)).is_equal(1)
	assert_int(PilsalTargetRules.hits_for(d, 1)).is_equal(1)
	assert_int(PilsalTargetRules.hits_for(d, 2)).is_equal(2)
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


## 12-22 이만주 나팔 끊기: 셈 끔 + 반드시 맞음, 영웅마다 타 수가 자료에, 붙어 치는 시간이 비슷하고 집 영웅(세종)이 걸어서 약 0.9초 남음.
func test_limanju_horns_frame() -> void:
	var f := (load("res://data/enemies/four_garrisons_chief.tres") as EnemyData).boss_feel.frame
	assert_float(f.check_time).is_equal(0.0)
	assert_bool(f.pilsal_must_hit).is_true()
	var d := f.pilsal_answer
	assert_object(d.target).is_not_null()
	assert_float(d.target.move_speed).is_equal(0.0)
	assert_object(d.finish_art).is_not_null()
	for h: String in ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]:
		assert_int(PilsalTargetRules.hits_for(d, 0, StringName(h))).override_failure_message(h).is_between(2, 6)
	var view := Rect2(-215, -270, 430, 590)  # far_spread 안쪽 여백 뺀 화면
	for boss_at: Vector2 in [Vector2(0, -130), Vector2(110, 0), Vector2(-90, 100)]:  # 영웅이 대장에 붙어 치는 자리
		var pts := PilsalStampAnswer.choose(boss_at * 0.5, Vector2.ZERO, boss_at, d, view)
		assert_int(pts.size()).override_failure_message(str(boss_at)).is_equal(2)
		for p in pts:
			assert_float(p.length()).is_greater(d.near_px)  # 대장 곁에서는 나팔수가 안 맞음


func test_far_hits_do_not_count() -> void:
	assert_bool(PilsalTargetRules.close_enough(INF, 0.0)).is_true()  # 규칙 없음 (소다 화약통)
	assert_bool(PilsalTargetRules.close_enough(100.0, 135.0)).is_true()
	assert_bool(PilsalTargetRules.close_enough(300.0, 135.0)).is_false()
	assert_bool(PilsalTargetRules.close_enough(INF, 135.0)).is_false()  # 영웅 없음


## 타 수를 다 채우면 꼭 한 번만 쓰러진다 (신호 안에서 kill()을 불러 두 번 쓰러지던 것, 12-22).
func test_counted_target_dies_once() -> void:
	var w := (load("res://scenes/enemy.tscn") as PackedScene).instantiate() as Enemy
	w.data = load("res://data/enemies/pilsal_horn_caller.tres")
	add_child(auto_free(w))
	w.set_physics_process(false)
	var d := PilsalAnswerData.new()
	d.hits_by_level = PackedInt32Array([3])
	PilsalTargetRules.attach(w, d, 0)
	var deaths := [0]
	w.health.died.connect(func(_n: Node) -> void: deaths[0] += 1)
	for i in 2:
		w.health.damage(12)
	assert_int(deaths[0]).is_equal(0)
	w.health.damage(12)
	assert_int(deaths[0]).is_equal(1)
	assert_bool(w.health.is_dead()).is_true()


## 실제 맞음 신호로: 멀리서 친 것은 안 세고, 곁에서 친 것만 세며, 숨을 돌리면 처음부터.
func test_near_hits_count_and_breath_resets() -> void:
	var now := [10.0]
	EnemyAttack.clock = func() -> float: return now[0]
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	add_child(p)
	p.set_physics_process(false)
	var w := (load("res://scenes/enemy.tscn") as PackedScene).instantiate() as Enemy
	w.data = load("res://data/enemies/pilsal_horn_caller.tres")
	add_child(auto_free(w))
	w.set_physics_process(false)
	w.target = p
	var d := PilsalAnswerData.new()
	d.hits_by_level = PackedInt32Array([3])
	d.near_px = 135.0
	PilsalTargetRules.attach(w, d, 0)
	p.global_position = w.global_position + Vector2(300, 0)
	w.health.damage(12)
	assert_int(int(w.get_meta(PilsalTargetRules.HITS))).is_equal(3)  # 멀리서: 안 셈
	p.global_position = w.global_position + Vector2(90, 0)
	w.health.damage(12)
	now[0] += 0.5
	w.health.damage(12)
	assert_int(int(w.get_meta(PilsalTargetRules.HITS))).is_equal(1)
	now[0] += d.breath + 0.2
	w.health.damage(12)
	var after := int(w.get_meta(PilsalTargetRules.HITS))
	EnemyAttack.clock = Callable()
	assert_int(after).is_equal(2)  # 두고 갔다 옴: 3에서 다시
	assert_bool(w.health.is_dead()).is_false()
