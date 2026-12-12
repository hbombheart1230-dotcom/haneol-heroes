extends "res://tests/test_hero_dps_probe.gd"
## 패 고르기 방식별 화력 (보고용, HH_PICK_PROBE=1일 때만, 수치를 바꾸지 않는다 — docs/research/upgrade_cards_12-13.md):
## 경지 17 영웅에 큰 변형 넷(대장 바로 표처럼 다 가짐) + 일반 패 PICKS장을 방식마다 골라 입히고,
## 허수아비 화력(한 놈 초당 피해)과 떼 처치(초당)를 잰다. 방식:
##   none   일반 패 없음 (경지·큰 변형만) — 패가 보태는 몫의 바닥
##   first  게임과 같은 가중치 뽑기 3장 중 늘 첫 장 (지금 시뮬·대장 바로 표와 같음)
##   a / b  3장 중 갈래 0 / 갈래 1 패가 있으면 그것 (한 갈래 몰기, 갈래 변형도 받음), 없으면 첫 장
##   plain  3장 중 갈래 없는 공용 패(발놀림·막기·기본 공격 등)가 있으면 그것
## 재기: 부모(test_hero_dps_probe)의 30초 탭 연타 + 자동 공격에 내닫기 뒤(3초마다)·모아 쓰기(6초마다 가득)·반격(5초마다)을 더한다.

const PICKS := 14
const LEVEL := 17
const POLICIES := ["none", "first", "a", "b", "plain"]


func _built(id: String, policy: String, s: int) -> HeroData:
	SynergyState.reset()
	var p := Player.new()
	var hp := Health.new()
	hp.name = "Health"
	p.add_child(hp)
	p.hero = _hero(id)
	add_child(p)
	var b := RunBuild.new()
	b.begin(p, null, null, false)
	var rules := load("res://data/runs/level_rules.tres") as LevelRules
	for lv in range(2, LEVEL + 1):
		if rules.grants_stats(lv) and b.hero.level_up:
			b.apply(b.hero.level_up)
	b.set_level_vfx(rules.vfx_bonus(LEVEL))
	SkillGrowthData.mode = 0
	SkillGrowthData.top_open = true
	if b.hero.major_pool:
		for u in b.hero.major_pool.upgrades:
			b.apply(u)
	var stacks := {}
	var rng := RandomNumberGenerator.new()
	rng.seed = s
	var pool := b.hero.upgrade_pool
	var want := "" if policy in ["none", "first", "plain"] else String(pool.branches[0 if policy == "a" else 1].id)
	for i in (0 if policy == "none" else PICKS):
		var choices: Array[UpgradeDef] = pool.roll(rng, stacks, 3, func(x: UpgradeDef) -> bool:
			return UpgradeEffect.useful(b, x) and not b.card_capped(x, 1))
		if choices.is_empty():
			break
		var u: UpgradeDef = choices[0]
		for c in choices:
			if (policy == "plain" and c.branch == &"") or (want != "" and String(c.branch) == want):
				u = c
				break
		b.apply(u)
		stacks[u.id] = int(stacks.get(u.id, 0)) + 1
	print("[pick-probe-build] %s %s seed %d: %s" % [id, policy, s, JSON.stringify(stacks)])
	var h := b.hero
	p.free()
	return h


func _loop(p: Player, atk: AutoAttack, caster: SkillCaster, list: Array, refill: Callable) -> void:
	if OS.get_environment("HH_PICK_PROBE") != "1":
		super._loop(p, atk, caster, list, refill)
		return
	SkillGrowthData.mode = 0  # 보통 (reset_globals가 지운 것을 다시)
	SkillGrowthData.top_open = true  # 경지 15 넘음
	p.facing = Vector2.UP  # 허수아비·떼 쪽
	var t0 := _t
	var tap_t := 0.0
	var next := {SkillCaster.Slot.DASH: 1.0, SkillCaster.Slot.CHARGE: 2.0, SkillCaster.Slot.COUNTER: 3.0}
	var gap := {SkillCaster.Slot.DASH: 3.0, SkillCaster.Slot.CHARGE: 6.0, SkillCaster.Slot.COUNTER: 5.0}
	while _t - t0 < TIME:
		_t += DT
		Engine.time_scale = 1.0
		p._physics_process(DT)
		caster.tick(DT, _t)
		tap_t -= DT
		if tap_t <= 0.0:
			tap_t = TAP_GAP
			caster.combo_tap()
		for slot in next:
			if _t - t0 >= next[slot] and caster.is_ready(slot):
				next[slot] = _t - t0 + gap[slot]
				caster.cast(slot, 1.0 if slot == SkillCaster.Slot.CHARGE else 0.0)
		atk.tick(DT, list)
		for c in get_children():
			if c is Projectile and not c.is_queued_for_deletion():
				var pr := c as Projectile
				pr._physics_process(DT)
				if pr.is_queued_for_deletion() or pr.ignore_collisions:
					continue
				for e in list:
					if is_instance_valid(e) and not e.health.is_dead() and not pr.has_meta(&"hit_%d" % e.get_instance_id()) \
							and pr.hit_reach(e.global_position) <= BossSim.HURT_R:
						pr.set_meta(&"hit_%d" % e.get_instance_id(), true)
						pr._on_area_entered(e.get_node("HurtBox2D"))
						if pr.ignore_collisions:
							break
		for e in list:
			if is_instance_valid(e) and not e.health.is_dead():
				e._physics_process(DT)
		refill.call()


func test_pick_policy_report(timeout := 3600000) -> void:
	if OS.get_environment("HH_PICK_PROBE") != "1":
		assert_bool(true).is_true()
		return
	var seeds := int(OS.get_environment("HH_SEEDS")) if OS.get_environment("HH_SEEDS") != "" else 6
	var pick := OS.get_environment("HH_PICK_HEROES")
	for id: String in (HEROES if pick == "" else Array(pick.split("-"))):
		for policy: String in POLICIES:
			for s in (1 if policy == "none" else seeds):
				var r: Array = await _measure(_built(id, policy, s + 1))
				print("[pick-probe] %s %s seed %d: single %.1f dmg/s, pack %.2f kills/s" % [id, policy, s + 1, r[0], r[1]])
	SynergyState.reset()
	assert_bool(true).is_true()
