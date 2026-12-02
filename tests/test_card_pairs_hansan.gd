extends GdUnitTestSuite
## B5 강화 패 짝 (한산·순신): 노도 마무리(반격 → 3초 안 해룡참이 한 번 더 휘감음), 짝 상대 뽑기 가중치,
## 패 고르기의 "짝: …" (이 패를 고르면 맞는 짝), 짝이 맞은 순간 위쪽 띠 차례.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const YI := preload("res://data/heroes/yi_sun_sin.tres")
const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")
const WET := preload("res://data/upgrades/synergies/yi_sun_sin_wet.tres")
const SURGE := preload("res://data/upgrades/synergies/yi_sun_sin_surge.tres")
const DT := 1.0 / 60.0

var player: Player


func before_test() -> void:
	SynergyState.level = 1  # 어려움 판으로 (짝패는 SynergyDef.min_level부터, 지금 데이터는 보통부터)
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	player.hero = YI
	add_child(player)
	player.global_position = Vector2.ZERO


func after_test() -> void:
	SynergyState.reset()
	SynergyState.level = 0
	SkillHitStop.reset()
	GameTime.reset()


func _enemy(pos: Vector2) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = SOLDIER
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.health.max = 99999
	e.health.current = 99999
	e.global_position = pos
	return e


func _ctx(d: SkillDef, enemies: Array) -> SkillContext:
	var ctx := SkillContext.new()
	ctx.player = player
	ctx.world = self
	ctx.hit_stop_enabled = false
	ctx.skill = d
	ctx.enemy_source = func() -> Array: return enemies
	return ctx


func test_surge_pair_data() -> void:
	assert_bool(YI.upgrade_pool.synergies.has(SURGE)).is_true()
	assert_bool(SURGE.met({&"counter_power": 1})).is_false()
	assert_bool(SURGE.met({&"counter_power": 1, &"haeryong_finish": 1})).is_true()
	var e := SURGE.effect as SynergyEcho
	assert_str(String(e.trigger_skill)).is_equal(String(YI.kit.counter.id))
	assert_str(String(e.echo_skill)).is_equal(String(YI.kit.tap.id))
	assert_float(e.window).is_equal_approx(3.0, 0.01)
	for s in YI.upgrade_pool.synergies:  # 짝 상대 가중치는 문서 범위 1.2~1.5
		assert_float(s.partner_weight).is_between(1.2, 1.5)


func test_haeryong_after_counter_sweeps_once_more() -> void:
	SynergyState.refresh(YI.upgrade_pool, {&"counter_power": 1, &"haeryong_finish": 1})
	var tap: SkillDef = YI.kit.tap
	var en := _enemy(Vector2(80, 0))
	var list := [en]
	assert_object(SynergyState.on_cast(_ctx(tap, list), 0.0)).is_null()  # 반격 전: 이어 치기 없음
	assert_object(SynergyState.on_cast(_ctx(YI.kit.counter, list), 0.0)).is_null()  # 반격: 창만 연다
	var echo := SynergyState.on_cast(_ctx(tap, list), 0.0)
	assert_object(echo).is_not_null()
	assert_object(SynergyState.on_cast(_ctx(tap, list), 0.0)).is_null()  # 창 하나에 한 번
	var before := en.health.current
	for i in 120:
		if echo.tick(DT):
			break
	assert_bool(echo.finished).is_true()
	var e := SURGE.effect as SynergyEcho
	assert_int(before - en.health.current).is_equal(maxi(roundi((tap as HaeryongSkill).damage * e.echo_mult), 1))


func test_echo_window_expires_and_needs_pair() -> void:
	var tap: SkillDef = YI.kit.tap
	SynergyState.on_cast(_ctx(YI.kit.counter, []), 0.0)  # 짝이 없으면 아무 일 없음
	assert_object(SynergyState.on_cast(_ctx(tap, []), 0.0)).is_null()
	SynergyState.refresh(YI.upgrade_pool, {&"counter_power": 1, &"haeryong_finish": 1})
	SynergyState.on_cast(_ctx(YI.kit.counter, []), 0.0)
	var e := SURGE.effect as SynergyEcho
	player.set_meta(e._key(), SynergyMark.now() - 0.01)  # 창이 지났다
	assert_object(SynergyState.on_cast(_ctx(tap, []), 0.0)).is_null()


func test_partner_weight_and_completes() -> void:
	var pool: UpgradePool = YI.upgrade_pool
	var pado: UpgradeDef
	var haeil: UpgradeDef
	var swift: UpgradeDef
	for u in pool.upgrades:
		match u.id:
			&"pado_more": pado = u
			&"haeil_big": haeil = u
			&"swift": swift = u
	assert_float(pool.weight_of(haeil, {})).is_equal_approx(haeil.weight, 0.001)
	assert_float(pool.weight_of(haeil, {&"pado_more": 1})).is_equal_approx(haeil.weight * WET.partner_weight, 0.001)
	assert_float(pool.weight_of(swift, {&"pado_more": 1})).is_equal_approx(swift.weight, 0.001)
	assert_float(pool.weight_of(haeil, {&"pado_more": 1, &"haeil_big": 1})).is_equal_approx(haeil.weight, 0.001)  # 이미 맞음
	assert_object(pool.completes(haeil, {})).is_null()
	assert_object(pool.completes(haeil, {&"pado_more": 1})).is_same(WET)
	assert_object(pool.completes(pado, {&"pado_more": 1, &"haeil_big": 1})).is_null()


func test_banner_queue_one_at_a_time() -> void:
	SynergyState.refresh(YI.upgrade_pool, {&"pado_more": 1, &"haeil_big": 1, &"counter_power": 1, &"haeryong_finish": 1})
	assert_int(SynergyState.announce.size()).is_equal(2)
	var b := SynergyBanner.new()
	add_child(auto_free(b))
	b._process(0.0)
	assert_str(b.text_of(b.current)).is_equal("짝이 맞았다 · " + WET.title)
	assert_float(b.alpha()).is_greater(0.0)
	b._process(b.show_time + 0.01)
	b._process(0.0)
	assert_str(b.current.title).is_equal(SURGE.title)
	SynergyState.reset()
	assert_int(SynergyState.announce.size()).is_equal(0)


## Codex a7f168cb: 휘감는 중에 영웅이 쓰러지면 이어 치기가 멈춘다.
func test_echo_stops_when_hero_dies_mid_sweep() -> void:
	SynergyState.refresh(YI.upgrade_pool, {&"counter_power": 1, &"haeryong_finish": 1})
	var tap: SkillDef = YI.kit.tap
	var near := _enemy(Vector2(80, 0))
	var list := [near]
	for a in 24:  # 둘레를 빙 둘러 많이 (휘감기가 여러 프레임에 걸치게)
		list.append(_enemy(Vector2(100, 0).rotated(TAU * a / 24.0)))
	SynergyState.on_cast(_ctx(YI.kit.counter, list), 0.0)
	var echo := SynergyState.on_cast(_ctx(tap, list), 0.0)
	var e := SURGE.effect as SynergyEcho
	for i in int(e.echo_delay / DT) + 2:  # 휘감기 시작
		echo.tick(DT)
	assert_bool(echo.finished).is_false()
	player.health.damage(player.health.current)
	var hp: Array[int] = []
	for en: Enemy in list:
		hp.append(en.health.current)
	assert_bool(echo.tick(DT)).is_true()
	for i in list.size():
		assert_int(list[i].health.current).is_equal(hp[i])


## Codex a7f168cb: "짝: …" 줄은 패 폭 안에 들어간다 (가장 긴 짝 이름도).
func test_pair_line_fits_card_width() -> void:
	var cards := UpgradeCards.new()
	add_child(auto_free(cards))
	for hero in ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]:
		for syn: SynergyDef in (load("res://data/heroes/%s.tres" % hero) as HeroData).upgrade_pool.synergies:
			var line := "짝: " + syn.title
			var px := cards.fit_px(line, cards.card_size.x, cards.desc_px)
			assert_float(UiStyle.BODY_FONT.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x).is_less_equal(cards.card_size.x - 8.0)
			assert_int(px).is_greater_equal(18)
