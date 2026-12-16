extends GdUnitTestSuite
## 무력화 몸 무너짐 (안 A, 사용자 12-15 12대장 승인): 12대장 모두 제 쓰러짐 동작으로 "groggy"를 갖고,
## 그로기는 주저앉아 버티다 일어나고, 휘청은 얕게 꺾였다 선다. 휘청 글은 금빛이 아니고 '기세를 꺾었다!'보다 작고 짧다.

const BOSSES := [
	"res://data/enemies/waegun_commander.tres", "res://data/enemies/myeongnyang_kurushima.tres",
	"res://data/enemies/noryang_shimazu.tres", "res://data/enemies/boss_general.tres",
	"res://data/enemies/yodong_murongxi.tres", "res://data/enemies/silla_relief_chief.tres",
	"res://data/enemies/jurchen_chieftain.tres", "res://data/enemies/tsushima_pirate_chief.tres",
	"res://data/enemies/four_garrisons_chief.tres", "res://data/enemies/cc_frog.tres",
	"res://data/enemies/chochungdo2_mantis.tres", "res://data/enemies/mukpodo_squirrel.tres",
]


## 12대장: groggy = 제 죽음 동작 파일, 0 ≤ from < hold < 동작 길이 (새 그림 없음).
func test_every_boss_has_groggy_from_own_death_clip() -> void:
	for path: String in BOSSES:
		var l := EnemySprite3D.live_data(load(path) as EnemyData)
		assert_object(l).override_failure_message(path).is_not_null()
		var g := l.clip(BreakSlump.KEY)
		var death := l.clip("death")
		assert_bool(g.is_empty()).override_failure_message(path).is_false()
		assert_str(String(g["file"])).override_failure_message(path).is_equal(String(death["file"]))
		var a: Animation = load(String(g["file"]))
		var from := float(g.get("from", 0.0))
		var hold := float(g.get("hold", 0.0))
		assert_bool(from >= 0.0 and from < hold and hold < a.length).override_failure_message("%s %.2f %.2f %.2f" % [path, from, hold, a.length]).is_true()
		assert_bool(bool(g.get("loop", true))).override_failure_message(path).is_false()


## 그로기: 시작은 선 자세, 쓰러진 뒤엔 hold 둘레(숨), 끝엔 다시 선 자세.
func test_groggy_pose_falls_holds_and_rises() -> void:
	var d: BreakSlumpData = BreakSlump.DATA
	assert_float(BreakSlump.pose_at(0.0, 3.2, 1.0, 1.7, true)).is_equal_approx(1.0, 0.001)
	var mid := BreakSlump.pose_at(1.5, 3.2, 1.0, 1.7, true)
	assert_bool(mid <= 1.7 + 0.001 and mid >= 1.7 - d.breathe - 0.001).override_failure_message(str(mid)).is_true()
	assert_float(BreakSlump.pose_at(3.2, 3.2, 1.0, 1.7, true)).is_equal_approx(1.0, 0.001)


## 휘청: 가장 깊어도 plain_depth까지 (그로기보다 얕게).
func test_plain_pose_is_shallow() -> void:
	var d: BreakSlumpData = BreakSlump.DATA
	var deepest := 1.0
	for i in 21:
		deepest = maxf(deepest, BreakSlump.pose_at(i * 0.05, 1.0, 1.0, 1.7, false))
	var depth := ReelLook.depth(d.plain_depth)  # 휘청 새 모습이면 그 깊이 (12-16 메인 요청 시안, 스위치 '휘청 모습')
	assert_float(deepest).is_less_equal(1.0 + 0.7 * depth + 0.001)
	assert_float(deepest).is_greater(1.05)
	assert_float(depth).is_less(1.0)


## 휘청 글: 있고, 금빛 '기세를 꺾었다!'(DONE_PX, 1.4초)보다 작고 짧다.
func test_stagger_word_smaller_than_gold() -> void:
	var d: BreakSlumpData = BreakSlump.DATA
	assert_str(d.plain_word).is_not_empty()
	assert_int(d.plain_word_px).is_less(BigBeatCueView.DONE_PX)
	assert_float(d.plain_word_time).is_less(1.4)


## 등장 붉은 깜박임은 대장이 무력화되면 break_fade 안에 빠지고 시계가 멈춘다 (12-16: 0.05~0.3초 붉은 물듦 = 등장 깜박임이 겹친 것).
func test_entrance_red_pulse_stops_during_break() -> void:
	var player: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.enemy_scene = preload("res://scenes/enemy.tscn")
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)
	var b: Enemy = sp.spawn_at(UnframedBoss.of(load(BOSSES[0])), Vector2.ZERO)
	b.set_physics_process(false)
	var banner: BossBanner = auto_free(BossBanner.new())
	add_child(banner)
	banner.boss = b
	banner._pulse_t = 0.5 / banner.pulses * banner.pulse_time  # 깜박임 꼭대기
	banner.step(0.0)
	assert_float(banner.mood).is_greater(0.9)
	b.set_meta(BossBreak.UNTIL, EnemyAttack.now_sec() + 3.0)
	var clock := banner._pulse_t
	banner.step(banner.break_fade + 0.01)
	assert_float(banner.mood).is_equal(0.0)
	assert_float(banner._pulse_t).is_equal(clock)
