extends GdUnitTestSuite
## 거인 셋 (12-16 사용자 "초대형은 적용시켜 소다랑 모용희 개구리"): 크기만이 아니라 거인다운 압박.
##   소다 = 처음부터 255 불타는 배 거인 (몸 판정 72, 넓이 ×1.25~1.3, 발 구르기 + 불타는 갑판 장판, 항아리도 불 갑판).
##   모용희 = 광폭(50%)에 조짐 → 변신(160 → 250) → 충격파 (GiantForm), 뒤로는 거인 넓이 + 얼음 발 구르기.
##   오이당 = 이미 270 움직이는 거인: 착지마다 물웅덩이 + 배 깔기 발 구르기.
## 필살(BigBeat)·필살 답은 boss-rush-match 몫이라 여기서 보지 않는다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const SODA := "res://data/enemies/tsushima_pirate_chief.tres"
const MURONG := "res://data/enemies/yodong_murongxi.tres"
const FROG := "res://data/enemies/cc_frog.tres"

var player: Player
var sp: EnemySpawner


func before_test() -> void:
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector2(0, 300)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)


func after_test() -> void:
	EnemyAttack.active_windups = 0
	BossSim.reset_globals()
	EnemyAttack.clock = Callable()


func _d(path: String) -> EnemyData:
	return ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData


func _lists(d: EnemyData) -> Array:
	var out: Array = [d.patterns]
	for ph: BossPhaseData in d.phases:
		out.append(ph.patterns)
	out.append(d.boss_feel.extra_phase.patterns)
	return out


func _stomp(list: Array) -> EnemyAttackData:
	for a: EnemyAttackData in list:
		if a.resource_name == "giant_stomp":
			return a
	return null


## 발 구르기 = 붙으면 맞는 제 둘레 고리: 몸 판정 밖까지 닿고, 예고는 읽힐 만큼, 제 발밑에 장판.
func _check_stomp(s: EnemyAttackData, d: EnemyData, body_mult: float = 1.0) -> void:
	assert_object(s).is_not_null()
	assert_int(int(s.kind)).is_equal(int(EnemyAttackData.Kind.SHOCKWAVE))
	assert_bool(s.strike_at_self).is_true()
	assert_float(s.windup).is_greater_equal(0.9)
	assert_float(s.radius).is_greater(d.body_radius * Enemy.ai_data().boss_size_mult * body_mult + 80.0)
	assert_object(s.patch).is_not_null()
	assert_float(s.push_distance).is_greater(0.0)
	assert_str(s.move_name).is_empty()  # 기술 넷 밖 (이름 없는 거인 수)
	assert_bool("control" in s.draw_tags).is_false()  # 제어 꼴 하나 규칙 그대로


func test_soda_is_a_giant_from_the_start() -> void:
	var d := _d(SODA)
	assert_float(d.look_size).is_greater_equal(250.0)
	# 그림만: 소다 모델은 같은 3D 틀에서 몸이 작게 그려져, 보이는 몸이 영웅의 3.5배가 되는 2.18 (20.10 pck 실측 12-17 — 1.38은 2.2배로 보통 대장과 같았다)
	assert_float(d.art_scale).is_equal_approx(2.18, 0.01)
	assert_float(d.sprite_scale * d.art_scale * 1.6 / d.hires_render_scale).is_less_equal(1.0)  # 3D 화면을 늘리지 않음
	assert_float(d.hires_render_scale).is_equal_approx(5.0, 0.001)  # 늘림 ≈1 (오이당과 같은 상한)
	assert_float(d.body_radius).is_equal(72.0)
	for l: Array in _lists(d):
		_check_stomp(_stomp(l), d)
		assert_float(_stomp(l).patch.hurt_frac).is_greater(0.0)  # 불타는 갑판: 밟으면 화상
	var sweep: EnemyAttackData = d.patterns[0]
	assert_float(sweep.radius).is_greater_equal(300.0)
	var jar: EnemyAttackData = d.patterns.filter(func(a: EnemyAttackData) -> bool: return a.move_name == "화약 항아리")[0]
	assert_object(jar.patch).is_not_null()
	assert_array(BossRuleCheck.problems(d)).is_empty()


func test_frog_puddles_and_stomp() -> void:
	var d := _d(FROG)
	for l: Array in _lists(d):
		_check_stomp(_stomp(l), d)
	var g := d.boss_feel.fixed_giant
	assert_object(g.hop_land_patch).is_not_null()
	assert_float(g.hop_land_patch.hurt_frac).is_equal(0.0)  # 물웅덩이: 느려짐만
	assert_float(g.hop_land_patch.slow_mult).is_less(1.0)


func test_frog_hop_landing_lays_a_puddle() -> void:
	var d := _d(FROG)
	var e: Enemy = sp.spawn_at(d, Vector2.ZERO)
	e.set_physics_process(false)
	var g := FixedGiant.of(e)
	if g == null:
		g = FixedGiant.attach(e, sp, d.boss_feel.fixed_giant)
	var before := get_tree().get_nodes_in_group(GroundPatch.GROUP).size()
	g._hop_landed()
	g._hop_landed()
	assert_int(get_tree().get_nodes_in_group(GroundPatch.GROUP).size()).is_equal(before + 2)
	for i in 4:
		g._hop_landed()
	var mine := get_tree().get_nodes_in_group(GroundPatch.GROUP).filter(
		func(n: Node) -> bool: return not n.is_queued_for_deletion() and (n as GroundPatch).owner_id == g.get_instance_id())
	assert_int(mine.size()).is_equal(d.boss_feel.fixed_giant.hop_land_patch.cap)  # 상한 (오래된 것부터 마름)


func test_murongxi_form_data() -> void:
	var d := _d(MURONG)
	var f := d.boss_feel.giant_form
	assert_object(f).is_not_null()
	assert_float(d.look_size * f.look_mult).is_greater_equal(250.0)  # 변신 뒤 초거대
	assert_float(d.hires_render_scale).is_equal_approx(5.0, 0.001)  # 커진 뒤 늘림 ≈1
	assert_float(f.body_mult).is_greater(1.0)
	assert_float(f.reach_mult).is_greater(1.0)
	_check_stomp(f.stomp, d, f.body_mult)
	assert_float(d.boss_feel.frame.frenzy_at).is_equal_approx(0.5, 0.001)  # 변신 = 광폭 50%
	for l: Array in _lists(d):
		assert_object(_stomp(l)).is_null()  # 변신 전엔 발 구르기 없음


func test_scaled_copies_reach_and_chain() -> void:
	var a := EnemyAttackData.new()
	a.radius = 100.0
	a.ring_inner = 40.0
	a.length = 200.0
	a.width = 50.0
	a.trigger_range = 300.0
	a.windup = 0.8
	a.follow_up = EnemyAttackData.new()
	a.follow_up.radius = 80.0
	var c := GiantForm.scaled(a, 1.5, 0.1)
	assert_float(c.radius).is_equal_approx(150.0, 0.001)
	assert_float(c.ring_inner).is_equal_approx(60.0, 0.001)
	assert_float(c.length).is_equal_approx(300.0, 0.001)
	assert_float(c.width).is_equal_approx(75.0, 0.001)
	assert_float(c.trigger_range).is_equal_approx(450.0, 0.001)
	assert_float(c.windup).is_equal_approx(0.9, 0.001)
	assert_float(c.follow_up.radius).is_equal_approx(120.0, 0.001)
	assert_float(a.radius).is_equal(100.0)  # 원본 그대로 (사본)


func test_murongxi_transforms_at_frenzy() -> void:
	var d := _d(MURONG)
	var e: Enemy = sp.spawn_at(d, Vector2.ZERO)
	e.set_physics_process(false)
	e.target = player
	var art0 := e.art_mult
	var size0 := e.size_mult
	assert_bool(GiantForm.on(e)).is_false()
	assert_array(GiantForm.reach_list(e, d.patterns)).is_equal(d.patterns)  # 변신 전 그대로
	e.health.current = int(e.health.max * 0.6)
	e.health.damage(int(e.health.max * 0.15))  # 50% 아래: 광폭 → 변신 시작
	BossPhases.on_damaged(e)
	assert_bool(GiantForm.on(e)).is_true()
	var f := d.boss_feel.giant_form
	var total := f.omen_delay + f.omen_time + f.grow_time
	for i in int(total / 0.05) + 4:
		GiantForm.tick(e, 0.05)
	assert_bool(GiantForm.grown(e)).is_true()
	assert_float(e.art_mult).is_equal_approx(art0 * f.look_mult, 0.001)
	assert_float(e.size_mult).is_equal_approx(size0 * f.body_mult, 0.001)
	var list := GiantForm.reach_list(e, d.patterns)
	assert_object(_stomp(list)).is_not_null()
	assert_float((list[0] as EnemyAttackData).radius).is_equal_approx((d.patterns[0] as EnemyAttackData).radius * f.reach_mult, 0.001)
	assert_int(GiantForm.reach_list(e, list).filter(func(a: EnemyAttackData) -> bool: return a.resource_name == "giant_stomp").size()).is_equal(1)  # 두 번 붙이지 않음


## 대장 압박 시험 스위치 (12-17 boss-press, 와키식 설정)를 켜도 거인 그대로: 발 구르기는 모든 목록에 (예고만 와키식 큰 수로),
## 모용희 변신 자료가 남고 (모용희 발 구르기는 변신 뒤 reach_list가 붙인다) 광폭에 변신한다.
func test_press_mode_keeps_giants() -> void:
	OS.set_environment("HH_BOSS_MODE", "press")
	var c := BossModePick.apply(_d(SODA))
	for list: Array in [c.patterns] + c.phases.map(func(ph: BossPhaseData) -> Array: return ph.patterns):
		var s := _stomp(list)
		assert_object(s).is_not_null()
		assert_float(s.windup).is_greater_equal(0.75)
	var m := BossModePick.apply(_d(MURONG))
	OS.set_environment("HH_BOSS_MODE", "")
	assert_object(m.boss_feel.giant_form).is_not_null()
	var e: Enemy = sp.spawn_at(m, Vector2.ZERO)
	e.set_physics_process(false)
	e.target = player
	e.health.current = int(e.health.max * 0.45)
	BossPhases.on_damaged(e)
	assert_bool(GiantForm.on(e)).is_true()
