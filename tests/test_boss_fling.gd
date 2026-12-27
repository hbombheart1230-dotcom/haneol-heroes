extends PilsalWindowRig
## 배 튕기기 (BossFling, 오이당 광폭 27): 멀리 날아가고, 내달으면 바로 서며 대장이 비틀, 막히면 거기서 끝, 삼키기·필살과 안 겹친다.

const FROG := "res://data/enemies/cc_frog.tres"


func _hit(b: Enemy, mode: int = 0) -> BossFling:
	b.difficulty_mode = mode
	b.attack.data = BossDebuff.fit_chain(b.data.boss_feel.frenzy_skill.attack_for(mode), mode)
	b.attack.state = EnemyAttack.State.RECOVER
	player.global_position = b.global_position + Vector2(0, 220)
	assert_bool(BossDebuff.land(b, b.attack.data, player)).is_true()
	return BossDebuff.of(b) as BossFling


## 한 틱: 영웅을 진짜 속도대로 옮긴다 (walls = 못 움직임).
func _fly(b: Enemy, walls := false) -> void:
	now += DT
	var v := player.compute_velocity(DT)
	if not walls:
		player.global_position += v * DT
	BossDebuff.tick(b)


func test_flung_far_and_lands_on_his_feet() -> void:
	for mode in 3:
		var b := _open(load(FROG), false, false)
		player.cc_guard = CcGuard.new()
		var f := _hit(b, mode)
		var from := player.global_position
		player.move_input = Vector2.UP  # 걸어 버텨도 날아간다
		for i in 90:
			if BossDebuff.of(b) == null:
				break
			_fly(b)
		assert_object(BossDebuff.of(b)).is_null()
		assert_float(player.global_position.distance_to(from)).is_between(f.px * 0.85, f.px * 1.1)
		assert_float(player.global_position.y).is_greater(from.y)
		assert_bool(player.knock.active()).is_false()
		assert_bool(player.hinder.walk_blocked()).is_false()
		assert_float(b._stun_left).is_equal(0.0)
		player.move_input = Vector2.ZERO
		_drop()


func test_a_dash_in_the_air_stands_him_up_and_reels_the_boss() -> void:
	var b := _open(load(FROG), false, false)
	player.cc_guard = CcGuard.new()
	player.dash.charges = 0
	_hit(b)
	assert_int(player.dash.charges).is_equal(1)  # 빠져나올 한 칸은 늘 있다
	for i in 10:
		_fly(b)
	var at := player.global_position
	assert_bool(player.request_dash(Vector2.UP)).is_true()
	_fly(b)
	assert_object(BossDebuff.of(b)).is_null()
	assert_float(player.hinder.lift()).is_equal(0.0)
	assert_float(player.global_position.y).is_less(at.y)
	assert_int(int(b.get_meta(BossDebuff.BROKEN, 0))).is_equal(1)
	_drop()


func test_a_wall_ends_the_flight() -> void:
	var b := _open(load(FROG), false, false)
	player.cc_guard = CcGuard.new()
	_hit(b)
	for i in 8:
		_fly(b, true)
	assert_object(BossDebuff.of(b)).is_null()
	_drop()


## 삼켜져 있으면 못 걸고, 필살 동안엔 시작하지 않는다.
func test_never_over_a_swallow_or_the_pilsal() -> void:
	var b := _open(load(FROG), false, false)
	player.cc_guard = CcGuard.new()
	_hit(b)
	assert_bool(BossDebuff.land(b, b.attack.data, player)).is_false()
	BossDebuff.clear(b)
	BossBigBeat.of(b).state = BossBigBeat.State.FIGHT
	assert_bool(BossDebuff.defers(b)).is_true()
	_drop()


func test_numbers() -> void:
	var s := (load(FROG) as EnemyData).boss_feel.frenzy_skill
	for mode in 3:
		var a := BossDebuff.fit_chain(s.attack_for(mode), mode)
		assert_float(a.windup).is_greater_equal(0.9)
		assert_float(a.frame_hp_frac).is_less_equal(0.06)  # 피해보다 자리
		assert_object(a.follow_up).is_equal(a.debuff.hell_follow if mode == 2 else null)
		assert_float(BossDebuffData.at(a.debuff.seconds, mode)).is_between(0.6, 0.9)


## 예고의 몸: 세 번, 갈수록 깊고 짧게, 끝 0.15초는 꽉 눌린 채 멈춤. 친 뒤 두 번 출렁이고, 뚝 바뀌는 칸이 없다 (1/60초마다).
func test_the_body_presses_three_times_holds_and_springs() -> void:
	var d := (load(FROG) as EnemyData).boss_feel.frenzy_skill.attack.debuff
	for total: float in [1.2, 1.5]:
		var lows: Array[Vector2] = []
		var before := 0.0
		var rising := false
		var n := roundi(total * 60.0)
		for i in n + 1:
			var s := BossFlingView.squeeze(float(i) / n, total, d)
			assert_float(absf(s - before)).override_failure_message("%.1f 칸 %d" % [total, i]).is_less(0.16)
			if s < before - 0.0001 and not rising:
				lows.append(Vector2(float(i) / n * total, before))
				rising = true
			elif s > before + 0.0001:
				rising = false
			before = s
			if float(i) / n * total >= total - d.press_hold:
				assert_float(s).is_greater(0.99)
		assert_int(lows.size()).is_equal(2)  # 되오르는 골 둘 + 마지막 멈춤
		assert_float(lows[0].y).is_less(lows[1].y)
		assert_float(lows[1].x - lows[0].x).is_less(lows[0].x * 1.8)
		assert_int(BossFlingView.presses(0.05, total, d)).is_equal(0)
		assert_int(BossFlingView.presses(1.0, total, d)).is_equal(3)
	assert_float(BossFlingView.spring(0.0, d)).is_equal_approx(-1.0, 0.001)  # 멈춤에서 그대로 이어진다
	assert_float(BossFlingView.spring(d.spring_time, d)).is_equal_approx(0.0, 0.01)
	var turns := 0
	var was := BossFlingView.spring(0.08, d)
	for i in range(1, 44):
		var v := BossFlingView.spring(0.08 + i / 60.0, d)
		assert_float(absf(v - was)).is_less(0.4)
		if signf(v) != signf(was) and absf(v - was) > 0.02:
			turns += 1
		was = v
	assert_int(turns).is_greater_equal(3)  # 두 번 출렁
	assert_float(BossFlingView.shape(-1.0, d).y).is_less(0.75)


## 배 (29): 예고 동안 눌린 만큼 불룩해지고, 치는 순간이 가장 크고, 끝나면 제 크기. 틈 없이 이어진다.
func test_the_belly_swells_then_thrusts_and_goes_back() -> void:
	var d := BossDebuffData.new()
	assert_float(BossFlingView.belly(0.0, 1.2, 1.2, -1.0, d)).is_equal_approx(0.0, 0.01)
	assert_float(BossFlingView.belly(1.0, 1.2, BossFlingView.THRUST, -1.0, d)).is_equal_approx(d.belly.x, 0.02)
	assert_float(BossFlingView.belly(1.0, 1.2, 0.0, -1.0, d)).is_equal_approx(d.belly.y, 0.01)  # 맞는 틀에 이미 닿아 있다
	assert_float(BossFlingView.thrust(0.0)).is_equal_approx(BossFlingView.back(0.0), 0.01)
	assert_float(BossFlingView.belly(1.0, 1.2, INF, 0.0, d)).is_equal_approx(d.belly.y, 0.01)
	assert_float(BossFlingView.belly(1.0, 1.2, INF, d.spring_time, d)).is_equal_approx(0.0, 0.01)
	var was := d.belly.y
	for i in 60:
		var v := BossFlingView.belly(1.0, 1.2, INF, i / 60.0, d)
		assert_float(absf(v - was)).is_less(0.4)
		was = v


## 바람 줄은 지나온 길만 남기고, 내려서면 다 걷힌다.
func test_the_wind_follows_the_flight_and_fades() -> void:
	var w := FlingWind.new()
	for i in 40:
		w.follow(Vector2(i * 10.0, 0))
	assert_int(w.path.size()).is_equal(FlingWind.KEEP)
	assert_float(w.path[w.path.size() - 1].x).is_equal(390.0)
	for i in 40:
		w.fade()
	assert_int(w.path.size()).is_equal(0)


## 날아가는 몸 뒤 바람 (32): 곧은 막대가 아니라 휘고, 몸을 덮지 않고, 내려서면 걷힌다.
func test_the_wind_behind_a_flung_body_bends() -> void:
	var w := FlingWind.new()
	assert_array(Array(w.line(FlingWind.LANES[0]))).is_empty()
	for i in FlingWind.KEEP + 5:
		w.follow(Vector2(20.0 * i, 0.0))
	var body := w.path[w.path.size() - 1]
	for lane: Array in FlingWind.LANES:
		var at := w.line(lane)
		assert_int(at.size()).is_equal(WindHairs.POINTS)
		var a := at[0]
		var b := at[at.size() - 1]
		assert_float(absf((at[at.size() / 2] - (a + b) * 0.5).dot((b - a).normalized().orthogonal()))).is_greater(12.0)
		for p in at:
			assert_float(p.distance_to(body)).is_greater(25.0)
	for i in FlingWind.KEEP:
		w.fade()
	assert_array(Array(w.line(FlingWind.LANES[0]))).is_empty()


## 끝에서 느려지는 진짜 날기 (BossFling.speed)에서도, 걷히는 동안에도 다발 머리가 몸에 달라붙지 않는다.
func test_the_wind_stays_off_a_slowing_body() -> void:
	var w := FlingWind.new()
	var x := 0.0
	for i in 36:
		x += 420.0 / 0.6 * 2.0 * (1.0 - i / 36.0) / 60.0
		w.follow(Vector2(x, 0.0))
	for step in FlingWind.KEEP:
		for lane: Array in FlingWind.LANES:
			var at := w.line(lane)
			if not at.is_empty():
				assert_float(at[at.size() - 1].distance_to(Vector2(x, 0.0))).is_greater(35.0)
		w.fade()


## '피했다' 바람은 모든 대장이 붓털 다발. 구루시마는 제 바람 색 그대로 (가운데 먹빛 없음).
func test_a_dodged_pilsal_leaves_brush_hair() -> void:
	assert_float(PilsalResult.GUST.pass_mid.a).is_greater(0.0)
	var hook := load("res://data/combat/pilsal_answer/kurushima_hook.tres") as PilsalAnswerData
	assert_float(hook.hindrance.look.pass_mid.a).is_equal(0.0)
	var host: Node2D = auto_free(Node2D.new())
	add_child(host)
	var v := WindPassFx.add(host, PilsalResult.GUST, Vector2.ZERO, Vector2.RIGHT)
	v._process(WindPassFx.LIFE + 0.01)
	assert_bool(v.is_queued_for_deletion()).is_true()


## 꺾임이 커도 날아가는 거리·시간은 같고 첫 칸에 더 멀리 떨어진다 (33 오이당).
func test_snap_keeps_the_distance() -> void:
	var gone_px := {}
	var first := {}
	for snap: float in [1.0, 2.2]:
		var f := BossFling.new()
		f.d = BossDebuffData.new()
		f.d.fling_snap = snap
		f.px = 420.0
		f.secs = 0.65
		var sum := 0.0
		for i in 650:
			f.gone = (i + 0.5) * 0.001
			sum += f.speed() * 0.001
		gone_px[snap] = sum
		f.gone = 0.0
		first[snap] = f.speed() / 60.0
	assert_float(gone_px[1.0]).is_equal_approx(420.0, 1.0)
	assert_float(gone_px[2.2]).is_equal_approx(420.0, 1.0)
	assert_float(first[2.2]).is_greater(first[1.0] * 1.5)


## 배에 튕기면 곧바로 떠서 눕고(33), 풀리거나 다른 밀림이 오면 제 빠르기로 돌아온다. 던지기(갈다합)는 그대로.
func test_air_rise_is_only_for_the_belly_bounce() -> void:
	var h := HeroHinder.new()
	assert_float(h.air_rise).is_equal(1.0)
	h.fling(Vector2.DOWN, 0.1, Vector2(78, 0.6), 84.0)
	h.air_rise = 0.4
	h.hold(Vector2.ZERO, false, 1.0, 0.1)
	assert_float(h.air_rise).is_equal(1.0)
	assert_float(BossDebuffData.new().fling_rise).is_equal(1.0)
	var oid := (load("res://data/enemies/cc_frog.tres") as EnemyData).boss_feel.frenzy_skill.attack
	assert_float(oid.debuff.fling_rise).is_less(0.6)
