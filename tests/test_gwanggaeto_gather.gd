extends GdUnitTestSuite
## 광개토 2번 벽력돌파 끌어모으기 (사용자 2026-11-29 "내닫기 후 기술에서 끌어당기고, 광개토가 단단해지고"):
## 벽력돌파가 나가는 순간 내닫은 길 둘레 gather_radius 안 적을 길 쪽으로 끌고, 끌린 적이 천둥에 맞는다. 우두머리·갑옷 정예는 끌리지 않는다 (크게 날리기와 같은 규칙).
## 끈 뒤 brace_time초 받는 피해 × brace_mult (금빛 테두리). brace_invuln은 데이터로만 바꿀 수 있는 무적 안.

const GW := preload("res://data/heroes/gwanggaeto.tres")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const PROJECTILE_SCENE := preload("res://scenes/projectile.tscn")
const HEAVY := preload("res://data/enemies/heavy.tres")
const CHASER := preload("res://data/enemies/chaser.tres")
const BOSS := preload("res://data/enemies/boss_general.tres")
const DT := 1.0 / 60.0

var player: Player
var enemies: Array = []
var ctx: SkillContext


func before_test() -> void:
	enemies = []
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	player.hero = GW
	add_child(player)
	player.global_position = Vector2.ZERO
	ctx = SkillContext.new()
	ctx.player = player
	ctx.world = self
	ctx.projectile_scene = PROJECTILE_SCENE
	ctx.hit_stop_enabled = false
	ctx.enemy_source = func() -> Array: return enemies


func after_test() -> void:
	for c in get_children():
		if c is WaveRake or c is DamageZone:
			remove_child(c)
			c.free()
	EnemyAttack.active_windups = 0


## 기본은 잡몹 (chaser, 넉백 배율 1) 허수아비: 천둥에 죽지 않게 체력만 크게.
func _enemy_at(pos: Vector2, data: EnemyData = CHASER) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = data
	add_child(auto_free(e))
	e.health.max = 9999
	e.health.current = 9999
	e.set_physics_process(false)
	e.global_position = pos
	enemies.append(e)
	return e


## 길 (0,0)→(300,0)을 내닫고 놓는다. delay 동안 적을 굴린다 (끌림만, 쫓을 대상 없음).
## 물리 프레임 하나를 먼저 기다려야 move_and_slide가 제 delta로 움직인다 (test_big_push와 같음).
func _cast_and_settle(s: ThunderTrailSkill) -> SkillRun:
	await get_tree().physics_frame
	player.request_dash(Vector2.RIGHT)
	player.global_position = Vector2(300, 0)
	var run := s.cast(ctx, 0.0)
	var f := Feedback.feel_data()  # 끌린 적이 내려앉아 묶인 뒤 천둥 (wait_landing)
	var wait := maxf(s.delay, f.big_push_hold + f.big_push_time + s.land_gap + s.land_hold) if s.wait_landing else s.delay
	for i in int(wait / DT) + 2:
		for e: Enemy in enemies:
			e._physics_process(DT)
		run.tick(DT)
	return run


func _rake_out() -> void:
	for i in 60:
		for n in get_children():
			if n is WaveRake and not n.is_queued_for_deletion():
				(n as WaveRake)._physics_process(DT)


func test_data_has_gather_and_brace() -> void:
	var s := GW.kit.dash as ThunderTrailSkill
	assert_float(s.gather_radius).is_greater(s.width * 0.5)  # 판정 폭보다 멀리서 끈다
	assert_float(s.gather_max_px).is_greater_equal(s.gather_radius - s.width * 0.5)  # 반경 끝에서도 길 판정 안까지
	assert_float(s.brace_time).is_equal_approx(1.5, 0.01)  # 기본: 받는 피해 절반 1.5초
	assert_float(s.brace_mult).is_equal_approx(0.5, 0.01)
	assert_float(s.brace_invuln).is_equal(0.0)  # 무적 안은 데이터로만
	assert_bool(s.brace_rim_color.is_equal_approx(Color(1, 0.97, 0.86, 0.9))).is_true()  # 사용자 12-16: 광개토 파랑 없음 → 노란 흰빛 (11-30 푸른 흰빛 대신)


func test_pulls_nearby_enemies_onto_path_and_thunder_hits_them() -> void:
	var s: ThunderTrailSkill = GW.kit.dash.duplicate()
	var near := _enemy_at(Vector2(150, 140))  # 판정 폭(55) 밖, 끌기 반경(260) 안
	var far := _enemy_at(Vector2(150, 340))  # 끌기 반경 밖 (예전과 같은 여유 80px)
	await _cast_and_settle(s)
	assert_float(absf(near.global_position.y)).is_less(s.width * 0.5)  # 길 위로 모였다
	assert_float(far.global_position.y).is_equal_approx(340.0, 0.5)  # 그대로
	_rake_out()
	assert_int(near.health.current).is_equal(near.health.max - s.damage)  # 끌린 적이 천둥에 맞는다
	assert_int(far.health.current).is_equal(far.health.max)
	enemies.clear()
	var heavy := _enemy_at(Vector2(150, 140), HEAVY)  # 무거운 적 (넉백 배율 0.3·버팀)은 길까지 오지 않는다
	await _cast_and_settle(s)
	assert_float(absf(heavy.global_position.y)).is_greater(s.width * 0.5)


func test_boss_barely_moves_and_zero_radius_is_old_behaviour() -> void:
	var s: ThunderTrailSkill = GW.kit.dash.duplicate()
	var boss := _enemy_at(Vector2(150, 140), BOSS)
	await _cast_and_settle(s)
	assert_float(absf(boss.global_position.y)).is_equal_approx(140.0, 1.0)  # 우두머리는 끌리지 않는다
	s.gather_radius = 0.0
	var e := _enemy_at(Vector2(150, 140))
	assert_int(s.gather(ctx, Vector2.ZERO, Vector2(300, 0))).is_equal(0)
	assert_bool(e.launch.active()).is_false()  # 끌기는 launch로 간다


func test_brace_halves_damage_then_wears_off() -> void:
	var s: ThunderTrailSkill = GW.kit.dash.duplicate()
	s.gather(ctx, Vector2.ZERO, Vector2(300, 0))
	assert_bool(player.brace.active()).is_true()
	var hp := player.health.current
	player.apply_hit(20)
	assert_int(hp - player.health.current).is_equal(roundi(20 * s.brace_mult))
	player.brace.tick(s.brace_time + 0.01)
	assert_bool(player.brace.active()).is_false()
	assert_int(player.brace.apply(20)).is_equal(20)


func test_invuln_option_from_data() -> void:
	var s: ThunderTrailSkill = GW.kit.dash.duplicate()
	s.brace_time = 0.0
	s.brace_invuln = 0.5
	s.gather(ctx, Vector2.ZERO, Vector2(300, 0))
	assert_bool(player.brace.active()).is_false()
	assert_float(player.skill_invuln_left()).is_greater_equal(0.5)


## 테두리 색은 데이터 값 (알파 0이면 회피 금테 색 그대로).
func test_brace_rim_color_from_data() -> void:
	var s: ThunderTrailSkill = GW.kit.dash.duplicate()
	s.gather(ctx, Vector2.ZERO, Vector2(300, 0))
	assert_float(player.brace.color.a).is_equal(s.brace_rim_color.a)
	player.brace.left = 0.0
	s.brace_rim_color = Color(0.8, 0.9, 1.0, 0.9)
	s.gather(ctx, Vector2.ZERO, Vector2(300, 0))
	assert_bool(player.brace.color.is_equal_approx(Color(0.8, 0.9, 1.0, 0.9))).is_true()


## 끌기가 보이게 (사용자 2026-11-30 "끌어당기기가 안 보인다", 안 가 + 나): 더 멀리서·더 많이 끌고, 끌리는 동안 뜨고,
## 먹선 굵게, 끄는 순간 짧은 멈춤 + 쿵. 값은 gwanggaeto.tres.
func test_gather_is_visible_from_data() -> void:
	var s := GW.kit.dash as ThunderTrailSkill
	# 2026-12-06 사용자 ①: 끌기 반경은 단계로 크고 시작은 줄임 (200 → 3단계 ×1.3 = 260, 예전 고정 260)
	assert_float(s.gather_radius * 1.3).is_greater_equal(250.0)  # 3단계 판정 배율 ×1.3
	assert_bool(SkillGrowthData.get_default().hit_props.has("gather_radius")).is_true()
	assert_float(s.gather_max_px).is_greater_equal(230.0)
	assert_float(s.gather_line_width).is_greater(4.0)
	assert_float(s.gather_lift_px).is_greater(0.0)
	assert_float(s.gather_stop).is_equal_approx(0.05, 0.001)
	assert_bool(s.gather_sfx != &"").is_true()


func test_pulled_enemy_lifts_mid_pull_and_lands() -> void:
	var s: ThunderTrailSkill = GW.kit.dash.duplicate()
	var e := _enemy_at(Vector2(150, 200))
	await get_tree().physics_frame
	s.gather(ctx, Vector2.ZERO, Vector2(300, 0))
	assert_bool(e.launch.active()).is_true()
	var top := 0.0
	for i in 60:
		e._physics_process(DT)
		top = maxf(top, e.launch.lift())
	assert_float(top).is_greater(s.gather_lift_px * 0.5)  # 떴다
	assert_float(e.launch.lift()).is_equal(0.0)  # 내려앉음
	var boss := _enemy_at(Vector2(150, 140), BOSS)
	s.gather(ctx, Vector2.ZERO, Vector2(300, 0))
	assert_float(boss.launch.lift()).is_equal(0.0)  # 우두머리는 그대로


## 끌려 뜬 적이 그 사이 쓰러지면 내려앉는다 (Codex e4ada372: 죽는 동작이 뜬 자리에서 멈춰 있던 것).
func test_death_drops_the_lift() -> void:
	var s: ThunderTrailSkill = GW.kit.dash.duplicate()
	var e := _enemy_at(Vector2(150, 200))
	await get_tree().physics_frame
	s.gather(ctx, Vector2.ZERO, Vector2(300, 0))
	for i in 10:
		e._physics_process(DT)
	assert_float(e.launch.lift()).is_greater(0.0)
	e.health.kill()
	assert_bool(e.health.is_dead()).is_true()
	assert_float(e.launch.lift()).is_equal(0.0)


## 끌려 뜬 적이 기절하면 내려앉는다 (Codex b61bcce3: 기절 중에도 떠 있던 것).
## 12-16 띄워서 패기: 그 자리에서 뚝(0)이 아니라 그 높이에서 떨어져 곧 땅 (높이가 다시 오르지 않음).
func test_stun_drops_the_lift() -> void:
	var s: ThunderTrailSkill = GW.kit.dash.duplicate()
	var e := _enemy_at(Vector2(150, 200))
	await get_tree().physics_frame
	s.gather(ctx, Vector2.ZERO, Vector2(300, 0))
	for i in 10:
		e._physics_process(DT)
	assert_float(e.launch.lift()).is_greater(0.0)
	var before := e.launch.lift()
	e.stun(1.0)
	EnemySprite.pose(e, 0.0)
	assert_float(e.launch.lift()).is_less_equal(before + 0.01)
	var last := e.launch.lift()
	for i in 21:  # 0.35초 안에 땅
		e._physics_process(DT)
		assert_float(e.launch.lift()).is_less_equal(last + 0.01)
		last = e.launch.lift()
	assert_float(e.launch.lift()).is_equal(0.0)
