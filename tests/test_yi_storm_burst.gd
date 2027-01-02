extends StormShadowWorld
## 칼바람 환영검기 (01-02 사용자 승인): 세 묶음 박자, 총 피해 그대로, 막타 빼고 빨리, 남은 그림자도 막타 직전까지 벤다.

const BOSS := preload("res://data/enemies/boss_general.tres")


func _plain() -> BladeStormSkill:
	var s := _storm().duplicate() as BladeStormSkill
	s.look = s.look.duplicate() as BladeStormLook
	s.look.burst = null
	return s


func test_cuts_come_in_three_flurries_with_rests() -> void:
	var s := _storm()
	assert_object(YiStormBurst.of(s)).is_not_null()
	var n := s.cut_count(1.0)
	assert_int(n).is_equal(22)
	var at := s.cut_times(n, 0.9)
	assert_int(at.size()).is_equal(n)
	assert_float(at[0]).is_equal(0.0)
	assert_float(at[n - 1]).is_equal_approx(0.9, 0.0001)
	var rests := []
	for i in range(1, n):
		assert_float(at[i]).is_greater(at[i - 1])
		if at[i] - at[i - 1] > 0.06:
			rests.append(i)
	assert_array(rests).is_equal([5, 12, 21])  # 5 · 7 · 9칼 뒤
	assert_float(at[21] - at[20]).is_greater(at[5] - at[4])  # 막타 앞이 가장 길다


func test_rows_grow_with_charge_and_cards_and_end_before_the_finale() -> void:
	var s := _storm().duplicate() as BladeStormSkill
	for many in [0, 1, 4]:
		s.extra_cuts = 3 * many
		var was := 0
		for c: float in [0.34, 0.67, 1.0]:
			var total := YiFinalWave.hit_total(s, s.cut_total(c))
			assert_int(YiStormBurst.count_at(s.look.burst, s, total)).override_failure_message("많이 %d 모음 %.2f" % [many, c]).is_between(s.cut_count(c) - 1, s.cut_count(c) + 1)
			var r := YiCrescentFx.rows(s, s.cut_count(c), total)
			assert_int(r).is_greater(was)
			was = r
			var t := -1.0
			for j in r:
				var at := YiCrescentFx.row_time(s.look.crescent, j, r, total, s)
				assert_float(at).is_greater_equal(t)
				t = at
			assert_float(t).is_less(total - 0.04)
		assert_int(was).is_equal(9 + many)


## 덜 모아도 휘두름이 겹치지 않고 당김 앞에 끝난다.
func test_body_swings_fit_before_the_pull() -> void:
	var s := _storm().duplicate() as BladeStormSkill
	for many in [0, 4]:
		s.extra_cuts = 3 * many
		for c: float in [0.0, 0.34, 0.67, 1.0]:
			var total := YiFinalWave.hit_total(s, s.cut_total(c))
			var n := YiCrescentFx.swings(s, total)
			var step := YiCrescentFx.step(s, total)
			assert_float(step).is_greater_equal(s.look.burst.step_min - 0.001)
			assert_float((n - 1) * step + YiCrescentFx.SWING_END).override_failure_message("많이 %d 모음 %.2f" % [many, c]).is_less_equal(YiCrescentFx.pull_at(s, total) + 0.001)


## 예전 칼은 저마다 한 번씩만 맡긴다: 첫 칼은 첫 칼이, 빠지거나 겹치는 것 없이.
func test_every_old_cut_is_owed_once() -> void:
	for was in [7, 17, 29]:
		for now in [9, 21, 33]:
			assert_int(YiStormShare.old_at(0, now, was)).is_equal(0)
			assert_int(YiStormShare.old_at(now, now, was)).is_equal(was)
			for k in now:
				assert_int(YiStormShare.old_at(k + 1, now, was) - YiStormShare.old_at(k, now, was)).is_between(0, 1 + was / now)


## 거리마다 적 하나가 받는 피해 = 예전 박자와 같다: 초승달이 먼 적에게 늦게 닿아도 덜 맞지 않는다 (Codex: 400px -28%, 750px -30%).
func test_damage_by_distance_is_kept() -> void:
	for cs: Array in [[0, 0, 0], [2, 0, 0], [4, 0, 0], [0, 4, 0], [4, 4, 0], [4, 4, 4]]:  # [넓게, 많이, 옆 칼]
		for c: float in [0.0, 0.34, 1.0]:
			for k: float in [0.2, 0.45, 0.7, 0.85, 0.97]:
				var got := [_plain(), _storm().duplicate() as BladeStormSkill].map(func(s: BladeStormSkill) -> int:
					s.radius *= 1.0 + 0.318 * cs[0]
					s.extra_cuts = 3 * cs[1]
					s.side_cuts = cs[2]
					s.vfx_level = SkillRows.pack(1, cs[0], cs[1]) if cs[0] + cs[1] > 0 else 0
					enemies.clear()
					var e := _enemy_at(Vector2(0, -s.radius * k))
					s.cast(_far_ctx(), c)
					_seconds(s.cut_total(c) + 0.5, Vector2.ZERO)
					var lost := _taken(e)
					e.free()
					enemies.clear()
					return lost)
				assert_int(got[1]).override_failure_message("%s 모음 %.2f 거리 %.2f: %s" % [cs, c, k, got]).is_equal(got[0])


## 비스듬히 선 적도: 좌우 65도까지 10도 간격, 거리 열 칸. 중간에 줄 밖으로 빠졌다 드는 자리도, 갑옷 입은 대장도 예전과 같다.
func test_damage_at_every_angle_is_kept() -> void:
	for cs: Array in [[0, 0, 0], [2, 0, 0], [4, 4, 0], [4, 4, 4]]:
		for data: EnemyData in [HEAVY, BOSS]:
			var spots := _spots(330.0 * (1.0 + 0.318 * cs[0]))
			var got := [_plain(), _storm().duplicate() as BladeStormSkill].map(func(s: BladeStormSkill) -> Array: return _field(s, cs, spots, data, Vector2.ZERO))
			var off := []
			for i in spots.size():
				if absi(got[1][i] - got[0][i]) > (1 if cs[2] > 0 and data == BOSS else 0):  # 옆 칼과 섞이는 차례만 달라 갑옷의 반올림 1
					off.append("%s %d→%d" % [spots[i].round(), got[0][i], got[1][i]])
			assert_array(off).override_failure_message("%s %s: %d곳 %s" % [cs, data.resource_path.get_file(), off.size(), off.slice(0, 12)]).is_empty()


## 칼질 도중 움직이는 적도 같은 몫을 거듭 받지 않는다: 어느 자리도 칼을 다 맞은 것보다 많지 않고, 합은 예전 둘레.
func test_a_moving_foe_is_never_paid_twice() -> void:
	for cs: Array in [[0, 0, 0], [4, 4, 0]]:
		for walk: Vector2 in [Vector2(195, 0), Vector2(-240, 0), Vector2(0, 150), Vector2(0, -150)]:
			var spots := _spots(330.0 * (1.0 + 0.318 * cs[0]))
			var got := [_plain(), _storm().duplicate() as BladeStormSkill].map(func(s: BladeStormSkill) -> Array: return _field(s, cs, spots, HEAVY, walk))
			var full: int = _field(_plain(), cs, [Vector2(0, -60)], HEAVY, Vector2.ZERO)[0]
			var sums := [0, 0]
			for i in spots.size():
				assert_int(got[1][i]).override_failure_message("%s 걸음 %s 자리 %s" % [cs, walk, spots[i].round()]).is_less_equal(full)
				sums[0] += got[0][i]
				sums[1] += got[1][i]
			assert_float(float(sums[1]) / sums[0]).override_failure_message("%s 걸음 %s 합 %s" % [cs, walk, sums]).is_between(0.95, 1.15)  # 칼질이 0.1초 짧아 그동안 덜 벗어나는 만큼은 더 맞는다


## 잔 칼이 다 끝난 뒤 들어온 적은 막타만 맞는다.
func test_whoever_comes_after_the_cuts_takes_the_finale_only() -> void:
	var s := _storm().duplicate() as BladeStormSkill
	s.radius *= 1.636
	var e := _enemy_at(Vector2(0, 900))
	s.cast(_far_ctx(), 1.0)
	var total := YiFinalWave.hit_total(s, s.cut_total(1.0))
	_seconds(total - 0.06, Vector2.ZERO)
	e.global_position = Vector2(270, -380)
	_seconds(0.6, Vector2.ZERO)
	assert_int(_taken(e)).is_equal(YiStormBurst.shares(s, s.charge_scaling.damage_at(s.min_damage, s.max_damage, 1.0), 1.0, 22).y)


func _spots(r: float) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for a in range(-65, 66, 10):
		for k in range(1, 11):
			out.append(Vector2.UP.rotated(deg_to_rad(a)) * r * k * 0.1)
	return out


## 그 자리마다 하나씩 세우고 (걸음 = 초속 px) 다 모은 칼바람 한 번: 저마다 받은 피해.
func _field(s: BladeStormSkill, cs: Array, spots: Array, data: EnemyData, walk: Vector2) -> Array:
	s.radius = 330.0 * (1.0 + 0.318 * cs[0])
	s.extra_cuts = 3 * cs[1]
	s.side_cuts = cs[2]
	s.vfx_level = SkillRows.pack(1, cs[0], cs[1]) if cs[0] + cs[1] > 0 else 0
	enemies.clear()
	for at: Vector2 in spots:
		_enemy_at(at, data)
	s.cast(_far_ctx(), 1.0)
	for i in ceili((s.cut_total(1.0) + 0.5) / DT):
		for e: Enemy in enemies:
			e.global_position += walk * DT
		_tick(Vector2.ZERO)
	var out := enemies.map(func(e: Enemy) -> int: return _taken(e))
	for e: Enemy in enemies:
		e.free()
	enemies.clear()
	return out


func _far_ctx() -> SkillContext:
	var x := SkillContext.new()
	x.player = player
	x.world = self
	x.projectile_scene = PROJECTILE_SCENE
	x.hit_stop_enabled = false
	x.enemy_source = func() -> Array: return enemies
	return x


## 졸병은 묶음 사이 쉼과 막타 앞 쉼에도 풀리지 않는다.
func test_soldiers_stay_held_through_the_rests() -> void:
	var s := _storm().duplicate() as BladeStormSkill
	for many in [0, 4]:
		s.extra_cuts = 3 * many
		for c: float in [0.34, 1.0]:
			var n := s.cut_count(c)
			var total := YiFinalWave.hit_total(s, s.cut_total(c))
			var at := s.cut_times(n, total)
			for i in range(1, n):
				assert_float(YiStormBurst.hold(s, total / (n - 1), n)).is_greater(at[i] - at[i - 1] + DT)


## 몸이 실제로 휘두르는 수 = 정한 수: 많이 넷이어도 막타 앞에서 먼저 멎지 않는다 (영웅과 그림자 같은 길).
func test_the_body_swings_as_many_times_as_planned() -> void:
	var s := _storm().duplicate() as BladeStormSkill
	for many in [0, 4]:
		s.extra_cuts = 3 * many
		var total := YiFinalWave.hit_total(s, s.cut_total(1.0))
		var n := YiCrescentFx.swings(s, total)
		assert_int(n).is_equal(s.look.burst.swings + 3 * many / 2)
		var dirs := BladeStormFx.body_dirs(s, s.look.body_motion, Vector2.UP, total)
		var got := YiStormRows.swing_dirs(dirs, n)
		assert_int(got.size()).is_equal(n)
		assert_array(got.slice(0, mini(n, dirs.size()))).is_equal(dirs.slice(0, n))


## 환영검기가 없을 때의 예전 박자. 12-19 환영검무식: 잔 칼 간격이 점점 빨라지고 막타 앞 한 박 쉼, 첫 칼 0·막타 = 총 시간.
func test_cuts_speed_up_then_pause_before_the_final() -> void:
	var s := _plain()
	var at := s.cut_times(18, 1.1)
	assert_int(at.size()).is_equal(18)
	assert_float(at[0]).is_equal(0.0)
	assert_float(at[17]).is_equal_approx(1.1, 0.0001)
	for i in range(2, 17):
		assert_float(at[i] - at[i - 1]).is_less_equal(at[i - 1] - at[i - 2] + 0.0001)  # 빨라짐
	assert_float(at[17] - at[16]).is_greater(at[16] - at[15])  # 막타 앞 쉼


func test_long_storm_keeps_its_own_beat() -> void:
	var s := _storm().duplicate() as BladeStormSkill
	s.line_k = 1
	assert_object(YiStormBurst.of(s)).is_null()
	assert_int(s.cut_count(1.0)).is_equal(18)
	assert_float(s.cut_total(1.0)).is_equal_approx(1.1, 0.001)


## 떠난 뒤 그림자는 막타 자세(0.1초 안쪽)에 들기 전까지 한 자세로 0.06초 넘게 멈추지 않는다 (사용자 "빠져나오면 그림자 움직임이 멈추는거 같은데").
func test_the_shadow_keeps_slashing_until_the_finale() -> void:
	_cast_and_walk()
	var sh: YiStormShadow = _shadow()
	assert_object(sh).is_not_null()
	if sh.sweep.x <= 0.0:
		fail("그림자가 막타 획 없이 섰다")
		return
	assert_float(sh.total - sh.sweep.y * 0.5 - sh.wind_at).is_less_equal(0.06)
	var same := 0
	var was := []
	var t := 0.2
	while t < sh.wind_at:
		var p := sh.pose_at(t)
		same = same + 1 if p == was else 0
		assert_int(same).override_failure_message("%.2f초 %s" % [t, p]).is_less(4)
		was = p
		t += DT


func _shadow() -> YiStormShadow:
	for n in get_tree().get_nodes_in_group(SHADOW_GROUP):
		if not n.is_queued_for_deletion():
			return n as YiStormShadow
	return null


## 칼끝 먹 띠는 잔 칼 동안만 짧고 떠나면 풀린다.
func test_blade_trail_is_quick_only_during_the_small_cuts() -> void:
	var trail: BladeTrailFx = auto_free(BladeTrailFx.new())
	trail.life = 0.22
	trail.quick(0.09, 0.6)
	assert_float(trail._life_now()).is_equal_approx(0.09, 0.0001)
	trail._clock += 0.61
	assert_float(trail._life_now()).is_equal_approx(0.22, 0.0001)
	trail.quick(0.09, 0.6)
	trail.unclip()
	assert_float(trail._life_now()).is_equal_approx(0.22, 0.0001)
