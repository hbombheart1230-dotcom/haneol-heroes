extends GdUnitTestSuite
## 반격 모양 개성 (사용자 2026-12-07 ⑤ + ④A): 순신 앞 부채 3번 벰 · 광개토 가까이 무겁게 · 세종 멀리 느리게 ·
## 사임당 꽃자리. 파도격 쿨 2.5초. 피해 숫자는 그대로.

const YI := preload("res://data/heroes/yi_sun_sin.tres")
const GW := preload("res://data/heroes/gwanggaeto.tres")
const SJ := preload("res://data/heroes/sejong.tres")
const SA := preload("res://data/heroes/shin_saimdang.tres")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const PROJECTILE_SCENE := preload("res://scenes/projectile.tscn")
const HEAVY := preload("res://data/enemies/heavy.tres")

var player: Player
var enemies: Array = []
var ctx: SkillContext


func before_test() -> void:
	GameTime.reset()
	enemies = []
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	player.hero = YI
	add_child(player)
	player.global_position = Vector2.ZERO
	ctx = SkillContext.new()
	ctx.player = player
	ctx.world = self
	ctx.projectile_scene = PROJECTILE_SCENE
	ctx.hit_stop_enabled = false
	ctx.enemy_source = func() -> Array: return enemies


func after_test() -> void:
	GameTime.reset()
	for c in get_children():
		if c is DamageZone or c is Projectile:
			remove_child(c)
			c.free()


func _enemy_at(pos: Vector2) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = HEAVY
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.global_position = pos
	enemies.append(e)
	return e


func _lost(e: Enemy) -> int:
	return e.health.max - e.health.current


func test_yi_counter_is_forward_fan_three_cuts_same_damage() -> void:
	var s := YI.kit.counter as CounterSlashSkill
	assert_float(s.cone_deg).is_equal(140.0)
	assert_int(s.cuts).is_equal(3)
	assert_float(s.radius).is_equal(260.0)
	assert_int(s.damage).is_equal(60)
	var front := _enemy_at(Vector2(200, 0))
	var back := _enemy_at(Vector2(-200, 0))
	s.cast(ctx, 0.0)
	assert_int(_lost(front)).is_equal(20)  # 첫 벰은 누르는 순간 (60 / 3)
	for i in 30:
		await get_tree().physics_frame
	assert_int(_lost(front)).is_equal(60)  # 합은 그대로
	assert_int(_lost(back)).is_equal(0)  # 뒤쪽은 비움


func test_yi_cone_aims_at_nearest_enemy_not_facing() -> void:
	var s := YI.kit.counter as CounterSlashSkill
	player.facing = Vector2.UP
	_enemy_at(Vector2(0, 150))
	assert_vector(s.cone_dir(ctx, Vector2.ZERO)).is_equal_approx(Vector2.DOWN, Vector2(0.01, 0.01))


func test_pado_cooldown_shorter_and_strip_never_overlaps() -> void:
	var p := YI.kit.dash as PadoSkill
	assert_float(p.cooldown).is_equal(2.5)
	assert_int(p.damage_per_hit).is_equal(10)
	assert_float(p.vfx_impact.strip_time).is_less(p.cooldown)  # 띠가 다음 파도격 전에 사라짐 = 겹침 1


func test_gwanggaeto_conqueror_close_and_heavy() -> void:
	var s := GW.kit.counter as ConquerorSkill
	# 가까이 무겁게: 반경은 예전 280보다 좁고 가운데(core_radius)보다 넓게 (12-07 사용자 (가) 250 — 220은 만주 들불 판이 길어짐)
	assert_float(s.radius).is_less(280.0)
	assert_float(s.radius).is_greater(s.core_radius)
	assert_int(s.damage).is_equal(70)
	assert_float(s.core_stop).is_equal_approx(0.13, 0.001)  # 도장 쾅 조금 더 무겁게 (12-09)
	var near := _enemy_at(Vector2(100, 0))
	var far := _enemy_at(Vector2(200, 0))
	assert_float(s.core_mult(near, Vector2.ZERO)).is_equal_approx(1.3, 0.001)
	assert_float(s.core_mult(far, Vector2.ZERO)).is_equal(1.0)


func test_sejong_sundial_far_and_slow() -> void:
	var s := SJ.kit.counter as SundialSkill
	assert_float(s.radius).is_equal(360.0)
	assert_float(s.slow_time).is_equal(3.0)
	assert_float(s.vfx_impact.piece_sweep).is_equal_approx(0.9, 0.001)
	assert_int(s.damage).is_equal(30)


func test_saimdang_plum_leaves_slow_field_without_damage() -> void:
	var s := SA.kit.counter as PlumBlossomSkill
	assert_int(s.damage).is_equal(45)
	var z := s._field(ctx, Vector2.ZERO)
	assert_object(z).is_not_null()
	assert_int(z.damage).is_equal(0)
	assert_float(z.duration).is_equal(2.5)
	assert_float(z.slow_factor).is_equal_approx(0.8, 0.001)
	assert_object(z.art).is_not_null()


func _set_mult(e: Enemy, m: float) -> void:  # EnemyDamage.update_mult와 같은 길 (배율 = 체력 보정)
	e._damage_mult = m
	var mod := HealthModifier.new(0, m)
	e.health.modifiers[HealthActionType.Enum.NONE] = mod
	e.health.modifiers[HealthActionType.Enum.KINETIC] = mod


func test_yi_later_cuts_keep_cast_time_multiplier() -> void:
	var s := YI.kit.counter as CounterSlashSkill
	var e := _enemy_at(Vector2(200, 0))
	_set_mult(e, 1.5)  # 누른 순간 반격 배율
	s.cast(ctx, 0.0)
	assert_int(_lost(e)).is_equal(30)
	_set_mult(e, 1.0)  # 첫 벰에 공격이 끊겨 배율이 사라져도
	for i in 30:
		await get_tree().physics_frame
	assert_int(_lost(e)).is_equal(90)  # 60 × 1.5 그대로


## 울돌목 휘감아 도는 물살 (12-18 사용자): 물줄기 = 판정 길을 축으로 감기는 가닥 (그림만). 가닥은 길 따라 나아가고
## 감김 폭 안에 머물며, 몸 쪽은 좁게 모여 시작한다. 겉 끝(감김 + 가닥 반폭)은 예전 곧은 띠 반폭쯤.
## 12-21 사용자 '14로': 순신 울돌목은 20.14 곧은 물줄기 (jet_current 없음) — 감기는 가닥 그림 자체(BrushArcFx)는 그대로 시험.
func test_yi_uldolmok_current_twists_along_hit_path() -> void:
	var c := YI.kit.counter as CounterSlashSkill
	assert_object(c.jet_current).is_null()
	assert_object(c.jet_tex).is_not_null()
	assert_bool(c.jet_draw).is_false()  # 12-21 사용자: 울돌목 물줄기(발사체) 그림 뺌 (jet_tex는 공통 금빛 획 끄기용)
	var fx: BrushArcFx = auto_free(BrushArcFx.new())
	fx.line = true
	fx.dir = Vector2.RIGHT
	fx.reach = 300.0
	fx.twist_px = 50.0
	fx.twist_turns = 1.25
	fx.twist_phase = 0.7
	var wiggle := 0.0
	for i in 21:
		var p := i / 20.0
		var at := fx.point(p)
		assert_float(at.x).is_equal_approx(300.0 * p, 0.01)
		assert_float(absf(at.y)).is_less_equal(50.0 + 0.01)
		wiggle = maxf(wiggle, absf(at.y))
	assert_float(wiggle).is_greater(30.0)  # 곧은 띠가 아니다
	assert_float(absf(fx.point(0.0).y)).is_less_equal(50.0 * BrushArcFx.ENV_START + 0.01)


## 12-22 사용자 '가': 울돌목 벨 동안 무적 = 첫 벰 ~ 마지막 벰(3 × 0.08) + 꼬리 0.1 = 0.34초. 이어 베기도 같은 길(_cone_cuts)이라 같음.
func test_yi_uldolmok_invulnerable_while_cutting() -> void:
	var s := YI.kit.counter as CounterSlashSkill
	assert_float(s.invuln_tail).is_equal_approx(0.1, 0.0001)
	assert_float(s.invuln_time()).is_equal_approx(0.34, 0.0001)
	_enemy_at(Vector2(200, 0))
	assert_bool(player.is_invulnerable()).is_false()
	s.cast(ctx, 0.0)
	assert_float(player.skill_invuln_left()).is_equal_approx(0.34, 0.0001)
	assert_bool(player.is_invulnerable()).is_true()
	player.grant_invulnerability(0.0)
	player._skill_invuln = 0.0
	s.follow_cuts(ctx, 0.5)
	assert_float(player.skill_invuln_left()).is_equal_approx(0.34, 0.0001)


## 32: 울돌목 넓게는 장마다 10도 벌어져 넷이면 180도. 0장은 곧은 줄 그대로, 벌어지면 휜 획이고 등 뒤로는 안 간다.
func test_yi_wide_cards_open_the_fan_with_a_bowed_stroke() -> void:
	var b := RunBuild.new()
	b.own = false
	b.hero = YI.duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL)
	var card: UpgradeDef = b.hero.upgrade_pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.id == &"counter_power")[0]
	var s := b.hero.kit.counter as CounterSlashSkill
	assert_float(s.cone_deg).is_equal(s.straight_deg)
	for i in 4:
		card.mods.map(func(m: StatMod) -> void: if m.property == &"cone_deg": s.cone_deg += m.value)
		assert_float(s.cone_deg).is_equal_approx(150.0 + 10.0 * i, 0.01)
		var n: YiBowStroke = auto_free(YiBowStroke.new())
		n.reach = 300.0
		n.bow = YiBowStroke.bow_of(s.cone_deg, s.straight_deg)
		assert_float(n.point(0.5).x).is_greater(n.point(0.0).x + 40.0)  # 가운데가 앞으로 휜다
		for side: float in [1.0, -1.0]:
			n.side = side
			n.tilt = 0.0
			assert_float(n.point(0.0).y * side).is_less(-100.0)  # 곧은 칼자국과 같은 쪽에서 긋기 시작
			for tilt: float in [0.0, s.more_tilt, -s.more_tilt]:  # 한 번 더로 기운 획까지
				n.tilt = deg_to_rad(tilt)
				for k in 21:
					assert_float(n.point(k / 20.0).x).is_greater_equal(-0.5)  # 등 뒤로 안 감
	var full: YiBowStroke = auto_free(YiBowStroke.new())  # 180도: 그림 = 맞는 크기 (기운 벰도)
	full.sw = YiFinisherFrame.get_default().swing_hit
	full.reach = 360.0
	full.bow = 1.0
	full.width = 36.0 * 2.0 * 2.4
	for tilt: float in [0.0, s.more_tilt, -s.more_tilt]:
		full.tilt = deg_to_rad(tilt)
		full.fit_to(340.0 * s.bow_edge_k.y)
		var far := 0.0
		for k in 101:
			far = maxf(far, full.point(k / 100.0).length() + full._half(k / 100.0))
			assert_float(full.point(k / 100.0).x).is_greater_equal(-0.5)
		assert_float(far).is_between(340.0 * 0.9, 340.0 * 1.06)
	var flat: YiBowStroke = auto_free(YiBowStroke.new())
	flat.reach = 300.0
	assert_float(flat.point(0.5).x).is_equal_approx(flat.point(0.0).x, 0.01)
	assert_float(YiBowStroke.bow_of(180.0, 140.0)).is_equal(1.0)
