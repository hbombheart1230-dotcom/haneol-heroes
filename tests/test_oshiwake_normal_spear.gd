extends GdUnitTestSuite
## 오시와케 긴 창: 보통에서만 예고가 길다 (39, 보통 대장 점수가 신라만 튐). 어려움·지옥은 그대로이고, 그림은 치켜든 채 버티는 동안만 길어진다.

const OSHI := "res://data/enemies/silla_relief_chief.tres"
const LEN := 460.0
const ADD := 0.12


func _spears(b: EnemyData) -> Array[EnemyAttackData]:
	var out: Array[EnemyAttackData] = []
	var lists: Array = [b.patterns]
	for ph in b.phases:
		lists.append(ph.patterns)
	for list: Array in lists:
		for head: EnemyAttackData in list:
			var a := head
			while a:
				if a.kind == EnemyAttackData.Kind.THRUST and is_equal_approx(a.length, LEN) and not out.has(a):
					out.append(a)
				a = a.follow_up
	return out


func test_only_normal_gets_the_longer_tell() -> void:
	for level in 3:
		var got := _spears(BossLevels.apply(load(OSHI) as EnemyData, level))
		assert_int(got.size()).is_greater_equal(2 if level == 0 else 1)  # 따로 쓰는 창은 보통만
		for a in got:
			assert_float(a.windup).is_equal_approx(0.85 + (ADD if level == 0 else 0.0), 0.001)
			assert_bool(a.has_meta(LiveAttackMotion.HELD)).is_equal(level == 0)


## 게임이 쓰는 우두머리(맞추기·빠르기까지)와 광폭 뒤. 광폭 뒤에도 몸 동작 빠르기(줄어든 비율)는 그대로다.
func test_built_boss_and_frenzy() -> void:
	var st := DodgeBuild.stage("silla_relief_400")
	for level in 3:
		var b := DodgeBuild.boss(st, DodgeBuild.home_of(st.id), level)
		var e: Enemy = auto_free(Enemy.new())
		e.data = b
		e.difficulty_mode = level
		var want := 0.85 + (ADD if level == 0 else 0.0)
		var seen := 0
		for a in _spears(b):
			if level > 0 and not is_equal_approx(a.windup, 0.85):
				continue
			seen += 1
			assert_float(a.windup).is_equal_approx(want, 0.01)
			var f := BossFrenzy.tuned_for(e, [a])[0] as EnemyAttackData
			assert_float(f.windup).is_equal_approx(want * 0.72, 0.01)
			assert_float(float(f.get_meta(BossSpeedAfter.TELL_CUT, 1.0))).is_equal_approx(0.85 / 0.612, 0.01)
		assert_int(seen).is_greater(0)


## 방패벽 뒤에 잇는 창도 보통에서는 내닫기를 읽혀 도로 짧아지지 않는다 (예고를 늘려 둔 타의 규칙). 어려움은 예전처럼 읽는다.
func test_read_does_not_cut_it_back_on_normal() -> void:
	for a in _spears(BossLevels.apply(load(OSHI) as EnemyData, 0)):
		assert_bool(BossFrameRead.keeps_tell(a, 0)).is_true()
	for a in _spears(BossLevels.apply(load(OSHI) as EnemyData, 1)):
		assert_bool(BossFrameRead.keeps_tell(a, 1)).is_false()


## 그림: 치켜드는 초와 휘두르는 초는 늘기 전과 같고, 그 사이 버팀만 늘어난다.
func test_picture_only_holds_longer() -> void:
	var times := [0.0, 0.2, 0.35, 0.5, 0.75, 1.0, 1.3]
	var s := 4
	var w := 0.85
	var long := w + ADD
	var snap := 1.0 - 0.25 / w
	var old := func(t: float) -> float: return LiveAttackMotion.windup_index(times, s, t / w, w, 1.0)
	var now := func(t: float) -> float:
		return LiveAttackMotion.windup_index(times, s, LiveAttackMotion.held_ratio(t / long, ADD / long, snap), w, 1.0)
	var up := BossMotionData.get_default().apex * snap * w
	for i in 11:
		assert_float(now.call(up * i / 10.0)).is_equal_approx(old.call(up * i / 10.0), 0.001)
		assert_float(now.call(long - 0.25 * i / 10.0)).is_equal_approx(old.call(w - 0.25 * i / 10.0), 0.001)
	var last := -1.0
	for i in 101:  # 뒤로 가거나 튀지 않는다
		var x: float = now.call(long * i / 100.0)
		assert_float(x).is_greater_equal(last - 0.0001)
		assert_float(x - maxf(last, 0.0)).is_less(0.25)
		last = x
	assert_float(last).is_equal_approx(float(s), 0.001)
