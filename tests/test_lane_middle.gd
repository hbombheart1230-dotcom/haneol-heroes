extends GdUnitTestSuite
## 양옆 띠(빠질 길 막기, lane_flanks)가 깔린 줄 공격은 가운데 띠도 처음부터 보인다 — 어느 난이도든 (사용자 12-25 '가').
## 양옆 띠가 안 깔린 줄 공격은 난이도 규칙(TellShowData) 그대로. 적 자료를 모두 훑으니 새 대장·중장도 저절로 걸린다.


func after_test() -> void:
	BossSim.reset_globals()


func _collect(a: EnemyAttackData, d: EnemyData, out: Array[EnemyAttackData]) -> void:
	var x := a
	while x and not out.has(x):
		if DodgeCalc.has_flanks(d, x):
			out.append(x)
		x = x.follow_up


func _lanes(d: EnemyData) -> Array[EnemyAttackData]:
	var out: Array[EnemyAttackData] = []
	var all: Array = [d.attack]
	all.append_array(d.patterns)
	for ph in d.phases:
		all.append_array(ph.patterns)
	if d.boss_feel.extra_phase:
		all.append_array(d.boss_feel.extra_phase.patterns)
	if d.boss_feel.draw_pool:
		all.append_array(d.boss_feel.draw_pool.skills)
	for a: EnemyAttackData in all:
		_collect(a, d, out)
	return out


func _hero(at: Vector2) -> Player:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	add_child(p)
	p.global_position = at
	return p


func _enemy(d: EnemyData, mode: int, p: Player) -> Enemy:
	var e: Enemy = preload("res://scenes/enemy.tscn").instantiate()
	e.data = d
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	add_child(sp)
	sp.add_child(e)
	e.set_physics_process(false)
	e.target = p
	e.difficulty_mode = mode
	return e


func test_middle_shows_whenever_the_flanks_do() -> void:
	var ts := TellShowData.get_default()
	var owners := PackedStringArray()
	var bad := PackedStringArray()
	var laid := 0
	for f in DirAccess.get_files_at("res://data/enemies"):
		var d := load("res://data/enemies/" + f) as EnemyData if f.ends_with(".tres") else null
		if d == null or d.boss_feel == null or d.boss_feel.lane_flanks == null:
			continue
		var lanes := _lanes(d)
		if lanes.is_empty():
			continue
		owners.append(f.get_basename())
		var p := _hero(Vector2(0, 250))
		for mode in 3:
			var e := _enemy(d, mode, p)
			for lane in lanes:
				e.attack.cancel()
				e.attack.data = lane
				assert_bool(e.attack.begin_windup(e.global_position, p)).is_true()
				var marks := BossMark.spawn(e)
				if marks.is_empty():
					continue
				laid += 1
				if not ts.floor_visible(e.attack, mode):
					bad.append("%s %s 난이도 %d" % [f, lane.move_name, mode])
				for m in marks:
					m.free()
	print("[양옆 띠] %d: %s · 깔린 예고 %d" % [owners.size(), ", ".join(owners), laid])
	assert_int(owners.size()).is_greater_equal(6)  # 정말 훑었는지 (12-25에 대장 일곱. 중장은 제 자료에 양옆 띠가 남아 있어도 쓰는 느낌 자료엔 없다 — 붙으면 저절로 걸린다)
	assert_int(laid).is_greater_equal(owners.size() * 3)
	assert_array(bad).override_failure_message("가운데가 안 보임: %s" % ", ".join(bad)).is_empty()


## 같은 돌진이라도 양옆 띠가 없으면 난이도 규칙 그대로: 보통은 늘, 어려움은 마지막 0.4초, 지옥은 없음. 다음 예고로 넘어가지 않는다.
func test_a_lane_without_flanks_keeps_the_difficulty_rule() -> void:
	var ts := TellShowData.get_default()
	var d := load("res://data/enemies/noryang_shimazu.tres") as EnemyData
	var lane: EnemyAttackData = null
	for x in _lanes(d):
		if not ts.keeps_floor(x):
			lane = x
	assert_object(lane).is_not_null()
	var p := _hero(Vector2(0, 250))
	for mode in 3:
		var e := _enemy(d, mode, p)
		e.attack.data = lane
		e.attack.begin_windup(e.global_position, p)
		var marks := BossMark.spawn(e)
		assert_bool(ts.floor_visible(e.attack, mode)).is_true()
		for m in marks:
			m.free()
		e.attack.cancel()
		var bare := lane.duplicate() as EnemyAttackData
		bare.no_lane_flanks = true
		e.attack.data = bare
		e.attack.begin_windup(e.global_position, p)
		assert_object(BossMark.marks_for(e)).is_null()
		assert_bool(ts.floor_visible(e.attack, mode)).override_failure_message("난이도 %d" % mode).is_equal(mode == 0)
		e.attack._timer = ts.late_window - 0.05
		assert_bool(ts.floor_visible(e.attack, mode)).override_failure_message("끝 0.35초, 난이도 %d" % mode).is_equal(mode != 2)
		e.attack.cancel()


## 치는 차례는 세 난이도 모두 보통과 같다: 가운데가 치고, 양옆은 한 박자(strike_delay) 뒤. 예고 동안 채움은 같은 값(windup_ratio)에서 나온다.
func test_the_middle_strikes_first_on_every_difficulty() -> void:
	var d := load("res://data/enemies/noryang_shimazu.tres") as EnemyData
	var p := _hero(Vector2(0, 250))
	for mode in 3:
		var e := _enemy(d, mode, p)
		e.attack.data = _lanes(d)[0]
		e.attack.begin_windup(e.global_position, p)
		var marks := BossMark.spawn(e)
		assert_int(marks.size()).is_equal(2)
		var wait := marks[0].data.strike_delay
		assert_float(wait).is_greater(0.0)
		assert_float(marks[0].time_left()).is_equal_approx(e.attack.windup_left() + wait, 0.001)
		BossMark.fire(e)
		assert_bool(marks[0].struck).is_false()
		for m in marks:
			m.free()
		e.attack.cancel()


## 봇도 같은 눈: 양옆 띠가 깔리면 어림하지 않는다.
func test_the_bot_sees_the_same_lane() -> void:
	var a := EnemyAttack.new(EnemyAttackData.new(), 0.0)
	a.data.kind = EnemyAttackData.Kind.CHARGE
	a.data.windup = 1.0
	a.tell_level = 2
	assert_bool(BotPose.hidden(a)).is_true()
	assert_bool(SimHuman.floor_known(a)).is_false()
	a.escape_blocked = func(_p: Vector2) -> bool: return false
	assert_bool(BotPose.hidden(a)).is_false()
	assert_bool(SimHuman.floor_known(a)).is_true()
