extends GdUnitTestSuite
## 와키 사슬 끝 베기의 스치는 사슬 (ChainLashFx, 29): 뻗었다 거두고 스스로 치운다. 쇠사슬 끌기(디버프)에는 안 붙는다.


func test_reach_goes_out_and_back() -> void:
	assert_float(ChainLashFx.reach(0.0)).is_equal(0.0)
	assert_float(ChainLashFx.reach(ChainLashFx.OUT)).is_equal_approx(1.0, 0.001)
	assert_float(ChainLashFx.reach(ChainLashFx.OUT + ChainLashFx.STAY)).is_equal_approx(1.0, 0.001)
	assert_float(ChainLashFx.reach(ChainLashFx.OUT + ChainLashFx.STAY + ChainLashFx.BACK)).is_equal_approx(0.0, 0.001)
	assert_float(ChainLashFx.OUT + ChainLashFx.STAY + ChainLashFx.BACK).is_equal_approx(0.2, 0.001)


func test_only_the_chain_cut_lashes_and_it_cleans_up() -> void:
	var world: Node2D = auto_free(Node2D.new())
	add_child(world)
	var hero := Node2D.new()
	world.add_child(hero)
	hero.position = Vector2(0, 200)
	var e: Enemy = preload("res://scenes/enemy.tscn").instantiate()
	e.data = load("res://data/enemies/waegun_commander.tres")
	e.target = hero
	world.add_child(e)
	e.set_physics_process(false)
	var hook: EnemyAttackData = null
	for p: EnemyAttackData in e.data.patterns:
		if p.move_name == "쇠사슬 끌기":
			hook = p
	assert_object(hook).is_not_null()
	e.attack.aim_dir = Vector2.DOWN
	e.attack.target_point = hero.position
	assert_object(ChainLashFx.strike(e, hook)).is_null()
	e.attack.target_point = Vector2(0, 120)  # 코앞: 사슬 없이
	assert_object(ChainLashFx.strike(e, hook.follow_up)).is_null()
	e.attack.target_point = hero.position
	var v := ChainLashFx.strike(e, hook.follow_up)
	assert_object(v).is_not_null()
	v.set_process(false)
	v._process(ChainLashFx.OUT)
	assert_int(v._links.centres().size()).is_greater(2)
	assert_bool(v.is_queued_for_deletion()).is_false()
	v._process(0.2)
	assert_bool(v.is_queued_for_deletion()).is_true()


## 걸린 채 끌려가는 영웅에게 원이 빗나가지 않는다 (29: 원이 처음 자리에 남아 지옥에서 거저 피해지던 것). 풀 길은 내닫기.
func test_the_circle_keeps_up_with_the_drag_on_every_difficulty() -> void:
	var src: EnemyData = load("res://data/enemies/waegun_commander.tres")
	var hook: EnemyAttackData = null
	for p: EnemyAttackData in src.patterns:
		if p.move_name == "쇠사슬 끌기":
			hook = p
	for mode in 3:
		var h := BossDebuff.fit_attack(hook, mode)
		var cut := h.follow_up
		assert_int(int(cut.kind)).is_equal(int(EnemyAttackData.Kind.SLAM))
		var speed := BossDebuffData.at(h.debuff.pull_px, mode) / BossDebuffData.at(h.debuff.seconds, mode)
		assert_object(cut.track).is_not_null()
		assert_float(cut.track.slide_speed).is_greater(speed)
		assert_float(cut.track.lock * speed).override_failure_message("난이도 %d" % mode).is_less(cut.radius)
		# 억울하게 맞지 않게: 치는 순간까지 사슬이 걸려 있으면 내닫기 한 번이 예고째 끊고 (BossDebuff.broke_free), 먼저 풀리면 0.4초는 보고 비킨다
		if h.follow_gap + cut.windup > BossDebuffData.at(h.debuff.seconds, mode) + 0.001:
			assert_float(cut.track.lock).override_failure_message("난이도 %d: 풀린 뒤 볼 틈" % mode).is_greater_equal(0.4)


## 읽기 고리를 피하려고 옮겨 적은 두 값이 본래 것과 같다.
func test_copied_values_match_their_source() -> void:
	assert_str(String(ChainLashFx.DEBUFF)).is_equal(String(BossDebuff.META))
	assert_float(ChainLashFx.HAND).is_equal_approx(BossChainView.LIFT * 0.75, 0.01)


## 쇠사슬에 걸린 채 겹쳐 오는 원은 지옥에서도 바닥에 보인다 (안 보이는 원에 맞던 것, 12-25 화면으로 찾음).
func test_the_overlapping_circle_is_shown_on_every_difficulty() -> void:
	for p: EnemyAttackData in (load("res://data/enemies/waegun_commander.tres") as EnemyData).patterns:
		if p.move_name != "쇠사슬 끌기":
			continue
		for mode in 3:
			var h := BossDebuff.fit_attack(p, mode)
			var a := EnemyAttack.new(h.follow_up, 0.0)
			a.last_struck = h
			assert_bool(BossDebuff.keeps_tell(a)).override_failure_message("난이도 %d" % mode).is_true()
