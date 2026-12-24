extends GdUnitTestSuite
## 불려 온 영웅 = 그 영웅을 직접 골라 패 없이 막 시작한 것 (사용자 12-24 "실제 쓰는 영웅 그대로 불러, 중간에 건드리지 말고"; 12-10 '옛날 판').
## 같은 자리·같은 허수아비 우두머리에게: 가득 모은 기술 한 번과 5초 탭 연타의 피해가 넷 모두 같다. 따로 맞춘 값이 다시 생기면 여기서 걸린다.

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]
const HOME := {"yi_sun_sin": &"hansan_1592", "gwanggaeto": &"manchuria_395", "sejong": &"gyeongbokgung_1433", "shin_saimdang": &"chochungdo"}
const BOSS := "res://data/enemies/waegun_commander.tres"
const BOSS_AT := Vector2(0, -150)
const HP := 10_000_000

var _hits: Array[int] = []


## 앞 묶음이 남긴 값 대신 게임(StageApply)과 같게: 보통 전장, 맞는 범위 끝은 화면까지 (이 값에 따라 낙뢰 하나가 더 맞았다: 50 / 66).
func before_test() -> void:
	CardFree.on = false
	CardFree.cap_all = SkillGrowthData.get_default().cap_normal


func after_test() -> void:
	CardFree.cap_all = false
	BossSim.reset_globals()


func _load(id: String) -> HeroData:
	return ResourceLoader.load("res://data/heroes/%s.tres" % id, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as HeroData


func _setup(me: HeroData) -> BossSim:
	var sim := BossSim.new(self)
	sim.hero_override = me
	await sim.setup(ResourceLoader.load(BOSS, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData, 7, BOSS_AT)
	sim.player.grant_invulnerability(1000.0)
	sim.boss.set_physics_process(false)
	sim.boss.health.max = HP
	sim.boss.health.current = HP
	sim.boss.poise.gauge_max = 1.0e9  # 무력화가 열려 배율이 바뀌지 않게
	EnemyDamage.update_mult(sim.boss)
	_hits = []
	sim.boss.health.damaged.connect(func(_n: Node, _t: int, _a: int, _i: int, _m: float, applied: int) -> void: _hits.append(applied))
	return sim


## 몸 p(평타 a·기술 c)를 secs초 굴린다. taps면 0.12초마다 탭 (AllyHero와 같은 손).
func _play(sim: BossSim, p: Player, a: AutoAttack, c: SkillCaster, secs: float, taps: bool) -> int:
	for n: Node in [p, a, c]:
		n.set_physics_process(true)
	a.set_physics_process(taps)  # 기술만 볼 때는 평타 없이
	var left := 0.0
	for i in roundi(secs / BossSim.DT):
		await get_tree().physics_frame
		sim._t += BossSim.DT
		Engine.time_scale = 1.0
		left -= BossSim.DT
		if taps and left <= 0.0:
			left = 0.12
			p.facing = (sim.boss.global_position - p.global_position).normalized()
			c.combo_tap()
	return HP - sim.boss.health.current


## [직접 고른 영웅의 피해, 부른 영웅의 피해, 직접 고른 쪽 가장 큰 한 대, 부른 쪽 가장 큰 한 대]
func _pair(id: String, taps: bool) -> Array:
	var data := HomeSummonData.get_default()
	var secs := 5.0 if taps else 7.0  # 기술: 남는 별자리의 마지막 닿음까지 (4초면 끝 틀 하나 차이로 한 번 빠졌다)
	var at := data.ally_offset
	# 직접 고른 영웅
	var sim := await _setup(_load(id))
	RunBuild.new().begin(sim.player, sim.caster, sim.atk, false)
	sim.player.global_position = at
	if not taps:
		sim.player.facing = (sim.boss.global_position - at).normalized()
		sim.caster.cast(SkillCaster.Slot.CHARGE, 1.0)  # 손으로 다 모아 뗀 길 (HomeSummonCast를 거치지 않는다)
	var own := await _play(sim, sim.player, sim.atk, sim.caster, secs, taps)
	var own_top: int = _hits.max() if not _hits.is_empty() else 0
	sim.free_all()
	# 다른 영웅이 부른 같은 영웅
	var me_id := "sejong" if id != "sejong" else "yi_sun_sin"
	var heroes: Array = HEROES.map(func(x: String) -> HeroData: return _load(x))
	sim = await _setup(heroes[HEROES.find(me_id)])
	var rules := HomeSummonRules.new()
	assert_bool(rules.begin(heroes, heroes[HEROES.find(me_id)], HOME[id])).is_true()
	assert_str(String(rules.home.id)).is_equal(id)
	var ally := AllyHero.spawn_into(self, sim.player, rules, true)
	ally.body.global_position = at
	if not taps:
		ally._skills(0.0)  # 나타나며 쓰는 그 길 그대로
	var called := await _play(sim, ally.body, ally.attack, ally.caster, secs, taps)
	var called_top: int = _hits.max() if not _hits.is_empty() else 0
	ally.body.free()
	ally.free()
	sim.free_all()
	return [own, called, own_top, called_top]


func test_the_skill_hits_like_the_picked_hero() -> void:
	for id: String in HEROES:
		var r: Array = await _pair(id, false)
		print("[ally-same] %s 기술 직접 %d (한 대 %d) 부름 %d (한 대 %d)" % [id, r[0], r[2], r[1], r[3]])
		assert_int(r[0]).override_failure_message(id).is_greater(0)
		assert_int(r[3]).override_failure_message("%s 한 대" % id).is_equal(r[2])
		assert_float(float(r[1]) / r[0]).override_failure_message("%s 기술 %s" % [id, r]).is_equal_approx(1.0, 0.03)


func test_taps_hit_like_the_picked_hero() -> void:
	for id: String in HEROES:
		var r: Array = await _pair(id, true)
		print("[ally-same] %s 연타 직접 %d (한 대 %d) 부름 %d (한 대 %d)" % [id, r[0], r[2], r[1], r[3]])
		assert_int(r[0]).override_failure_message(id).is_greater(0)
		assert_int(r[3]).override_failure_message("%s 한 대" % id).is_equal(r[2])
		assert_float(float(r[1]) / r[0]).override_failure_message("%s 연타 %s" % [id, r]).is_equal_approx(1.0, 0.05)


## 무력화 몫도 그 영웅 것: 사임당이 부른 순신은 순신의 배율로 깎는다 (고른 영웅의 배율이 아니라).
func test_break_gauge_uses_the_called_heros_numbers() -> void:
	var sim := await _setup(_load("shin_saimdang"))
	var yi := _load("yi_sun_sin")
	var body: Player = auto_free(Player.new())
	body.hero = yi
	assert_float(yi.break_hit_mult).is_not_equal(sim.player.hero.break_hit_mult)
	assert_float(BossBreak.hit_mult(sim.boss)).is_equal(sim.player.hero.break_hit_mult)
	HeroRally.from = body
	assert_float(BossBreak.hit_mult(sim.boss)).is_equal(yi.break_hit_mult)
	HeroRally.from = null
	BossBreak.by = body
	assert_float(BossBreak.cc_mult(sim.boss)).is_equal(yi.break_cc_mult)
	BossBreak.by = null
	sim.free_all()


## 물러간 뒤 남은 풀벌레·글자도 계속 문다 (몸이 바로 지워져 닿을 때마다 오류·피해 0이던 것, 12-24).
func test_leftover_hits_still_count_after_leaving() -> void:
	var heroes: Array = HEROES.map(func(x: String) -> HeroData: return _load(x))
	var sim := await _setup(heroes[2])
	var rules := HomeSummonRules.new()
	assert_bool(rules.begin(heroes, heroes[2], HOME["shin_saimdang"])).is_true()
	var ally := AllyHero.spawn_into(self, sim.player, rules, true)
	var body := ally.body
	var c := ally.caster.context()
	ally._leave()
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_bool(is_instance_valid(ally)).is_false()
	assert_bool(is_instance_valid(body)).is_true()
	assert_bool(body.visible).is_false()
	assert_bool(body.can_process()).is_false()
	assert_bool(c.tick_hit(sim.boss, 400)).is_true()
	assert_int(sim.boss.health.current).is_less(HP)
	body.free()
	sim.free_all()


## 대장의 갑옷·막는 상태도 평소 영웅처럼: 부르기 기술이라고 다르게 맞지 않는다.
func test_boss_armor_applies_to_the_called_hero() -> void:
	var sim := await _setup(_load("sejong"))
	var f := BossFrame.of(sim.boss)
	assert_float(f.armor).is_less(1.0)
	var c := SkillContext.new()
	c.player = sim.player
	c.hit_stop_enabled = false
	c.hit(sim.boss, 4000, false)
	assert_float(float(HP - sim.boss.health.current) / 4000.0).is_equal_approx(f.armor * BossFrame.guard(sim.boss, f), 0.03)
	sim.free_all()
