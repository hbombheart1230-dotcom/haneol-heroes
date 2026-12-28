extends GdUnitTestSuite
## 어려움(똑똑함 2)부터 압박형 똑똑함 (사용자 2026-12-01 사다리 '가'): 수치는 그대로,
##  - 전장마다 3·5·6물결에 원거리 대형 하나씩 더 (WaveData.smarts_formations, from 2)
##  - 우두머리 자기 이어치기 끝에 한 고리 더 (BossFeelData.smarts_follow, BossSmartsFollow)

const STAGES := ["hansan_1592", "manchuria_395", "gyeongbokgung_1433", "chochungdo"]
const BOSSES := ["waegun_commander", "boss_general", "jurchen_chieftain", "cc_frog"]


## 전장마다 3·5·6물결에 똑똑함 2부터 대형이 더해지고, 1 이하(자기·원정 보통)에서는 그대로.
func test_every_stage_adds_late_formations_from_smarts_two() -> void:
	for id in STAGES:
		var st := load("res://data/stages/%s.tres" % id) as StageTheme
		var added := 0
		for i in st.waves.waves.size():
			var w: WaveData = st.waves.waves[i]
			assert_int(w.formations_at(1).size()).override_failure_message("%s w%d" % [id, i + 1]).is_equal(w.formations.size())
			var extra := w.formations_at(2).size() - w.formations.size()
			if extra > 0:
				assert_int(i + 1).override_failure_message("%s w%d" % [id, i + 1]).is_between(3, 6)
				assert_bool(w.elite_last).is_false()  # 중장 물결에는 안 더한다
				for f: FormationData in w.smarts_formations:
					assert_object(f.member).is_not_null()
			added += extra
		assert_int(added).override_failure_message(id).is_greater_equal(2)


## 우두머리 사본: 똑똑함 2부터 이어치기 사슬 끝에 smarts_follow가 붙고 (붙을 수 있는 사슬만), 고리마다 꼴이 바뀐다. 원본·똑똑함 1은 그대로.
func test_boss_chains_get_one_more_link_from_smarts_two() -> void:
	for id in BOSSES:
		var boss := load("res://data/enemies/%s.tres" % id) as EnemyData
		var tail := boss.boss_feel.smarts_follow
		if boss.boss_feel.frame:  # 와키자카 기술 4개 (12-13): 사슬은 3연 베기(되풀이)뿐 — 꼬리 없음, 어려움·지옥은 뽑기로
			assert_object(tail).is_null()
			continue
		assert_object(tail).override_failure_message(id).is_not_null()
		var before := _longest(boss)
		var low := BossDraw.apply(boss, 3, 0, 1, 0)
		assert_int(_longest(low)).override_failure_message(id).is_equal(before)
		var hard := BossDraw.apply(boss, 3, 0, 2, 1)
		assert_int(_longest(hard)).override_failure_message(id).is_greater_equal(before)
		assert_int(_tails(low, tail)).override_failure_message(id).is_equal(_tails(boss, tail))
		assert_int(_longest(boss)).override_failure_message(id + " 원본").is_equal(before)
		assert_int(_tails(hard, tail)).override_failure_message(id).is_greater(_tails(boss, tail))  # 새로 붙은 사슬이 있다
		for a in _chains(hard):
			var x: EnemyAttackData = a
			while x and x.follow_up and not x.chain_repeat:
				assert_int(int(x.follow_up.kind)).override_failure_message(id).is_not_equal(int(x.kind))
				x = x.follow_up


static func _chains(d: EnemyData) -> Array:
	var out: Array = []
	out.append_array(d.patterns)
	for ph in d.phases:
		if ph:
			out.append_array(ph.patterns)
	return out


static func _len(a: EnemyAttackData) -> int:
	var n := 0
	var seen := {}
	while a and not seen.has(a):
		seen[a] = true
		n += 1
		a = a.follow_up
	return n


static func _longest(d: EnemyData) -> int:
	var m := 0
	for a in _chains(d):
		if a and not (a as EnemyAttackData).chain_repeat:
			m = maxi(m, _len(a))
	return m


## 사슬 끝이 tail인 사본 수.
static func _tails(d: EnemyData, tail: EnemyAttackData) -> int:
	var n := 0
	for a in _chains(d):
		var x: EnemyAttackData = a
		while x and x.follow_up:
			x = x.follow_up
		if x == tail and a != tail:
			n += 1
	return n
