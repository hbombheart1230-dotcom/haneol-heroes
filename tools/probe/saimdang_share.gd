extends SceneTree
## 사임당 화력 중 풀벌레 몫 (시험판 6 의견 "풀벌레 여전히 너무 강력", 2026-11-30). 보고용, 결정적.
## 영웅은 무적, 30초 동안 0.2초마다 탭(4타째 = 풀벌레 부르기) + 자동 평타. 풀벌레도 손으로 굴린다 (1/60초).
##  - 한 놈: 움직이지 않는 허수아비 하나에 준 초당 피해
##  - 떼: 왜군 졸병 여섯이 계속 다시 나오고 가운데 죽지 않는 우두머리 허수아비 하나 — 초당 처치, 졸병이 묶인 시간 비율,
##    우두머리가 받은 초당 피해 (풀벌레가 한 적에 몰리는지)
## 같은 판을 풀벌레를 뺀 사본(count 0)으로 한 번 더 돌려, 몫 = 1 − 뺀 판 ÷ 그대로 판.
## godot --headless --path . -s res://tools/probe/saimdang_share.gd
## 결과 줄: SHARE <강화> single <dps> (no critters <dps>, share <%>) pack <kps> (no <kps>, share <%>) trash_held <%> (no <%>)

const HERO_PATH := "res://data/heroes/shin_saimdang.tres"
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const PROJECTILE_SCENE := preload("res://scenes/projectile.tscn")
const MID_PATH := "res://data/enemies/waegun_elite.tres"
const SOLDIER_PATH := "res://data/enemies/waegun_soldier.tres"
const DT := 1.0 / 60.0
const TIME := 30.0
const TAP_GAP := 0.2
const RING := 160.0
## 한도 = 허수아비 초당 피해 중 풀벌레 몫 (그대로 − 풀벌레 뺀 판). 사용자 2026-11-30: 처음엔 합계(75.5 · 화접도 90)였으나
## 사임당의 다른 화력·실행 환경이 바뀌면 합계가 흔들려(같은 풀벌레인데 89.1 → 90.2) 풀벌레만 깎이게 되므로 풀벌레 몫으로 본다.
## 다 모음 ≤ 55.4 (= 75.5 − 20.1), 화접도까지 ≤ 70 (= 90 − 20.1). 탐침이라 실패로 끝내지 않는다.
const LIMITS := {"all": 55.4, "all+hwa": 70.0}
## 두 안 비교 (사용자 2026-12-01 "우두머리한테 아직도 강력"). 판 안에서 직접 돈다 (클라우드 scripts 작업은 hh_env를 넘기지 않음).
##  가 (한 적 상한 CritterSkill.max_on_one): CAP <n> <강화> single … lone_mid …
##  나 (우두머리급 물기 배율 boss_bite_scale): 허수아비를 우두머리로 표시(is_boss)하고 그대로·풀벌레 뺌·배율 판
##     BSCALE <배율> <강화> boss single <dps> (no critters <dps>, critter part <dps>) boss_in_crowd … lone_mid … pack …
const CAPS := [2, 3]
const SCALES := [0.5, 0.35]
const SCALE_BUILDS := ["base", "more2", "jaw3", "all", "all+hwa"]
var _cap := -1
var _scale := -1.0
var _boss_dummy := false

var world: Node2D
var _t := 0.0


func _initialize() -> void:
	_go()


func _go() -> void:
	await process_frame
	world = Node2D.new()
	root.add_child(world)
	var builds := [["base", []],
		["more1", ["critter_more"]], ["long1", ["critter_long"]], ["jaw1", ["critter_dmg"]], ["quick1", ["critter_quick"]],
		["more2", ["critter_more", "critter_more"]],
		["jaw3", ["critter_dmg", "critter_dmg", "critter_dmg"]],
		["all", ["critter_more", "critter_more", "critter_long", "critter_long", "critter_dmg", "critter_dmg", "critter_dmg",
			"critter_quick", "critter_quick"]],
		["all+hwa", ["critter_more", "critter_more", "critter_long", "critter_long", "critter_dmg", "critter_dmg", "critter_dmg",
			"critter_quick", "critter_quick", "major_butterflies"]]]  # 빠른 붓은 최대 2장 (사용자 2026-11-30)
	for b in builds:
		var with: Array = _measure(_build(b[1], true))
		var without: Array = _measure(_build(b[1], false))
		print("SHARE %-7s single %.1f (no critters %.1f, share %.0f%%) boss_in_crowd %.1f (no %.1f, share %.0f%%) pack %.2f (no %.2f, share %.0f%%) trash_held %.0f%% (no %.0f%%)" % [
			b[0], with[0], without[0], 100.0 * (1.0 - without[0] / maxf(with[0], 0.01)),
			with[3], without[3], 100.0 * (1.0 - without[3] / maxf(with[3], 0.01)),
			with[1], without[1], 100.0 * (1.0 - without[1] / maxf(with[1], 0.01)), 100.0 * with[2], 100.0 * without[2]])
		print("MID   %-7s lone_mid %.1f (no critters %.1f, share %.0f%%)" % [b[0], with[4], without[4], 100.0 * (1.0 - without[4] / maxf(with[4], 0.01))])
		if LIMITS.has(b[0]):
			var part: float = with[0] - without[0]
			print("LIMIT %-7s critter part %.1f / %.1f %s (single %.1f)" % [b[0], part, LIMITS[b[0]], "ok" if part <= LIMITS[b[0]] else "OVER", with[0]])
		if SCALE_BUILDS.has(b[0]):
			_scales(b)
		for cap in CAPS:
			_cap = cap
			var c: Array = _measure(_build(b[1], true))
			_cap = -1
			print("CAP %d %-7s single %.1f boss_in_crowd %.1f pack %.2f trash_held %.0f%% lone_mid %.1f" % [
				cap, b[0], c[0], c[3], c[1], 100.0 * c[2], c[4]])
	quit()


## 나 안: 허수아비를 우두머리로 표시하고 그대로(배율 1)·풀벌레 뺌·배율마다.
func _scales(b: Array) -> void:
	_boss_dummy = true
	var base: Array = _measure(_build(b[1], true))
	var none: Array = _measure(_build(b[1], false))
	print("BSCALE 1.00 %-7s boss single %.1f (no critters %.1f, critter part %.1f) boss_in_crowd %.1f lone_mid %.1f (no %.1f) pack %.2f" % [
		b[0], base[0], none[0], base[0] - none[0], base[3], base[4], none[4], base[1]])
	for sc in SCALES:
		_scale = sc
		var c: Array = _measure(_build(b[1], true))
		_scale = -1.0
		print("BSCALE %.2f %-7s boss single %.1f (no critters %.1f, critter part %.1f) boss_in_crowd %.1f lone_mid %.1f (no %.1f) pack %.2f" % [
			sc, b[0], c[0], none[0], c[0] - none[0], c[3], c[4], none[4], c[1]])
	_boss_dummy = false


func _build(ids: Array, critters: bool) -> HeroData:
	var b := RunBuild.new()
	var src := ResourceLoader.load(HERO_PATH, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as HeroData
	b.hero = src.duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL)
	for id in ids:
		for pool in [b.hero.upgrade_pool, b.hero.major_pool]:
			if pool == null:
				continue
			for u in pool.upgrades:
				if u.id == StringName(id):
					b.apply(u)
	if _cap >= 0:  # 한 적 상한 비교 (탐침에서만, 데이터는 그대로)
		(b.hero.kit.tap as CritterSkill).max_on_one = _cap
	if _scale >= 0.0:
		(b.hero.kit.tap as CritterSkill).boss_bite_scale = _scale
	if not critters:
		var tap := b.hero.kit.tap as CritterSkill
		tap.count = 0
		tap.extra_butterflies = 0
	return b.hero


func _enemy(d: EnemyData, p: Player, at: Vector2, n: int) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = d
	e.target = p
	e.ai_seed = n
	world.add_child(e)
	e.set_physics_process(false)
	e.global_position = at
	return e


## 영웅·평타·기술 세우기 (무적). [Player, AutoAttack, SkillCaster]
func _setup(hero: HeroData, list_ref: Array) -> Array:
	var p := Player.new()
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = hero
	world.add_child(p)
	p.set_physics_process(false)
	p.grant_invulnerability(1000.0)
	var atk := AutoAttack.new()
	atk.name = "AutoAttack"
	atk.player = p
	atk.data = hero.attack
	atk.projectile_scene = PROJECTILE_SCENE
	atk.projectile_parent = world
	p.add_child(atk)
	atk.set_physics_process(false)
	var caster := SkillCaster.new()
	caster.player = p
	caster.kit = hero.kit
	caster.projectile_scene = PROJECTILE_SCENE
	caster.world = world
	caster.hit_stop_enabled = false
	caster.enemy_source = func() -> Array: return list_ref[0]
	world.add_child(caster)
	caster.set_physics_process(false)
	return [p, atk, caster]


## [허수아비 초당 피해, 떼 초당 처치, 졸병이 묶인 시간 비율, 떼 속 우두머리(허수아비) 초당 피해]
func _measure(hero: HeroData) -> Array:
	BossSim.reset_globals()
	seed(5)
	_t = 0.0
	EnemyAttack.clock = func() -> float: return _t
	DashStyleRunner.clock = func() -> float: return _t
	var soldier := ResourceLoader.load(SOLDIER_PATH, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData
	var dummy := soldier.duplicate() as EnemyData
	dummy.max_hp = 1000000
	dummy.move_speed = 0.0
	dummy.attack = null
	dummy.knockback_scale = 0.0
	dummy.is_boss = _boss_dummy
	var ref := [[]]
	var r: Array = _setup(hero, ref)
	var d := _enemy(dummy, r[0], Vector2(0, -90), 1)
	ref[0] = [d]
	_loop(r[0], r[1], r[2], ref[0], func() -> void: pass, [0.0, 0.0])
	var dps := float(d.health.max - d.health.current) / TIME
	_clear()
	# 중간 우두머리 혼자 (사용자 2026-12-01 "중간 보스도 비슷"): 한산 정예(중간 우두머리) 허수아비 하나
	seed(5)
	_t = 0.0
	var mid := (ResourceLoader.load(MID_PATH, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData).duplicate() as EnemyData
	mid.max_hp = 1000000
	mid.move_speed = 0.0
	mid.attack = null
	mid.patterns = []
	mid.phases = []
	mid.knockback_scale = 0.0
	r = _setup(hero, ref)
	var md := _enemy(mid, r[0], Vector2(0, -90), 1)
	ref[0] = [md]
	_loop(r[0], r[1], r[2], ref[0], func() -> void: pass, [0.0, 0.0])
	var mid_dps := float(md.health.max - md.health.current) / TIME
	_clear()
	# 떼
	seed(5)
	_t = 0.0
	r = _setup(hero, ref)
	var p: Player = r[0]
	var n := [7]
	var kills := [0]
	var list: Array = []
	for i in 6:
		list.append(_enemy(soldier, p, Vector2.from_angle(TAU * i / 6.0) * RING, 1 + i))
	var boss := _enemy(dummy, p, Vector2(0, -90), 99)  # 떼 속 우두머리 (죽지 않음): 풀벌레가 몰리는지
	list.append(boss)
	ref[0] = list
	var refill := func() -> void:
		for i in list.size():
			var e: Enemy = list[i]
			if not is_instance_valid(e) or e.health.is_dead():
				kills[0] += 1
				if is_instance_valid(e):
					e.free()
				n[0] += 1
				list[i] = _enemy(soldier, p, p.global_position + Vector2.from_angle(TAU * n[0] / 6.37) * RING, n[0])
	var held := [0.0, 0.0]
	_loop(p, r[1], r[2], list, refill, held)
	var kps: float = kills[0] / TIME
	var boss_dps := float(boss.health.max - boss.health.current) / TIME
	_clear()
	BossSim.reset_globals()
	return [dps, kps, held[0] / maxf(held[1], 0.01), boss_dps, mid_dps]


func _clear() -> void:
	for c in world.get_children():
		c.free()


func _loop(p: Player, atk: AutoAttack, caster: SkillCaster, list: Array, refill: Callable, held: Array) -> void:
	var t0 := _t
	var tap_t := 0.0
	while _t - t0 < TIME:
		_t += DT
		Engine.time_scale = 1.0
		p._physics_process(DT)
		caster.tick(DT, _t)
		tap_t -= DT
		if tap_t <= 0.0:
			tap_t = TAP_GAP
			caster.combo_tap()
		atk.tick(DT, list)
		for c in world.get_children():
			if c is SummonCritter and not c.is_queued_for_deletion():
				(c as SummonCritter)._physics_process(DT)
			elif c is Projectile and not c.is_queued_for_deletion():
				var pr := c as Projectile
				pr._physics_process(DT)
				if pr.is_queued_for_deletion() or pr.ignore_collisions:
					continue
				for e in list:
					if is_instance_valid(e) and not e.health.is_dead() and not pr.has_meta(&"hit_%d" % e.get_instance_id()) 							and pr.hit_reach(e.global_position) <= BossSim.HURT_R:
						pr.set_meta(&"hit_%d" % e.get_instance_id(), true)
						pr._on_area_entered(e.get_node("HurtBox2D"))
						if pr.ignore_collisions:
							break
		for e in list:
			if is_instance_valid(e) and not e.health.is_dead():
				e._physics_process(DT)
				var rr: HitReaction = (e as Enemy).reaction
				if (e as Enemy).data.move_speed <= 0.0:  # 허수아비는 묶인 시간에 넣지 않는다
					continue
				held[1] += DT
				if (rr and (rr.is_staggered() or rr.is_down())) or (e as Enemy).is_stunned():
					held[0] += DT
		refill.call()
