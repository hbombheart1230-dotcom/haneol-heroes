extends GdUnitTestSuite
## 지옥 반 박자 늦춤이 보인다 (33, LateStop): 진짜 대장 자료와 진짜 길(EnemyActions.on_windup)로 — 바닥·몸·뛰기·추가 같은 시계로 멎고,
## 치는 때는 그대로, 광폭 기술엔 안 걸리고, 잇달아 안 늦추고, 보통·어려움은 예전 그대로.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const DT := 1.0 / 60.0

var player: Player


func before_test() -> void:
	EnemyLeap.live = 0
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector2(0, 150)


func after_test() -> void:
	EnemyAttack.active_windups = 0
	EnemyLeap.live = 0


func _boss(id: String, mode: int) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = load("res://data/enemies/%s.tres" % id)
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.target = player
	e.global_position = Vector2.ZERO
	e.difficulty_mode = mode
	e.difficulty_level = 3
	return e


## 그 꼴의 머리 기술을 늦출 차례로 연다.
func _open(e: Enemy, d: EnemyAttackData, turn: int = 1) -> void:
	e.set_meta(&"hell_feint_n", turn)
	e.attack._end_windup()
	e.attack.state = EnemyAttack.State.READY
	e.attack.data = d
	e.attack.set("_chain_hit", false)
	assert_bool(e.attack.begin_windup(e.global_position, player)).is_true()
	EnemyActions.on_windup(e)


func _head(e: Enemy, kind: int, leap := false) -> EnemyAttackData:
	for d: EnemyAttackData in e.data.patterns:
		if int(d.kind) == kind and d.leap == leap and d.root_time <= 0.0:
			return d
	return null


func test_real_path_only_on_hell() -> void:
	for mode in [0, 1, 2]:
		var e := _boss("yodong_murongxi", mode)
		_open(e, _head(e, 6))
		assert_bool(LateStop.on(e.attack)).override_failure_message("난이도 %d" % mode).is_equal(mode == 2)
		if mode == 2:
			assert_float(e.attack.late_hold).is_equal_approx(0.3, 0.001)
			assert_bool(TellShowData.get_default().floor_visible(e.attack, 2)).is_true()


## 매번 늦출 차례라 해도 하나 걸러. 끊긴 예고 뒤에도 표시가 남지 않는다.
func test_never_twice_in_a_row() -> void:
	var e := _boss("silla_relief_chief", 2)
	for late: bool in [true, false, true]:
		_open(e, _head(e, 6))
		assert_bool(e.attack.late_hold > 0.0).is_equal(late)
		assert_bool(LateStop.on(e.attack)).is_equal(late)


## 자료에 있던 늦게 치기(와키 큰 수)도 같은 규칙: 잇달면 제때, 늦추면 멎음이 보인다.
func test_data_late_hold_counts_too() -> void:
	var e := _boss("waegun_commander", 2)
	var d := _head(e, 0).duplicate() as EnemyAttackData
	d.late_hold = 0.25
	e.set_meta(LateStop.LAST, true)
	_open(e, d)
	assert_float(e.attack.late_hold).is_equal(0.0)
	_open(e, d)
	assert_float(e.attack.late_hold).is_equal_approx(0.25, 0.001)
	assert_bool(LateStop.on(e.attack)).is_true()


func test_frenzy_move_is_never_late() -> void:
	var e := _boss("silla_relief_chief", 2)
	var d := _head(e, 6).duplicate() as EnemyAttackData
	d.late_hold = 0.25
	d.set_meta(BossFrenzySkill.MARK, true)
	_open(e, d)
	assert_float(e.attack.late_hold).is_equal(0.0)


## 바닥과 몸이 함께 0.3초 멎고, 치기까지의 진짜 초는 예고 + 0.3초 그대로. 휘두름이 긴 몸이면 바닥도 그때 함께 멎는다.
func test_floor_and_body_stop_together() -> void:
	var clip := {"times": [0.0, 0.5, 0.95], "strike_i": 2}  # 휘두름 0.45초
	var e := _boss("yodong_murongxi", 2)
	_open(e, _head(e, 6))
	var a := e.attack
	var secs := a.strike_left()
	assert_float(secs).is_equal_approx(a._windup_total + 0.3, 0.001)
	var both := 0
	var one := 0
	var n := 0
	var floor_was := -1.0
	var body_was := -1.0
	while a.state == EnemyAttack.State.WINDUP and n < 200:
		var body := LiveAttackMotion.clip_time(e, clip)
		var fl := is_equal_approx(a.windup_ratio(), floor_was)
		var bd := is_equal_approx(body, body_was)
		both += int(fl and bd)
		one += int(fl and not bd)
		floor_was = a.windup_ratio()
		body_was = body
		a.tick(DT, e.global_position, null)
		n += 1
	assert_int(both).is_between(16, 19)
	assert_int(one).is_equal(0)
	assert_float(n * DT).is_equal_approx(secs, 0.04)


## 뛰는 기술은 꼭대기에서 멎었다 한 번만 떨어진다 (늦출 때 내려앉았다 다시 튀던 것).
func test_leap_hangs_then_falls_once() -> void:
	var e := _boss("cc_frog", 2)
	var d := _head(e, 0, true)
	assert_object(d).is_not_null()
	_open(e, d)
	assert_bool(LateStop.on(e.attack)).is_true()
	var top := 0
	var fell := false
	var was := 0.0
	for i in 300:
		if e.attack.state != EnemyAttack.State.WINDUP:
			break
		var y := EnemyLeap.lift(e)
		if e.attack.strike_left() < 0.7:
			top += int(is_equal_approx(y, was) and y > 100.0)
			fell = fell or y < was - 0.01
			assert_bool(fell and y > was + 0.01).is_false()  # 떨어지기 시작했으면 다시 오르지 않음
		was = y
		e.attack.tick(DT, e.global_position, null)
	assert_int(top).is_greater_equal(12)
	assert_bool(fell).is_true()


## 떨어지는 추도 바닥과 함께 멎는다.
func test_weight_stops_with_the_floor() -> void:
	var e := _boss("jurchen_chieftain", 2)
	var d: EnemyAttackData = null
	for q: EnemyAttackData in e.data.patterns:
		if q.kind == EnemyAttackData.Kind.SLAM and q.drop_weight:
			d = q
	assert_object(d).is_not_null()
	_open(e, d, 2)
	assert_bool(LateStop.on(e.attack)).is_true()
	var w := SlamWeight._held(e)
	assert_object(w).is_not_null()
	w.set_physics_process(false)
	w.set_process(false)
	while not LateStop.stopped(e.attack):
		e.attack.tick(DT, e.global_position, null)
	w.call(&"_process" if w.has_method(&"_process") else &"_physics_process", 0.0)
	var k := w._k
	for i in 10:
		e.attack.tick(DT, e.global_position, null)
	w.call(&"_process" if w.has_method(&"_process") else &"_physics_process", 0.0)
	assert_float(w._k).is_equal_approx(k, 0.001)
	assert_float(k).is_less(0.9)


func test_one_trick_per_attack() -> void:
	var e := _boss("jurchen_chieftain", 2)
	var d := EnemyAttackData.new()
	d.kind = EnemyAttackData.Kind.CHARGE
	d.windup = 0.9
	d.length = 450.0
	d.trigger_range = 999.0
	_open(e, d, 2)  # 갈다합은 세 번에 한 번
	assert_bool(LateStop.on(e.attack)).is_true()
	assert_bool(bool(e.get_meta(&"hell_turn_armed", false))).is_false()
	_open(e, d)
	assert_bool(LateStop.on(e.attack)).is_false()
	assert_bool(bool(e.get_meta(&"hell_turn_armed", false))).is_true()


## 37: 늦게 치는 정예·중장 전부 (늦게 치기 성질 LATE_STRIKE + 성질 없는 적장의 큰 공격 CommanderBeat): 지옥에서 늦추는 예고면 바닥이
## 처음부터 끝까지 보이고, 멎는 때가 있고, 실제 치는 때는 예고 + 늦춤 그대로다. 잇달아 와도 늦춤은 그대로. 보통·어려움은 표시가 없다.
func test_every_late_captain_is_told_on_hell() -> void:
	var by_trait := 0
	var by_beat := 0
	for f in DirAccess.get_files_at("res://data/enemies"):
		var id := f.trim_suffix(".remap").trim_suffix(".tres")
		var data := load("res://data/enemies/%s.tres" % id) as EnemyData
		if data == null or data.is_boss or not (data.is_elite or data.boss_feel):
			continue
		for mode in [2, 1, 0]:
			var e := _captain(data, mode)
			var late := EnemyTraits.active(e).filter(func(t: EnemyTraitData) -> bool: return t.kind == EnemyTraitData.Kind.LATE_STRIKE)
			var seen := 0
			for d: EnemyAttackData in (e.attack.patterns if not e.attack.patterns.is_empty() else [e.attack.data]):
				if d == null or d.kind == EnemyAttackData.Kind.SHOOT or (late.is_empty() and not d.has_meta(CommanderKit.BIG)):
					continue
				for i in 10:  # 큰 공격은 열에 넷만 늦춘다 (late_roll)
					for t: EnemyTraitData in late:
						GrowthCounters.tick(e, t)
					_open(e, d)
					if e.attack.late_hold > 0.0:
						seen += 1
						_told(e, "%s %s 난이도 %d" % [id, d.move_name, mode], mode == 2)
						if mode == 2 and seen == 1:  # 견줌: 멎음 표시를 떼고 같은 늦춤으로 치게 하면 똑같은 때에 친다
							var with := _over
							_open(e, d)
							e.attack.late_hold = 0.3
							e.attack.remove_meta(LateStop.STOP)
							_over = -e.attack.strike_left()
							while e.attack.state == EnemyAttack.State.WINDUP:
								e.attack.tick(DT, e.global_position, null)
								_over += DT
							assert_float(_over).override_failure_message("%s 표시 없을 때와 치는 때" % id).is_equal_approx(with, DT * 1.1)
						if seen % 2 == 0:
							break
			if mode == 2 and seen > 0:
				by_trait += int(not late.is_empty())
				by_beat += int(late.is_empty())
			e.free()
	assert_int(by_trait).is_greater_equal(19)
	assert_int(by_beat).is_greater_equal(2)


var _over := 0.0  # 앞 공격이 적힌 초보다 더 걸린 초 (틱 올림)


func _told(e: Enemy, why: String, hell: bool) -> void:
	var a := e.attack
	var secs := a._windup_total + a.late_hold
	assert_float(a.strike_left()).override_failure_message(why).is_equal_approx(secs, 0.001)
	assert_bool(LateStop.on(a)).override_failure_message(why).is_equal(hell)
	var n := 0
	var still := 0
	var hidden := 0
	while a.state == EnemyAttack.State.WINDUP and n < 400:
		still += int(LateStop.stopped(a))
		hidden += int(not TellShowData.get_default().floor_visible(a, 2))
		a.tick(DT, e.global_position, null)
		n += 1
	_over = n * DT - secs
	assert_float(_over).override_failure_message(why + " 치는 때").is_between(-DT * 0.1, DT * 2.1)  # 예고 끝과 늦춤 끝에서 틱 올림 한 번씩 (예전에도, 보통도 같다)
	if hell:
		assert_int(hidden).override_failure_message(why + " 바닥 안 보임").is_equal(0)
		assert_int(still).override_failure_message(why + " 멎음").is_greater_equal(12)
	else:
		assert_int(still).override_failure_message(why).is_equal(0)


## 난이도를 넣고 세운 적장 (EnemySpawner처럼 _ready 전에).
func _captain(data: EnemyData, mode: int) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = data
	e.difficulty_mode = mode
	e.difficulty_level = 3
	add_child(e)
	e.set_physics_process(false)
	e.target = player
	e.global_position = Vector2.ZERO
	return e


## 멎는 동안 바닥도 몸도 서고(0.3초), 3단 찌르기의 둘째 타는 늦추지 않으며 맞은 기록에도 '늦춤'으로 적히지 않는다.
func test_captain_stops_and_chain_is_not_late() -> void:
	var e := _boss("silla_spear", 2)
	e.attack.late_hold = 0.3
	_head_windup(e)
	assert_str(HitRecord._ctr(e.attack)).is_equal("late")
	var still := 0
	for i in 200:
		if e.attack.state != EnemyAttack.State.WINDUP:
			break
		still += int(LateStop.stopped(e.attack))
		e.attack.tick(DT, e.global_position, null)
	assert_int(still).is_between(16, 19)
	e.attack.state = EnemyAttack.State.READY
	e.attack.late_hold = 0.3
	e.attack.data = _head(e, 6).follow_up
	e.attack._chained = true
	assert_bool(e.attack.begin_windup(e.global_position, player)).is_true()
	EnemyActions.on_windup(e)
	assert_bool(LateStop.on(e.attack)).is_false()
	assert_float(e.attack.strike_left()).is_equal_approx(e.attack._windup_total, 0.001)
	assert_bool(TellShowData.get_default().floor_visible(e.attack, 2)).is_true()  # 둘째·셋째는 원래 바닥이 보인다 (floor_shown)
	assert_str(HitRecord._ctr(e.attack)).not_contains("late")


## 첫 공격을 진짜 길로 열고 그 예고 초를 준다 (바닥이 지옥에서 안 보이는 공격으로).
func _head_windup(e: Enemy) -> float:
	var d: EnemyAttackData = null
	for q: EnemyAttackData in e.data.patterns if not e.data.patterns.is_empty() else [e.data.attack]:
		if q and (d == null or q.kind == EnemyAttackData.Kind.THRUST) and not TellShowData.get_default().keeps_floor(q) and not q.leap:
			d = q
	assert_object(d).is_not_null()
	_open(e, d)
	return e.attack._windup_total


## 멎은 그림이 치는 때를 바꾸지 않는다: 예고가 거의 찬(진짜 시계) 늦는 중장의 시계는 다른 적장과 겹쳐도 더 늦춰지지 않는다 (CommanderTurn.stagger, 검토 12-30).
func test_frozen_picture_does_not_stall_the_clock() -> void:
	var pair: Array[Enemy] = []
	for i in 2:
		var e: Enemy = auto_free(_captain(load("res://data/enemies/silla_spear.tres") as EnemyData, 2))
		e.attack.late_hold = 0.3
		_head_windup(e)
		pair.append(e)
	var until := CommanderSpacing.data().stall_until
	for raw: float in [until + 0.05, until - 0.3]:
		for e in pair:
			e.attack._timer = e.attack._windup_total * (1.0 - raw)
		var was := pair[0].attack._timer + pair[1].attack._timer
		CommanderTurn.stagger(pair, 0.1)
		assert_bool(pair[0].attack._timer + pair[1].attack._timer > was + 0.001).is_equal(raw < until)
