extends PilsalWindowRig
## 끌어당기는 바람 (BossFarWind, 12-25 사용자 "구루시마 멀리 있으면 바람으로 끌어들이게"): 멀리 약 3초 → 예고 0.8초 → 1초 끌기.

const KURU := "res://data/enemies/myeongnyang_kurushima.tres"


func after_test() -> void:
	if player and player.hinder:
		player.hinder.reset()
	super()


func _far(mode := 0) -> Enemy:
	var b := _open(load(KURU), false, false)
	b.difficulty_mode = mode
	b.target = player
	player.global_position = Vector2(0, 700)
	return b


## 바람만 돌린다 (영웅은 그 자리에서 밀림만 따라 움직인다). secs초 또는 stop이 참일 때까지, 지난 초.
func _run(b: Enemy, secs: float, stop := Callable()) -> float:
	var t := 0.0
	while t < secs:
		if stop.is_valid() and stop.call():
			return t
		BossFarWind.tick(b, DT)
		b.attack.hold_left = maxf(b.attack.hold_left - DT, 0.0)
		b.attack._rest_hold = maxf(b.attack._rest_hold - DT, 0.0)
		player.global_position += player.hinder.drift() * DT
		player.hinder.tick(DT)
		now += DT
		t += DT
	return t


func _blowing(b: Enemy) -> Callable:
	return func() -> bool: return BossFarWind.blowing(b)


func test_values() -> void:
	var d := (load(KURU) as EnemyData).boss_feel.far_wind
	assert_float(d.far_px).is_equal(500.0)
	assert_float(d.tell).is_equal_approx(0.8, 0.001)
	assert_float(d.pull_px).is_equal(300.0)
	assert_float(d.stop_px).is_greater(300.0)  # 끌려온 자리가 뱃칼(닿는 거리 286) 밖
	for list: PackedFloat32Array in [d.far_time, d.every, d.settle]:  # 어려울수록 자주
		assert_int(list.size()).is_equal(3)
		assert_float(list[1]).is_less(list[0])
		assert_float(list[2]).is_less(list[1])
	assert_int(d.follow_from).is_equal(1)
	for id in d.follow:  # 이을 수가 정말 있다
		assert_bool((load(KURU) as EnemyData).patterns.any(func(a: EnemyAttackData) -> bool: return String(a.resource_name) == id)).override_failure_message(id).is_true()


func test_it_pulls_a_far_hero_without_hurting() -> void:
	var b := _far()
	var hp := player.health.current
	assert_float(_run(b, 6.0, _blowing(b))).is_between(2.9, 3.2)
	var at := player.global_position
	_run(b, 0.75)
	assert_vector(player.global_position).is_equal(at)  # 예고 동안은 안 끌린다
	_run(b, 1.2)
	assert_bool(BossFarWind.blowing(b)).is_false()
	assert_float(at.y - player.global_position.y).is_between(260.0, 330.0)
	assert_float(b.get_meta(BossFarWind.MOVED)).is_between(260.0, 330.0)
	assert_int(player.health.current).is_equal(hp)
	assert_float(b.attack.hold_left).is_greater(0.5)  # 도착하자마자 치지 않는다
	assert_vector(player.hinder.drift()).is_equal(Vector2.ZERO)
	player.global_position = at
	assert_float(_run(b, 20.0, _blowing(b))).is_between(9.5, 13.5)  # 되풀이 10초쯤
	_drop()


func test_a_near_hero_never_meets_it() -> void:
	var b := _far()
	player.global_position = Vector2(0, 460)
	_run(b, 8.0)
	assert_bool(b.has_meta(BossFarWind.COUNT)).is_false()
	_drop()


func test_stepping_aside_escapes() -> void:
	var b := _far()
	_run(b, 6.0, _blowing(b))
	player.global_position.x += 200.0
	var at := player.global_position
	_run(b, 2.0)
	assert_vector(player.global_position).is_equal(at)
	assert_bool(BossFarWind.in_way(Vector2(140, 0), Vector2.ZERO, Vector2.UP, 150.0)).is_true()
	assert_bool(BossFarWind.in_way(Vector2(160, 0), Vector2.ZERO, Vector2.UP, 150.0)).is_false()
	_drop()


func test_it_stops_short_of_the_blade() -> void:
	var b := _far()
	player.global_position = Vector2(0, 520)
	_run(b, 6.0)
	assert_float(player.global_position.y).is_between(365.0, 385.0)
	_drop()


## 필살이 돌거나 곧 열리면 안 분다. 부는 동안은 필살이 기다린다.
func test_never_with_the_pilsal() -> void:
	var b := _far()
	BossBigBeat.of(b).clock.pending = true
	_run(b, 5.0)
	assert_bool(BossFarWind.blowing(b)).is_false()
	assert_bool(BossBigBeat.of(b)._can_start(b.attack)).is_true()  # 바람이 없으면 필살이 열린다
	BossBigBeat.of(b).clock.pending = false
	_run(b, 6.0, _blowing(b))
	assert_bool(BossFarWind.blowing(b)).is_true()
	assert_bool(BossBigBeat.of(b)._can_start(b.attack)).is_false()
	_drop()


## 필살이 기다려도 대장이 화면 밖이라 못 열리면 바람이 데려온다 (12-25 검토: 둘이 서로 기다려 멍했다).
func test_a_pilsal_stuck_offscreen_does_not_stop_the_wind() -> void:
	var b := _far()
	BossBigBeat.of(b).clock.pending = true
	b.attack.start_check = func(_at: Vector2) -> bool: return false
	_run(b, 6.0, _blowing(b))
	assert_bool(BossFarWind.blowing(b)).is_true()
	_drop()


## 갈고리 뒤 3초: 이어치기(찌르기)가 마지막 공격 기록을 덮어도 센다.
func test_it_waits_after_the_hook_chain() -> void:
	var b := _far()
	var other: EnemyAttackData
	for d: EnemyAttackData in b.attack.patterns:
		if d.kind == EnemyAttackData.Kind.PULL:
			b.attack.last_struck = d
		else:
			other = d
	assert_object(b.attack.last_struck).is_not_null()
	_run(b, 2.5)
	b.attack._since_strike = 0.0
	_run(b, DT)
	b.attack.last_struck = other
	assert_float(_run(b, 6.0, _blowing(b))).is_between(2.8, 3.2)
	_drop()


## 영웅이 쓰러지면 바람도 끌림도 걷힌다.
func test_a_dead_hero_ends_it() -> void:
	var b := _far()
	_run(b, 6.0, _blowing(b))
	_run(b, 1.0)
	player.health.current = 0
	_run(b, DT)
	assert_bool(BossFarWind.blowing(b)).is_false()
	assert_bool(b.has_meta(BossHeldPose.META)).is_false()
	_drop()


## 끊기면 (기절) 끌림도 자세도 걷힌다.
func test_a_stun_ends_it() -> void:
	var b := _far()
	_run(b, 6.0, _blowing(b))
	_run(b, 1.0)
	assert_vector(player.hinder.drift()).is_not_equal(Vector2.ZERO)
	b._stun_left = 1.0  # 우두머리는 stun()이 무력화 몫으로 바뀌어 직접
	assert_bool(b.is_stunned()).is_true()
	_run(b, DT)
	assert_bool(BossFarWind.blowing(b)).is_false()
	assert_vector(player.hinder.drift()).is_equal(Vector2.ZERO)
	assert_bool(b.has_meta(BossHeldPose.META)).is_false()
	_drop()


## 끊긴 뒤에는 바람 몫의 멈춤 (남은 2.6초)을 안 쉰다: 쉬는 시간이 다 찼으면 깨자마자, 아니어도 1초 안에 다음 예고. 다른 까닭의 멈춤은 남는다.
func test_a_stunned_wind_can_strike_at_once() -> void:
	for blown: float in [0.3, 1.2]:
		var b := _far()
		_run(b, 6.0, _blowing(b))
		b.attack._cooldown = 0.0
		player.global_position = Vector2(0, 250)
		var t := 0.0
		while t < blown:  # 도는 동안은 다 차 있어도 안 친다
			BossFarWind.tick(b, DT)
			b.attack.tick(DT, b.global_position, player)
			now += DT
			t += DT
		assert_bool(BossFarWind.blowing(b)).is_true()
		assert_int(b.attack.state).is_equal(EnemyAttack.State.READY)
		b._stun_left = 1.0  # 기절 중에는 attack.tick이 안 돌아 hold_left가 줄지 않는다
		BossFarWind.tick(b, DT)
		b._stun_left = 0.0
		t = 0.0
		while b.attack.state == EnemyAttack.State.READY and t < 3.0:
			b.attack.tick(DT, b.global_position, player)
			now += DT
			t += DT
		assert_int(b.attack.state).is_equal(EnemyAttack.State.WINDUP)
		assert_float(t).is_less(0.2)
		_drop()


func test_a_cut_wind_acts_within_a_second() -> void:
	for blown: float in [0.3, 1.2]:  # 예고 때 · 부는 때
		var b := _far()
		_run(b, 6.0, _blowing(b))
		_run(b, blown)
		assert_float(b.attack.hold_left).is_between(0.01, 0.11)  # 도는 동안은 매 틱 짧게만 건다
		b.attack._cooldown = 2.0
		b._stun_left = 1.0
		_run(b, DT)
		b._stun_left = 0.0
		assert_float(b.attack.cooldown_left()).is_less_equal(0.61)
		player.global_position = Vector2(0, 250)
		var t := 0.0
		while b.attack.state == EnemyAttack.State.READY and t < 3.0:
			b.attack.tick(DT, b.global_position, player)
			now += DT
			t += DT
		assert_int(b.attack.state).is_equal(EnemyAttack.State.WINDUP)
		assert_float(t).is_less(1.0)
		_drop()


func test_a_cut_wind_keeps_other_holds() -> void:
	var b := _far()
	_run(b, 6.0, _blowing(b))
	b.attack.hold(1.8)
	b._stun_left = 1.0
	_run(b, DT)
	assert_float(b.attack.hold_left).is_between(1.7, 1.81)
	_drop()


## 끝까지 분 바람은 예전처럼 settle초를 쉰다.
func test_a_whole_wind_still_settles() -> void:
	var b := _far()
	_run(b, 6.0, _blowing(b))
	_run(b, 3.0, func() -> bool: return not BossFarWind.blowing(b))
	assert_float(b.attack.hold_left).is_between(0.7, 0.81)
	_drop()


## 어려움은 바람 뒤에 화포나 갈고리를 골라 둔다 (예고는 평소대로).
func test_hard_follows_up() -> void:
	var b := _far(1)
	_run(b, 5.0, _blowing(b))
	for d: EnemyAttackData in b.attack.patterns:  # 바람 전에 골라 둔 것이 화포라 저절로 맞지 않게
		if not (String(d.resource_name) in ["cannon", "hook"]):
			b.attack.data = d
			break
	assert_array(["cannon", "hook"]).not_contains([String(b.attack.data.resource_name)])
	_run(b, 2.0)
	assert_array(["cannon", "hook"]).contains([String(b.attack.data.resource_name)])
	assert_int(b.attack.state).is_equal(EnemyAttack.State.READY)
	_drop()


## 다른 대장은 그대로.
func test_only_kurushima() -> void:
	for d in _bosses():
		assert_bool(d.boss_feel.far_wind != null).override_failure_message(String(d.id)).is_equal(d.id == &"myeongnyang_kurushima")


## 화면 밖이라 못 치는 갈고리를 끼운 채 서 있지 않는다: 1초 뒤 화포로 바꾼다 (FixedGiant._take_offscreen).
func test_an_offscreen_hook_gives_way_to_the_cannon() -> void:
	var b := _far()
	for d: EnemyAttackData in b.attack.patterns:
		if String(d.resource_name) == "hook":
			b.attack.data = d
	assert_str(String(b.attack.data.resource_name)).is_equal("hook")
	var cam := Camera2D.new()  # 카메라가 없으면 늘 화면 안으로 읽는다: 반 너비 300px쯤 보이게
	player.add_child(cam)
	cam.zoom = Vector2.ONE * cam.get_viewport_rect().size.x / 600.0
	cam.make_current()
	player.global_position = b.global_position + Vector2(700, 0)
	assert_bool(BossStaging.of(b).on_screen(b.global_position)).is_false()
	for i in 90:
		FixedGiant.of(b).tick(DT)
		now += DT
	assert_str(String(b.attack.data.resource_name)).is_equal("cannon")
	_drop()


## 화면 밖에서 갈고리를 쥔 채 바람이 끊겨도 1초 안에 화포로 친다 (32 검토).
func test_a_cut_wind_offscreen_still_acts_within_a_second() -> void:
	var b := _far()
	_run(b, 6.0, _blowing(b))
	for d: EnemyAttackData in b.attack.patterns:
		if String(d.resource_name) == "hook":
			b.attack.data = d
	var cam := Camera2D.new()
	player.add_child(cam)
	cam.zoom = Vector2.ONE * cam.get_viewport_rect().size.x / 600.0
	cam.make_current()
	player.global_position = b.global_position + Vector2(700, 0)
	b.attack._cooldown = 2.0
	b._stun_left = 1.0
	BossFarWind.tick(b, DT)
	b._stun_left = 0.0
	var t := 0.0
	while b.attack.state == EnemyAttack.State.READY and t < 3.0:
		FixedGiant.of(b).tick(DT)
		b.attack.tick(DT, b.global_position, player)
		now += DT
		t += DT
	assert_str(String(b.attack.data.resource_name)).is_equal("cannon")
	assert_float(t).is_less(1.0)
	_drop()


## 뱃칼 이어치기(닿는 거리 286)를 쥔 채 영웅이 모든 수의 밖으로 나가면 버리고 바람을 부른다 (순신 씨앗 11: 바람이 7초 넘게 막혀 10.23초 서 있었다).
func test_a_leftover_chain_does_not_block_the_wind() -> void:
	var b := _far()
	player.global_position = Vector2(0, 1100)
	var near: EnemyAttackData
	for d: EnemyAttackData in b.attack.patterns:
		if d.trigger_range < 300.0:
			near = d
	b.attack.data = near
	b.attack._chained = true
	var t := 0.0
	while t < 5.0 and not BossFarWind.blowing(b):
		FixedGiant.of(b).tick(DT)
		t += _run(b, DT)
	assert_bool(b.attack.is_chaining()).is_false()
	assert_float(t).override_failure_message("바람까지 %.2f초" % t).is_between(2.9, 3.2)
	_drop()


## 화면 밖이면서 제 거리 안인 이어치기 (뽑힌 '꺾인 물살' 둘째 타 820px)를 쥐고 끝없이 서지 않는다: 1초 뒤 버리고 화면 밖에서도 되는 화포로 (32 통합 검토).
func test_an_offscreen_chain_within_reach_is_dropped() -> void:
	for mode in [1, 2]:
		var b := _far(mode)
		var pool := load("res://data/enemies/draw/kurushima_pool.tres") as BossDrawPool
		var tide: EnemyAttackData
		for d: EnemyAttackData in pool.skills:
			if d.draw_name == "꺾인 물살":
				tide = d
		b.attack.data = tide.follow_up
		b.attack._chained = true
		b.attack._cooldown = 0.35
		var cam := Camera2D.new()
		player.add_child(cam)
		cam.zoom = Vector2.ONE * cam.get_viewport_rect().size.x / 600.0
		cam.make_current()
		player.global_position = b.global_position + Vector2(700, 0)
		assert_bool(BossStaging.of(b).on_screen(b.global_position)).is_false()
		assert_float(700.0).is_less(b.attack.data.trigger_range)
		var t := 0.0
		while b.attack.state == EnemyAttack.State.READY and t < 6.0:
			FixedGiant.of(b).tick(DT)
			b.attack.tick(DT, b.global_position, player)
			now += DT
			t += DT
		assert_float(t).override_failure_message("난이도 %d: %.2f초 섰다, 쥔 것 %s" % [mode, t, b.attack.data.resource_name]).is_less(1.6)
		assert_str(String(b.attack.data.resource_name)).is_equal("cannon")
		b.attack.cancel()
		cam.free()
		_drop()


## 만든 틀에 그리기가 먼저 돌아도 바람 그림이 지워지지 않는다 (60fps 폰에서 안 보이던 것). 갱신이 끊기면 저절로 걷힌다.
func test_the_wind_picture_survives_its_first_frame() -> void:
	var b := _far()
	var v := BossWindView.make(b, b.data.boss_feel.far_wind.look)
	v._process(DT)
	assert_bool(v.is_queued_for_deletion()).is_false()
	v.feed(Vector2(0, 700), Vector2.ZERO, true)
	v._process(0.1)
	assert_float(v._a).is_greater(0.2)
	for i in 60:
		v._process(DT)
	assert_bool(v.is_queued_for_deletion()).is_true()
	_drop()
