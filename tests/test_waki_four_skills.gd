extends GdUnitTestSuite
<<<<<<< HEAD
## 와키자카 기술 4개 (메인 12-13, boss_4skills_12-13.md 1장·결정 1~12): 보통 = ① 부채바람 세 자락 · ② 쇠사슬 끌기 · ③ 군기 꽂기 · ④ 칼바람 쓸기 (필살),
## 어려움·지옥은 뽑기 묶음 (3연 돌진 · 먼 돌진 충격파 · 방패 밀치기)에서 +1·+2 (4 → 5 → 6). ④는 속 빈 고리 (안쪽 140 안전, 바깥 380).
=======
## 와키자카 기술 4개 (메인 12-13, boss_4skills_12-13.md 1장·결정 1~12): 보통 = ① 부채바람 세 자락 · ② 갈고리 당기기 · ③ 군기 꽂기 · ④ 칼바람 쓸기 (필살),
## 어려움·지옥은 뽑기 묶음 (가로지르는 바람 · 먼 돌진 충격파 · 방패 밀치기)에서 +1·+2 (4 → 5 → 6). ④는 속 빈 고리 (안쪽 140 안전, 바깥 380).
>>>>>>> origin/test/25
## 털기(버티기 털어내기)는 ①의 버릇 읽기 — 예고 ≥ 0.5초, 피해 그대로. 공정함 (BossFairGate): 끌어온 뒤 못 읽는 수 잠깐 없음,
## 큰 수·필살 동안 부르기 줄·철포 쏘기를 미룸. 소환 (표 2): 70% 등장 중장 = 조총 명수, 광폭 = 북잡이, 근접 부르기에 무사(heavy).

const Rig := preload("res://tests/boss_check_windows_rig.gd")
const WAKI := "res://data/enemies/waegun_commander.tres"
const FRAME := preload("res://data/combat/boss_frame.tres")
const CALLS := preload("res://data/combat/waki_calls.tres")
const GUNNER := preload("res://data/enemies/waegun_gunner.tres")

var rig: Rig


func before_test() -> void:
	_clock_before = EnemyAttack.clock
	rig = Rig.new()
	rig.setup(self)


var _clock_before: Callable


func after_test() -> void:
	EnemyAttack.clock = _clock_before  # 상한 시험이 시계를 바꿈 (중간 실패해도 되돌림)
	Rig.teardown()


static func _waki() -> EnemyData:
	return ResourceLoader.load(WAKI, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData


## 뽑기·이어치기·바꿔 끼우기 밖의 맨 위 기술 (patterns + 단계 patterns + 큰 박자), 이름(move_name 또는 draw_name)으로.
static func _skills(d: EnemyData) -> Array:
	var tops: Array = []
	var lists: Array = [d.patterns]
	for ph in d.phases:
		lists.append((ph as BossPhaseData).patterns)
	for list in lists:
		for a: EnemyAttackData in list:
			if not tops.has(a):
				tops.append(a)
	tops.append(d.boss_feel.big_beat.attack)
	var names: Array = []
	for a: EnemyAttackData in tops:
		var n := a.move_name if a.move_name != "" else (a.draw_name if a.draw_name != "" else d.boss_feel.big_beat.label)
		if not names.has(n):
			names.append(n)
	return names


func test_normal_has_exactly_four_named_skills() -> void:
	var d := _waki()
	var names := _skills(d)
	assert_array(names).contains_exactly_in_any_order(["부채바람 세 자락", "쇠사슬 끌기", "군기 꽂기", "칼바람 쓸기"])
	assert_object(BossDraw.apply(d, 7, -1, 2, 0)).is_same(d)  # 보통: 뽑기 없음 (똑똑함 단계가 높아도)
	var bb := d.boss_feel.big_beat
	assert_str(bb.attack.resource_scene_unique_id).is_equal("Beat_wind_sweep")
	assert_str(bb.attack.move_name).is_empty()  # 큰 박자는 외침 글자로만 (결정 12)
	assert_str(bb.label).is_equal("칼바람 쓸기")
	assert_object(d.boss_feel.frenzy_push).is_null()  # 방패 밀치기는 뽑기로
	assert_str(d.boss_feel.frenzy_pull.move_name).is_equal("쇠사슬 끌기")  # 광폭 끌기 = ②
	for a: EnemyAttackData in d.patterns:
		assert_int(a.kind).is_not_equal(EnemyAttackData.Kind.SHOOT)  # 철포는 조총병 몫
		assert_bool(a.resource_scene_unique_id == "Duel_dash").is_false()  # 다가서기 예고 없음 (걸어 들어옴)
	var c1: EnemyAttackData = d.patterns[0]
	assert_str(c1.follow_up.follow_up.resource_scene_unique_id).is_equal("Duel_combo3")
	assert_bool(c1.follow_up.follow_up.counter_cue).is_true()  # 받아치기 신호는 3타
	assert_float(d.boss_feel.pull_limit).is_equal(440.0)


func test_hard_and_hell_draw_one_and_two_from_pool() -> void:
	var d := _waki()
	var pool := d.boss_feel.draw_pool
	assert_bool(pool.announce).is_false()  # 이름은 데이터에만
	var pool_names: Array = pool.skills.map(func(a: EnemyAttackData) -> String: return a.draw_name)
	assert_array(pool_names).contains_exactly_in_any_order(["가로지르는 바람", "먼 돌진 충격파", "방패 밀치기"])  # 3연 돌진은 광폭 새 기술로 (12-23)
	for s in 12:
		for lv in [1, 2, 4]:  # 똑똑함 단계와 무관하게 난이도로
			assert_int(_skills(BossDraw.apply(d, s, -1, lv, 1)).size()).is_equal(5)
			assert_int(_skills(BossDraw.apply(d, s, -1, lv, 2)).size()).is_equal(6)
	var seen := {}
	for s in 40:
		seen[BossDraw.pick(pool, 1, s)[0].draw_name] = true
	assert_int(seen.size()).is_equal(3)  # 판마다 무작위


func test_wind_sweep_is_a_hollow_ring() -> void:
	var w := _waki().boss_feel.big_beat.attack
	assert_int(w.kind).is_equal(EnemyAttackData.Kind.SHOCKWAVE)
	assert_float(w.ring_inner).is_equal(140.0)
	assert_float(w.radius).is_equal(380.0)
	assert_float(w.windup).is_greater_equal(0.8)
	assert_float(EnemyAttackData.new().ring_inner).is_equal(0.0)  # 기본은 꽉 찬 원
	var a := EnemyAttack.new(w)
	a.aim_origin = Vector2.ZERO
	assert_bool(a.contains(Vector2(0, 100))).is_false()  # 품 안 = 안전
	assert_bool(a.contains(Vector2(0, 140))).is_false()
	assert_bool(a.contains(Vector2(0, 200))).is_true()
	assert_bool(a.contains(Vector2(379, 0))).is_true()
	assert_bool(a.contains(Vector2(400, 0))).is_false()
	var full := w.duplicate() as EnemyAttackData
	full.ring_inner = 0.0
	var b := EnemyAttack.new(full)
	assert_bool(b.contains(Vector2(0, 50))).is_true()  # 예전 원 그대로
	assert_bool(EnemyAttackHit.in_ring(0.0, 0.0, 10.0)).is_true()
	assert_bool(EnemyAttackHit.in_ring(5.0, 6.0, 10.0)).is_false()


func test_ring_telegraph_one_batch_per_layer() -> void:
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	TelegraphRing._annulus(pts, cols, uvs, idx, 140.0, 380.0, 380.0, 32, Color.WHITE)
	TelegraphRing._annulus(pts, cols, uvs, idx, 140.0, 200.0, 380.0, 32, Color.RED)  # 먹 고리도 같은 묶음
	assert_int(pts.size()).is_equal(2 * 33 * 4)  # 마디마다 점 넷 (바깥 번짐·바깥·안·안 번짐, 예고 고리 붓결 12-17 — 붓결 꺼도 같은 꼴, 번짐 0)
	assert_int(idx.size()).is_equal(2 * 32 * 18)  # 마디마다 띠 셋 × 삼각형 둘
	for p in pts:
		var r := Vector2(p.x, p.y / TelegraphPaint.squash()).length()
		assert_float(r).is_between(139.0, 381.0)  # 속은 비어 있다
	for u in uvs:
		assert_bool(TelegraphPaint.GRAIN_UV.grow(0.001).has_point(u)).is_true()
	var a := [PackedInt32Array([0, 1, 2]), PackedVector2Array([Vector2.ZERO, Vector2.ONE, Vector2.UP]), PackedColorArray([Color.RED, Color.RED, Color.RED]), PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])]
	var j := TelegraphRing._join(a, a)  # 바깥·안쪽 테 = 그리기 호출 하나
	assert_array(Array(j[0])).is_equal([0, 1, 2, 3, 4, 5])
	assert_int((j[1] as PackedVector2Array).size()).is_equal(6)


func test_shrug_is_readable_habit_of_first_skill() -> void:
	for p in ["boss_frame", "boss_frame_fast", "boss_frame_vfast"]:
		var shrug := (load("res://data/combat/%s.tres" % p) as BossFrameData).brace.attack
		assert_float(shrug.windup).override_failure_message(p).is_greater_equal(0.5)  # 사람 반응 0.25~0.45 + 움직임
		assert_int(shrug.damage).is_equal(15)  # 피해 그대로
		assert_float(shrug.push_distance).is_equal(360.0)


func test_no_unread_strike_right_after_pull() -> void:
	var d := _waki()
	var b := rig.boss(d)
	var hook: EnemyAttackData = d.patterns[1]
	var combo := (d.patterns[0] as EnemyAttackData).duplicate() as EnemyAttackData
	combo.windup = 0.45  # 엔진 규칙 시험: 못 읽는 수 (12-22 피할 틈으로 실제 부채바람 세 자락는 .90 — 끌린 직후 피할 수 있는지는 test_dodge_band_ch1이 피할 틈으로 단언)
	var flag: EnemyAttackData = d.patterns[2]
	BossFairGate.on_control(b, hook)
	b.attack.data = d.patterns[0]
	assert_bool(BossFairGate.unread_held(b)).is_false()  # 실제 부채바람 세 자락 .90 ≥ 문 .8: 막지 않는다 (끌린 직후 바로 나올 수 있다)
	b.attack.data = combo  # 예고 0.45: 못 읽는 수
	assert_bool(b.attack.big_defer.call()).is_true()
	assert_bool(EnemyAttackPhase.may_start(b.attack, b.global_position, rig.player)).is_false()
	b.attack.data = flag  # 예고 1.0: 읽히는 수는 그대로
	assert_bool(BossFairGate.unread_held(b)).is_false()
	b.attack.data = combo
	rig.now += hook.pull_time + FRAME.control_grace + 0.01
	assert_bool(BossFairGate.unread_held(b)).is_false()  # 쉼 끝
	assert_bool(b.has_meta(BossFairGate.GRACE)).is_false()
	assert_float(FRAME.control_grace).is_between(0.3, 1.0)
	var plain := BossFrameData.new()
	assert_float(plain.control_grace).is_equal(0.0)  # 다른 틀·기본은 끔
	assert_bool(plain.crowd_wait_big).is_false()


func test_summons_and_volleys_wait_out_big_windups() -> void:
	var b := rig.boss()
	var q := CallQueue.of(rig.sp)
	var ran := [0]
	var bb := BossBigBeat.attach(b, b.data.boss_feel.big_beat)
	bb.state = BossBigBeat.State.RUN  # 필살 기 모으기
	q.push(func() -> bool:
		ran[0] += 1
		return true)
	assert_int(ran[0]).is_equal(0)  # 줄에서 기다림 (버리지 않음)
	q.tick(0.1)
	assert_int(ran[0]).is_equal(0)
	var g: Enemy = rig.sp.spawn_at(GUNNER, Vector2(300, 0))
	g.set_physics_process(false)
	assert_bool(BossFairGate.fire_held(g)).is_false()  # 기 모으기 셈 동안은 쏜다 (예고 아님)
	b.attack.data = bb.data.attack
	b.attack.state = EnemyAttack.State.WINDUP
	assert_bool(BossFairGate.fire_held(g)).is_true()  # 칼바람 예고 동안 철포는 기다림
	var ga := g.attack
	ga.state = EnemyAttack.State.WINDUP
	ga._timer = 0.01
	EnemyAttack.active_windups += 1
	assert_int(int(EnemyAttackPhase.windup_tick(ga, 0.05, g.global_position, rig.player))).is_equal(int(EnemyAttack.Result.NONE))
	assert_int(int(ga.state)).is_equal(int(EnemyAttack.State.WINDUP))  # 다 찬 채 기다림
	b.attack.state = EnemyAttack.State.READY
	bb.state = BossBigBeat.State.DOWN
	assert_bool(BossFairGate.fire_held(g)).is_false()
	assert_int(int(EnemyAttackPhase.windup_tick(ga, 0.05, g.global_position, rig.player))).is_equal(int(EnemyAttack.Result.FIRED))
	q.tick(0.1)
	assert_int(ran[0]).is_equal(1)  # 끝나면 바로


func test_summon_lineup_entrance_captain_frenzy_drummer_heavy_mixed() -> void:
	var pool: Array[EnemyData] = [load("res://data/enemies/waegun_gunner_captain.tres"), load("res://data/enemies/waegun_drummer.tres")]
	assert_str(String(BossFrameCalls.pick_mid(pool, CALLS.entrance_mid_slot).id)).is_equal("waegun_gunner_captain")
	assert_str(String(pool[(0 + CALLS.frenzy_mid_slot) % pool.size()].id)).is_equal("waegun_drummer")
	var b := rig.boss()
	assert_int(BossFrameCalls.mid_offset(b)).is_equal(1)
	assert_int(BossFrameCallsData.new().frenzy_mid_slot).is_equal(0)  # 다른 틀은 예전 차례
	var heavy := 0
	for i in CALLS.entrance_melee_count:
		var x := BossFrameCalls.mix_at(CALLS, i, CALLS.entrance_melee)
		if String(x.id) == "waegun_heavy":
			heavy += 1
			assert_int(x.attack.damage).is_less(CALLS.melee_mix.attack.damage)  # 괴롭히는 피해 (절반)
	assert_int(heavy).is_equal(3)
	assert_int(CALLS.melee_cap).is_equal(24)  # 상한·몰려오기 그대로


## 12-13 재기 뒤 (메인 1·2): 부채바람 세 자락 셋째만 기세 칸 (쇠사슬은 아님), 군기 꽂기는 다시 쓰기 기다림 (판당 2~3번).
func test_third_cut_fills_momentum_and_hook_does_not() -> void:
	var d := _waki()
	var c1: EnemyAttackData = d.patterns[0]
	var c3 := c1.follow_up.follow_up
	assert_bool(BossMomentum.big(null, c3)).is_true()
	assert_bool(BossMomentum.big(null, c1)).is_false()
	assert_bool(BossMomentum.big(null, c1.follow_up)).is_false()
	for a: EnemyAttackData in d.patterns:
		if a.move_name == "쇠사슬 끌기":
			assert_bool(BossMomentum.big(null, a)).is_false()


func test_flag_waits_before_reuse() -> void:
	var d := _waki()
	var flag: EnemyAttackData
	for a: EnemyAttackData in d.patterns:
		if a.move_name == "군기 꽂기":
			flag = a
	assert_float(flag.reuse_after).is_greater_equal(30.0)
	var used := {BossPatternPicker.key_of(flag): 10.0}
	assert_array(BossPatternPicker.fresh(d.patterns, used, 20.0)).not_contains([flag])
	assert_array(BossPatternPicker.fresh(d.patterns, used, 10.0 + flag.reuse_after)).contains([flag])
	assert_array(BossPatternPicker.fresh([flag], used, 11.0)).contains_exactly([flag])  # 다 걸리면 그대로
	# 같은 공격 연속 금지가 먼저: 부채바람 세 자락 뒤 가까이(갈고리 min_range 안)서 군기가 기다리면 갈고리를 가까이서라도, 군기·부채바람 세 자락 아님
	var c3: EnemyAttackData = (d.patterns[0] as EnemyAttackData).follow_up.follow_up
	var last := BossPatternPicker.shape_of(c3)
	for r in [0.0, 0.5, 0.99]:
		var got := BossPatternPicker.pick(d.patterns, last, 100.0, r, used, 20.0)
		assert_str(got.move_name).is_equal("쇠사슬 끌기")
	assert_str(BossPatternPicker.pick(d.patterns, last, 100.0, 0.5, used, 60.0).move_name).is_equal("군기 꽂기")  # 기다림 끝: 가까우면 군기


## 검토 12-13: 필살 상태가 안 풀려도 부르기 줄·사격 기다림은 crowd_hold_max초에서 끝난다.
func test_crowd_hold_has_a_cap() -> void:
	var b := rig.boss()
	var t := [100.0]
	var old := EnemyAttack.clock
	EnemyAttack.clock = func() -> float: return t[0]
	var bb := BossBigBeat.attach(b, b.data.boss_feel.big_beat)
	bb.state = BossBigBeat.State.RUN
	var cap := BossFrame.of(b).crowd_hold_max
	assert_float(cap).is_greater(0.0)
	assert_bool(BossFairGate.crowd_held(rig.sp)).is_true()
	t[0] += cap - 0.1  # 묻지 않은 동안(부르기 줄 쉼)에도 시계는 이 필살에 묶여 간다
	assert_bool(BossFairGate.crowd_held(rig.sp)).is_true()
	t[0] += 0.2
	assert_bool(BossFairGate.crowd_held(rig.sp)).is_false()  # 상한 넘음: 줄이 다시 선다
	bb.state = BossBigBeat.State.DOWN
	assert_bool(BossFairGate.crowd_held(rig.sp)).is_false()
	bb.state = BossBigBeat.State.RUN  # 새 필살(번호)은 시계를 새로
	bb._serial += 1
	assert_bool(BossFairGate.crowd_held(rig.sp)).is_true()
	b.attack.data = bb.data.attack  # 사격 시계는 따로: 줄 상한이 지나도 예고가 막 시작했으면 사격은 기다림
	b.attack.state = EnemyAttack.State.WINDUP
	t[0] += cap + 1.0
	assert_bool(BossFairGate.crowd_held(rig.sp)).is_false()
	assert_bool(BossFairGate.crowd_held(rig.sp, false)).is_true()
	EnemyAttack.clock = old
