extends GdUnitTestSuite
## 빠졌다가 다시 들어오기 (BossReentry, 메인 12-23): 연타 끝·영웅 읽기 → 0.25초에 240~270px 뒤로 → 0.5~1초 노려봄 →
## 제 돌진·도약 (없으면 따라붙는 내닫기)으로 재진입. 8~12초마다 (광폭 5~7초). 물러나는 동안에도 맞는다. 못 걷는 거인은 뺀다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const DATA := preload("res://data/combat/boss_reentry.tres")

var player: Player
var sp: EnemySpawner
var now := 100.0


func before_test() -> void:
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector2(0, 100)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)
	now = 100.0
	EnemyAttack.clock = func() -> float: return now


func after_test() -> void:
	EnemyAttack.active_windups = 0
	EnemyAttack.clock = Callable()
	BossReentry.override = null
	BossSim.reset_globals()


func _boss(sid: String) -> Enemy:
	var st := DodgeBuild.stage(sid)
	var b: Enemy = sp.spawn_at(DodgeBuild.boss(st, DodgeBuild.home_of(st.id), 0), Vector2.ZERO)
	b.set_physics_process(false)
	b.phase_invuln = 0.0
	b.attack.state = EnemyAttack.State.READY
	b.attack.hold_left = 0.0
	return b


func test_data_values() -> void:
	assert_bool(DATA.enabled).is_true()
	assert_float(DATA.every_min).is_equal(8.0)
	assert_float(DATA.every_max).is_equal(12.0)
	assert_float(DATA.frenzy_every_max).is_less(DATA.every_min)  # 광폭은 더 자주
	assert_float(DATA.back_px_min).is_equal(240.0)
	assert_float(DATA.back_px_max).is_equal(270.0)
	assert_float(DATA.back_time).is_equal(0.25)
	assert_float(DATA.glare_min).is_equal(0.5)
	assert_float(DATA.glare_max).is_equal(1.0)
	assert_float(BossReentry.gap(DATA, false, 0.0)).is_equal(8.0)
	assert_float(BossReentry.gap(DATA, true, 1.0)).is_equal(DATA.frenzy_every_max)
	assert_float(BossReentry.glare(DATA, true, 1.0)).is_equal(DATA.frenzy_glare_max)
	assert_float(BossReentry.glare(DATA, false, 1.0)).is_equal(1.0)


## 틀 대장 열둘 가운데 못 걷는 거인만 빠진다.
func test_handles_all_but_fixed_giants() -> void:
	var out: Array = []
	for sid: String in DodgeBuild.STAGES:
		var b := _boss(sid)
		assert_bool(BossFrame.of(b) != null).override_failure_message(sid + " 틀").is_true()
		if not BossReentry.handles(b):
			out.append(sid)
			assert_bool(b.data.boss_feel.fixed_giant != null).override_failure_message(sid + " 빠진 까닭").is_true()
		b.remove_from_group(Enemy.BOSS_GROUP)
		b.queue_free()
	print("[reentry] 빠진 대장: ", out)
	assert_array(out).contains(["myeongnyang_1597"])  # 구루시마: 못 걷는 거인
	assert_int(out.size()).is_between(1, 3)
	var skip := DATA.duplicate() as BossReentryData
	skip.skip_ids = PackedStringArray([String(_boss("noryang_1598").data.id)])
	assert_bool(BossReentry.handles(_boss("noryang_1598"), skip)).is_false()


## 연타 끝: 주기 전에는 옆걸음, 주기가 차면 뒤로 0.25초에 240~270px + 노려보는 동안 공격 쉼. 끝나면 다음 주기는 8~12초 뒤.
func test_after_combo_hops_back_glares_then_reenters() -> void:
	var b := _boss("noryang_1598")
	b.global_position = player.global_position + Vector2(0, -90)
	assert_bool(BossReentry.after_combo(b)).is_false()  # 첫 물음: 첫 시각만 정함
	now += DATA.first_after - 0.1
	assert_bool(BossReentry.after_combo(b)).is_false()
	now += 0.2
	assert_bool(BossReentry.after_combo(b)).is_true()
	assert_bool(BossReentry.active(b)).is_true()
	var s: Dictionary = b.get_meta(BossFrameStep.STEP)
	assert_float(float(s["left"])).is_between(DATA.back_px_min - 0.5, DATA.back_px_max + 0.5)
	assert_float((s["dir"] as Vector2).dot((b.global_position - player.global_position).normalized())).is_greater(0.0)  # 영웅 반대쪽
	assert_float(float(s["left"]) / BossFrameStep.velocity_of(b).length()).is_between(0.2, 0.3)  # 약 0.25초 (한 틱 상한 전)
	assert_float(b.attack.hold_left).is_between(DATA.back_time + DATA.glare_min - 0.01, DATA.back_time + DATA.glare_max + 0.01)
	var hp0 := b.health.current
	b.health.damage(5)
	assert_int(b.health.current).is_less(hp0)  # 물러나는 동안에도 맞는다 (무적 없음)
	# 물러나는 내닫기 속도는 걸음 고리(EnemyTraits.adjust)를 지나도 그대로 — 실제로 뒤로 간다 (12-23 고침: 0으로 지워지던 것)
	var back := EnemySteer.chase(b, [])
	assert_float(back.length()).is_greater(500.0)
	assert_vector(EnemyTraits.adjust(b, back)).is_equal(back)
	assert_float(EnemyTraits.adjust(b, back).dot((b.global_position - player.global_position).normalized())).is_greater(500.0)
	assert_bool(BossReentry.after_combo(b)).is_false()  # 하는 중엔 또 안 함
	var until := float((b.get_meta(BossReentry.META) as Dictionary)["until"])
	b.global_position += (s["dir"] as Vector2) * float(s["left"])
	BossFrameStep.stop(b)
	assert_vector(EnemyTraits.adjust(b, Vector2.RIGHT * 100.0)).is_equal(Vector2.ZERO)  # 다 물러난 뒤 노려보는 동안은 선다
	b.attack.hold_left = 0.0
	now = until + 0.01
	b.attack.hold_left = 0.05  # 공격 쉼이 조금 남은 틱: 버리지 않고 다시 해 본다
	BossReentry.tick(b)
	assert_bool(BossReentry.active(b)).is_true()
	b.attack.hold_left = 0.0
	now += 0.02
	BossReentry.tick(b)
	assert_bool(BossReentry.active(b)).is_false()
	assert_int(int(b.get_meta(BossReentry.ENTER_SKILL, 0)) + int(b.get_meta(BossReentry.ENTER_DASH, 0))).is_less_equal(1)  # 돌진·도약이나 내닫기 (시험 무대엔 내닫기 장치가 없을 수 있음)
	assert_float(float(b.get_meta(BossReentry.NEXT_AT)) - until).is_between(DATA.every_min, DATA.every_max)
	now += 1.0
	assert_bool(BossReentry.after_combo(b)).is_false()  # 주기 전


## 들어올 기술 고르기 (순수): 돌진·찌르기·도약만, 닿는 것만, 필살 사슬은 뺀다.
func test_entry_pick() -> void:
	var slam := EnemyAttackData.new()
	slam.kind = EnemyAttackData.Kind.SLAM
	slam.trigger_range = 600.0
	var short := EnemyAttackData.new()
	short.kind = EnemyAttackData.Kind.CHARGE
	short.trigger_range = 150.0
	var charge := EnemyAttackData.new()
	charge.kind = EnemyAttackData.Kind.CHARGE
	charge.trigger_range = 300.0
	var leap := EnemyAttackData.new()
	leap.kind = EnemyAttackData.Kind.SLAM
	leap.leap = true
	leap.trigger_range = 500.0
	assert_object(BossReentry.entry_of([slam, short], 260.0, DATA, 0.0)).is_null()
	assert_object(BossReentry.entry_of([slam, short, charge], 260.0, DATA, 0.0)).is_same(charge)
	assert_object(BossReentry.entry_of([slam, charge, leap], 260.0, DATA, 0.99)).is_same(leap)
	assert_object(BossReentry.entry_of([short], 180.0, DATA, 0.0)).is_same(short)  # enter_slack 40 안


## 영웅 읽기: 가까이서 큰 기술을 쓴 직후면 주기와 상관없이 빠진다 (몫 1로 시험). 멀거나 지난 번 직후면 안 함.
func test_reads_hero_big_skill() -> void:
	var d := DATA.duplicate() as BossReentryData
	d.read_share = 1.0
	BossReentry.override = d
	var b := _boss("noryang_1598")
	b.global_position = player.global_position + Vector2(0, -400)
	BossReentry.tick(b)
	player.set_meta(HeroCues.BIG_AT, now)
	now += 0.1
	BossReentry.tick(b)
	assert_bool(BossReentry.active(b)).is_false()  # 멀다
	b.global_position = player.global_position + Vector2(0, -120)
	player.set_meta(HeroCues.BIG_AT, now)
	now += 0.1
	BossReentry.tick(b)
	assert_bool(BossReentry.active(b)).is_true()
	assert_int(int(b.get_meta(BossReentry.COUNT))).is_equal(1)
	now = float((b.get_meta(BossReentry.META) as Dictionary)["until"]) + 0.01
	BossFrameStep.stop(b)
	b.attack.hold_left = 0.0
	BossReentry.tick(b)
	player.set_meta(HeroCues.BIG_AT, now)
	b.global_position = player.global_position + Vector2(0, -120)
	b.attack.data = b.attack.patterns[0]
	b.attack.state = EnemyAttack.State.READY
	now += 0.1
	BossReentry.tick(b)
	assert_bool(BossReentry.active(b)).is_false()  # read_gap 안
	d.read_share = 0.0
	now += d.read_gap + 1.0
	player.set_meta(HeroCues.BIG_AT, now)
	BossReentry.tick(b)
	assert_bool(BossReentry.active(b)).is_false()  # 몫 0 = 안 읽음


## 무력화·필살·기절 중엔 시작하지 않고, 하던 것은 그만둔다 (다시 들어오기 없음). 광폭이면 다음 주기가 짧다.
func test_blocked_states_and_frenzy_gap() -> void:
	var b := _boss("noryang_1598")
	b.global_position = player.global_position + Vector2(0, -90)
	BossReentry.after_combo(b)
	now += DATA.first_after + 0.1
	b.attack.state = EnemyAttack.State.WINDUP
	assert_bool(BossReentry.after_combo(b)).is_false()  # 예고 중
	b.attack.state = EnemyAttack.State.READY
	b.set_meta(BossFrenzy.META, true)
	assert_bool(BossReentry.after_combo(b)).is_true()
	var until := float((b.get_meta(BossReentry.META) as Dictionary)["until"])
	assert_float(until - now).is_less_equal(DATA.back_time + DATA.frenzy_glare_max + 0.01)
	assert_float(float(b.get_meta(BossReentry.NEXT_AT)) - until).is_between(DATA.frenzy_every_min, DATA.frenzy_every_max)
	var bb := BossBigBeat.of(b)
	if bb:
		bb.state = BossBigBeat.State.RUN  # 필살이 끼어듦
		BossReentry.tick(b)
		assert_bool(BossReentry.active(b)).is_false()
		assert_int(int(b.get_meta(BossReentry.ENTER_SKILL, 0)) + int(b.get_meta(BossReentry.ENTER_DASH, 0))).is_equal(0)


## 끄면 아무것도 안 한다 (예전 그대로).
func test_off_switch() -> void:
	var d := DATA.duplicate() as BossReentryData
	d.enabled = false
	BossReentry.override = d
	var b := _boss("noryang_1598")
	BossReentry.after_combo(b)
	now += 30.0
	assert_bool(BossReentry.after_combo(b)).is_false()
	BossReentry.tick(b)
	assert_bool(b.has_meta(BossReentry.NEXT_AT)).is_false()


## 이미 멀리 달아난 영웅에게서는 더 물러나지 않는다 (와키가 1,200px에서 또 물러나 영영 못 따라붙던 것, 12-23).
func test_no_hop_back_from_a_hero_already_far() -> void:
	var b := _boss("noryang_1598")
	b.global_position = player.global_position + Vector2(0, -90)
	BossReentry.after_combo(b)
	now += DATA.first_after + 0.1
	b.global_position = player.global_position + Vector2(0, -DATA.back_within - 60.0)
	assert_bool(BossReentry.after_combo(b)).is_false()
	b.global_position = player.global_position + Vector2(0, -90)
	assert_bool(BossReentry.after_combo(b)).is_true()  # 주기는 그대로 차 있다
