extends GdUnitTestSuite
## 우두머리 무작위 기술 뽑기 (BossDraw·BossDrawPool, B2) 부품과 한산 묶음 넷 (대나무 방패벽·화약 단지·불배 흘려보내기·쇠사슬 올가미):
## 판 씨앗으로 고정 뽑기, 제어 상한·금지 짝, 사본에만 더함, 처음 쓸 때 외침 + 예고 +0.3초, 함께 터지는 표시(BossMark),
## 묶기(CcGuard.root, 내닫기로 풀림), 방패 둘 세우기 + 수명.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const YI := preload("res://data/heroes/yi_sun_sin.tres")
const COMMANDER := "res://data/enemies/waegun_commander.tres"
const POOL := "res://data/enemies/draw/hansan_pool.tres"
const DT := 1.0 / 60.0


func after_test() -> void:
	BossBreak.DATA.set("enabled", true)
	Enemy.ai_data().boss_windup_stun_keep = 0.0
	BossSim.reset_globals()


static func _atk(tags: PackedStringArray, name: String) -> EnemyAttackData:
	var a := EnemyAttackData.new()
	a.draw_tags = tags
	a.draw_name = name
	return a


func test_hansan_pool_has_four_korean_skills_and_draws_nothing_by_default() -> void:
	var pool := load(POOL) as BossDrawPool
	assert_int(pool.skills.size()).is_equal(4)
	assert_int(BossDraw.draws_for(pool, 0)).is_equal(0)  # 보통 = 지금 그대로
	assert_int(BossDraw.draws_for(pool, 1)).is_equal(1)  # 어려움
	assert_int(BossDraw.draws_for(pool, 2)).is_equal(3)  # 똑똑함 2 = 어려움 1칸 (사다리 '가' 2026-12-01: 뽑기 3)
	assert_int(BossDraw.draws_for(pool, 4)).is_equal(4)
	assert_int(pool.max_control).is_equal(1)
	assert_float(pool.first_windup_extra).is_equal_approx(0.3, 0.001)
	var names: Array = pool.skills.map(func(a: EnemyAttackData) -> String: return a.draw_name)
	assert_array(names).contains_exactly_in_any_order(["대나무 방패벽", "화약 단지", "불배 흘려보내기", "쇠사슬 올가미"])
	var latin := RegEx.create_from_string("[A-Za-z]")
	for n: String in names:
		assert_object(latin.search(n)).is_null()  # 화면 글은 한국어만
	var boss := load(COMMANDER) as EnemyData
	assert_object(boss.boss_feel.draw_pool).is_equal(pool)
	assert_object(BossDraw.apply(boss, 7)).is_same(boss)  # 보통(단계 0) → 원본 그대로
	assert_int(BossDraw.picks_of(BossDraw.apply(boss, 7, -1, 1)).size()).is_equal(1)  # 어려움 1
	assert_int(BossDraw.picks_of(BossDraw.apply(boss, 7, -1, 2)).size()).is_between(2, 3)  # 똑똑함 2: 셋 (금지 짝이면 덜 찰 수 있음)


func test_pick_is_fixed_by_seed_and_keeps_rules() -> void:
	var pool := load(POOL) as BossDrawPool
	for s in 40:
		var a := BossDraw.pick(pool, 2, s)
		assert_array(a).is_equal(BossDraw.pick(pool, 2, s))  # 같은 씨앗 = 같은 뽑기
		assert_int(a.size()).is_equal(2)
		var names := a.map(func(x: EnemyAttackData) -> String: return x.draw_name)
		assert_bool("쇠사슬 올가미" in names and "화약 단지" in names).is_false()  # 묶기 + 여러 자리 금지
	var seen := {}
	for s in 40:
		seen[BossDraw.pick(pool, 1, s)[0].draw_name] = true
	assert_int(seen.size()).is_equal(4)  # 씨앗마다 달라 넷 다 나온다


func test_control_cap_and_forbidden_pairs() -> void:
	var pool := BossDrawPool.new()
	pool.skills = [_atk(["control", "pull"], "가"), _atk(["control", "root"], "나"), _atk(["wall"], "다"), _atk(["field"], "라"), _atk(["field"], "마")]
	for s in 30:
		var a := BossDraw.pick(pool, 3, s)
		var controls := a.filter(func(x: EnemyAttackData) -> bool: return "control" in x.draw_tags).size()
		var fields := a.filter(func(x: EnemyAttackData) -> bool: return "field" in x.draw_tags).size()
		var names := a.map(func(x: EnemyAttackData) -> String: return x.draw_name)
		assert_int(controls).is_less_equal(1)
		assert_int(fields).is_less_equal(1)
		assert_bool("가" in names and "다" in names).is_false()  # 벽 + 당기기 금지


func test_apply_adds_picks_to_a_copy_in_every_phase() -> void:
	var boss := ResourceLoader.load(COMMANDER, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData
	var base_n := boss.patterns.size()
	var ph_n: Array = boss.phases.map(func(p: BossPhaseData) -> int: return p.patterns.size())
	var c := BossDraw.apply(boss, 3, 1)
	assert_object(c).is_not_same(boss)
	assert_int(c.patterns.size()).is_equal(base_n + 1)
	assert_int(boss.patterns.size()).is_equal(base_n)  # 원본 그대로
	for i in c.phases.size():
		if not boss.phases[i].patterns.is_empty():
			assert_int(c.phases[i].patterns.size()).is_equal(ph_n[i] + 1)
		assert_int(boss.phases[i].patterns.size()).is_equal(ph_n[i])
	assert_int(BossDraw.picks_of(c).size()).is_equal(1)
	assert_int(BossDraw.picks_of(boss).size()).is_equal(0)
	var curve := load("res://data/difficulty/curve.tres") as DifficultyCurve
	assert_int(BossDraw.picks_of(curve.scaled(c, 2)).size()).is_equal(1)  # 단계 배율 사본에서도 알아본다


func test_first_use_shouts_once_and_lengthens_the_telegraph() -> void:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = YI
	add_child(p)
	p.set_physics_process(false)
	var d := load("res://data/enemies/draw/hansan/powder_jars.tres") as EnemyAttackData
	var a := EnemyAttack.new(d)
	a.first_use[d.draw_name] = 0.3
	var calls: Array = []
	a.on_first_use = func(x: EnemyAttackData) -> void: calls.append(x.draw_name)
	a.begin_windup(Vector2.ZERO, p)
	assert_float(a.windup_left()).is_equal_approx(d.windup + 0.3, 0.001)
	assert_float(a.windup_ratio()).is_equal_approx(0.0, 0.001)
	a.cancel()
	a.begin_windup(Vector2.ZERO, p)
	assert_float(a.windup_left()).is_equal_approx(d.windup, 0.001)  # 두 번째부터는 그대로
	assert_array(calls).is_equal(["화약 단지"])


func _rig(attack_path: String, gap: float) -> Array:
	return DrawRig.make(self, COMMANDER, attack_path, gap)


func test_powder_jars_blast_around_the_hero_and_a_dash_dodges() -> void:
	var r := _rig("res://data/enemies/draw/hansan/powder_jars.tres", 300.0)
	var e: Enemy = r[0]
	var p: Player = r[1]
	var sp: EnemySpawner = r[2]
	e.attack.begin_windup(e.global_position, p)
	var marks := BossMark.spawn(e)
	assert_int(marks.size()).is_equal(2)
	for m in marks:
		assert_float(m.global_position.distance_to(p.global_position)).is_equal_approx(190.0, 1.0)
		assert_bool(m.contains(p.global_position)).is_false()
	var m0: BossMark = marks[0]
	p.global_position = m0.global_position  # 한 표시 안으로 걸어 들어감
	for i in 10:
		for m in marks:
			m._physics_process(DT)
	assert_bool(m0.struck).is_false()  # 스스로는 안 친다: 주인 공격이 칠 때 함께
	BossMark.fire(e)
	assert_bool(m0.struck).is_true()
	assert_bool(m0.hit).is_true()
	assert_int(p.health.current).is_less(p.health.max)
	assert_object(sp).is_not_null()


func test_fire_ship_lane_runs_across_the_hero() -> void:
	var r := _rig("res://data/enemies/draw/hansan/fire_ship.tres", 300.0)
	var e: Enemy = r[0]
	var p: Player = r[1]
	e.attack.begin_windup(e.global_position, p)
	var marks := BossMark.spawn(e)
	assert_int(marks.size()).is_equal(1)
	var m: BossMark = marks[0]
	assert_bool(m.contains(p.global_position)).is_true()
	assert_bool(m.contains(p.global_position + Vector2(600, 0))).is_true()  # 보스→영웅(세로)에 가로인 긴 띠
	assert_bool(m.contains(p.global_position + Vector2(0, 120))).is_false()  # 위아래로 조금 비키면 피한다


func test_chain_snare_roots_until_a_dash_and_guard_blocks_a_second() -> void:
	var g := CcGuard.new()
	var a := Object.new()
	var b := Object.new()
	assert_bool(g.root(a, 0.8, 3.0)).is_true()
	assert_bool(g.rooted()).is_true()
	assert_bool(g.root(b, 0.8, 3.0)).is_false()  # 버팀 중엔 누구의 묶기도 안 걸림
	g.free_root()  # 내닫기
	assert_bool(g.rooted()).is_false()
	var g2 := CcGuard.new()
	g2.root(a, 0.8, 3.0)
	g2.tick(0.9)
	assert_bool(g2.rooted()).is_false()  # 0.8초면 풀린다
	a.free()
	b.free()
	var snare := load("res://data/enemies/draw/hansan/chain_snare.tres") as EnemyAttackData
	assert_float(snare.root_time).is_equal_approx(0.8, 0.001)
	assert_bool("control" in snare.draw_tags).is_true()


func test_bamboo_wall_plants_two_shields_with_a_gap_that_vanish() -> void:
	var r := _rig("res://data/enemies/draw/hansan/bamboo_wall.tres", 300.0)
	var e: Enemy = r[0]
	var p: Player = r[1]
	var sp: EnemySpawner = r[2]
	e.attack.begin_windup(e.global_position, p)
	EnemyActions.plant(e, e.attack.data)
	var shields := sp.get_children().filter(func(c: Node) -> bool: return c is Enemy and (c as Enemy).data.id == &"hansan_bamboo_shield")
	assert_int(shields.size()).is_equal(2)
	var a: Enemy = shields[0]
	var b: Enemy = shields[1]
	assert_float(a.global_position.distance_to(b.global_position)).is_equal_approx(200.0, 1.0)
	assert_float(absf(a.global_position.y - b.global_position.y)).is_less(1.0)  # 보스→영웅(세로)에 가로로 나란히
	var lives := sp.get_children().filter(func(c: Node) -> bool: return c is Lifetime)
	assert_int(lives.size()).is_equal(2)
	for l: Lifetime in lives:
		l._physics_process(6.1)
	assert_bool(a.is_queued_for_deletion()).is_true()
	assert_bool(b.is_queued_for_deletion()).is_true()


func test_marks_vanish_without_striking_when_the_owner_is_cancelled_or_dies() -> void:
	var r := _rig("res://data/enemies/draw/hansan/powder_jars.tres", 300.0)
	var e: Enemy = r[0]
	var p: Player = r[1]
	e.attack.begin_windup(e.global_position, p)
	var marks := BossMark.spawn(e)
	p.global_position = marks[0].global_position
	e.attack.cancel()  # 기절·끊김
	for m in marks:
		m._physics_process(DT)
		assert_bool(m.is_queued_for_deletion()).is_true()
		assert_bool(m.hit).is_false()
	assert_int(p.health.current).is_equal(p.health.max)
	var r2 := _rig("res://data/enemies/draw/hansan/fire_ship.tres", 300.0)
	var e2: Enemy = r2[0]
	e2.attack.begin_windup(e2.global_position, r2[1])
	var lane: BossMark = BossMark.spawn(e2)[0]
	e2.health.current = 0  # 죽음
	lane._physics_process(DT)
	assert_bool(lane.is_queued_for_deletion()).is_true()


func test_marks_vanish_when_a_stunned_boss_keeps_its_windup() -> void:
	BossBreak.DATA.set("enabled", false)  # 옛 우두머리 기절 규칙을 본다 (무력화 끔, after_test가 되돌림 — 새 규칙은 test_boss_break)
	var r := _rig("res://data/enemies/draw/hansan/powder_jars.tres", 300.0)
	var e: Enemy = r[0]
	var p: Player = r[1]
	e.attack.begin_windup(e.global_position, p)
	var marks := BossMark.spawn(e)
	p.global_position = marks[0].global_position
	Enemy.ai_data().boss_windup_stun_keep = 1.0  # 예고 중 기절을 남기는 값일 때 (기본 0은 예고 중 기절을 버린다, test_boss_windup_no_stop)
	e.stun(1.0)  # 보스는 기절해도 예고가 끊기지 않는다
	assert_int(e.attack.state).is_equal(EnemyAttack.State.WINDUP)
	for m in marks:
		m._physics_process(DT)
		assert_bool(m.is_queued_for_deletion()).is_true()
	BossMark.fire(e)  # 기절이 풀려 예고가 다시 쳐도 표시는 이미 사라졌다
	for m in marks:
		assert_bool(m.hit).is_false()
	assert_int(p.health.current).is_equal(p.health.max)


func test_level_comes_from_run_config_and_seed_leaves_global_random_alone() -> void:
	var m := Node.new()
	seed(1234)
	var before := randi()
	seed(1234)
	BossDraw.new_seed(m)
	assert_int(randi()).is_equal(before)  # 전역 무작위를 쓰지 않는다
	assert_int(BossDraw.level_of(m)).is_equal(0)  # 판 설정이 없으면 보통
	m.free()


## 바탕 장치 ↔ 뽑기 금지 짝 (0.4.4, 사용자 확정): 바탕 공격의 draw_tags와 금지 짝인 기술은 뽑지 않는다. tags 없는 바탕은 예전 그대로.
func test_base_device_tags_block_forbidden_draws() -> void:
	var pool := BossDrawPool.new()
	pool.forbidden = ["control+control", "wall+pull", "root+multi"]
	pool.skills = [_atk(["wall"], "가"), _atk(["control", "root"], "나"), _atk(["multi"], "다"), _atk(["lane"], "라")]
	var hook := EnemyAttackData.new()  # 바탕 장치: 뽑기 이름 없음, 꼴만
	hook.draw_tags = ["control", "pull"]
	for s in 20:
		var got: Array = BossDraw.pick(pool, 4, s, [hook]).map(func(a: EnemyAttackData) -> String: return a.draw_name)
		assert_array(got).contains_exactly_in_any_order(["다", "라"])  # 벽(wall+pull)·묶기(control+control) 빠짐
		assert_int(BossDraw.pick(pool, 4, s).size()).is_greater_equal(3)  # 바탕 없이 부르면 예전 규칙만
	var plain := EnemyAttackData.new()  # tags 없는 바탕 (지금 네 우두머리) → 막지 않음
	assert_bool(BossDraw.allowed(pool, [], pool.skills[0], [plain])).is_true()
	# apply는 바탕·단계·이어치기 공격을 모두 바탕으로 넘긴다 (뽑기 기술은 빼고)
	var boss := EnemyData.new()
	boss.is_boss = true
	var cut := EnemyAttackData.new()
	var combo := EnemyAttackData.new()
	combo.draw_tags = ["control", "pull"]
	combo.follow_up = cut
	var ph := BossPhaseData.new()
	ph.patterns = [combo]
	boss.phases = [ph]
	boss.patterns = [cut]
	var base := BossDraw.base_attacks(boss)
	assert_array(base).contains_exactly_in_any_order([cut, combo])
	boss.boss_feel = BossFeelData.new()
	boss.boss_feel.draw_pool = pool
	for s in 10:
		for a in BossDraw.picks_of(BossDraw.apply(boss, s, 4)):
			assert_str((a as EnemyAttackData).draw_name).is_not_equal("가").is_not_equal("나")
