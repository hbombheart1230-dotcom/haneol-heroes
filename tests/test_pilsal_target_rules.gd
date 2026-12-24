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
	d.break_seconds = 0.0  # 소다는 이제 치는 시간 + 곁에서만 (12-22): 여기서는 타 수 규칙만 본다
	d.near_px = 0.0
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
	assert_str(f.pilsal_answer.hint).is_equal("화약통 곁에 가서 쳐라")


## (12-23부터 안 쓰는 답 — 자료만 남김) 12-22 이만주 나팔 끊기: 셈 끔 + 반드시 맞음, 영웅마다 타 수가 자료에, 붙어 치는 시간이 비슷하고 집 영웅(세종)이 걸어서 약 0.9초 남음.
func test_limanju_horns_frame() -> void:
	var d := load("res://data/combat/pilsal_answer/limanju_horns.tres") as PilsalAnswerData
	assert_object(d.target).is_not_null()
	assert_float(d.target.move_speed).is_equal(0.0)
	assert_object(d.finish_art).is_not_null()
	for h: String in ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]:
		assert_int(PilsalTargetRules.hits_for(d, 0, StringName(h))).override_failure_message(h).is_between(2, 6)
	var view := Rect2(-215, -270, 430, 590)  # far_spread 안쪽 여백 뺀 화면
	for boss_at: Vector2 in [Vector2(0, -130), Vector2(110, 0), Vector2(-90, 100)]:  # 영웅이 대장에 붙어 치는 자리
		var pts := PilsalFarSpot.spread(boss_at * 0.5, Vector2.ZERO, boss_at, d, view)
		assert_int(pts.size()).override_failure_message(str(boss_at)).is_equal(2)
		for p in pts:
			assert_float(p.length()).is_greater(d.near_px)  # 대장 곁에서는 나팔수가 안 맞음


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


## 화약통 둘레 불 (어려움부터): 내닫는 중·무적 중엔 안 다친다, 그 밖엔 fire_tick초마다 (12-24, 다른 바닥 불과 같게).
func test_keg_fire_spares_a_dashing_or_invulnerable_hero() -> void:
	var now := [100.0]
	EnemyAttack.clock = func() -> float: return now[0]
	var d := load("res://data/combat/pilsal_answer/soda_keg.tres") as PilsalAnswerData
	var p := Player.new()
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = load("res://data/heroes/sejong.tres") as HeroData
	auto_free(p)
	add_child(p)
	p.set_physics_process(false)
	var boss: Enemy = auto_free(load("res://scenes/enemy.tscn").instantiate())
	boss.target = p
	var w: Enemy = auto_free(load("res://scenes/enemy.tscn").instantiate())
	w.data = d.target
	add_child(boss)
	add_child(w)
	w.set_meta(PilsalTargetRules.FIRE, 90.0)
	var full := p.health.current
	p.request_dash(Vector2.RIGHT)
	assert_bool(p.is_dashing()).is_true()
	PilsalTargetRules.tick(boss, d, [w])
	assert_int(p.health.current).is_equal(full)  # 내닫는 중
	p._dash_time_left = 0.0
	p.grant_invulnerability(1.0)
	PilsalTargetRules.tick(boss, d, [w])
	assert_int(p.health.current).is_equal(full)  # 무적 중
	p._skill_invuln = 0.0
	PilsalTargetRules.tick(boss, d, [w])
	assert_int(p.health.current).is_equal(full - d.fire_damage)
	PilsalTargetRules.tick(boss, d, [w])
	assert_int(p.health.current).is_equal(full - d.fire_damage)  # 다음 박자 전
	now[0] += d.fire_tick + 0.01
	PilsalTargetRules.tick(boss, d, [w])
	assert_int(p.health.current).is_equal(full - d.fire_damage * 2)
	EnemyAttack.clock = Callable()
