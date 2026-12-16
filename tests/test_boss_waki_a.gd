extends GdUnitTestSuite
## 와키자카 A (메인 12-13): 무력화 막대 — 흰 창 없이 셈 내내 × check_k × check_bar_k_mult로 깎고, 0이면 필살 취소 + 그로기.
## 깃발 A — 군기 세운 수·알림, 꺾으면 게이지 break_cut 깎기, 꺼지면(HH_FLAG_A=0) 깎기 없음. 공유 자원은 사본으로만.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const BOSS := preload("res://data/enemies/waegun_commander.tres")
const FLAG := preload("res://data/enemies/waegun_flag.tres")
const FRAME_FILE := preload("res://data/combat/boss_frame.tres")
const FLAG_FILE := preload("res://data/combat/boss_flag.tres")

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
	player.global_position = Vector2(0, 150)
	player.hero = load("res://data/heroes/gwanggaeto.tres") as HeroData
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)
	now = 100.0
	EnemyAttack.clock = func() -> float: return now
	frame = FRAME_FILE.duplicate() as BossFrameData
	frame.flag = FLAG_FILE.duplicate() as BossFlagData


func after_test() -> void:
	OS.set_environment("HH_WAKI_SIMPLE", "")
	OS.set_environment("HH_FLAG_A", "")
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


func test_file_defaults_are_new_way() -> void:
	assert_bool(FRAME_FILE.check_simple_bar).is_true()
	assert_int(FRAME_FILE.check_window_count).is_greater(0)  # 흰 창 값은 남겨 둠 (스위치로 되돌림)
	assert_float(FLAG_FILE.break_cut).is_equal(0.35)
	assert_str(FLAG_FILE.prompt_text).is_equal("깃발을 꺾어라")
	for p in ["boss_frame", "boss_frame_fast", "boss_frame_vfast"]:
		assert_object((load("res://data/combat/%s.tres" % p) as BossFrameData).flag).override_failure_message(p).is_same(FLAG_FILE)


func test_simple_bar_turns_windows_off_and_uses_bar_k() -> void:
	assert_bool(BossCheckWindows.on(frame)).is_false()
	assert_float(BossCheckWindows.k_mult(frame)).is_equal(frame.check_bar_k_mult)
	OS.set_environment("HH_WAKI_SIMPLE", "0")  # 시뮬 비교: 흰 창 (디버그만)
	assert_bool(BossCheckWindows.on(frame)).is_true()
	assert_float(BossCheckWindows.k_mult(frame)).is_equal(frame.check_window_k_mult)
	frame.check_simple_bar = false
	OS.set_environment("HH_WAKI_SIMPLE", "")
	assert_bool(BossCheckWindows.on(frame)).is_true()


func test_check_hits_drain_whole_time_then_groggy() -> void:
	var b := _boss()
	var bb := BossBigBeat.attach(b, b.data.boss_feel.big_beat)
	b.health.current = int(b.health.max * 0.69)
	bb.tick(0.05)
	assert_bool(BossBreakCheck.checking(b)).is_true()
	now += 0.1  # 창 없이 셈 바로부터 깎인다
	var r0 := BossBreak.ratio(b)
	b.health.damage(20)
	assert_float(BossBreak.ratio(b)).is_less(r0)
	var n := 0
	while not BossBreak.broken(b) and n < 400:
		b.health.damage(20)
		n += 1
	assert_bool(BossBreak.broken(b)).is_true()
	assert_bool(b.has_meta(BossFrame.GROGGY)).is_true()
	assert_int(int(b.get_meta(BossBreakCheck.OK, 0))).is_equal(1)


func test_flag_plant_counts_and_break_cuts_gauge() -> void:
	var b := _boss()
	var w: Enemy = sp.spawn_at(FLAG, Vector2(100, 0))
	w.set_physics_process(false)
	BossFlag.on_plant(b, w)
	assert_int(int(b.get_meta(BossFlag.PLANTED, 0))).is_equal(1)
	var r0 := BossBreak.ratio(b)
	w.health.damage(w.health.max * 10)
	assert_int(int(b.get_meta(BossFlag.BROKEN, 0))).is_equal(1)
	assert_float(r0 - BossBreak.ratio(b)).is_equal_approx(frame.flag.break_cut, 0.01)


func test_flag_a_off_counts_but_does_not_cut() -> void:
	OS.set_environment("HH_FLAG_A", "0")
	var b := _boss()
	var w: Enemy = sp.spawn_at(FLAG, Vector2(100, 0))
	w.set_physics_process(false)
	BossFlag.on_plant(b, w)
	var r0 := BossBreak.ratio(b)
	w.health.damage(w.health.max * 10)
	assert_int(int(b.get_meta(BossFlag.BROKEN, 0))).is_equal(1)
	assert_float(BossBreak.ratio(b)).is_equal(r0)


func test_flag_expiry_or_cleanup_does_not_cut() -> void:
	var b := _boss()
	var w: Enemy = sp.spawn_at(FLAG, Vector2(100, 0))
	w.set_physics_process(false)
	BossFlag.on_plant(b, w)
	var r0 := BossBreak.ratio(b)
	var l := Lifetime.attach(sp, w, 0.05)  # 수명이 다함: 조용히 지움
	l._physics_process(0.1)
	await get_tree().process_frame
	assert_bool(is_instance_valid(w)).is_false()
	assert_int(int(b.get_meta(BossFlag.BROKEN, 0))).is_equal(0)
	assert_float(BossBreak.ratio(b)).is_equal(r0)
	var w2: Enemy = sp.spawn_at(FLAG, Vector2(-100, 0))  # 중간 우두머리 처치 연출의 부하 정리
	w2.set_physics_process(false)
	BossFlag.on_plant(b, w2)
	w2.set_meta(BossFlag.NO_CREDIT, true)
	w2.health.kill()
	assert_int(int(b.get_meta(BossFlag.BROKEN, 0))).is_equal(0)
	assert_float(BossBreak.ratio(b)).is_equal(r0)


func test_blocked_hit_mark_per_boss_with_gap() -> void:
	frame.flag.block_read = false  # 스위치 '지금': 몸 위 회색 획 (새로는 BossArmorFx 줄·깃발). 틀의 깃발은 사본
	var b := _boss()
	var b2 := _boss()
	BossFlag.on_blocked_hit(b)
	var t0: float = b.get_meta(BossFlag.BLOCK_AT, -1.0)
	assert_float(t0).is_greater_equal(0.0)
	BossFlag.on_blocked_hit(b)  # 틈 안: 다시 안 튐
	assert_float(float(b.get_meta(BossFlag.BLOCK_AT))).is_equal(t0)
	BossFlag.on_blocked_hit(b2)  # 다른 우두머리는 따로
	assert_bool(b2.has_meta(BossFlag.BLOCK_AT)).is_true()
	b.set_meta(BossFlag.BLOCK_AT, t0 - BossArmorFx.GAP - 0.01)  # 틈 지남
	BossFlag.on_blocked_hit(b)
	assert_float(float(b.get_meta(BossFlag.BLOCK_AT))).is_greater(t0 - BossArmorFx.GAP)


## 12-16 '회색 X' 막힘 읽기 (스위치 새로, 기본): 몸 위 회색 획 없음, 막힘 데이터가 켜져 있다.
func test_block_read_default_skips_body_strokes() -> void:
	var fd := load(BossArmorFx.FLAG_PATH) as BossFlagData
	assert_bool(fd.block_read).is_true()
	assert_object(BossArmorFx.read_data()).is_same(fd)
	assert_bool(frame.flag.block_read).is_true()  # 틀 사본도 파일 값
	var b := _boss()
	BossFlag.on_blocked_hit(b)
	assert_bool(b.has_meta(BossFlag.BLOCK_AT)).is_false()


## 그로기 뒤 쉼 동안엔 필살(셈)을 걸지 않는다 — 셈이 안 깎이는 때라 걸면 못 깨는 셈이 된다 (메인 12-14). 한 번 친 뒤 건다.
func test_after_groggy_pilsal_waits_until_boss_strikes() -> void:
	var b := _boss()
	var bb := BossBigBeat.attach(b, b.data.boss_feel.big_beat)
	b.attack._since_strike = 1000.0  # 오래 치지 않음 (아래에서 한 번 친다)
	b.set_meta(BossFrame.GROGGY, true)
	BossFrame.end_break(b)  # 그로기가 끝남 → 쉼
	assert_bool(BossFrame.resting(b)).is_true()
	b.health.current = int(b.health.max * 0.69)
	bb.tick(0.05)
	assert_bool(BossBreakCheck.checking(b)).is_false()  # 쉼 동안: 필살을 미룸
	assert_bool(bb.clock.pending).is_true()  # 접지 않고 기다림
	b.attack.strikes += 1  # 우두머리가 한 번 쳤다
	now += 0.1
	bb.tick(0.05)
	assert_bool(BossBreakCheck.checking(b)).is_true()
	now += 0.5
	var r0 := BossBreak.ratio(b)
	b.health.damage(200)
	assert_float(BossBreak.ratio(b)).is_less(r0)  # 보이는 셈은 깎인다


func test_rest_ends_after_max_without_strike() -> void:
	var b := _boss()
	b.set_meta(BossFrame.GROGGY, true)
	BossFrame.end_break(b)
	b.attack._since_strike = 1000.0
	now += frame.groggy_rest_max + 0.01
	assert_bool(BossFrame.resting(b)).is_false()


func test_cut_share_opens_break_when_full() -> void:
	var b := _boss()
	b.poise.gauge = b.poise.gauge_max * 0.8
	BossBreak.cut_share(b, 0.35)
	assert_bool(BossBreak.broken(b)).is_true()
	assert_bool(b.has_meta(BossFrame.GROGGY)).is_false()  # 셈 밖: 짧은 휘청


## 쉼은 '쉼 뒤 쳤나'만 본다 (친 횟수): 쉼 직전에 막 쳤어도, 시계가 달라도 잘못 풀리거나 안 풀리지 않는다 (검토 12-13).
func test_rest_counts_strikes_not_clock() -> void:
	var b := _boss()
	b.attack._since_strike = 0.0  # 쉼 직전에 막 쳤다
	b.set_meta(BossFrame.GROGGY, true)
	BossFrame.end_break(b)
	now += 3.0
	assert_bool(BossFrame.resting(b)).is_true()  # 그 뒤 치지 않음
	b.attack.strikes += 1
	assert_bool(BossFrame.resting(b)).is_false()  # 쉼 뒤 쳤다
