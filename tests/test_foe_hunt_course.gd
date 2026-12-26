extends GdUnitTestSuite
## 적장 사냥의 차례 (FoeHuntCourse·FoeHunt, 사용자 12-26 "보통 쭉 나오고 어려움 지옥으로 계속 이어지게"):
## 몸풀기 → 보통 열둘 → 어려움 열둘 + 중장 → 지옥 둘씩 여섯 번 → 끝없이. 난이도마다 열두 대장이 한 번씩, 뒤로 갈수록 기술이 는다.

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]


func after_test() -> void:
	FoeHunt.stop()
	GameSettings.stage_picked = false


func _setup(seed_: int) -> Array:
	var hs: Array = HEROES.map(func(h: String) -> HeroData: return load("res://data/heroes/%s.tres" % h))
	var have: Array = FoeHuntIndex.get_default().stages.keys().map(func(k: String) -> StringName: return StringName(k))
	assert_bool(FoeHunt.setup(hs[0], hs, have, seed_)).is_true()
	return have


## 순서와 모양: [단계, 난이도, 대장 수, 중장 수, 추가 기술].
func test_the_course_in_order() -> void:
	var d := FoeHunt.data()
	var want: Array = [[0, 0, 0, 1, 0], [0, 0, 0, 2, 0]]
	for i in 12:
		want.append([1, 0, 1, 0, 0])
	for i in 12:
		want.append([2, 1, 1, 1, 1])
	for i in 6:
		want.append([3, 2, 2, 0, 2])
	assert_int(FoeHuntCourse.length(d)).is_equal(want.size())
	for i in 4:
		want.append([4, 2, 2, 1, 3])
	for i in want.size():
		var f := FoeHuntCourse.fight(i, d)
		assert_array([f["leg"], f["level"], f["bosses"], f["mids"], f["draws"]]).override_failure_message("%d번째" % i).is_equal(want[i])
		assert_bool(f["opens"]).override_failure_message("%d번째" % i).is_equal(i == 14 or i == 26)  # 난이도가 바뀌는 싸움에서만 '어려움'·'지옥'


## 끝없는 구간: 추가 기술이 셋이 될 때까지는 곱하지 않고, 그 뒤 싸움마다 하나씩.
func test_numbers_grow_only_after_every_skill_is_out() -> void:
	var d := FoeHunt.data()
	var n := FoeHuntCourse.length(d)
	for i in n + 1:
		assert_int(FoeHuntCourse.fight(i, d)["over"]).is_equal(0)
	for k in 5:
		assert_int(FoeHuntCourse.fight(n + k, d)["over"]).is_equal(k)


## 난이도마다 열두 대장이 한 번씩. 한 싸움에 같은 적장이 둘 서지 않는다. 같은 씨앗이면 같은 차례.
func test_every_leg_shows_each_commander_once() -> void:
	for seed_ in [1, 7, 99]:
		_setup(seed_)
		var legs := {}
		var mids_seen := {}
		for i in 60:
			var g := FoeHunt.rung(i)
			var why := "seed %d 싸움 %d" % [seed_, i]
			var bs: Array = g["bosses"]
			var ms: Array = g["mids"]
			for k in bs.size():
				assert_int(bs.find(bs[k])).override_failure_message(why).is_equal(k)
				(legs.get_or_add(g["leg"], []) as Array).append(bs[k])
			for k in ms.size():
				assert_int(ms.find(ms[k])).override_failure_message(why).is_equal(k)
				assert_bool(bs.has(FoeHunt._mid_home[ms[k]])).override_failure_message(why + " 대장과 같은 전장 중장").is_false()
				mids_seen[ms[k]] = true
			assert_str(String(g["host"])).override_failure_message(why).is_equal(String(bs[0] if not bs.is_empty() else FoeHunt._mid_home[ms[0]]))
		for leg in [FoeHuntCourse.Leg.NORMAL, FoeHuntCourse.Leg.HARD, FoeHuntCourse.Leg.HELL]:
			var once := {}
			for b in legs[leg]:
				once[b] = true
			assert_int((legs[leg] as Array).size()).is_equal(12)
			assert_int(once.size()).override_failure_message("seed %d 단계 %d: %s" % [seed_, leg, legs[leg]]).is_equal(12)
		assert_int(mids_seen.size()).is_greater_equal(25)
		var again := JSON.stringify(FoeHunt.rungs)
		_setup(seed_)
		FoeHunt.rung(59)
		assert_str(JSON.stringify(FoeHunt.rungs)).is_equal(again)


## 난이도는 차례가 정한다: 시작은 늘 보통, 넘어가면 그 싸움 것.
func test_difficulty_follows_the_course() -> void:
	_setup(3)
	var seen := []
	for i in 34:
		if seen.is_empty() or seen[-1] != FoeHunt.difficulty_id:
			seen.append(FoeHunt.difficulty_id)
		FoeHunt.advance()
	assert_array(seen).is_equal([&"normal", &"hard", &"hell"])


## 열두 대장 모두: 어려움 하나, 지옥 둘, 끝없는 구간 셋이 정말 뽑힌다 (제어 기술이 둘인 이만주도). 졸병을 부르기만 하는 기술은 빼고.
## 보통 전장의 뽑기는 그대로.
func test_every_commander_brings_all_its_skills_by_the_end() -> void:
	_setup(3)
	var ix := FoeHuntIndex.get_default()
	var short := PackedStringArray()
	for id: String in ix.stages:
		var src: EnemyData = load(ix.boss_path(id))
		var pool := src.boss_feel.draw_pool
		var real := pool.skills.filter(func(s: EnemyAttackData) -> bool: return not FoeHuntOnly.call_only(s)).size()
		for n in [1, 2, 3]:
			for seed_ in 6:
				var got := BossDraw.picks_of(BossDraw.apply(src, seed_, n, n, mini(n, 2))).size()
				if got < mini(n, real):
					short.append("%s 원함 %d 뽑힘 %d (가진 것 %d)" % [id, n, got, real])
	assert_array(short).override_failure_message("\n".join(short)).is_empty()
	FoeHunt.stop()
	var li: EnemyData = load(ix.boss_path("four_garrisons_1443"))  # 제어 기술이 둘: 본편은 하나까지만
	assert_int(BossDraw.picks_of(BossDraw.apply(li, 1, 3, 3, 2)).size()).is_equal(2)
