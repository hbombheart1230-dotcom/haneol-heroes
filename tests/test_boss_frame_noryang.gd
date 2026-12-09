extends GdUnitTestSuite
## 보스 틀 시마즈 (노량, 12-10): 막는 상태 "불길 속에서는 칼이 안 박힌다" — 살아 있는 불붙은 널판에서 guard_radius 안에 서 있을 때만
## 막힘 (끌어내면 풀림, 매복 졸병은 막지 않음, 와키자카 군기는 거리 없이 그대로). 데이터: 자기 틀·단계 둘·영웅보다 빠름·두 박자 예고.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const SHIMAZU := preload("res://data/enemies/noryang_shimazu.tres")
const WAKI := preload("res://data/enemies/waegun_commander.tres")
const PLANK := preload("res://data/enemies/noryang_burning_plank.tres")
const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")
const FLAG := preload("res://data/enemies/waegun_flag.tres")
const FRAME := preload("res://data/combat/boss_frame_noryang.tres")
const BASE_FRAME := preload("res://data/combat/boss_frame.tres")
const HEROES := ["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"]

var player: Player
var sp: EnemySpawner


func before_test() -> void:
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector2(0, 600)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)


func after_test() -> void:
	EnemyAttack.active_windups = 0


func _boss(d: EnemyData = SHIMAZU) -> Enemy:
	var b: Enemy = sp.spawn_at(d, Vector2.ZERO)
	b.set_physics_process(false)
	b.phase_invuln = 0.0
	return b


func _put(d: EnemyData, at: Vector2) -> Enemy:
	var w: Enemy = sp.spawn_at(d, at)
	w.set_physics_process(false)
	return w


func test_plank_guards_only_while_boss_stands_near_it() -> void:
	var b := _boss()
	var plank := _put(PLANK, Vector2(100, 0))
	BossFrame.note_plant(b, plank)
	assert_float(BossBreak.mult(b)).is_equal_approx(FRAME.armor * FRAME.guard_mult, 0.001)  # 불길 속
	b.global_position = Vector2(FRAME.guard_radius + 120.0, 0)  # 끌어냄 (널판에서 guard_radius 밖)
	assert_float(BossBreak.mult(b)).is_equal_approx(FRAME.armor, 0.001)
	assert_bool(BossFrame.guarded(b)).is_false()
	BossBreak.tick(b, 0.016)  # 배율이 바뀌면 받는 피해 배율을 새로
	assert_float(b._damage_mult).is_equal_approx(FRAME.armor, 0.01)
	b.global_position = Vector2(60, 0)  # 다시 불길 속으로
	assert_bool(BossFrame.guarded(b)).is_true()
	assert_int(BossFrame.guards(b).size()).is_equal(1)  # 널판은 밖에 있는 동안에도 목록에 남는다 (살아 있으니)


func test_dead_or_gone_plank_stops_guarding() -> void:
	var b := _boss()
	var plank := _put(PLANK, Vector2(80, 0))
	var other := _put(PLANK, Vector2(-80, 0))
	BossFrame.note_plant(b, plank)
	BossFrame.note_plant(b, other)
	plank.health.kill()
	assert_bool(BossFrame.guarded(b)).is_true()  # 하나는 아직
	other.free()  # 수명 끝 (Lifetime이 지움)
	assert_bool(BossFrame.guarded(b)).is_false()
	assert_float(BossBreak.mult(b)).is_equal_approx(FRAME.armor, 0.001)
	assert_int((b.get_meta(BossFrame.PLANTS) as Array).size()).is_equal(0)  # 죽은 것·사라진 것은 지움


func test_tether_list_is_only_planks_that_guard() -> void:
	var b := _boss()
	var near := _put(PLANK, Vector2(90, 0))
	var far := _put(PLANK, Vector2(900, 0))
	BossFrame.note_plant(b, near)
	BossFrame.note_plant(b, far)
	var g := BossFrame.guards(b)
	assert_int(g.size()).is_equal(1)
	assert_object(g[0]).is_same(near)  # 먼 널판엔 먹 줄을 긋지 않는다 (BossGuardTether.tick(e, guards))
	near.health.kill()
	assert_array(BossFrame.guards(b)).is_empty()


func test_ambush_soldier_does_not_guard() -> void:
	var b := _boss()
	var s := _put(SOLDIER, Vector2(50, 0))
	BossFrame.note_plant(b, s)  # 물러서는 척 매복도 spawn_on_strike로 세워지지만 guard_ids 밖
	assert_bool(b.has_meta(BossFrame.PLANTS)).is_false()
	assert_float(BossBreak.mult(b)).is_equal_approx(FRAME.armor, 0.001)


func test_radius_zero_keeps_wakizaka_flag_guard_anywhere() -> void:
	assert_float(BASE_FRAME.guard_radius).is_equal(0.0)
	assert_array(BASE_FRAME.guard_ids).is_empty()
	var b := _boss(WAKI)
	var flag := _put(FLAG, Vector2(1500, 0))  # 멀리 있어도 군기는 막음 (지금 규칙)
	BossFrame.note_plant(b, flag)
	assert_float(BossBreak.mult(b)).is_equal_approx(BASE_FRAME.armor * BASE_FRAME.guard_mult, 0.001)
	assert_int(BossFrame.guards(b).size()).is_equal(1)


func test_shimazu_has_his_own_frame_and_waki_keeps_base() -> void:
	assert_object(SHIMAZU.boss_feel.frame).is_same(FRAME)
	assert_object(WAKI.boss_feel.frame).is_same(BASE_FRAME)
	assert_float(FRAME.guard_radius).is_greater(0.0)
	assert_bool(FRAME.guard_ids.has(PLANK.id)).is_true()
	assert_bool(FRAME.guard_ids.has(SOLDIER.id)).is_false()
	for k: StringName in BASE_FRAME.check_k:  # 노량은 빠른 우두머리·불길 막음이라 깎을 틈이 적어 k가 와키자카 이상 (측정 12-10)
		assert_float(FRAME.check_k[k]).is_greater_equal(BASE_FRAME.check_k[k])
	assert_float(FRAME.hp_mult).is_equal(BASE_FRAME.hp_mult)
	assert_float(FRAME.frenzy_at).is_equal(0.5)
	var bb := SHIMAZU.boss_feel.big_beat
	assert_str(bb.label).is_equal("뚫고 나가라!")
	var n := 0
	var a := bb.attack
	while a:
		n += 1
		a = a.follow_up
	assert_int(n).is_equal(3)  # 필살 = 3연 돌진 사슬 그대로
	assert_object(SHIMAZU.boss_feel.frenzy_push).is_not_null()  # 광폭 돌아옴 밀고 당기기 한 번
	assert_object(SHIMAZU.boss_feel.frenzy_pull).is_not_null()
	assert_float(SHIMAZU.boss_feel.frenzy.shove_every).is_greater(0.0)


func test_shimazu_two_phases_folded_at_half() -> void:
	assert_int(SHIMAZU.phases.size()).is_equal(1)
	var ph: BossPhaseData = SHIMAZU.phases[0]
	assert_float(ph.hp_frac).is_equal(0.5)
	assert_float(ph.cooldown_mult).is_equal(1.0)
	assert_float(ph.stagger_immune).is_equal(0.0)
	var hell: BossPhaseData = SHIMAZU.boss_feel.extra_phase
	assert_float(hell.cooldown_mult).is_equal(1.0)  # 지옥 단계도 마지막 보통 단계와 같게
	assert_float(hell.stagger_immune).is_equal(0.0)


func test_shimazu_is_faster_than_every_hero() -> void:
	var fastest := 0.0
	for id: String in HEROES:
		fastest = maxf(fastest, (load("res://data/heroes/%s.tres" % id) as HeroData).move_speed)
	assert_float(SHIMAZU.move_speed).is_greater(fastest)
	assert_float(SHIMAZU.boss_feel.chase_speed).is_greater(fastest)  # 쫓기(BossStaging)가 실제 걸음
	assert_float(SHIMAZU.boss_feel.chase_speed).is_between(fastest * 1.05, fastest * 1.15)


## 두 박자: 큰 수(BigHit.is_big)는 예고 1.0~1.2초, 세우지 않는 작은 수는 0.5~0.6초·사격 아니면 피해 13 이하.
## 늦게 치기는 큰 첫 수 한둘에만 0.2~0.3. 120° 베기 받아치기 신호는 그대로.
func test_shimazu_two_speed_tells() -> void:
	var beat := {}
	var a := SHIMAZU.boss_feel.big_beat.attack
	while a:
		beat[a] = true
		a = a.follow_up
	var late := 0
	var small := 0
	var cue := false
	for p: EnemyAttackData in _moves(SHIMAZU):
		if beat.has(p):
			continue
		cue = cue or (p.counter_cue and p.angle_degrees == 120.0)
		if p.late_hold > 0.0:
			late += 1
			assert_bool(BigHit.is_big(p)).is_true()
			assert_float(p.late_hold).is_between(0.2, 0.3)
		if BigHit.is_big(p):
			assert_float(p.windup).override_failure_message(str(p)).is_between(1.0, 1.2)
		elif p.spawn_on_strike == null:
			small += 1
			assert_float(p.windup).override_failure_message(str(p)).is_between(0.5, 0.6)
			if p.kind != EnemyAttackData.Kind.SHOOT:
				assert_int(p.damage).is_less_equal(13)
	assert_int(late).is_between(1, 2)
	assert_int(small).is_greater_equal(4)
	assert_bool(cue).is_true()


## 널판 수명·상한은 그대로 (막는 상태가 끝나는 길).
func test_planks_still_expire_and_are_capped() -> void:
	for p: EnemyAttackData in _moves(SHIMAZU):
		if p.spawn_on_strike and p.spawn_on_strike.id == PLANK.id:
			assert_float(p.spawn_on_strike.lifetime).is_greater(0.0)
			assert_int(p.spawn_cap).is_between(1, 6)


func _moves(d: EnemyData) -> Array:
	var out: Array = d.patterns.duplicate()
	for ph: BossPhaseData in d.phases:
		out.append_array(ph.patterns)
	if d.boss_feel.extra_phase:
		out.append_array(d.boss_feel.extra_phase.patterns)
	var seen := {}
	var all: Array = []
	var todo := out.duplicate()
	while not todo.is_empty():
		var p: EnemyAttackData = todo.pop_back()
		if p == null or seen.has(p):
			continue
		seen[p] = true
		all.append(p)
		todo.append(p.follow_up)
		if p.level_up:
			todo.append_array(p.level_up.follow_by_level)
	return all


## 검토 12-10: 한글 이름 밀기·당기기의 '처음 씀' 기록 열쇠가 메타 이름으로 쓸 수 있는 꼴이다 (덤 준비는 처음 한 번만).
func test_shove_named_key_is_valid_meta() -> void:
	var o := Node.new()
	var k := BossFrenzyShove.named_key("어깨 밀치기")
	o.set_meta(k, true)
	assert_bool(o.has_meta(k)).is_true()
	assert_bool(BossFrenzyShove.named_key("어깨 밀치기") == k).is_true()
	assert_bool(BossFrenzyShove.named_key("갈고리 끌기") != k).is_true()
	o.free()
