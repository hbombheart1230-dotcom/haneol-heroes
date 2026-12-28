extends GdUnitTestSuite
## 표시 자리의 그림 (37, '예고대로 맞았는데 그 자리에 아무것도 없다'): 돌·꽂힌 칼·불화살·통나무·도토리·포도알이 표시에 제 그림을 갖는다.

const DRAW := "res://data/enemies/draw/"
const HITS := {
	"manchuria_mid/bow_lane": "rain_flare", "gwanggaeto_mid/fire_arrow_lane": "rain_flare", "sejong_saimdang_mid/ts_fire_lane": "rain_flare",
	"gwanggaeto_mid/one_stone": "stone_burst", "manchuria_mid/shaman_stone": "stone_burst", "sejong_saimdang_mid/fg_log": "log_crush",
}


func test_marks_have_their_own_picture() -> void:
	for f: String in HITS:
		var a := load(DRAW + f + ".tres") as EnemyAttackData
		assert_str(a.marks.hit.resource_path.get_file().get_basename()).override_failure_message(f).is_equal(HITS[f])
	assert_object((load(DRAW + "sejong_saimdang_mid/mk_acorn.tres") as EnemyAttackData).marks.fall).is_not_null()
	for a: EnemyAttackData in load(DRAW + "mukpo_pool.tres").skills:
		if a.draw_name == "포도알":
			assert_object(a.marks.hit).is_not_null()


func test_stuck_blades_burst_as_steel() -> void:
	for id in ["myeong_shadow", "ny_twin_blade"]:
		var seen := 0
		for a: EnemyAttackData in (load("res://data/enemies/%s.tres" % id) as EnemyData).patterns:
			while a:
				if a.marks and a.marks.place == BossMarkData.Place.STUCK:
					seen += 1
					assert_bool(a.marks.hit != null and a.marks.hit.chip_shard).override_failure_message(id).is_true()
				a = a.follow_up
		assert_int(seen).override_failure_message(id).is_greater(0)


func test_log_is_at_the_middle_when_it_strikes() -> void:
	var d := (load(DRAW + "sejong_saimdang_mid/fg_log.tres") as EnemyAttackData).marks.roll
	assert_float(d.at(0.0)).is_equal(0.0)
	assert_float(d.alpha(0.0)).is_equal(1.0)
	assert_float(d.alpha(-d.lead - 0.01)).is_equal(0.0)
	assert_float(d.alpha(d.after + d.fade + 0.01)).is_equal(0.0)
	assert_float(d.at(-d.lead)).is_less(-400.0)  # 화면 밖에서 굴러 온다


func test_log_rolls_down_the_screen() -> void:
	for a in 24:
		var v := LogRollFx.rolls(Vector2.from_angle(TAU * a / 24.0))
		assert_float(v.length()).is_equal_approx(1.0, 0.001)
		assert_float(v.y).is_greater_equal(-0.002)


## 끊긴 띠의 통나무는 같이 사라지고, 터진 띠의 통나무는 마저 구른다.
func test_log_follows_its_mark() -> void:
	var host := auto_free(Node2D.new()) as Node2D
	add_child(host)
	for struck_at: float in [-0.02, -0.3]:
		var m := BossMark.new()
		m.data = (load(DRAW + "sejong_saimdang_mid/fg_log.tres") as EnemyAttackData).marks
		m._fire_left = 1.0
		host.add_child(m)
		var f := LogRollFx.attach(m)
		assert_object(f).is_not_null()
		f.set_process(false)
		f._t = struck_at
		m.struck = true
		m.free()
		assert_bool(f.is_queued_for_deletion()).is_equal(struck_at < -LogRollFx.JUST)


func test_warmup_knows_the_log() -> void:
	assert_object(FxWarmup.flow_shader(load("res://data/combat/log_roll_look.tres"))).is_same(LogRollFx.SHADER)
