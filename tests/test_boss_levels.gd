extends GdUnitTestSuite
## 간판 기술 어려움·지옥판 (BossLevels, AttackLevelData): 보통은 원본 그대로, 어려움·지옥은 사본만 키운다.
## 한산 갈고리 = 중력장 (끌어옴 원본의 1.36·1.73배 — 처음 220 → 300 · 380, 사용자 2026-12-02 "중력장은 더 크고").

const HANSAN := preload("res://data/enemies/waegun_commander.tres")


## 대장 결정타(BossCommit)는 끄고 이 장치만 본다 (결정타는 test_boss_commit).
var _commit_was: bool


func before() -> void:
	_commit_was = CommitSwitchData.get_default().enabled
	CommitSwitchData.get_default().enabled = false


func after() -> void:
	CommitSwitchData.get_default().enabled = _commit_was


func _hooks(d: EnemyData) -> Array:
	var out: Array = []
	var lists: Array = [d.patterns]
	for ph in d.phases:
		lists.append((ph as BossPhaseData).patterns)
	for l in lists:
		for a in l:
			var x: EnemyAttackData = a
			while x:
				if x.kind == EnemyAttackData.Kind.PULL and not out.has(x):
					out.append(x)
				x = x.follow_up
	return out


func test_normal_is_the_original() -> void:
	var u := UnframedBoss.of(HANSAN)  # 보스 틀 와키자카는 보통에도 피한 자리 이어치기만 붙은 사본 (test_boss_frame_levers)
	assert_object(BossDebuff.fit(u, 0)).is_same(u)
	assert_array(BossLevels.apply(u, 0).patterns.map(func(a: EnemyAttackData) -> String: return a.move_name)).is_equal(u.patterns.map(func(a: EnemyAttackData) -> String: return a.move_name))  # 쇠사슬 둘째 베기만 보통에서 뗀 사본 (12-23)


func test_hook_grows_by_level_without_touching_the_original() -> void:
	var before: Array = []
	for h: EnemyAttackData in _hooks(HANSAN):
		before.append(h.pull_distance)
	assert_int(before.size()).is_greater(0)
	var hard := BossLevels.apply(HANSAN, 1)
	var hell := BossLevels.apply(HANSAN, 2)
	# 끌어옴은 원본 × 단계 배율 (원본 220 → 와키자카 440, 메인 12-11 "끌기 ×2"; 배율은 그대로 1.36·1.73 = 예전 300·380)
	var orig: Array = _hooks(HANSAN)
	for j in _hooks(hard).size():
		var h: EnemyAttackData = _hooks(hard)[j]
		var o: EnemyAttackData = orig[j]
		assert_float(h.pull_distance).is_equal_approx(o.pull_distance * AttackLevelData.at(o.level_up.pull_by_level, 1), 0.5)
		assert_float(h.pull_distance / o.pull_distance).is_equal_approx(300.0 / 220.0, 0.01)
		assert_float(h.trigger_range).is_equal_approx(h.length, 0.5)
	for j in _hooks(hell).size():
		var h: EnemyAttackData = _hooks(hell)[j]
		var o: EnemyAttackData = orig[j]
		assert_float(h.pull_distance / o.pull_distance).is_equal_approx(380.0 / 220.0, 0.01)
		assert_float(h.width).is_equal_approx(110.0, 1.0)
	var i := 0
	for h: EnemyAttackData in _hooks(HANSAN):
		assert_float(h.pull_distance).is_equal(before[i])  # 원본 .tres는 그대로
		i += 1


func test_windup_and_damage_stay() -> void:
	var hell := BossLevels.apply(HANSAN, 2)
	var a := _hooks(HANSAN)
	var b := _hooks(hell)
	for k in a.size():
		assert_float((b[k] as EnemyAttackData).windup).is_equal((a[k] as EnemyAttackData).windup)
		assert_int((b[k] as EnemyAttackData).damage).is_equal((a[k] as EnemyAttackData).damage)


func test_shared_follow_up_stays_one_copy() -> void:
	var hell := BossLevels.apply(HANSAN, 2)
	var seen := {}
	var lists: Array = [hell.patterns]
	for ph in hell.phases:
		lists.append((ph as BossPhaseData).patterns)
	for l in lists:
		for a in l:
			var x: EnemyAttackData = a
			if x.follow_up and x.chain_repeat and x.level_up and not x.level_up.repeat_by_level.is_empty():
				continue  # 지옥 '한 번 더'(repeat_by_level)가 새로 이은 것은 원본에 없다 (한산 일제 사격, test_boss_ranged가 본다)
			if x.follow_up:
				var key := x.follow_up.resource_path if x.follow_up.resource_path != "" else str(x.follow_up.get_instance_id())
				seen[key] = true
	# 같은 이어치기를 둘이 가리키면 사본도 하나 — 원본과 같은 가짓수
	var orig := {}
	for l in [HANSAN.patterns] + HANSAN.phases.map(func(ph): return ph.patterns):
		for a in l:
			if (a as EnemyAttackData).follow_up:
				orig[(a as EnemyAttackData).follow_up.get_instance_id()] = true
			var u := (a as EnemyAttackData).level_up  # 어려움 읽는 수: 피한 자리 이어 치기 (follow_by_level, 홑 공격에 하나 더)
			if u and (a as EnemyAttackData).follow_up == null and u.follow_by_level.size() > 2 and u.follow_by_level[2]:
				orig[u.follow_by_level[2].get_instance_id()] = true
	assert_int(seen.size()).is_equal(orig.size())


## 만주 대시: 말 돌진 길이·밀치기가 오른다 (지옥은 돌진도 빠르게).
func test_manchu_dash_grows() -> void:
	var m := preload("res://data/enemies/boss_general.tres")
	var hell := BossLevels.apply(m, 2)
	var grew := 0
	for l in [hell.patterns] + hell.phases.map(func(ph): return ph.patterns):
		for a: EnemyAttackData in l:
			var x := a
			while x:
				if x.level_up and x.kind == EnemyAttackData.Kind.CHARGE:
					assert_float(x.length).is_greater_equal(450.0)
					if x.push_distance > 0.0:
						assert_float(x.push_distance).is_greater_equal(430.0)
					grew += 1
				x = x.follow_up
	assert_int(grew).is_greater(0)


## 경복궁 무게추: 벽 쌍이 늘고 상한도 같이.
func test_gyeong_weight_adds_wall_pairs() -> void:
	var g := preload("res://data/enemies/jurchen_chieftain.tres")
	var hard := BossLevels.apply(g, 1)
	for a: EnemyAttackData in hard.patterns:
		if a.path_walls:
			assert_int(a.path_wall_count).is_equal(4)
			assert_int(a.path_wall_cap).is_greater_equal(a.path_wall_count * 2)


## 초충도 독 (12-23 혀로 삼키기): 어려움부터 뱉어진 자리에 독 늪, 보통은 빈 땅.
func test_frog_spits_into_poison_from_hard() -> void:
	var f := preload("res://data/enemies/cc_frog.tres")
	var n := 0
	for a: EnemyAttackData in f.patterns:
		if a.debuff:
			assert_int(a.debuff.spit_patch_from).is_equal(1)
			assert_float(a.debuff.spit_patch.hurt_frac).is_greater(0.0)
			n += 1
	assert_int(n).is_equal(1)


## 독 늪 (hurt_frac): 밟고 있으면 hurt_every초마다 최대 체력 비율만큼 깎인다. 무적이 걸리지 않는다 (풀불 화상처럼).
func test_poison_patch_ticks_without_invulnerability() -> void:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	add_child(p)
	p.set_physics_process(false)
	var holder: Node2D = auto_free(Node2D.new())
	add_child(holder)
	var d := GroundPatchData.new()
	d.hurt_frac = 0.05
	d.hurt_every = 0.5
	d.duration = 5.0
	p.global_position = Vector2(10, 0)
	var g := GroundPatch.lay(holder, d, Vector2.ZERO, p, holder)
	var before := p.health.current
	g._physics_process(0.05)
	assert_int(p.health.current).is_equal(before - roundi(p.health.max * 0.05))
	assert_bool(p.is_invulnerable()).is_false()
	g._physics_process(0.1)
	assert_int(g.hurt_ticks).is_equal(1)  # 0.5초 안엔 한 번
	g._physics_process(0.45)
	assert_int(g.hurt_ticks).is_equal(2)
