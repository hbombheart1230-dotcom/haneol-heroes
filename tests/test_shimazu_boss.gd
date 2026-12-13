extends GdUnitTestSuite
## 노량 우두머리 시마즈 요시히로 (feel/shimazu-boss-v05, 설계 shimazu_boss_12-04.md).
## 쏠 때 서 있지 않음 (구루시마와 같은 규칙): 모든 사격은 겨누며 움직이고(kite > 0) 회복 ≤ 0.4. 제어는 불붙은 널판 막기 하나(wall, 예고 ≥ 0.8),
## 보통은 뽑기 0, 뽑기 넷은 바탕과 금지 짝이 없다. 널판은 영웅 뒤 호에 서서 보스 쪽을 비운다.

const BOSS := "res://tests/data/shimazu_19_2e.tres"  # 옛 시마즈 (12-14 4기술 전): 판자·매복·사격 장치 시험, 4기술은 test_shimazu_four_skills
const LIVE := "res://data/enemies/noryang_shimazu.tres"
const POOL := "res://data/enemies/draw/noryang_shimazu_pool.tres"
const ANY := "res://data/enemies/draw/noryang_shimazu/mud.tres"
const SHOT_RECOVERY_MAX := 0.4


func after_test() -> void:
	BossSim.reset_globals()


static func all_attacks(d: EnemyData) -> Array[EnemyAttackData]:
	var lists: Array = [d.patterns]
	for ph in d.phases:
		lists.append(ph.patterns)
	lists.append(d.boss_feel.extra_phase.patterns)
	lists.append(d.boss_feel.draw_pool.skills)
	var out: Array[EnemyAttackData] = []
	for l in lists:
		for a: EnemyAttackData in l:
			var x := a
			while x and not out.has(x):
				out.append(x)
				x = x.follow_up
	return out


func _find(d: EnemyData, pred: Callable) -> EnemyAttackData:
	for a in all_attacks(d):
		if pred.call(a):
			return a
	return null


func test_every_shot_moves_while_aiming_and_recovers_fast() -> void:
	var shots := all_attacks(load(BOSS) as EnemyData).filter(func(a: EnemyAttackData) -> bool: return a.kind == EnemyAttackData.Kind.SHOOT)
	assert_int(shots.size()).is_greater_equal(5)  # 조총·3연사 셋·거짓 물러나기
	for a: EnemyAttackData in shots:
		assert_float(a.kite_while_aiming).is_greater(0.0)
		assert_float(a.recovery).is_less_equal(SHOT_RECOVERY_MAX)
		assert_float(a.projectile_speed).is_between(650.0, 900.0)


## 스스로 고르는 사격: 붙으면 안 쏘고, 쏜 뒤 이어치기가 있다 (조총 → 베기, 3연사 → 돌진, 거짓 물러나기 → 복병).
func test_free_shots_never_fire_up_close_and_are_followed_up() -> void:
	var d := load(BOSS) as EnemyData
	var lists: Array = [d.patterns]
	for ph in d.phases:
		lists.append(ph.patterns)
	for l in lists:
		for a: EnemyAttackData in l:
			if a.kind == EnemyAttackData.Kind.SHOOT:
				assert_float(a.min_range).is_greater_equal(280.0)
				assert_object(a.follow_up).is_not_null()


func test_one_fair_control_the_plank_wall() -> void:
	var d := load(BOSS) as EnemyData
	var controls := all_attacks(d).filter(func(a: EnemyAttackData) -> bool: return "control" in a.draw_tags)
	assert_int(controls.size()).is_greater_equal(1)
	for c: EnemyAttackData in controls:
		assert_bool("wall" in c.draw_tags).is_true()
		assert_float(c.radius).is_greater(0.0)  # 설 자리 예고 원 (빈 외침만이 아님)
		assert_str(String(c.tip_event)).is_equal("boss_wall")
		assert_float(c.windup).is_greater_equal(0.8)
		assert_float(c.root_time).is_equal(0.0)  # 묶지 않는다: 길만 막는다
		assert_str(c.draw_name).is_empty()
		assert_object(c.spawn_on_strike).is_not_null()
		assert_float(c.spawn_on_strike.lifetime).is_between(0.1, 4.0)
		assert_int(c.spawn_on_strike.max_hp).is_less_equal(90)  # 깰 수 있다
	var pool := d.boss_feel.draw_pool
	assert_object(pool).is_equal(load(POOL))
	assert_int(BossDraw.draws_for(pool, 0)).is_equal(0)
	assert_int(BossDraw.draws_for(pool, 2)).is_equal(2)
	assert_object(BossDraw.apply(d, 5)).is_same(d)
	for s: EnemyAttackData in pool.skills:
		assert_bool("control" in s.draw_tags).is_false()


func test_pool_is_korean_and_never_clashes_with_the_wall() -> void:
	var d := load(BOSS) as EnemyData
	var pool := d.boss_feel.draw_pool
	var names: Array = pool.skills.map(func(a: EnemyAttackData) -> String: return a.draw_name)
	assert_array(names).contains_exactly_in_any_order(["불화살 비", "철포대 줄 세우기", "누각에서 뛰어내리기", "갯벌 진흙 뿌리기"])
	var latin := RegEx.create_from_string("[A-Za-z]")
	for n: String in names:
		assert_object(latin.search(n)).is_null()
	var base := BossDraw.base_attacks(d)
	for s: EnemyAttackData in pool.skills:
		assert_bool(BossDraw.allowed(pool, [], s, base)).is_true()
	for seed in 40:
		assert_int(BossDraw.pick(pool, 2, seed, base).size()).is_equal(2)
	var mud: EnemyAttackData = pool.skills.filter(func(a: EnemyAttackData) -> bool: return a.patch != null)[0]
	assert_bool(mud.patch.color.r < 0.5 and absf(mud.patch.color.r - mud.patch.color.b) < 0.15).is_true()  # 회갈색 (주황·붉은 장판 아님)


func test_planks_rise_behind_the_hero_and_leave_the_boss_side_open() -> void:
	var d := load(BOSS) as EnemyData
	var wall := _find(d, func(a: EnemyAttackData) -> bool: return "wall" in a.draw_tags and a.spawn_count == 3)
	var r := DrawRig.make(self, BOSS, ANY, 300.0)
	var e: Enemy = r[0]
	var p: Player = r[1]
	var sp: EnemySpawner = r[2]
	e.attack.begin_windup(e.global_position, p)
	EnemyActions.plant(e, wall)
	var planks := sp.get_children().filter(func(c: Node) -> bool: return c is Enemy and (c as Enemy).data.id == &"noryang_burning_plank")
	assert_int(planks.size()).is_equal(3)
	var aim := e.attack.aim_dir
	for pk: Enemy in planks:
		var off := pk.global_position - p.global_position
		assert_float(off.normalized().dot(aim)).is_greater(0.1)  # 영웅 뒤(보스 반대쪽)에만


func test_hell_ring_leaves_one_gap_toward_the_boss() -> void:
	var d := load(BOSS) as EnemyData
	var ring := _find(d, func(a: EnemyAttackData) -> bool: return "wall" in a.draw_tags and a.spawn_count == 6)
	assert_object(ring).is_not_null()
	assert_float(ring.spawn_arc).is_less(360.0)
	var r := DrawRig.make(self, BOSS, ANY, 300.0)
	var e: Enemy = r[0]
	var p: Player = r[1]
	var sp: EnemySpawner = r[2]
	e.attack.begin_windup(e.global_position, p)
	EnemyActions.plant(e, ring)
	var planks := sp.get_children().filter(func(c: Node) -> bool: return c is Enemy and (c as Enemy).data.id == &"noryang_burning_plank")
	assert_int(planks.size()).is_equal(6)
	var to_boss := (e.global_position - p.global_position).normalized()
	for pk: Enemy in planks:  # 보스 쪽 50° 안에는 널판이 없다 (빠져나갈 길 — 다른 틈보다 넓다)
		assert_float((pk.global_position - p.global_position).normalized().dot(to_boss)).is_less(cos(deg_to_rad(50.0)))
	assert_object(ring.follow_up).is_not_null()  # 고리 → 돌진 3연


func test_feint_springs_ambushers_on_both_sides_of_the_chase() -> void:
	var d := load(BOSS) as EnemyData
	var feint := _find(d, func(a: EnemyAttackData) -> bool: return a.kind == EnemyAttackData.Kind.SHOOT and a.follow_up and a.follow_up.spawn_on_strike != null)
	assert_object(feint).is_not_null()
	assert_float(feint.kite_while_aiming).is_greater_equal(1.5)  # 크게 물러난다
	var r := DrawRig.make(self, BOSS, ANY, 300.0)
	var e: Enemy = r[0]
	var p: Player = r[1]
	var sp: EnemySpawner = r[2]
	var before := sp.get_child_count()
	e.attack.begin_windup(e.global_position, p)
	EnemyActions.plant(e, feint.follow_up)
	var spawned := sp.get_children().slice(before).filter(func(c: Node) -> bool: return c is Enemy)
	assert_int(spawned.size()).is_equal(2)
	var side := e.attack.aim_dir.orthogonal()
	var s0 := ((spawned[0] as Enemy).global_position - p.global_position).dot(side)
	var s1 := ((spawned[1] as Enemy).global_position - p.global_position).dot(side)
	assert_bool(s0 * s1 < 0.0).is_true()  # 한 명씩 양옆


func test_look_is_its_own_file_and_anims_exist() -> void:
	var d := load(LIVE) as EnemyData
	assert_str(d.sprite_sheet.resource_path).is_equal("res://assets/sprites/noryang_shimazu/noryang_shimazu.tres")
	for a in all_attacks(d):
		assert_bool(a.anim in d.sprite_sheet.anim_names).override_failure_message("anim %s" % a.anim).is_true()
