extends GdUnitTestSuite
## 보스 틀 적장 위협 수단 (12-09, 보통부터 — 틀이 걸린 우두머리만): 내닫기 읽기 (피한 자리 이어치기·내닫기 끝 다시 겨눔·무적 끝에 침,
## 필살 사슬 포함), 자기 붙잡기 절반 (hold_scale), 두 박자 예고 (작은 수 0.45~0.6초·큰 수 1.0~1.3초 + 늦게 치기, 큰 수 피해 영웅 체력 40%),
## 체력 배율 (hp_mult 1.44 = +15% × +25%). 틀 없는 우두머리는 그대로.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const BOSS := preload("res://tests/data/waki_19_2e.tres")  # 옛 15기술 데이터 (4기술 전): 돌진 읽기·늦게 치기·필살 띠 장치를 본다
const FRAME := preload("res://data/combat/boss_frame.tres")

var player: Player
var sp: EnemySpawner
var now := 100.0


func before_test() -> void:
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector2(0, 150)
	player.health.max = 200
	player.health.current = 200
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)
	now = 100.0
	EnemyAttack.clock = func() -> float: return now


func after_test() -> void:
	EnemyAttack.active_windups = 0
	EnemyAttack.clock = Callable()


func _boss(d: EnemyData = BOSS) -> Enemy:
	var b: Enemy = sp.spawn_at(d, Vector2.ZERO)
	b.set_physics_process(false)
	b.phase_invuln = 0.0
	b.attack.state = EnemyAttack.State.READY
	b.attack.hold_left = 0.0
	b.attack._cooldown = 0.0
	return b


## d를 이어치기 다음 타(chained)로 겨누기 시작하고 예고 시작 처리까지.
func _chain_windup(b: Enemy, d: EnemyAttackData) -> EnemyAttack:
	var a := b.attack
	a.data = d
	a._chained = true
	assert_bool(a.begin_windup(b.global_position, player)).is_true()
	EnemyActions.on_windup(b)
	return a


func _dashed(ago: float, invuln: float) -> void:
	player._since_dash_start = ago
	player.grant_invulnerability(invuln)


func _all_attacks(d: EnemyData) -> Array[EnemyAttackData]:
	var out: Array[EnemyAttackData] = []
	var lists: Array = [d.patterns]
	for ph in d.phases:
		lists.append(ph.patterns)
	lists.append(d.boss_feel.extra_phase.patterns)
	for l in lists:
		for x0: EnemyAttackData in l:
			var x := x0
			for i in 8:
				if x == null:
					break
				if not out.has(x):
					out.append(x)
				x = x.follow_up
	return out


func test_hp_mult_framed_only() -> void:
	var hero := load("res://data/heroes/yi_sun_sin.tres") as HeroData
	var u := UnframedBoss.of(BOSS)
	assert_float(FRAME.hp_mult).is_equal_approx(1.15, 0.001)  # 1장 띠 (12-10 측정: 1.44 → 순신 53/108, 1.3 → 72/108)
	assert_float(BossHpScale.mult(BOSS, hero)).is_equal_approx(BossHpScale.mult(u, hero) * FRAME.hp_mult, 0.001)
	assert_int(BossHpScale.for_hero(BOSS, hero).max_hp).is_equal(roundi(BOSS.max_hp * BossHpScale.mult(u, hero) * FRAME.hp_mult))
	assert_float(BossHpScale.mult(BOSS, null)).is_equal_approx(FRAME.hp_mult, 0.001)
	assert_float(BossHpScale.mult(u, null)).is_equal(1.0)
	var other := load("res://tests/data/galohan_19_2e.tres") as EnemyData  # 틀 없는 우두머리 (옛 갈로한)
	assert_float(BossHpScale.frame_mult(other)).is_equal(1.0)


func test_read_follow_from_normal_only_framed() -> void:
	var c := BossLevels.apply(BOSS, 0)
	assert_object(c).is_not_same(BOSS)
	var charge: EnemyAttackData = c.patterns[1]
	assert_object(charge.follow_up).is_not_null()  # 피한 자리 이어 돌진 (어려움 것)이 보통에서도
	assert_bool(charge.follow_if_evaded).is_true()
	assert_bool(charge.chain_repeat).is_true()
	var hook: EnemyAttackData = c.patterns[3]
	assert_float(hook.length).is_equal((BOSS.patterns[3] as EnemyAttackData).length)  # 키우기는 보통 그대로
	assert_object(BOSS.patterns[1].follow_up).is_null()  # 원본은 그대로
	var u := BossLevels.apply(UnframedBoss.of(BOSS), 0)
	assert_object((u.patterns[1] as EnemyAttackData).follow_up).is_null()  # 틀 없으면 보통은 홑공격


func test_chain_hit_rereads_dash_end_and_lands_as_invuln_ends() -> void:
	var b := _boss()
	var follow: EnemyAttackData = BOSS.phases[0].patterns[0].follow_up  # 쓸기 → 돌진 (데이터 예고 1.0)
	_dashed(0.3, 0.15)
	player.global_position = Vector2(220, 40)  # 내닫기 끝 자리
	var a := _chain_windup(b, follow)
	assert_float(a._windup_total).is_equal_approx(FRAME.read_min_windup, 0.001)  # 0.15 + 0.1 → 바닥 0.35
	assert_vector(a.target_point).is_equal(player.global_position)
	assert_float(a.aim_dir.angle()).is_equal_approx(Vector2(220, 40).angle(), 0.01)
	a.cancel()
	_dashed(0.3, 0.38)
	a = _chain_windup(b, follow)
	assert_float(a._windup_total).is_equal_approx(0.48, 0.001)  # 무적 끝 + 0.1
	a.cancel()
	player._since_dash_start = INF  # 내닫지 않았으면 데이터 예고 그대로
	player._skill_invuln = 0.0
	a = _chain_windup(b, follow)
	assert_float(a._windup_total).is_equal_approx(follow.windup, 0.001)


func test_dash_end_while_dashing() -> void:
	player._dash_time_left = 0.1
	player.velocity = Vector2(1000, 0)
	assert_vector(BossFrameRead.dash_end(player)).is_equal(player.global_position + Vector2(100, 0))
	assert_float(BossFrameRead.invuln_left(player)).is_equal_approx(0.1, 0.001)
	assert_float(BossFrameRead.read_windup(1.0, 2.0, FRAME)).is_equal(1.0)  # 데이터 예고보다 늘이지 않음
	assert_float(BossFrameRead.read_windup(0.3, 0.0, FRAME)).is_equal(0.3)  # 원래 더 짧으면 그대로


func test_pilsal_chain_reads_dash_too() -> void:
	var b := _boss()
	var v2: EnemyAttackData = b.data.boss_feel.big_beat.attack.follow_up
	_dashed(0.2, 0.3)
	player.global_position = Vector2(-180, 60)
	var a := _chain_windup(b, v2)
	assert_float(a._windup_total).is_equal_approx(0.45, 0.001)  # 읽힘 바닥 .45 (main 12-23: .40은 무적 없이 못 피함)
	var marks := sp.get_children().filter(func(n: Node) -> bool: return n is BossMark)
	assert_int(marks.size()).is_greater(0)  # 띠도 내닫기 끝 자리에 (ACROSS: 영웅 자리 가로)
	var m: BossMark = marks[0]
	assert_bool(m.contains(player.global_position)).is_true()


func test_first_hit_and_unframed_not_read() -> void:
	var b := _boss()
	_dashed(0.2, 0.3)
	var a := b.attack
	a.data = BOSS.patterns[1]
	a.begin_windup(b.global_position, player)  # 첫 타: 읽지 않음
	EnemyActions.on_windup(b)
	assert_float(a._windup_total).is_equal_approx(a.data.windup, 0.001)
	var u := _boss(UnframedBoss.of(BOSS))
	var ua := _chain_windup(u, BOSS.phases[0].patterns[0].follow_up)
	assert_float(ua._windup_total).is_equal_approx(ua.data.windup, 0.001)


func test_late_hold_from_data_on_own_first_hit() -> void:
	var b := _boss()
	var a := b.attack
	a.data = BOSS.patterns[1]  # 돌진 (늦게 치기 0.25)
	a.begin_windup(b.global_position, player)
	EnemyActions.on_windup(b)
	assert_float(a.late_hold).is_equal_approx(0.25, 0.001)
	a.cancel()
	a.data = BOSS.patterns[3]
	a.begin_windup(b.global_position, player)
	EnemyActions.on_windup(b)
	assert_float(a.late_hold).is_equal(0.0)
	var u := _boss(UnframedBoss.of(BOSS))
	u.attack.data = BOSS.patterns[1]
	u.attack.begin_windup(u.global_position, player)
	EnemyActions.on_windup(u)
	assert_float(u.attack.late_hold).is_equal(0.0)  # 틀 없으면 데이터 늦게 치기를 읽지 않음


func test_big_normal_move_damage_scales_to_hero_hp() -> void:
	var b := _boss()
	assert_float(FRAME.big_hit_frac).is_between(0.28, 0.45)  # 1장 띠로 0.32 (12-10)
	var big: EnemyAttackData = BOSS.patterns[1]
	assert_int(BossFrame.hit_damage(b, big, player)).is_equal(roundi(200 * FRAME.big_hit_frac))
	var small: EnemyAttackData = BOSS.patterns[3]
	assert_int(BossFrame.hit_damage(b, small, player)).is_equal(small.damage)
	var u := _boss(UnframedBoss.of(BOSS))
	assert_int(BossFrame.hit_damage(u, big, player)).is_equal(BigHit.damage(u, big, player))


func test_two_speed_tells_in_data() -> void:
	var small := 0
	var late := 0
	var melee := 0
	for a in _all_attacks(BOSS):
		if a.kind == EnemyAttackData.Kind.SHOOT:
			continue
		melee += 1
		var msg := "%s windup %.2f dmg %d" % [a.resource_name, a.windup, a.damage]
		if BigHit.is_big(a):
			assert_float(a.windup).override_failure_message(msg).is_between(1.0, 1.3)
		elif a.resource_name == "duel_dash":  # 맞서는 장수 내닫아 들어오기: 짧은 붉은 줄 0.3~0.35초 (12-10)
			assert_float(a.windup).override_failure_message(msg).is_between(0.3, 0.35)
		elif a.windup < 0.8:
			small += 1
			assert_float(a.windup).override_failure_message(msg).is_between(0.45, 0.6)
			assert_int(a.damage).override_failure_message(msg).is_between(10, 15)  # 영웅 체력 90~110의 10~15%
		if a.late_hold > 0.0:
			late += 1
			assert_bool(BigHit.is_big(a)).is_true()
			assert_float(a.late_hold).is_between(0.2, 0.3)
	assert_int(late).is_between(1, 2)
	assert_float(float(small) / melee).is_greater_equal(0.25)


func test_hold_scale_halves_own_defer_only_framed() -> void:
	assert_float(FRAME.hold_scale).is_equal(0.5)
	var b := _boss()
	var u := _boss(UnframedBoss.of(BOSS))
	assert_float(BossHush.hold_scale(b)).is_equal(0.5)
	assert_float(BossHush.hold_scale(u)).is_equal(1.0)
	for e: Enemy in [b, u]:
		e.attack.data = BOSS.patterns[1]
		var held := 0.0
		for i in 40:
			e.attack.age += 0.05
			if BossHush.defer(e):
				held += 0.05
		var want := BossHush.DATA.pre_hush * BossHush.hold_scale(e)
		assert_float(held).override_failure_message(str(e.data.id)).is_equal_approx(want, 0.051)


## 표시 정리 (Codex 12-09 "금빛이 상태·게이지·장식에 겹침"): 틀 우두머리의 광폭 막대 색은 금빛이 아니다 (금빛은 무력화만).
func test_framed_frenzy_bar_is_not_gold() -> void:
	var f := load("res://data/combat/boss_frame.tres") as BossFrameData
	assert_bool(f.frenzy_bar_color.is_equal_approx(UiStyle.GOLD)).is_false()
	assert_float(f.frenzy_bar_color.r - f.frenzy_bar_color.b).is_less(0.2)  # 붉거나 노랗지 않은 한지빛


## 검토 12-10: 지옥에서도 늦게 치기가 다음 예고로 번지지 않는다 (와키자카엔 지옥 늦춤 수 FEINT_LATE가 없음).
func test_late_hold_does_not_carry_over_on_hell() -> void:
	var b := _boss()
	b.difficulty_mode = 2
	var a := b.attack
	a.data = BOSS.patterns[1]  # 돌진 (늦게 치기 0.25)
	a.begin_windup(b.global_position, player)
	EnemyActions.on_windup(b)
	assert_float(a.late_hold).is_equal_approx(0.25, 0.001)
	a.cancel()
	a.data = BOSS.patterns[3]  # 늦게 치기 없는 수
	a.begin_windup(b.global_position, player)
	EnemyActions.on_windup(b)
	assert_float(a.late_hold).is_equal(0.0)
