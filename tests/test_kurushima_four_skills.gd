extends GdUnitTestSuite
## 구루시마 기술 4개 (메인 12-13, 결정 7 B안): 보통 = ① 뱃칼 베기 · ② 화포 한 방 · 간판 뱃전 갈고리 · 필살 물때 포격 (큰 박자, 외침 글자),
## 어려움·지옥은 뽑기 묶음 (물살 띠 · 꺾인 물살 · 화포 세 발)에서 +1·+2. 붙박이 거인이라 거리 띠에 빈 곳이 없어야 한다
## (가까우면 칼, 중간·멀면 갈고리·화포 — 같은 종류 연속 금지 뒤에도 닿는 수가 남음). 기세는 ② 화포만, 뱃전은 화포(뽑기 세 발 포함) 뒤에 열림.
## 대장 틀 boss_frame_kurushima: 군기 없음·갑옷 1·읽기 0·비켜서기 0, 체력·피해 올리기 없음. 부르기 (메인 12-13 대장 보완):
## 주기·그로기·등장 근접 = 창병 myeong_ashigaru, 광폭 중장 = 쌍칼 myeong_shadow, 등장 중장 = 가토 my_vice_admiral, 와키 조총 줄 없음, 물러섬 0.

const Rig := preload("res://tests/boss_check_windows_rig.gd")
const KURU := "res://data/enemies/myeongnyang_kurushima.tres"
const FRAME := preload("res://data/combat/boss_frame_kurushima.tres")
const SHARED_POOL := "res://data/enemies/draw/myeongnyang_pool.tres"
const NAMES := ["뱃칼 베기", "화포 한 방", "뱃전 갈고리", "물때 포격"]
const DISTS := [100.0, 240.0, 400.0, 600.0, 800.0]

var rig: Rig


func before_test() -> void:
	rig = Rig.new()
	rig.setup(self)


func after_test() -> void:
	Rig.teardown()


static func _kuru() -> EnemyData:
	return ResourceLoader.load(KURU, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData


## 뽑기·이어치기 밖의 맨 위 기술 이름 (patterns + 단계 patterns + 큰 박자 외침) — test_waki_four_skills와 같은 셈.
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


static func _named(d: EnemyData, n: String) -> EnemyAttackData:
	for a: EnemyAttackData in d.patterns:
		if a.move_name == n:
			return a
	return null


func test_normal_has_exactly_four_named_skills() -> void:
	var d := _kuru()
	assert_array(_skills(d)).contains_exactly_in_any_order(NAMES)
	assert_object(BossDraw.apply(d, 7, -1, 2, 0)).is_same(d)  # 보통: 뽑기 없음
	var bb := d.boss_feel.big_beat
	assert_str(bb.attack.move_name).is_empty()  # 필살 이름은 외침 글자로만 (BossMoveName이 건너뜀)
	assert_str(bb.label).is_equal("물때 포격")
	assert_int(bb.attack.marks.place).is_equal(BossMarkData.Place.AROUND)  # 둘레 화포 그대로
	assert_str(String(bb.attack.resource_name)).is_equal("cannon_big")
	assert_int(_named(d, "뱃전 갈고리").move_rank).is_equal(EnemyAttackData.MoveRank.SIGNATURE)
	for a: EnemyAttackData in d.patterns:
		assert_int(a.kind).is_not_equal(EnemyAttackData.Kind.SHOOT)  # 활은 궁수 몫
	var hell := d.boss_feel.extra_phase
	assert_array(hell.patterns).contains_exactly_in_any_order(d.patterns)  # 지옥 단계도 같은 넷 (+ 뽑기)
	assert_str(d.boss_feel.frame.resource_path).is_equal(FRAME.resource_path)
	assert_object(d.boss_feel.smarts_follow).is_null()  # 보통 깊은 장에서도 이어치기 꼬리 없음 (와키와 같게)


func test_hard_and_hell_draw_one_and_two_from_own_pool() -> void:
	var d := _kuru()
	var pool := d.boss_feel.draw_pool
	assert_str(pool.resource_path).is_not_equal(SHARED_POOL)  # 중장 ny_flagship_captain의 묶음은 그대로
	assert_bool(pool.announce).is_false()
	assert_array(Array(pool.draws_by_mode)).is_equal([0, 1, 2])
	var pool_names: Array = pool.skills.map(func(a: EnemyAttackData) -> String: return a.draw_name)
	assert_array(pool_names).contains_exactly_in_any_order(["물살 띠", "꺾인 물살", "화포 세 발"])
	for s in 12:
		for lv in [1, 2, 4]:
			assert_int(_skills(BossDraw.apply(d, s, -1, lv, 1)).size()).is_equal(5)
			assert_int(_skills(BossDraw.apply(d, s, -1, lv, 2)).size()).is_equal(6)
	var seen := {}
	for s in 40:
		seen[BossDraw.pick(pool, 1, s, BossDraw.base_attacks(d))[0].draw_name] = true
	assert_int(seen.size()).is_equal(3)


## 붙박이 거인: 어느 거리·어느 앞 종류에서도 고른 수가 그 자리에서 닿고 (멈춤 없음), 같은 종류를 잇지 않는다.
func test_picker_sweep_never_stalls_or_repeats() -> void:
	var d := _kuru()
	var sets: Array = [d.patterns]
	for s in 12:
		for mode in [1, 2]:
			var x := BossDraw.apply(d, s, -1, 2, mode)
			sets.append(x.patterns)
			for ph in x.phases:
				sets.append((ph as BossPhaseData).patterns)
	for list: Array in sets:
		var kinds := [-1]
		for a: EnemyAttackData in list:
			if not kinds.has(BossPatternPicker.shape_of(a)):
				kinds.append(BossPatternPicker.shape_of(a))
		for last: int in kinds:
			for dist: float in DISTS:
				for roll in [0.0, 0.5, 0.99]:
					var got := BossPatternPicker.pick(list, last, dist, roll)
					var tag := "last %d dist %d -> %s" % [last, dist, got.resource_name]
					assert_bool(BossPatternPicker.repeats(got, last)).override_failure_message("repeat " + tag).is_false()
					assert_float(got.trigger_range).override_failure_message("stall " + tag).is_greater_equal(dist)
					assert_float(got.min_range).override_failure_message("inside min " + tag).is_less_equal(dist)


func test_hook_bands_and_reuse() -> void:
	var d := _kuru()
	var hook := _named(d, "뱃전 갈고리")
	var cone := _named(d, "뱃칼 베기")
	var cannon := _named(d, "화포 한 방")
	assert_float(hook.min_range).is_less_equal(cone.trigger_range)  # 칼 끝과 갈고리 사이 빈 곳 없음
	assert_float(hook.trigger_range).is_greater_equal(800.0)
	assert_float(hook.length).is_greater_equal(hook.trigger_range)
	assert_float(hook.reuse_after).is_between(6.0, 8.0)  # 7초 (메인 12-14): 판 45~55초에 간판 ≥1.5번
	assert_float(cannon.min_range).is_equal(0.0)
	assert_float(cannon.trigger_range).is_greater_equal(900.0)
	assert_float(cannon.reuse_after).is_equal(0.0)  # 뱃전 창이 굶지 않게
	assert_object(cannon.marks.top_vfx).is_not_null()
	assert_str(String(cannon.resource_name)).is_equal("cannon")
	assert_str(d.boss_feel.fixed_giant.part_attack).is_empty()  # 팔을 부숴도 간판은 남음


func test_cannon_opens_the_deck_and_draw_cannon_too() -> void:
	var d := _kuru()
	var opens := d.boss_feel.fixed_giant.open_after
	assert_bool(opens.has("cannon")).is_true()
	assert_bool(opens.has("cannon_big")).is_true()
	var draw: EnemyAttackData = d.boss_feel.draw_pool.skills.filter(func(a: EnemyAttackData) -> bool: return a.draw_name == "화포 세 발")[0]
	assert_bool(opens.has(String(draw.resource_name))).is_true()
	var b := rig.boss(d)
	var g := FixedGiant.of(b)
	if g == null:
		g = FixedGiant.attach(b, rig.sp, d.boss_feel.fixed_giant)
	g.tick(0.05)
	assert_float(FixedGiant.mult(b)).is_less(1.0)
	b.attack.data = _named(d, "뱃칼 베기")
	b.attack._since_strike = 0.0
	g.tick(0.05)
	assert_bool(g.is_open()).is_false()  # 칼은 안 엶
	b.attack.data = _named(d, "화포 한 방")
	b.attack._since_strike = 5.0
	g.tick(0.05)
	b.attack._since_strike = 0.0  # 막 쳤다
	g.tick(0.05)
	assert_bool(g.is_open()).is_true()
	assert_float(FixedGiant.mult(b)).is_equal(1.0)


func test_momentum_only_from_the_cannon() -> void:
	var d := _kuru()
	var b := rig.boss(d)
	BossBigBeat.attach(b, d.boss_feel.big_beat)
	var all: Array = []
	for a: EnemyAttackData in d.patterns + d.boss_feel.draw_pool.skills:
		var x := a
		while x and not all.has(x):
			all.append(x)
			x = x.follow_up
	all.append(d.boss_feel.big_beat.attack)
	all.append(FRAME.brace.attack)
	var big: Array = all.filter(func(a: EnemyAttackData) -> bool: return BossMomentum.big(b, a))
	assert_int(big.size()).is_equal(1)
	assert_str((big[0] as EnemyAttackData).move_name).is_equal("화포 한 방")
	for a: EnemyAttackData in all:  # 큰 박자 밖 20 이상은 몫 피해 (큰 수로 안 셈)
		if a != d.boss_feel.big_beat.attack and a.damage >= 20:
			assert_float(a.frame_hp_frac).override_failure_message(String(a.resource_name)).is_greater(0.0)


func test_own_frame_has_no_waki_parts_and_no_raises() -> void:
	assert_object(FRAME.flag).is_null()
	assert_float(FRAME.guard_mult).is_equal(1.0)
	assert_float(FRAME.plant_scale).is_equal(1.0)
	assert_int(FRAME.read_level).is_equal(1)  # 12-14 사용자 "다 옮기고": 와키 틀 장치 (큰 수·내닫기 읽기)를 11명에게, 군기·막힘만 와키 고유
	assert_float(FRAME.step_px).is_equal(0.0)
	assert_float(FRAME.check_backdash_px).is_equal(0.0)  # 못 움직임
	assert_float(FRAME.armor).is_equal_approx(0.4, 0.001)  # 12-14 메인 "체력 올려": 실제 체력 1000÷0.4 = 2500 (시마즈 7360 — 6기둥·닫힌 뱃전 0.3에 못 때리는 시간이 있어 시마즈 받은 피해에 맞춤)
	assert_float(FRAME.hp_mult).is_equal(1.0)  # 체력 올리기 없음
	assert_float(FRAME.big_hit_frac).is_equal_approx(0.32, 0.001)
	assert_float(FRAME.pilsal_hit_frac).is_equal(0.5)  # 물때 포격 한 타가 사슬 전부 — 다 맞으면 50% (사용자 12-14)
	assert_float(FRAME.groggy_mult).is_equal_approx(1.5, 0.001)  # 그로기 몰아치기 반 (12-14)
	assert_float(FRAME.groggy_cap).is_equal_approx(0.12, 0.001)
	var d := _kuru()
	assert_int(d.phases.size()).is_equal(1)
	assert_float(d.phases[0].hp_frac).is_equal(0.5)  # 필살 줄 0.8·0.39와 안 겹침
	for line in FRAME.pilsal_lines:
		assert_float(absf(line - d.phases[0].hp_frac)).is_greater(0.1)


## 부르기 (메인 12-13, boss_mid_elite_design §5 대장 보완): 붙은 영웅을 떼어 낼 창병, 멀리 선 영웅을 흔들 쌍칼.
func test_calls_bring_spearmen_and_twin_blades_not_waki_gunners() -> void:
	var c := FRAME.calls
	assert_object(c).is_not_null()
	assert_str(String(c.groggy_melee.id)).is_equal("myeong_ashigaru")
	assert_str(String(c.entrance_melee.id)).is_equal("myeong_ashigaru")
	assert_object(c.groggy_gunners).is_null()
	assert_object(c.entrance_gunners).is_null()
	assert_object(c.melee_mix).is_null()
	assert_float(c.fall_back_time).is_equal(0.0)  # 붙박이: 물러서 4초 서 있기 없음
	assert_float(c.fall_back_px).is_equal(0.0)
	var d := _kuru()
	for ph: BossPhaseData in d.phases:
		for m: EnemyData in ph.summon:
			assert_str(String(m.id)).is_equal("myeong_ashigaru")  # 주기 부르기 (BossStaging.rhythm_list)
	# 명량 무대 중장 차례 (BossFrenzyRoar.mid_pool: 무대 elite_group에서 무대 중장 도도를 뺀 것)
	var pool: Array[EnemyData] = [load("res://data/enemies/myeong_shadow.tres"), load("res://data/enemies/my_vice_admiral.tres")]
	assert_str(String(BossFrameCalls.pick_mid(pool, c.frenzy_mid_slot).id)).is_equal("myeong_shadow")
	assert_str(String(BossFrameCalls.pick_mid(pool, c.entrance_mid_slot).id)).is_equal("my_vice_admiral")
	var st := load("res://data/stages/myeongnyang_1597.tres")
	var ids: Array = []
	for w: WaveData in st.waves.waves:
		for m: EnemyData in w.elite_group:
			if m and m.boss_feel and m.id != st.elite.id and not ids.has(String(m.id)):
				ids.append(String(m.id))
	assert_array(ids).is_equal(["myeong_shadow", "my_vice_admiral"])


## 12-14 짧은 싸움: 화포(먼 수, 영웅 자리 표시)만 화면 밖 문을 넘는다 — 칼·갈고리는 그대로 화면 안 문턱.
func test_only_cannon_starts_offscreen() -> void:
	var d := _kuru()
	assert_bool(d.boss_feel.onscreen_free.has("cannon")).is_true()
	assert_int(d.boss_feel.onscreen_free.size()).is_equal(1)
