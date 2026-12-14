extends GdUnitTestSuite
## 묶임 몫은 덮은 시간만 (BossCcCover, 메인 12-13): 겹친 느려짐·기절은 새로 덮은 시간만 게이지를 깎고,
## 막대 셈 동안 묶임 몫은 check_cc_k (피해 몫은 영웅 check_k). 공유 자원은 사본으로만.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const BOSS := preload("res://data/enemies/waegun_commander.tres")
const FRAME_FILE := preload("res://data/combat/boss_frame.tres")

var player: Player
var sp: EnemySpawner
var now := 100.0
var frame: BossFrameData


func before_test() -> void:
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	player.hero = load("res://data/heroes/shin_saimdang.tres") as HeroData
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)
	now = 100.0
	EnemyAttack.clock = func() -> float: return now
	frame = FRAME_FILE.duplicate() as BossFrameData
	_clear_knobs()  # 실행 환경에 남은 맞춤 손잡이가 시험을 흔들지 않게


const KNOBS := ["HH_CC_COVER", "HH_CHECK_CC_K", "HH_CHECK_K_YI_SUN_SIN", "HH_CHECK_K_GWANGGAETO", "HH_CHECK_K_SEJONG", "HH_CHECK_K_SHIN_SAIMDANG"]


func _clear_knobs() -> void:
	for k in KNOBS:
		OS.set_environment(k, "")
	BossFrame._knobs.clear()


func after_test() -> void:
	_clear_knobs()
	EnemyAttack.active_windups = 0
	EnemyAttack.clock = Callable()


func _boss() -> Enemy:
	var c := BOSS.duplicate() as EnemyData
	c.boss_feel = BOSS.boss_feel.duplicate() as BossFeelData
	c.boss_feel.frame = frame
	var b: Enemy = sp.spawn_at(c, Vector2.ZERO)
	b.set_physics_process(false)
	b.phase_invuln = 0.0
	b.target = player
	return b


func test_file_values() -> void:
	assert_bool(FRAME_FILE.cc_cover).is_true()
	assert_float(FRAME_FILE.check_cc_k).is_greater(0.0)


func test_overlap_counts_only_new_time() -> void:
	var b := _boss()
	assert_float(BossCcCover.fresh(b, BossCcCover.SLOW_UNTIL, 0.5)).is_equal_approx(0.5, 0.001)
	assert_float(BossCcCover.fresh(b, BossCcCover.SLOW_UNTIL, 0.5)).is_equal(0.0)  # 같은 때 다른 장판: 쌓이지 않음
	now += 0.2
	assert_float(BossCcCover.fresh(b, BossCcCover.SLOW_UNTIL, 0.5)).is_equal_approx(0.2, 0.001)  # 늘어난 꼬리만
	assert_float(BossCcCover.fresh(b, BossCcCover.STUN_UNTIL, 1.0)).is_equal_approx(1.0, 0.001)  # 기절은 따로
	now += 5.0
	assert_float(BossCcCover.fresh(b, BossCcCover.SLOW_UNTIL, 0.4)).is_equal_approx(0.4, 0.001)


func test_repeated_slows_do_not_stack_on_gauge() -> void:
	var b := _boss()
	BossBreak.on_slow(b, 0.5, 0.5)
	var once := BossBreak.ratio(b)
	for i in 10:
		BossBreak.on_slow(b, 0.5, 0.5)  # 같은 순간 열 번 (겹친 장판)
	assert_float(BossBreak.ratio(b)).is_equal(once)
	OS.set_environment("HH_CC_COVER", "0")  # 예전: 걸 때마다
	BossBreak.on_slow(b, 0.5, 0.5)
	assert_float(BossBreak.ratio(b)).is_less(once)


func test_bar_check_uses_cc_k_for_cc_and_hero_k_for_damage() -> void:
	var b := _boss()
	assert_float(BossFrame.check_k(b, frame, true)).is_equal(frame.check_cc_k)
	assert_float(BossFrame.check_k(b, frame)).is_equal(frame.check_k[&"shin_saimdang"])
	frame.check_simple_bar = false  # 흰 창: 예전처럼 묶임도 영웅 k
	assert_float(BossFrame.check_k(b, frame, true)).is_equal(frame.check_k[&"shin_saimdang"])


## 세 빠르기 틀(지금·빠름·아주 빠름)이 무력화 막대 설정을 같이 쓴다 (시험판 기본이 아주 빠름 — 빠지면 사용자는 옛 흰 창을 봄, 12-13).
func test_frame_variants_share_bar_settings() -> void:
	var base := load("res://data/combat/boss_frame.tres") as BossFrameData
	for p in ["res://data/combat/boss_frame_fast.tres", "res://data/combat/boss_frame_vfast.tres"]:
		var f := load(p) as BossFrameData
		assert_bool(f.check_simple_bar).override_failure_message(p).is_equal(base.check_simple_bar)
		assert_float(f.check_bar_k_mult).override_failure_message(p).is_equal(base.check_bar_k_mult)
		assert_float(f.check_cc_k).override_failure_message(p).is_equal(base.check_cc_k)
		assert_bool(f.cc_cover).override_failure_message(p).is_equal(base.cc_cover)
		assert_dict(f.check_k).override_failure_message(p).is_equal(base.check_k)


## 셈이 시작되면 셈 밖 덮개를 비운다: 셈 전에 건 긴 느려짐이 셈 안의 새 묶임 몫을 지우지 않는다 (검토 12-13).
func test_check_start_clears_cover() -> void:
	var b := _boss()
	assert_float(BossCcCover.fresh(b, BossCcCover.SLOW_UNTIL, 5.0)).is_equal(5.0)
	BossBreakCheck.start(b)
	assert_float(BossCcCover.fresh(b, BossCcCover.SLOW_UNTIL, 2.0)).is_equal(2.0)
