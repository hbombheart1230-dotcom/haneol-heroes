extends GdUnitTestSuite
## 항아리 난수는 판마다 다르다 (12-24): 전장마다 고정된 씨앗이라 첫 항아리에서 탕약이 나오는지가 어느 판이나 같았다
## (봇 128판에서 항아리를 하나만 깬 14판 모두 0개). 고정한 시뮬·시험은 그대로 되풀이된다. 나올 확률·양은 안 바뀐다.

const MAIN := "res://scenes/main.tscn"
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


## 진짜 게임의 무대 입히기: 씨앗이 같으면 같은 자리, 다르면 다른 자리.
func test_real_stage_jars_follow_the_run() -> void:
	var main: Node = load(MAIN).instantiate()
	get_tree().root.add_child(main)
	await get_tree().process_frame
	var spots: Array = []
	for s: int in [11, 11, 18]:
		FightRng.seed_run(s)
		StageApply.stage(main, main.run_config.stage)
		spots.append(str(main.breakables.jars))
	assert_str(spots[0]).is_equal(spots[1])
	assert_str(spots[0]).is_not_equal(spots[2])
	main.queue_free()
