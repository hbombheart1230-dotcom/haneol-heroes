extends GdUnitTestSuite
## 간판 기술 어려움·지옥판 (BossLevels, AttackLevelData): 보통은 원본 그대로, 어려움·지옥은 사본만 키운다.
## 한산 갈고리 = 중력장 (끌어옴 220 → 300 · 380, 사용자 2026-12-02 "중력장은 더 크고").

const HANSAN := preload("res://data/enemies/waegun_commander.tres")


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
	assert_object(BossLevels.apply(HANSAN, 0)).is_same(HANSAN)


func test_hook_grows_by_level_without_touching_the_original() -> void:
	var before: Array = []
	for h: EnemyAttackData in _hooks(HANSAN):
		before.append(h.pull_distance)
	assert_int(before.size()).is_greater(0)
	var hard := BossLevels.apply(HANSAN, 1)
	var hell := BossLevels.apply(HANSAN, 2)
	for h: EnemyAttackData in _hooks(hard):
		assert_float(h.pull_distance).is_equal_approx(300.0, 2.0)
		assert_float(h.trigger_range).is_equal_approx(h.length, 0.5)
	for h: EnemyAttackData in _hooks(hell):
		assert_float(h.pull_distance).is_equal_approx(380.0, 2.0)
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
			if x.follow_up:
				var key := x.follow_up.resource_path if x.follow_up.resource_path != "" else str(x.follow_up.get_instance_id())
				seen[key] = true
	# 같은 이어치기를 둘이 가리키면 사본도 하나 — 원본과 같은 가짓수
	var orig := {}
	for l in [HANSAN.patterns] + HANSAN.phases.map(func(ph): return ph.patterns):
		for a in l:
			if (a as EnemyAttackData).follow_up:
				orig[(a as EnemyAttackData).follow_up.get_instance_id()] = true
	assert_int(seen.size()).is_equal(orig.size())
