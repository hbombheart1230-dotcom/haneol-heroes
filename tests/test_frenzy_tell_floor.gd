extends GdUnitTestSuite
## 광폭 뒤 예고 바닥 (EnemyAttackData.frenzy_tell_by_level, 12-28 신라): 게임이 쓰는 우두머리(DodgeBuild)로 본다.
## 오시와케 이어 베기는 광폭 뒤에도 보통 0.80 · 어려움 0.70초, 지옥은 예전 0.58초. 다른 대장은 값이 없어 그대로.

const SILLA := "silla_relief_400"
const CUT := "칼 베기"


func _boss(sid: String, diff: int) -> EnemyData:
	var st := DodgeBuild.stage(sid)
	return DodgeBuild.boss(st, DodgeBuild.home_of(st.id), diff)


func _lists(b: EnemyData) -> Array:
	var out: Array = [b.patterns]
	for ph in b.phases:
		if ph and not ph.patterns.is_empty():
			out.append(ph.patterns)
	return out


## 실제 광폭 길 (BossFrenzy.tuned_for).
func _frenzied(b: EnemyData, list: Array, diff: int) -> Array:
	var e: Enemy = auto_free(Enemy.new())
	e.data = b
	e.difficulty_mode = diff
	return BossFrenzy.tuned_for(e, list)


func test_oshiwake_follow_cuts_keep_their_tell() -> void:
	var want: Array[float] = [0.8, 0.7, 0.576]
	for diff in 3:
		var b := _boss(SILLA, diff)
		var n := 0
		for list: Array in _lists(b):
			for a: EnemyAttackData in _frenzied(b, list, diff):
				if a.move_name != CUT:
					continue
				assert_float(a.windup).is_equal_approx(0.612, 0.01)  # 첫 베기는 광폭 빠르기 그대로
				var d := a.follow_up
				while d:
					assert_float(d.windup).override_failure_message("난이도 %d 이어 베기 %.3f" % [diff, d.windup]).is_equal_approx(want[diff], 0.01)
					assert_bool(TellShowData.get_default().keeps_floor(d)).is_true()  # 0.58초라 늘 보이던 바닥 예고가 늘어난 뒤에도 보인다
					n += 1
					d = d.follow_up
		assert_int(n).is_greater_equal(2)


## 광폭 앞 값은 그대로 (0.85 → 0.80 → 0.80).
func test_before_frenzy_is_unchanged() -> void:
	for diff in 3:
		for a: EnemyAttackData in _boss(SILLA, diff).patterns:
			if a.move_name == CUT:
				assert_float(a.windup).is_equal_approx(0.85, 0.001)
				assert_float(a.follow_up.windup).is_equal_approx(0.8, 0.001)
				if diff == 0:  # 보통은 둘까지만 잇는다 (12-28, test_oshiwake_mix)
					assert_object(a.follow_up.follow_up).is_null()
				else:
					assert_float(a.follow_up.follow_up.windup).is_equal_approx(0.8, 0.001)
				assert_bool(TellShowData.get_default().keeps_floor(a.follow_up)).is_false()  # 광폭 앞은 난이도 규칙 그대로


## 이번에 값을 넣은 것은 오시와케 이어 베기 둘뿐: 다른 대장의 광폭 뒤 예고는 난이도를 넘겨도 안 넘긴 것과 같다.
func test_other_bosses_are_untouched() -> void:
	for sid: String in DodgeBuild.STAGES:
		if sid == SILLA:
			continue
		for diff in 3:
			for list: Array in _lists(_boss(sid, diff)):
				var with := BossSpeedAfter.list_for(list, diff)
				var plain := BossSpeedAfter.list_for(list)
				for i in list.size():
					var x := with[i] as EnemyAttackData
					var y := plain[i] as EnemyAttackData
					var k := 0
					while x and y and k < 12:
						assert_bool(x.frenzy_tell_by_level.is_empty()).override_failure_message(sid).is_true()
						assert_float(x.windup).override_failure_message(sid).is_equal_approx(y.windup, 0.0001)
						x = x.follow_up
						y = y.follow_up
						k += 1


## 목록 밖에서 끼우는 공격 길(BossSpeed.attack_at)도 같은 바닥, 본디 예고보다 늘이지 않고 빈 칸은 0.
func test_floor_rule() -> void:
	var v := BossSpeedData.new()
	v.windup_mult = 0.72
	var a := EnemyAttackData.new()
	a.windup = 0.8
	var lo := Vector2(0.45, 0.45)
	assert_float(BossSpeed.attack_at(a, v, lo, 0).windup).is_equal_approx(0.576, 0.001)
	a.frenzy_tell_by_level = PackedFloat32Array([1.2, 0.7])
	assert_float(BossSpeed.attack_at(a, v, lo, 0).windup).is_equal_approx(0.8, 0.001)
	assert_float(BossSpeed.attack_at(a, v, lo, 1).windup).is_equal_approx(0.7, 0.001)
	assert_float(BossSpeed.attack_at(a, v, lo, 2).windup).is_equal_approx(0.576, 0.001)
	assert_float(BossSpeed.attack_at(a, v, lo).windup).is_equal_approx(0.576, 0.001)


## 광폭 뒤 내닫기를 읽혀도 (BossFrameRead) 어려움 이어 베기는 0.70초 밑으로 안 줄고, 지옥은 예전처럼 줄어든다.
func test_dash_read_respects_the_floor() -> void:
	var hero: Player = auto_free(Player.new())
	add_child(hero)
	hero.set_physics_process(false)
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.enemy_scene = preload("res://scenes/enemy.tscn")
	sp.target = hero
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)
	hero.global_position = Vector2.DOWN * 200.0
	var b: Enemy = sp.spawn_at(load("res://data/enemies/silla_relief_chief.tres"), Vector2.ZERO)
	b.set_physics_process(false)
	b.set_meta(BossFrenzy.META, true)
	hero.request_dash(Vector2.RIGHT)
	assert_bool(hero.dashed_within(1.0)).is_true()
	var a := b.attack
	for diff in [1, 2]:
		b.difficulty_mode = diff
		var cut: EnemyAttackData = BossSpeedAfter.list_for(_boss(SILLA, diff).patterns, diff).filter(
			func(x: EnemyAttackData) -> bool: return x.move_name == CUT)[0].follow_up
		a.state = EnemyAttack.State.WINDUP
		a.data = cut
		a._chain_hit = true
		a._timer = cut.windup
		BossFrameRead.aim(b)
		if diff == 1:
			assert_float(a._timer).is_greater_equal(0.695)
		else:
			assert_float(a._timer).is_less(0.57)
	a.state = EnemyAttack.State.READY
	b.free()
	EnemyAttack.active_windups = 0
