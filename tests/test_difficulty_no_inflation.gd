extends GdUnitTestSuite
## 난이도 원칙 문 (사용자: 어려움·지옥은 적이 똑똑해지는 것, "수치 올리기 금지" — build/plan/b6_plan.md 2절 4번).
## 보통·어려움·지옥 어느 단계든 우두머리 뽑기(BossDraw.apply)·중간 우두머리 성질(MidBossTraits.apply)을 거친 사본이
## 체력·이동 속도·원래 공격(피해·예고 길이)을 그대로 둔다. 달라지는 것은 더해진 공격(뽑기 묶음·지옥 단계)과 이어치기·성질뿐.

const STAGES := ["hansan_1592", "manchuria_395", "gyeongbokgung_1433", "chochungdo"]
const SEEDS := 12


## 이 데이터의 공격 전부 (바탕·단계, 이어치기 사슬까지).
static func _attacks(d: EnemyData) -> Array[EnemyAttackData]:
	var roots: Array[EnemyAttackData] = []
	if d.attack:
		roots.append(d.attack)
	roots.append_array(d.patterns)
	for ph in d.phases:
		if ph:
			roots.append_array(ph.patterns)
	var out: Array[EnemyAttackData] = []
	for r in roots:
		var a := r
		while a and not out.has(a):
			out.append(a)
			a = a.follow_up
	return out


## 원래 공격의 [피해, 예고] (자원 그대로 비교).
static func _numbers(list: Array[EnemyAttackData]) -> Dictionary:
	var out := {}
	for a in list:
		out[a] = [a.damage, a.windup]
	return out


func test_boss_draw_keeps_hp_speed_and_original_attacks() -> void:
	for id in STAGES:
		var st := load("res://data/stages/%s.tres" % id) as StageTheme
		var boss := st.boss
		var own := _attacks(boss)
		var before := _numbers(own)
		var allowed: Array = own.duplicate()
		if boss.boss_feel and boss.boss_feel.draw_pool:
			for s in boss.boss_feel.draw_pool.skills:
				var a: EnemyAttackData = s
				while a and not allowed.has(a):
					allowed.append(a)
					a = a.follow_up
		if boss.boss_feel and boss.boss_feel.extra_phase:
			for p in boss.boss_feel.extra_phase.patterns:
				var a: EnemyAttackData = p
				while a and not allowed.has(a):
					allowed.append(a)
					a = a.follow_up
		for level in 3:
			for s in SEEDS:
				var c := BossDraw.apply(boss, s, -1, level)
				var tag := "%s L%d seed %d" % [id, level, s]
				assert_int(c.max_hp).override_failure_message(tag + " 체력").is_equal(boss.max_hp)
				assert_float(c.move_speed).override_failure_message(tag + " 이동 속도").is_equal(boss.move_speed)
				for a in _attacks(c):
					assert_bool(allowed.has(a) or _same_as_one(a, allowed)).override_failure_message(tag + " 묶음 밖 공격 " + str(a.resource_path)).is_true()
		for a in own:  # 뽑기는 원본을 바꾸지 않는다
			assert_array(before[a]).override_failure_message(id + " 원래 공격 수치 " + str(a.resource_path)).is_equal([a.damage, a.windup])


func test_mid_boss_traits_keep_hp_speed_damage_windup() -> void:
	var pool := MidBossTraitPool.get_default()
	var all: Array[MidBossTraitData] = []
	all.append_array(pool.melee)
	all.append_array(pool.ranged)
	all.append_array(pool.summoner)
	for id in STAGES:
		var st := load("res://data/stages/%s.tres" % id) as StageTheme
		var d := st.elite
		if d == null:
			continue
		for t in all:
			var one: Array[MidBossTraitData] = [t]
			var nd := MidBossTraits.apply(d, one)
			var tag := "%s %s" % [id, t.label]
			assert_int(nd.max_hp).override_failure_message(tag + " 체력").is_equal(d.max_hp)
			assert_float(nd.move_speed).override_failure_message(tag + " 이동 속도").is_equal(d.move_speed)
			var pairs: Array = [[d.attack, nd.attack]]
			for i in d.patterns.size():
				pairs.append([d.patterns[i], nd.patterns[i]])
			for p in pairs:  # 사슬마다 원래 고리는 같은 차례·같은 수치 (끝에 붙은 것만 성질의 이어치기)
				var a: EnemyAttackData = p[0]
				var b: EnemyAttackData = p[1]
				var n := 0
				while a and n < 8:
					assert_object(b).override_failure_message(tag + " 사슬이 짧아짐").is_not_null()
					if b == null:
						break
					assert_int(b.damage).override_failure_message(tag + " 피해").is_equal(a.damage)
					assert_float(b.windup).override_failure_message(tag + " 예고").is_equal(a.windup)
					a = a.follow_up
					b = b.follow_up
					n += 1


## 똑똑함 따라치기(BossSmartsFollow)는 사슬 고리를 복사한다: 사본도 원래 공격 하나와 저장되는 값(숫자·참거짓·글·벡터·색)이
## 모두 같으면 허용 (수치 안 올림 — 사거리·반경·쿨·제어 값까지, Codex 2026-12-01). 이어치기 고리(follow_up)만 다를 수 있다.
static func _same_as_one(a: EnemyAttackData, allowed: Array) -> bool:
	for x: EnemyAttackData in allowed:
		if _same_values(a, x):
			return true
	return false


const _VALUE_TYPES := [TYPE_INT, TYPE_FLOAT, TYPE_BOOL, TYPE_STRING, TYPE_STRING_NAME, TYPE_VECTOR2, TYPE_VECTOR2I, TYPE_COLOR,
	TYPE_PACKED_FLOAT32_ARRAY, TYPE_PACKED_INT32_ARRAY, TYPE_PACKED_STRING_ARRAY]


static func _same_values(a: EnemyAttackData, b: EnemyAttackData) -> bool:
	for p in a.get_property_list():
		if not (int(p["usage"]) & PROPERTY_USAGE_STORAGE) or not (int(p["type"]) in _VALUE_TYPES):
			continue
		if a.get(p["name"]) != b.get(p["name"]):
			return false
	return true
