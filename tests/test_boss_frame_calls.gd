extends GdUnitTestSuite
## 와키자카 무리 부르기 (12-11, 메인 숫자): 그로기 근접 10 + 철포 4 한 번, 체력 70% 중장(광폭과 다른 중간 우두머리) + 근접 12 + 철포 5,
## 물러남 270px·4초 뒤 다시 뛰어듦, 근접 상한 24 (우두머리 포함, 대형 빼고), 괴롭히는 잡몹 피해 절반.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const WAKI := preload("res://data/enemies/waegun_commander.tres")
const CALLS := preload("res://data/combat/waki_calls.tres")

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
	player.global_position = Vector2(0, 300)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)
	now = 100.0
	EnemyAttack.clock = func() -> float: return now


func after_test() -> void:
	EnemyAttack.clock = Callable()


func test_numbers_and_all_frames() -> void:
	for p in ["boss_frame", "boss_frame_fast", "boss_frame_vfast"]:
		assert_object((load("res://data/combat/%s.tres" % p) as BossFrameData).calls).is_same(CALLS)
	assert_int(CALLS.groggy_melee_count).is_equal(10)
	assert_int(CALLS.groggy_gunners.count).is_equal(4)
	assert_float(CALLS.groggy_gunner_leave).is_equal(0.8)  # 한 번 쏘고 흩어짐
	assert_float(CALLS.wave_gap).is_equal(3.0)
	assert_float(CALLS.entrance_hp).is_equal(0.7)
	assert_int(CALLS.entrance_melee_count).is_equal(12)
	assert_int(CALLS.entrance_gunners.count).is_equal(5)
	assert_float(CALLS.fall_back_px).is_equal(270.0)
	assert_float(CALLS.fall_back_time).is_equal(2.5)  # 4 → 2.5 (12-25 메인): 제자리 5.1초 멍함
	assert_int(CALLS.melee_cap).is_equal(24)
	assert_bool(CALLS.groggy_gunners.member.id == &"waegun_gunner").is_true()


func test_harass_copy_half_damage_no_binds() -> void:
	var d := CALLS.groggy_melee
	var c := BossFrameCalls.harass(d, CALLS.harass_damage_mult)
	assert_int(c.attack.damage).is_equal(roundi(d.attack.damage * 0.5))
	assert_int(d.attack.damage).is_equal(15)  # 원본 그대로
	assert_object(BossFrameCalls.harass(d, CALLS.harass_damage_mult)).is_same(c)
	assert_float(c.attack.pull_distance + c.attack.push_distance + c.attack.root_time).is_equal(0.0)  # 묶지 않음
	assert_bool(c.blocks_hero).is_false()


func test_melee_cap_counts_boss_not_formations() -> void:
	var b: Enemy = sp.spawn_at(WAKI, Vector2.ZERO)
	b.set_physics_process(false)
	for i in 20:
		var x: Enemy = sp.spawn_at(CALLS.groggy_melee, Vector2(400 + i * 30, 0))
		x.set_physics_process(false)
	assert_int(BossFrameCalls.melee_alive(sp)).is_equal(21)
	assert_int(BossFrameCalls.rush(b, sp, CALLS.groggy_melee, 10, CALLS)).is_equal(3)  # 24 − 21


func test_entrance_mid_differs_from_frenzy_mid() -> void:
	var a := EnemyData.new()
	a.id = &"a"
	var c := EnemyData.new()
	c.id = &"c"
	var pool: Array[EnemyData] = [a, c]
	assert_object(BossFrameCalls.pick_mid(pool, CALLS.entrance_mid_slot)).is_not_same(pool[CALLS.frenzy_mid_slot % pool.size()])  # 광폭 queue_mids는 frenzy_mid_slot째부터
	var one: Array[EnemyData] = [a]
	assert_object(BossFrameCalls.pick_mid(one, CALLS.entrance_mid_slot)).is_same(a)  # 하나뿐이면 그것


func test_fall_back_then_returns() -> void:
	var b: Enemy = sp.spawn_at(WAKI, Vector2.ZERO)
	b.set_physics_process(false)
	b.attack.state = EnemyAttack.State.READY
	BossFallBack.start(b, CALLS)
	assert_float(b.attack.hold_left).is_equal_approx(CALLS.fall_back_time, 0.01)
	var v := BossFallBack.steer(b, Vector2(0, 100))
	assert_float(v.y).is_less(0.0)  # 영웅(아래) 반대쪽으로
	b.global_position = Vector2(0, -280)
	assert_object(BossFallBack.steer(b, Vector2(0, 100))).is_equal(Vector2.ZERO)  # 다 물러나 섬
	now += CALLS.fall_back_time + 0.1
	assert_bool(BossFallBack.active(b)).is_false()
	assert_object(BossFallBack.steer(b, Vector2(0, 100))).is_equal(Vector2(0, 100))


func _mids() -> int:
	return sp.get_children().filter(func(x: Node) -> bool: return x is Enemy and x.has_meta(BossFrenzyRoar.SUMMONED)).size()


func _hansan() -> void:
	var st := load("res://data/stages/hansan_1592.tres") as StageTheme
	sp.set_waves((st.waves as WaveSetData).duplicate() as WaveSetData)


## 70% 등장은 한 번: 물결이 바로 서고 (근접 12 먹 번짐·철포 줄 하나·물러남), 중장은 줄 끝에서 wave_gap 뒤 정확히 하나.
func test_entrance_once() -> void:
	_hansan()
	assert_bool(BossFrenzyRoar.mid_pool(sp).is_empty()).is_false()  # 한산 중장 무리
	var b: Enemy = sp.spawn_at(WAKI, Vector2.ZERO)
	b.set_physics_process(false)
	b.phase_invuln = 0.0
	b.health.current = int(b.health.max * 0.69)
	var q := CallQueue.of(sp)
	BossFrameCalls.on_damaged(b)
	assert_bool(BossFallBack.active(b)).is_true()
	assert_int(BossFrameCalls.pending(sp)).is_equal(CALLS.entrance_melee_count)
	assert_int(BossFrameCalls.gunner_lines(sp, CALLS.entrance_gunners)).is_equal(1)
	assert_int(q.pending()).is_equal(1)  # 중장 하나가 줄에
	assert_int(_mids()).is_equal(0)
	b.health.current = int(b.health.max * 0.5)
	BossFrameCalls.on_damaged(b)  # 다시는 안 부름
	assert_int(q.pending()).is_equal(1)
	_run(q, CALLS.wave_gap + 0.2)
	assert_int(_mids()).is_equal(1)
	assert_int(q.pending()).is_equal(0)
	assert_int(BossFrameCalls.gunner_lines(sp, CALLS.entrance_gunners)).is_equal(1)
	assert_int(BossFrameCalls.pending(sp)).is_equal(0)  # 시험엔 먹 번짐이 안 돌아 시각이 지나 빠짐 (게임에선 섬)


func _run(q: CallQueue, secs: float, b: Enemy = null) -> Array:
	var stood: Array = []
	var n := sp.formations.size()
	var t := 0.0
	while t < secs:
		q.tick(0.1)
		if b:
			BossFrenzyRoar.tick(b, 0.1)
			b.phase_invuln = maxf(b.phase_invuln - 0.1, 0.0)
		now += 0.1
		t += 0.1
		if sp.formations.size() > n:
			for k in sp.formations.size() - n:
				stood.append(now)
			n = sp.formations.size()
	return stood


## 물러난 뒤 4초가 지나면 쉬던 공격이 풀리고 먼 거리라 따라붙는 내닫기 예고가 선다 (다시 뛰어듦).
func test_fall_back_then_leaps_in() -> void:
	sp.boss_data = WAKI
	var b := sp.spawn_boss()
	b.set_physics_process(false)
	b.attack.state = EnemyAttack.State.READY
	BossFallBack.start(b, CALLS)
	var c := MetaRef.live(b, BossChaseDash.META) as BossChaseDash
	assert_object(c).is_not_null()
	b.global_position = player.global_position + Vector2(0, -900)
	c.tick(0.1)
	assert_int(c.state).is_equal(BossChaseDash.State.IDLE)  # 쉬는 동안은 안 뜀
	now += CALLS.fall_back_time + 0.1
	b.attack.tick(4.1, b.global_position, player)
	assert_bool(BossFallBack.active(b)).is_false()
	var t := 0.0
	while t < 20.0 and c.state == BossChaseDash.State.IDLE:
		c.tick(0.1)
		now += 0.1
		t += 0.1
	assert_int(c.state).is_not_equal(BossChaseDash.State.IDLE)


## 그로기 둘이 잇따르면 둘째 물결은 wave_gap 뒤, 근접은 상한 24 안 (먹 번짐 중인 것도 셈), 철포 줄은 하나만.
## 한 번 쏜 철포 줄은 끝나 흩어지고 (상한에서 빠짐), 다음 그로기는 새 줄을 부른다.
func test_groggies_stay_within_caps_and_gunners_leave() -> void:
	_hansan()
	var b: Enemy = sp.spawn_at(WAKI, Vector2.ZERO)
	b.set_physics_process(false)
	for i in 8:
		var x: Enemy = sp.spawn_at(CALLS.groggy_melee, Vector2(400 + i * 30, 0))
		x.set_physics_process(false)
	var q := CallQueue.of(sp)
	BossFrameCalls.on_groggy(b)
	BossFrameCalls.on_groggy(b)
	assert_int(BossFrameCalls.pending(sp)).is_equal(10)  # 둘째는 줄에서 기다림
	_land(10)  # 첫 물결이 섬
	_run(q, CALLS.wave_gap + 0.2)
	assert_int(BossFrameCalls.melee_alive(sp) + BossFrameCalls.pending(sp)).is_equal(CALLS.melee_cap)  # 9 + 10 + 5
	assert_int(BossFrameCalls.gunner_lines(sp, CALLS.groggy_gunners)).is_equal(1)
	var line: FormationBrain = sp.formations.filter(func(x: FormationBrain) -> bool: return x.data == CALLS.groggy_gunners)[0]
	var g: Enemy = sp.spawn_at(CALLS.groggy_gunners.member, Vector2(0, -500))
	g.set_physics_process(false)
	line.join(g, 0)
	line.fired.emit([g])  # 한 번 쏨
	assert_bool(line.is_over()).is_true()
	assert_int(BossFrameCalls.gunner_lines(sp, CALLS.groggy_gunners)).is_equal(1)  # 흩어지는 동안은 셈 (겹침 막기)
	var life: Array = sp.get_children().filter(func(x: Node) -> bool: return x is Lifetime and (x as Lifetime).target == g)
	assert_int(life.size()).is_equal(1)
	assert_bool((life[0] as Lifetime).dissolve).is_true()
	assert_float((life[0] as Lifetime).left).is_equal(CALLS.groggy_gunner_leave)
	g.free()  # 흩어져 사라짐
	assert_int(BossFrameCalls.gunner_lines(sp, CALLS.groggy_gunners)).is_equal(0)
	_run(q, CALLS.wave_gap + 0.2)
	BossFrameCalls.on_groggy(b)
	_run(q, CALLS.wave_gap + 0.2)
	assert_int(BossFrameCalls.gunner_lines(sp, CALLS.groggy_gunners)).is_equal(1)  # 새 줄


## 한 방에 70% 아래 → 9%: 70% 물결 + 체력 문턱 대형 1·1·2줄 + 광폭이 한꺼번에 와도 수는 그대로, 물결과 대형 사이 wave_gap 이상.
func test_overlapping_calls_spaced() -> void:
	_hansan()
	sp.boss_data = WAKI
	var b := sp.spawn_boss()
	b.set_physics_process(false)
	b.phase_invuln = 0.0
	b.attack.state = EnemyAttack.State.READY
	b.health.current = int(b.health.max * 0.09)
	var q := CallQueue.of(sp)
	BossFrameCalls.on_damaged(b)
	var wave_at := float(sp.get_meta(BossFrameCalls.WAVE_AT))
	BossCalls.on_damaged(b)
	assert_bool(BossFrenzy.check(b, 0.09)).is_true()
	var stood := _run(q, 30.0, b)
	assert_int(stood.size()).is_equal(4)  # 체력 문턱 대형 1 + 1 + 2 (70% 철포 줄은 물결 때 이미 섬)
	assert_float(float(stood[0]) - wave_at).is_greater_equal(CALLS.wave_gap - 0.05)
	assert_int(_mids()).is_greater_equal(1)
	var pool := BossFrenzyRoar.mid_pool(sp)
	assert_object(BossFrameCalls.entrance_mid(sp, CALLS)).is_not_same(pool[CALLS.frenzy_mid_slot % pool.size()])  # 광폭 중장은 다른 것


## 검토 12-11: 그로기 철포 줄이 쏘기 전에 다 쓰러지면 상한·대형 목록에서 빠지고, 다음 그로기는 새 줄.
func test_groggy_line_killed_before_firing_frees_cap() -> void:
	_hansan()
	var b: Enemy = sp.spawn_at(WAKI, Vector2.ZERO)
	b.set_physics_process(false)
	var q := CallQueue.of(sp)
	BossFrameCalls.on_groggy(b)
	var line: FormationBrain = sp.formations.filter(func(x: FormationBrain) -> bool: return x.data == CALLS.groggy_gunners)[0]
	line.broken.emit()  # 다 쓰러짐
	assert_bool(line.is_over()).is_true()
	assert_bool(sp.formations.has(line)).is_false()
	assert_int(line.fired.get_connections().size()).is_equal(0)
	assert_int(BossFrameCalls.gunner_lines(sp, CALLS.groggy_gunners)).is_equal(0)
	_run(q, CALLS.wave_gap + 0.2)
	BossFrameCalls.on_groggy(b)
	_run(q, CALLS.wave_gap + 0.2)
	assert_int(BossFrameCalls.gunner_lines(sp, CALLS.groggy_gunners)).is_equal(1)


## 먹 번짐을 세운 것으로: 근접 n 서고 기다림 목록을 비움.
func _land(n: int) -> void:
	for i in n:
		var x: Enemy = sp.spawn_at(CALLS.groggy_melee, Vector2(-400 - i * 30, 0))
		x.set_physics_process(false)
	sp.set_meta(BossFrameCalls.PENDING, [])


## 검토 12-11: 예고가 사라져(판 끝·구역 넘김) 안 선 근접은 시각이 지나면 기다림에서 빠짐 (상한이 줄어든 채 남지 않게).
func test_cancelled_warning_pending_clears() -> void:
	var b: Enemy = sp.spawn_at(WAKI, Vector2.ZERO)
	b.set_physics_process(false)
	assert_int(BossFrameCalls.rush(b, sp, CALLS.groggy_melee, 3, CALLS)).is_equal(3)
	assert_int(BossFrameCalls.pending(sp)).is_equal(3)
	for c in sp.get_children():
		if c is SpawnWarning:
			c.free()  # 예고가 지워짐 (콜백 없음)
	now += 0.6 + 2 * CALLS.rush_gap + BossFrameCalls.PENDING_SLACK + 0.1
	assert_int(BossFrameCalls.pending(sp)).is_equal(0)


## 검토 12-11: 실제 warn_spawn 콜백 — 예고가 다 차 선 근접은 앞에서부터가 아니라 제 기다림 시각을 뺀다 (앞 것이 이미 시각이 지나 빠졌어도).
func test_real_warning_callback_pops_its_own_pending() -> void:
	var b: Enemy = sp.spawn_at(WAKI, Vector2.ZERO)
	b.set_physics_process(false)
	assert_int(BossFrameCalls.rush(b, sp, CALLS.groggy_melee, 3, CALLS)).is_equal(3)
	var due: Array = (sp.get_meta(BossFrameCalls.PENDING) as Array).duplicate()
	var ws: Array = sp.get_children().filter(func(x: Node) -> bool: return x is SpawnWarning)
	assert_int(ws.size()).is_equal(3)
	now = float(due[0]) + 0.01  # 첫 것은 시각이 지나 빠짐
	assert_int(BossFrameCalls.pending(sp)).is_equal(2)
	var before := BossFrameCalls.melee_alive(sp)
	var last := ws[2] as SpawnWarning
	last._physics_process(last.time + 0.01)  # 셋째 예고가 다 참 → warn_spawn 콜백
	assert_int(BossFrameCalls.melee_alive(sp)).is_equal(before + 1)
	assert_array(sp.get_meta(BossFrameCalls.PENDING) as Array).contains_exactly([due[1]])


## 검토 12-11: 줄이 쏘고 물러난 뒤에 먹 번짐에서 늦게 선 철포도 같이 흩어짐 (혼자 남아 싸우지 않음).
func test_late_joiner_of_left_line_dissolves() -> void:
	_hansan()
	var b: Enemy = sp.spawn_at(WAKI, Vector2.ZERO)
	b.set_physics_process(false)
	BossFrameCalls.on_groggy(b)
	var line: FormationBrain = sp.formations.filter(func(x: FormationBrain) -> bool: return x.data == CALLS.groggy_gunners)[0]
	line.fired.emit([])  # 쏘고 물러남 (아직 아무도 안 섬)
	var late: Enemy = sp.spawn_at(CALLS.groggy_gunners.member, Vector2(0, -500))
	late.set_physics_process(false)
	line.join(late, 1)
	var life: Array = sp.get_children().filter(func(x: Node) -> bool: return x is Lifetime and (x as Lifetime).target == late)
	assert_int(life.size()).is_equal(1)
	assert_bool((life[0] as Lifetime).dissolve).is_true()
	assert_bool(late.attack.start_check.is_valid() and not bool(late.attack.start_check.call(Vector2.ZERO))).is_true()  # 혼자 겨누지 않음


## 당위성이 있는 기꺾: 무너지는 장면(call_delay) 뒤에 부른다. 수는 그대로, 예사 그로기는 바로.
func test_payoff_break_calls_after_the_scene() -> void:
	_hansan()
	var b := _payoff_break()
	var q := CallQueue.of(sp)
	_run(q, WAIT - 0.15)
	assert_int(BossFrameCalls.pending(sp)).is_equal(0)
	assert_int(int(b.get_meta(BossFrameCalls.SHOUTS, 0))).is_equal(0)
	_run(q, 0.3)
	assert_int(int(b.get_meta(BossFrameCalls.SHOUTS, 0))).is_equal(1)
	assert_int(BossFrameCalls.pending(sp)).is_equal(CALLS.groggy_melee_count)
	assert_int(BossFrameCalls.gunner_lines(sp, CALLS.groggy_gunners)).is_equal(1)


## 무너지는 장면이 있는 일곱만 늦춘다 (와키·모용희·죽림공·묵포공·소다·이만주·갈로한), 그로기 3.2초의 반을 안 넘게.
func test_only_the_payoff_scenes_wait() -> void:
	var waits := ["waki_banners", "murongxi_seals", "jungnim_bamboo", "mukpo_vine", "soda_keg", "limanju_trap", "galohan_lasso"]  # 당위성 있는 기꺾 (덫은 26, 올가미는 27)
	for f in DirAccess.get_files_at("res://data/combat/pilsal_answer"):
		if f.ends_with(".tres"):
			var d := load("res://data/combat/pilsal_answer/" + f) as PilsalAnswerData
			if d:
				assert_bool(d.call_delay > 0.0).override_failure_message(f).is_equal(waits.has(f.get_basename()))
				assert_float(d.call_delay).is_less(1.6)


const WAIT := 1.2


## 늦춘 부르기를 건 그로기 (3.2초).
func _payoff_break() -> Enemy:
	var b: Enemy = sp.spawn_at(WAKI, Vector2.ZERO)
	b.set_physics_process(false)
	b.set_meta(BossBreak.UNTIL, now + 3.2)
	b.set_meta(BossFrameCalls.DELAY, WAIT)
	BossFrameCalls.on_groggy(b)
	b.remove_meta(BossFrameCalls.DELAY)
	return b


## 기다리는 사이 그로기가 일찍 끝나면 외침은 없고 무리만 온다 (통합 검토 12-23).
func test_no_late_shout_after_he_stands_up() -> void:
	_hansan()
	var b := _payoff_break()
	var q := CallQueue.of(sp)
	_run(q, 0.4)
	b.set_meta(BossBreak.UNTIL, now)
	_run(q, 1.2)
	assert_int(int(b.get_meta(BossFrameCalls.SHOUTS, 0))).is_equal(0)
	assert_int(BossFrameCalls.pending(sp)).is_equal(CALLS.groggy_melee_count)


## 기다리는 사이 대장이 쓰러지거나 판이 끝나면 외침도 무리도 없다.
func test_nothing_comes_after_death_or_run_end() -> void:
	_hansan()
	for dies: bool in [true, false]:
		var b := _payoff_break()
		var q := CallQueue.of(sp)
		_run(q, 0.4)
		if dies:
			b.health.current = 0
		else:
			sp.active = false
		_run(q, 1.2)
		assert_int(int(b.get_meta(BossFrameCalls.SHOUTS, 0))).is_equal(0)
		assert_int(BossFrameCalls.pending(sp)).is_equal(0)
