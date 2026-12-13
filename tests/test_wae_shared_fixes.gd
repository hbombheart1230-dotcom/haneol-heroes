extends GdUnitTestSuite
## 왜 묶음 공용 고침 (12-13, 메인 승인): 1. 보스 틀이 붙은 고정 거대형은 셈·그로기 동안 뱃전을 연다 (닫힌 배율이 틀 갑옷에 겹치지 않게).
## 2. 묶기(root)도 밀고 당기기처럼 공정함 문 쉼을 켠다 (묶인 동안 + 쉼, 못 읽는 짧은 예고 없음).

const Rig := preload("res://tests/boss_check_windows_rig.gd")
const KURU := "res://data/enemies/myeongnyang_kurushima.tres"
const FRAME := preload("res://data/combat/boss_frame.tres")

var rig: Rig


func before_test() -> void:
	rig = Rig.new()
	rig.setup(self)


func after_test() -> void:
	Rig.teardown()


func _kuru(framed: bool) -> Enemy:
	var d := ResourceLoader.load(KURU, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData
	if framed:
		d.boss_feel.frame = FRAME
	var b := rig.boss(d)
	if FixedGiant.of(b) == null:  # 시험 소환은 BossStaging을 안 거침 (test_fixed_giant와 같게 직접 붙임)
		FixedGiant.attach(b, rig.sp, d.boss_feel.fixed_giant)
	return b


func test_framed_giant_opens_deck_while_broken() -> void:
	var b := _kuru(true)
	var g := FixedGiant.of(b)
	assert_object(g).is_not_null()
	assert_float(FixedGiant.mult(b)).is_less(1.0)  # 닫힘
	BossBreak.open(b)
	if not BossBreak.broken(b):
		b.attack.cancel()
		BossBreak.open(b)
	assert_bool(BossBreak.broken(b)).is_true()
	var opens := int(b.get_meta(FixedGiant.OPENS, 0))
	g.tick(1.0 / 60.0)
	assert_float(FixedGiant.mult(b)).is_equal(1.0)
	g.tick(1.0 / 60.0)
	assert_float(FixedGiant.mult(b)).is_equal(1.0)  # 무력화 내내
	assert_int(int(b.get_meta(FixedGiant.OPENS, 0))).is_equal(opens)  # 화포로 연 횟수 기록엔 안 섞임


func test_unframed_giant_keeps_deck_rule() -> void:
	var b := _kuru(false)
	var g := FixedGiant.of(b)
	g.tick(1.0 / 60.0)
	assert_float(FixedGiant.mult(b)).is_less(1.0)  # 틀 없으면 그대로 (화포 뒤에만 열림)


func test_root_starts_fair_grace() -> void:
	var b := rig.boss()  # 와키 (틀, control_grace 0.6)
	var snare := EnemyAttackData.new()
	snare.kind = EnemyAttackData.Kind.THRUST
	snare.root_time = 0.8
	EnemyActions.control(b, snare, rig.player)
	var quick := EnemyAttackData.new()
	quick.windup = 0.3
	b.attack.data = quick
	assert_bool(BossFairGate.unread_held(b)).is_true()  # 묶인 동안 짧은 예고 없음
	rig.now += snare.root_time + BossFrame.of(b).control_grace + 0.05
	assert_bool(BossFairGate.unread_held(b)).is_false()


func test_refused_root_starts_no_grace() -> void:
	var b := rig.boss()
	var snare := EnemyAttackData.new()
	snare.kind = EnemyAttackData.Kind.THRUST
	snare.root_time = 0.8
	EnemyActions.control(b, snare, rig.player)
	b.remove_meta(BossFairGate.GRACE)
	assert_bool(rig.player.cc_guard.root(b, snare.root_time, 1.0)).is_false()  # 정말 버팀 중: 묶기가 안 걸림
	EnemyActions.control(b, snare, rig.player)  # 버팀(CcGuard) 중: 두 번째 묶기는 안 걸림
	assert_bool(b.has_meta(BossFairGate.GRACE)).is_false()
