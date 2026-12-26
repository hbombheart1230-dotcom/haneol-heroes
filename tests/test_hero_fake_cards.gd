extends GdUnitTestSuite
## 헛패 다섯 고침 (12-23 사용자 승인): 순신 긴 물길 · 광개토 혼절 · 세종 짧은 멈춤/긴 그림자 · 사임당 오래 사는 벌레.
## 효과가 없던 패가 실제로 무엇인가를 하는지 (데이터 → 기술 값, 기술 → 적 피해).

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const PROJECTILE_SCENE := preload("res://scenes/projectile.tscn")

var player: Player
var enemies: Array = []
var ctx: SkillContext
var _t := 100.0


func before_test() -> void:
	BossSim.reset_globals()
	EnemyAttack.clock = func() -> float: return _t
	enemies = []
	player = Player.new()
	player.hero = load("res://data/heroes/yi_sun_sin.tres")
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(auto_free(player))
	ctx = SkillContext.new()
	ctx.player = player
	ctx.world = self
	ctx.projectile_scene = PROJECTILE_SCENE
	ctx.hit_stop_enabled = false
	ctx.enemy_source = func() -> Array: return enemies


func after_test() -> void:
	BossSim.reset_globals()


func _enemy(pos: Vector2, hp: int = 100000) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.health.max = hp
	e.health.current = hp
	e.global_position = pos
	return e


func _flush() -> void:
	for i in 40:
		for d in get_tree().get_nodes_in_group(TickDelay.GROUP):
			(d as TickDelay).tick(0.1)


func _card(hero: String, pool_file: String, id: StringName) -> UpgradeDef:
	var pool := load("res://data/upgrades/%s.tres" % pool_file) as UpgradePool
	return pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.id == id)[0]


func _props(u: UpgradeDef) -> Dictionary:
	var out := {}
	for m in u.mods:
		out[String(m.property)] = m
	return out


func test_pado_long_card_only_thickens() -> void:
	var u := _card("yi", "yi_sun_sin", &"pado_long")
	var p := _props(u)
	assert_float((p["width"] as StatMod).value).is_greater(1.0)  # 두께만 (길이는 growth_size 몫)
	assert_bool(p.has("echo_ratio")).is_false()
	assert_bool(p.has("length")).is_false()
	assert_str(u.description).contains("굵어진다")


func test_pado_echo_cuts_the_path_again() -> void:
	var dash := (load("res://data/heroes/yi_sun_sin.tres") as HeroData).kit.dash
	var damage_with := func(ratio: float) -> int:
		var s: PadoSkill = dash.duplicate()
		s.echo_ratio = ratio
		var e := _enemy(Vector2(120, 0))
		enemies = [e]
		player.global_position = Vector2.ZERO
		player.facing = Vector2.RIGHT
		s.cast(ctx, 0.0)
		for i in 40:
			for d in get_tree().get_nodes_in_group(TickDelay.GROUP):
				(d as TickDelay).tick(0.1)
		return 100000 - e.health.current
	var plain: int = damage_with.call(0.0)
	var with_echo: int = damage_with.call(0.5)
	assert_int(with_echo).is_greater(plain)


func test_quake_daze_adds_airtime_not_just_stun() -> void:
	var u := _card("gw", "gwanggaeto", &"quake_daze")
	var p := _props(u)
	assert_float((p["air_extra_time"] as StatMod).value).is_equal(0.3)
	assert_float((p["stun_time"] as StatMod).value).is_equal(0.3)  # 뜨지 않는 큰 적은 기절 (BossBreak 몫)
	assert_float((p["daze_expose"] as StatMod).value).is_greater(0.0)
	var q: QuakeSkill = (load("res://data/heroes/gwanggaeto.tres") as HeroData).kit.tap.duplicate()
	var base_h := q.air_px()
	assert_float(base_h).is_equal(q.air_launch_px)
	q.air_extra_time = 0.3
	var g := AirJuggleData.get_default().gravity()
	var t0 := 2.0 * sqrt(2.0 * base_h / g)
	var t1 := 2.0 * sqrt(2.0 * q.air_px() / g)
	assert_float(t1 - t0).is_equal_approx(0.3, 0.01)


func test_damage_mark_adds_and_expires() -> void:
	var e := _enemy(Vector2.ZERO)
	assert_int(DamageMark.adjust(e, 100)).is_equal(100)
	assert_bool(DamageMark.put(e, 0.1, 2.0)).is_true()
	assert_bool(DamageMark.put(e, 0.05, 5.0)).is_true()
	assert_float(DamageMark.bonus_of(e)).is_equal_approx(0.15, 0.0001)  # 표는 더한다
	assert_int(DamageMark.adjust(e, 100)).is_equal(115)
	_t += 3.0
	assert_float(DamageMark.bonus_of(e)).is_equal_approx(0.05, 0.0001)  # 앞 표만 끝남
	_t += 3.0
	assert_float(DamageMark.bonus_of(e)).is_equal(0.0)
	assert_bool(DamageMark.put(e, 0.0, 1.0)).is_false()


func test_sundial_cards_have_different_tastes() -> void:
	var strong := _props(_card("sj", "sejong", &"sundial_again"))
	var long := _props(_card("sj", "sejong", &"sundial_long"))
	assert_array(strong.keys()).contains_exactly(["more_sweeps"])  # 패 v4 (12-24): 숨은 받는 피해 %를 빼고 하나는 거듭, 하나는 오래
	assert_array(long.keys()).contains_exactly(["radius", "slow_time", "mark_time", "mark_size"])  # 판이 넓어지고 (30: 0.85배에서 화면 끝까지) 시곗바늘도 그만큼 오래, 크게


func test_sundial_marks_slowed_enemies_and_hero_hits_hurt_more() -> void:
	var s: SundialSkill = (load("res://data/heroes/sejong.tres") as HeroData).kit.counter.duplicate()
	s.expose_bonus = 0.1
	s.expose_steady = 0.05
	s.freeze_time = 0.5
	s.expose_time = 0.8
	var e := _enemy(Vector2(40, 0))
	enemies = [e]
	s.cast(ctx, 0.0)
	assert_float(DamageMark.bonus_of(e)).is_equal_approx(0.15, 0.001)  # 멈춘 동안 센 표 + 느려진 내내 표
	_t += 1.0  # 센 표(0.8초) 끝, 느려짐(긴 표)은 계속
	assert_float(DamageMark.bonus_of(e)).is_equal_approx(0.05, 0.001)
	var hp0 := e.health.current
	ctx.hit(e, 100)
	assert_int(hp0 - e.health.current).is_greater_equal(105)


func test_critter_card_bites_once_more() -> void:
	var p := _props(_card("sd", "shin_saimdang", &"critter_dmg"))
	assert_float((p["bites"] as StatMod).value).is_equal(2.0)
	assert_bool(p.has("lifetime")).is_true()


func test_critter_card_pops_on_last_bite_without_hidden_percent() -> void:
	var p := _props(_card("sd", "shin_saimdang", &"critter_dmg"))
	assert_bool(p.has("damage")).is_false()  # 보이지 않는 공격력 % 없음 (12-01 규칙)
	assert_float((p["pop_ratio"] as StatMod).value).is_equal(2.4)


## 빠른 칼 (12-23 재결정): 평타만 빨라진다 — 마무리 박자 카드(quick_cards)만 더하고 막힘은 안 바꾼다. 0장은 하나도 안 바뀜.
func test_blade_only_arms_quick_cycle_and_not_recover() -> void:
	var p := _props(_card("yi", "yi_sun_sin", &"blade"))
	assert_bool(p.has("finisher_recover")).is_false()
	assert_float((p["quick_cards"] as StatMod).value).is_equal(1.0)
	var kit := (load("res://data/heroes/yi_sun_sin.tres") as HeroData).kit
	assert_float(kit.finisher_recover).is_equal(0.25)
	assert_float(kit.quick_cards).is_equal(0.0)


func test_deep_wave_beats_are_half_and_smaller() -> void:
	var s: HaeryongSkill = (load("res://data/heroes/yi_sun_sin.tres") as HeroData).kit.tap.duplicate()
	assert_float(s.beat_ratio).is_between(0.4, 0.5)  # 32: 밀어내기가 마지막 용으로 옮겨 덧용이 더 맞으므로 절반보다 조금 낮다 (피해 31 ±5%)
	assert_float(s.beat_interval * 4 + 0.08).is_less_equal(s.beat_end + 0.0001)  # 넉 장이어도 0.4초 안의 한 메아리
	assert_float(s.beat_look_of(1)).is_greater(s.beat_look_of(2))
	assert_float(s.beat_look_of(3)).is_greater(s.beat_look_of(9) - 0.0001)
	assert_float(s.beat_look_of(0)).is_equal(1.0)
