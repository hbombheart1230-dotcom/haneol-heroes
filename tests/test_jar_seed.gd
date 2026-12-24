extends GdUnitTestSuite
## 항아리 난수는 판마다 다르다 (12-24): 전장마다 고정된 씨앗이라 첫 항아리에서 탕약이 나오는지가 어느 판이나 같았다
## (봇 128판에서 항아리를 하나만 깬 14판 모두 0개). 고정한 시뮬·시험은 그대로 되풀이된다. 나올 확률·양은 안 바뀐다.

const RUNS := 400


func after_test() -> void:
	FightRng.seed_run(randi())


func test_first_jar_drops_about_as_often_as_the_data_says() -> void:
	var p: Player = auto_free(Player.new())
	var f: BreakableField = auto_free(BreakableField.new())
	f.player = p
	add_child(p)
	p.set_physics_process(false)
	add_child(f)
	f.set_physics_process(false)
	for id: String in ["hansan_1592", "manchuria_395", "gyeongbokgung_1433", "chochungdo"]:
		var d: BreakableData = load("res://data/breakables/%s.tres" % id)
		var n := 0
		for i in RUNS:
			FightRng.seed_run(i)
			f.setup(d, Rect2(-700, -1200, 1400, 2400), FightRng.fork(BreakableField.SEED_SALT))
			f.break_at(0)
			n += f.potions.size()
		assert_float(float(n) / RUNS).override_failure_message("%s: 첫 항아리 %d/%d" % [id, n, RUNS]).is_between(d.drop_chance - 0.1, d.drop_chance + 0.1)


func test_fork_repeats_and_does_not_move_the_fight_line() -> void:
	FightRng.seed_run(7)
	var a := FightRng.fork(1)
	assert_int(FightRng.fork(1)).is_equal(a)
	assert_int(FightRng.fork(2)).is_not_equal(a)
	var first := FightRng.f()
	FightRng.seed_run(7)
	assert_float(FightRng.f()).is_equal(first)
	FightRng.seed_run(8)
	assert_int(FightRng.fork(1)).is_not_equal(a)


## 게임이 쓰는 길 (StageApply.jars)과 진짜 전장 자료: 씨앗이 같으면 같은 자리·같은 탕약, 다르면 다르다. 전장의 고정 씨앗은 안 쓴다.
func test_stage_jars_follow_the_run() -> void:
	var f: BreakableField = auto_free(BreakableField.new())
	add_child(f)
	f.set_physics_process(false)
	var st: StageTheme = load("res://data/stages/hansan_1592.tres")
	var seen: Array = []
	for s: int in [11, 11, 18]:
		FightRng.seed_run(s)
		StageApply.jars(f, st, Rect2(-1000, -1400, 2000, 2800))
		var spots := str(f.jars)
		for k in 3:
			f.break_at(0)
		seen.append(spots + str(f.potions))
	assert_str(seen[0]).is_equal(seen[1])
	assert_str(seen[0]).is_not_equal(seen[2])
	assert_bool(FileAccess.get_file_as_string("res://scripts/game/stage_apply.gd").contains("jars(m.breakables, st, arena.rect)")).is_true()


## 일찍 지고 다시 하기: 싸움 난수를 한 번도 안 뽑은 채 장면을 새로 열어도 항아리는 달라진다. 한 판 안에서 무대를 두 번 입혀도 그대로다.
func test_restart_without_any_fight_roll_still_changes_the_jars() -> void:
	FightRng.seed_run(11)
	FightRng.new_run()
	var one := FightRng.fork(BreakableField.SEED_SALT)
	assert_int(FightRng.fork(BreakableField.SEED_SALT)).is_equal(one)
	FightRng.new_run()
	assert_int(FightRng.fork(BreakableField.SEED_SALT)).is_not_equal(one)
	FightRng.seed_run(11)  # 고정하면 처음부터 그대로
	FightRng.new_run()
	assert_int(FightRng.fork(BreakableField.SEED_SALT)).is_equal(one)


## 진짜 장면이 열릴 때마다 새 판으로 센다.
func test_main_scene_counts_a_new_run() -> void:
	FightRng.seed_run(11)
	var before := FightRng._run
	var main: Node = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child(main)
	await get_tree().process_frame
	assert_int(FightRng._run).is_equal(before + 1)
	main.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
