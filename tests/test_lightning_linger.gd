extends GdUnitTestSuite
## 광개토 낙뢰 늘리기 (사용자 2026-12-07 "광개토도 모으기 스킬이 짧고 범위가 좁은 느낌", 기 모으기 넷 비교 노트):
## 벼락 사이 bolt_beat를 늘리고, 다 모은 끝 큰 벼락 뒤 linger_pulses번 번개 여운이 큰 벼락 자리 적을 지지직 한 타씩 (한 타 피해 그대로).

const HERO := "res://data/heroes/gwanggaeto.tres"
const SOLDIER := "res://data/enemies/waegun_soldier.tres"
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const DT := 1.0 / 60.0


func after_test() -> void:
	BossSim.reset_globals()


func _sk() -> LightningSkill:
	return (load(HERO) as HeroData).kit.charge as LightningSkill


func test_values_are_data() -> void:
	var s := _sk()
	assert_int(s.linger_pulses).is_greater(0)
	assert_float(s.bolt_beat).is_greater_equal(0.05)  # 사용자 12-07 '빨리 많이' → 0.065
	assert_float(s.linger_interval).is_greater(0.0)
	# 여운 한 타 = 지지직 한 타 몫 (damage를 crackle_hits로 나눈 만큼, 반올림 1 안)
	assert_float(absf(s.damage * s.linger_hit_ratio - float(s.damage) / s.crackle_hits)).is_less_equal(1.0)


## [영웅, 적, 스킬]. linger = false면 여운을 끈 사본.
func _rig(linger: bool) -> Array:
	BossSim.reset_globals()
	var hero := ResourceLoader.load(HERO, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as HeroData
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = hero
	add_child(p)
	p.set_physics_process(false)
	var d := (ResourceLoader.load(SOLDIER, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData).duplicate() as EnemyData
	d.max_hp = 100000
	var e: Enemy = auto_free(ENEMY_SCENE.instantiate())
	e.data = d
	e.target = p
	add_child(e)
	e.set_physics_process(false)
	e.global_position = Vector2(150, 0)
	var ctx := SkillContext.new()
	ctx.player = p
	ctx.world = self
	ctx.hit_stop_enabled = false
	ctx.enemy_source = func() -> Array: return [e]
	var sk := (hero.kit.charge as LightningSkill).duplicate() as LightningSkill
	if not linger:
		sk.linger_pulses = 0
	ctx.skill = sk
	sk.cast(ctx, 1.0)
	return [p, e, sk]


func _step(secs: float) -> void:
	var t := 0.0
	while t < secs:
		for n in get_tree().get_nodes_in_group(TickDelay.GROUP):
			if is_instance_valid(n) and not (n as Node).is_queued_for_deletion():
				(n as TickDelay).tick(DT)
		for n in get_children():
			if n is WaveRake:
				(n as WaveRake)._physics_process(DT)
		t += DT


## 다 모으면 끝 큰 벼락 자리 적이 여운마다 한 타씩 더 맞는다 (여운 없는 것과 차이 = 여운 수 × 한 타).
func test_linger_hits_after_big_bolt() -> void:
	var a := _rig(false)
	_step(3.0)
	var lost_off: int = (a[1] as Enemy).health.max - (a[1] as Enemy).health.current
	await get_tree().process_frame
	var b := _rig(true)
	var sk: LightningSkill = b[2]
	_step(3.0)
	var lost_on: int = (b[1] as Enemy).health.max - (b[1] as Enemy).health.current
	assert_int(lost_on - lost_off).is_equal(sk.linger_pulses * sk.filled(maxi(roundi(sk.damage * sk.linger_hit_ratio), 1), b[1] as Enemy))  # 졸병 몫 (soldier_fill)까지
	await get_tree().process_frame


## 영웅이 쓰러지면 남은 여운은 치지 않는다.
func test_dead_hero_drops_linger() -> void:
	var b := _rig(true)
	var p: Player = b[0]
	var e: Enemy = b[1]
	var off := _rig(false)  # 여운 없는 같은 판: 벼락 몫만 (흩뿌림 바닥 벼락이 닿는 몫까지)
	_step(0.05)
	p.health.current = 0
	(off[0] as Player).health.current = 0
	var before := e.health.current
	var before_off := (off[1] as Enemy).health.current
	_step(3.0)
	assert_int(before - e.health.current).is_less_equal(before_off - (off[1] as Enemy).health.current)  # 이미 떨어지던 벼락 몫만 (여운 없음)
	await get_tree().process_frame


## 무게 (메인 12-07): 끝 큰 벼락에 멈칫·땅울림이 데이터로 있고, 멈춤 끈 쪽(시뮬·도우미)은 멈추지 않는다.
func test_big_bolt_weight() -> void:
	var s := _sk()
	assert_float(s.last_stop).is_greater(0.0)
	GameTime.reset()
	_rig(true)  # hit_stop_enabled = false
	_step(1.5)
	assert_bool(GameTime.is_stopped()).is_false()
	GameTime.reset()
	await get_tree().process_frame


## 피해 배율(연타 마무리·집 소환 TapCombo.scaled_def)은 damage에만 한 번: 여운 비율 칸은 그대로 (이름에 ratio, 검토 — 두 번 곱해지던 것).
func test_linger_ratio_not_scaled_twice() -> void:
	var s := TapCombo.scaled_def(_sk(), 2.0) as LightningSkill
	assert_float(s.linger_hit_ratio).is_equal_approx(_sk().linger_hit_ratio, 0.0001)
	assert_int(s.damage).is_equal(_sk().damage * 2)


## 터질 때 이 시전의 기술이 무엇이었는지 적는 것.
class SeenCtx extends SkillContext:
	var seen: Array = []

	func impact(_pos: Vector2, _dir: Vector2 = Vector2.ZERO, _radius: float = 0.0, _fit: float = -1.0,
			_device_pos: Vector2 = Vector2.ZERO, _device_radius: float = -1.0) -> void:
		seen.append(skill)


## 여운이 터질 때 그 시전의 기술이 다른 것이어도 그림은 낙뢰 것이고, 끝나면 되돌린다 (피해 셈은 그대로).
func test_linger_draws_its_own_picture() -> void:
	var rig := _rig(false)
	var sk := _sk().duplicate() as LightningSkill
	var other := SkillDef.new()
	var c := SeenCtx.new()
	c.player = rig[0]
	c.world = self
	c.hit_stop_enabled = false
	c.enemy_source = func() -> Array: return []
	c.skill = other
	assert_int(sk._linger(c, Vector2(60, 0), 0.05)).is_greater(0)
	_step(2.0)
	assert_int(c.seen.size()).is_equal(sk.linger_pulses)
	for s: SkillDef in c.seen:
		assert_object(s).is_same(sk)
	assert_object(c.skill).is_same(other)
	await get_tree().process_frame
