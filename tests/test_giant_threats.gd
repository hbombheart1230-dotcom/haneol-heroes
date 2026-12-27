extends GdUnitTestSuite
## 거인 셋 (12-16 사용자 "초대형은 적용시켜 소다랑 모용희 개구리"): 크기만이 아니라 거인다운 압박.
##   (12-20 거인 키 맞춤: 네 거인 모두 화면 키 ≈405 — 소다 실측에 맞춤)
##   소다 = 처음부터 405 불타는 배 거인 (몸 판정 72, 넓이 ×1.25~1.3, 발 구르기 + 불타는 갑판 장판, 항아리도 불 갑판).
##   모용희 = 광폭(50%)에 조짐 → 변신(160 → 405, 그림 × look_mult × body_mult) → 충격파 (GiantForm), 뒤로는 거인 넓이 + 얼음 발 구르기.
##   오이당 = 이미 405 움직이는 거인: 착지마다 물웅덩이 + 배 깔기 발 구르기.
## 필살(BigBeat)·필살 답은 boss-rush-match 몫이라 여기서 보지 않는다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const SODA := "res://data/enemies/tsushima_pirate_chief.tres"
const MURONG := "res://data/enemies/yodong_murongxi.tres"
const FROG := "res://data/enemies/cc_frog.tres"

var player: Player
var sp: EnemySpawner


func before_test() -> void:
	FrenzyRoll.override = FrenzyRoll.legacy()  # 고정 문턱 전제 (광폭 뽑기 12-22는 test_frenzy_roll)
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
	FrenzyRoll.override = null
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
	assert_float(sweep.band_ahead + sweep.width * 0.5).is_greater_equal(300.0)  # 33: 가로 띠의 바깥 끝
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
	assert_float(d.look_size * f.look_mult * f.body_mult).is_equal_approx(395.0, 15.0)  # 변신 뒤 초거대 ≈405 (12-20, 그림 = 몸 배율 × 그림 배율)
	assert_float(d.sprite_scale * d.art_scale * 1.6 * f.look_mult * f.body_mult / d.hires_render_scale).is_less_equal(1.0)  # 커진 뒤 3D 화면을 늘리지 않음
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


## 소다 색 (12-20 사용자 '추천' 안 ③): 어두운 원래 그림 + 기본 조명 + 먹 담채로 회색이던 것 → 소다만 조명 밝게, 먹 담채 옅게 (적 색은 다시 칠하지 않음).
func test_soda_light_and_wash() -> void:
	var l := load("res://data/live3d/tsushima_pirate_chief.tres") as Live3DHeroData
	assert_float(float(l.light.get("key", 1.2))).is_greater(1.2)
	assert_float(float(l.light.get("ambient", 0.6))).is_greater(0.6)
	assert_float(float(l.ink.get("wash_amount", 1.0))).is_between(0.2, 0.25)
	assert_float(float(l.ink.get("color_keep", 0.55))).is_greater(0.55)


## 거인 키 맞춤 뒤 몸에 묻히지 않게 (12-20 메인 '몸 밖으로 전과 비슷하게 120px 안팎'): 부채·발 구르기가 몸 판정 가장자리 밖으로 100px 넘게.
func test_close_attacks_reach_past_the_grown_body() -> void:
	var bsm := Enemy.ai_data().boss_size_mult
	var k := _d("res://data/enemies/myeongnyang_kurushima.tres")
	var cone: EnemyAttackData = null
	for a in _all_attacks(k):
		if a.kind == EnemyAttackData.Kind.CONE and (cone == null or a.radius < cone.radius):
			cone = a  # 가장 짧은 부채 (가까운 부채)
	assert_object(cone).is_not_null()
	assert_float(cone.radius - k.body_radius * bsm).is_greater(100.0)
	assert_float(cone.trigger_range).is_greater(k.body_radius * bsm + 60.0)  # 영웅이 들어갈 틈
	var frog := _d(FROG)
	var stomp: EnemyAttackData = null
	for a in _all_attacks(frog):
		if a.resource_name == "giant_stomp":
			stomp = a
	assert_float(stomp.radius - frog.body_radius * bsm).is_greater(100.0)
	var m := _d(MURONG)
	var f := m.boss_feel.giant_form
	assert_float(f.reach_mult / f.body_mult).is_greater_equal(1.3 / 1.4 - 0.001)  # 변신 넓이가 몸 커진 만큼 (전 1.3 / 1.4)


func _all_attacks(d: EnemyData) -> Array[EnemyAttackData]:
	var out: Array[EnemyAttackData] = []
	var lists: Array = [d.patterns]
	for ph: BossPhaseData in d.phases:
		lists.append(ph.patterns)
	if d.boss_feel and d.boss_feel.extra_phase:
		lists.append(d.boss_feel.extra_phase.patterns)
	for l: Array in lists:
		for a in l:
			if a is EnemyAttackData:
				out.append(a)
	return out
