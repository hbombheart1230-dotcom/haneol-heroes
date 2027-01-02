extends StormShadowWorld
## 칼바람 그림자 (사용자 12-23 '칼바람 시전 중에 이동하면 순신 그림자는 그냥 계속 남아서 썰게 해줘'):
## 시전한 뒤 새로 움직이거나 내닫으면 영웅은 바로 풀려나고, 그림자가 시전 자리에서 남은 칼·막타를 그대로 친다.
## 떠나면 시전 무적은 끝난다. 모으던 손가락·누르고 있던 스틱·탭은 떠남이 아니다. 아무것도 안 하면 예전 그대로 (test_blade_storm).


## 앞 150px 졸병 하나가 카드 없는 칼바람 한 번에 받는 총 피해 (몰래 늘거나 줄면 걸린다).
## 238 → 248 (12-28): 새 초승달이 첫 휘두름(0.085초)에 닿아 잔 칼을 14번이 아니라 15번 맞는다 (10 × 15 + 막타 98).
## 환영검기 (40)도 248: 칼 수와 닿는 때가 달라져도 적마다 예전 박자로 맞았을 만큼을 나눠 친다 (YiStormShare).
const TAKEN_150 := 248


# --- 1. 아무것도 안 하면 그대로 ---

func test_doing_nothing_keeps_the_hero_planted_to_the_end() -> void:
	var e := _enemy_at(Vector2(0, -150))
	_cast()
	_seconds(_storm().cut_total(1.0) - 0.05, Vector2.ZERO)
	assert_bool(_planted()).is_true()
	assert_int(_shadows().size()).is_equal(0)
	assert_vector(player.global_position).is_equal(Vector2.ZERO)
	_seconds(0.3, Vector2.ZERO)
	assert_int(_taken(e)).is_equal(TAKEN_150)


# --- 2. 걷거나 내닫으면 풀려나고 칼질은 그대로 ---

func test_walking_after_the_cast_frees_the_hero_at_once() -> void:
	_cast()
	_ticks(6, Vector2.ZERO)
	assert_bool(_planted()).is_true()
	_ticks(3, Vector2.RIGHT)
	assert_float(player.stand_left).is_equal(0.0)
	assert_bool(player.walk_locked).is_false()
	assert_float(player.walk_velocity().x).is_greater(0.0)
	_ticks(20, Vector2.RIGHT)
	assert_float(player.global_position.x).is_greater(80.0)
	assert_int(_slashing().size()).is_equal(1)
	assert_vector((_slashing()[0] as Node2D).global_position).is_equal_approx(Vector2.ZERO, Vector2.ONE)


func test_dash_after_the_cast_frees_the_hero_at_once() -> void:
	_cast()
	_ticks(6, Vector2.ZERO)
	assert_bool(player.request_dash(Vector2.RIGHT)).is_true()
	assert_float(player.stand_left).is_equal(0.0)
	assert_int(_slashing().size()).is_equal(1)
	_ticks(12, Vector2.ZERO)
	assert_float(player.global_position.x).is_greater(150.0)


## 피해·칼 시각·묶기가 서 있을 때와 똑같다 (틱마다 누적 피해와 기절을 견줌), 막타는 시전 자리에서 바깥으로 날린다.
func test_shadow_cuts_match_the_planted_cuts() -> void:
	var logs: Array = []
	var totals: Array = []
	for leave: bool in [false, true]:
		before_test()
		var e := _enemy_at(Vector2(60, -150))
		var line: Array = []
		_cast()
		for i in ceili((_storm().cut_total(1.0) + 0.2) / DT):
			_tick(Vector2.RIGHT if leave and i >= 6 else Vector2.ZERO)
			line.append([_taken(e), e.is_stunned()])
		totals.append(_taken(e))
		assert_float(e.knockback.normalized().dot(Vector2(60, -150).normalized())).is_greater(0.99)
		logs.append(line)
	assert_int(totals[1]).is_equal(totals[0])  # 그림자 = 본체
	assert_int(totals[0]).is_equal(TAKEN_150)
	assert_float(player.global_position.x).is_greater(200.0)
	assert_array(logs[1]).is_equal(logs[0])


## 떠난 영웅 몸 그림은 번쩍 자리(순간이동 벰)에서 풀려나 제자리로.
func test_hero_body_stops_slashing_when_he_leaves() -> void:
	_cast()
	_ticks(9, Vector2.ZERO)
	assert_float(BodyMotion.offset(view).length()).is_greater(1.0)
	player.request_dash(Vector2.RIGHT)
	assert_vector(BodyMotion.offset(view)).is_equal(Vector2.ZERO)
	_ticks(30, Vector2.ZERO)
	assert_vector(BodyMotion.offset(view)).is_equal(Vector2.ZERO)


# --- 4. 무적은 서 있는 값 ---

func test_leaving_on_foot_ends_the_cast_invulnerability() -> void:
	_cast_and_walk()
	assert_bool(player.is_invulnerable()).is_false()
	var hp := player.health.current
	assert_bool(player.apply_hit(5)).is_true()
	assert_int(player.health.current).is_less(hp)


func test_dash_out_keeps_only_the_dash_invulnerability() -> void:
	_cast()
	_ticks(6, Vector2.ZERO)
	player.request_dash(Vector2.RIGHT)
	assert_bool(player.is_invulnerable()).is_true()
	while player.is_dashing():
		_tick(Vector2.ZERO)
	assert_bool(player.is_invulnerable()).is_false()


## 다른 데서 얻은 무적(칼질 중에 얻은 것도)은 떠나도 제 시간만큼 남는다.
func test_leaving_keeps_invulnerability_from_elsewhere() -> void:
	_cast()
	_ticks(3, Vector2.ZERO)
	player.grant_invulnerability(0.5)
	_ticks(3, Vector2.ZERO)
	_ticks(3, Vector2.RIGHT)
	assert_float(player.stand_left).is_equal(0.0)
	assert_float(player.skill_invuln_left()).is_equal_approx(0.5 - 6.0 * DT, 0.02)


# --- 5. 떠난 뒤 다른 기술, 그림자는 하나 ---

func test_other_skills_work_while_the_shadow_slashes() -> void:
	var e := _enemy_at(Vector2(0, -150))
	_cast_and_walk()
	assert_object(caster.cast(SkillCaster.Slot.DASH, 0.0)).is_not_null()
	assert_bool(player.request_dash(Vector2.RIGHT)).is_true()
	assert_int(_slashing().size()).is_equal(1)
	_seconds(_storm().cut_total(1.0) + 0.2, Vector2.ZERO)
	assert_int(_taken(e)).is_greater_equal(_full())


func test_recast_ends_the_old_shadow_without_refund() -> void:
	var e := _enemy_at(Vector2(0, -150))
	var old := _cast_and_walk()
	_ticks(12, Vector2.RIGHT)
	player.global_position = Vector2(2000, 0)  # 새 칼바람은 옛 적에 닿지 않는다
	var before := _taken(e)
	assert_int(before).is_greater(0)
	assert_float(caster.cooldown_left(SkillCaster.Slot.CHARGE)).is_greater(3.0)
	var run := _cast()
	assert_bool(old.finished).is_true()
	assert_bool(run.finished).is_false()
	assert_float(caster.cooldown_left(SkillCaster.Slot.CHARGE)).is_equal_approx(_storm().cooldown, 0.001)
	assert_int(_slashing().size()).is_equal(0)
	_ticks(6, Vector2.ZERO)
	_ticks(3, Vector2.RIGHT)
	assert_int(_slashing().size()).is_equal(1)
	assert_float((_slashing()[0] as Node2D).global_position.x).is_equal_approx(2000.0, 1.0)
	_seconds(_storm().cut_total(1.0) + 0.2, Vector2.ZERO)
	assert_int(_taken(e)).is_equal(before)


# --- 6. 쓰러짐·구역 넘기 ---

func test_death_stops_the_shadow() -> void:
	var e := _enemy_at(Vector2(0, -150))
	var run := _cast_and_walk()
	player.health.current = 0
	var before := _taken(e)
	_seconds(_storm().cut_total(1.0) + 0.2, Vector2.ZERO)
	assert_bool(run.finished).is_true()
	assert_int(_taken(e)).is_equal(before)
	assert_int(_slashing().size()).is_equal(0)


func test_zone_change_stops_the_shadow() -> void:
	var e := _enemy_at(Vector2(0, -150))
	var run := _cast_and_walk()
	var before := _taken(e)
	caster.cancel_runs()
	assert_bool(run.finished).is_true()
	assert_int(_slashing().size()).is_equal(0)
	_seconds(_storm().cut_total(1.0) + 0.2, Vector2.ZERO)
	assert_int(_taken(e)).is_equal(before)
	assert_int(get_children().filter(func(n: Node) -> bool: return n is Projectile).size()).is_equal(0)


# --- 7. 갈래 패 ---

func test_extra_cuts_are_finished_by_the_shadow() -> void:
	var runs: Array = []  # [맞은 수, 총 피해]: 서 있을 때와 떠났을 때
	for leave: bool in [false, true]:
		before_test()
		_storm().extra_cuts = 9
		var e := _enemy_at(Vector2(0, -150))
		_cast()
		var last := _taken(e)
		var hits := int(last > 0)
		for i in ceili((_storm().cut_total(1.0) + 0.2) / DT):
			_tick(Vector2.RIGHT if leave and i >= 6 else Vector2.ZERO)
			hits += int(_taken(e) != last)
			last = _taken(e)
		runs.append([hits, _taken(e)])
	assert_float(player.global_position.x).is_greater(200.0)
	assert_array(runs[1]).is_equal(runs[0])
	# 12-28: 먼 적은 줄이 닿기 전 첫 몇 칼은 안 맞는다. 그래도 갈래 패 몫만큼 더 맞는다
	assert_int(runs[1][0]).is_greater(_storm().cut_count(1.0) - _storm().extra_cuts)
	assert_int(runs[1][1]).is_greater(_full())


## 세 갈래·물길: 끝 해일과 물길이 떠난 영웅이 아니라 시전 자리에서 나간다.
func test_waves_and_path_start_at_the_shadow() -> void:
	_storm().path_time = 4.0
	_cast_and_walk()
	_seconds(_storm().cut_total(1.0) + 0.05, Vector2.RIGHT)
	assert_float(player.global_position.x).is_greater(200.0)
	var waves := get_children().filter(func(n: Node) -> bool: return n is Projectile)
	assert_int(waves.size()).is_equal(1)
	for w: Projectile in waves:
		assert_float(w.global_position.length()).is_less(1.0)
	var paths := get_children().filter(func(n: Node) -> bool: return n is YiWaterPath)
	assert_int(paths.size()).is_equal(1)
	assert_float((paths[0] as YiWaterPath).a.length()).is_less(1.0)


# --- 8. 그림자 ---

## 막타 뒤 붓결로 흩어져 사라진다 (남지 않음).
func test_shadow_dissolves_after_the_final_cut() -> void:
	_cast_and_walk()
	var s: Node = _slashing()[0]
	for i in ceili((_storm().cut_total(1.0) + 0.1) / DT):
		s.call("_process", DT)
	assert_bool(s.call("is_fading")).is_true()
	for i in 60:
		if not s.is_queued_for_deletion():
			s.call("_process", DT)
	assert_bool(s.is_queued_for_deletion()).is_true()


## 같이 싸우는 순신(부르기)은 AI가 늘 걷게 하므로 떠나지 않는다 — 예전 그대로.
func test_summoned_ally_stays_planted() -> void:
	player.set_meta(&"ally_hero", true)
	_cast()
	_ticks(6, Vector2.ZERO)
	_ticks(10, Vector2.RIGHT)
	assert_bool(_planted()).is_true()
	assert_int(_shadows().size()).is_equal(0)


## 다 채움 막타: 훑는 획에 맞은 적은 흰 줄에 또 안 맞고, 화면 밖으로 나가는 줄은 먼 적도 맞히며, 그새 옆으로 빠진 적은 안 맞는다.
func test_exit_front_hits_each_far_enemy_once() -> void:
	var s := _storm()
	s.vfx_level = SkillRows.pack(1, SkillRows.full(), SkillRows.full())
	assert_bool(YiFinalWave.exits(s)).is_true()
	var ctx := SkillContext.new()
	ctx.player = player
	ctx.enemy_source = func() -> Array: return enemies
	ctx.set_meta(YiFinalWave.EXIT_META, 400.0)
	var near := _enemy_at(Vector2(0, -150.0))
	var side := _enemy_at(Vector2(200.0, 0))
	var back := _enemy_at(Vector2(0, 150.0))
	var far := _enemy_at(Vector2(0, -s.radius - 200.0))
	var stepped := _enemy_at(Vector2(40, -s.radius - 200.0))
	var got: Array = []
	YiFinalWave.hits(s, ctx, Vector2.ZERO, Vector2.UP, func(e: Enemy) -> void: got.append(e))
	assert_array(got).contains_exactly_in_any_order([near, side])  # 획이 지난 데는 바로 (옆까지, 등 뒤는 아니다)
	stepped.global_position.x = 900.0
	_seconds(0.6, Vector2.ZERO)
	assert_array(got).contains_exactly_in_any_order([near, side, far])
	assert_int(_taken(back)).is_equal(0)


## 그림자의 막타도 몸과 같은 가로 베기: 어느 쪽을 겨눠도 획의 각과 칼의 각이 가까운 칸을 고른다 (사용자 12-28).
func test_shadow_swings_the_finale_with_the_stroke() -> void:
	for aim in [Vector2.RIGHT, Vector2.UP, Vector2.LEFT, Vector2.DOWN]:
		before_test()
		player.facing = aim
		_cast_and_walk()
		var s := _slashing().back() as YiStormShadow  # 앞 바퀴의 그림자도 남아 있다
		for k in 9:
			var u := k / 8.0
			var want: float = aim.angle() + lerpf(-s.sweep.x, s.sweep.x, u * u * (3.0 - 2.0 * u))
			var p := s.pose_at(s.total + (u - 0.5) * s.sweep.y)
			assert_str(p[1]).is_equal("cast_dash")
			var deg := s.data.swing_deg[s.sheet.dir_index(p[3]) * 6 + int(p[2])]
			assert_float(absf(rad_to_deg(angle_difference(deg_to_rad(deg), want)))).override_failure_message("%s %d" % [aim, k]).is_less(35.0)


## 떠난 뒤 다른 쪽 공격은 제 칼자국을 그린다: 앞쪽만 남기던 잘라내기가 풀린다 (독립 검토 12-28).
func test_leaving_releases_the_trail_clip() -> void:
	var trail: BladeTrailFx = auto_free(BladeTrailFx.new())
	player.set_meta(BladeTrailFx.META, trail)
	_cast()
	trail.clip(Vector2.UP, 5.0)
	_ticks(6, Vector2.ZERO)
	_ticks(3, Vector2.RIGHT)
	assert_vector(trail.clip_dir).is_equal(Vector2.ZERO)


## 다 채움 실제 시전: 길이 끝에 몸이 걸친 적도, 그 너머 화면 안 적도 막타(큰 피해)는 딱 한 번 (전에는 걸친 적이 두 번 맞았다).
func test_full_finale_strikes_edge_and_far_enemy_once() -> void:
	var s := _storm()
	s.vfx_level = SkillRows.pack(1, SkillRows.full(), SkillRows.full())
	player.facing = Vector2.RIGHT
	caster.enemy_source = func() -> Array: return enemies
	var foes := [_enemy_at(Vector2(s.radius + 12.0, 0)), _enemy_at(Vector2(s.radius + 60.0, 0))]
	var last := [0, 0]
	var big := [0, 0]
	_cast()
	for i in ceili((s.cut_total(1.0) + 0.9) / DT):
		_tick(Vector2.ZERO)
		for k in 2:
			var now_taken := _taken(foes[k])
			if now_taken - int(last[k]) >= 60:  # 잔 칼은 10 남짓
				big[k] += 1
			last[k] = now_taken
	assert_array(big).override_failure_message("big=%s taken=%s vp=%s" % [big, last, get_viewport().get_visible_rect()]).is_equal([1, 1])
