extends RefCounted
## 패 피해 표 (12-25 메인 "패를 받았는데 약해지는 칸이 있나"): 기술마다 0장·많이 n·넓게 n·완성을 같은 자리·같은 씨앗에서 내어 한 번 쓸 때의 피해를 견준다.
## 떼 = 졸병 열둘 (안 죽음, 걸어옴, 밀림·띄움 그대로), 대장 = 묶임이 안 먹는 우두머리 하나 (안 죽음, 서 있음). 결과는 [card-dmg] 줄, 값 확인은 하지 않는다.

const Bal := preload("res://tests/hero_balance_lib.gd")
const BOSS := preload("res://data/enemies/waegun_commander.tres")
static var BINS := [0, 0, 0]  ## 맞은 수의 거리 구간 집계 (시험이 읽고 비운다)
const HP := 100000000
const CASTS := 3      ## 이어서 세 번 (세 번째마다 나오는 완성, 다시 쓰면 되짚는 완성도 들어가게)
const EACH := 3.0     ## 한 번에 보는 초 (감전 지대 2.5초까지)
const SEEDS := [11, 23, 37, 41, 53, 67, 79, 83, 97, 101, 113, 127]
const ROWS := {
	"yi_sun_sin": {"tap": ["haeryong_wide", "haeryong_deep"], "dash": ["pado_long", "pado_more"], "charge": ["haeil_big", "haeil_more"], "counter": ["counter_power", "counter_more"]},
	"gwanggaeto": {"tap": ["quake_wide", "quake_heavy"], "dash": ["trail_wide", "trail_power"], "charge": ["bolt_wide", "bolt_more"], "counter": ["conq_wide", "conq_power"]}}
const SLOTS := {"tap": SkillCaster.Slot.TAP, "dash": SkillCaster.Slot.DASH, "charge": SkillCaster.Slot.CHARGE, "counter": SkillCaster.Slot.COUNTER}


static func table(suite: Node, id: String, mode: int) -> void:
	var n := SkillGrowthData.get_default().row_full_by_mode[mode]
	var states := [["0", 0, 0]]
	for i in n:
		states.append(["많이%d" % (i + 1), 0, i + 1])
	for i in n:
		states.append(["넓게%d" % (i + 1), i + 1, 0])
	states.append(["완성", n, n])
	for slot: String in SLOTS:
		for st: Array in states:
			for target in ["떼", "대장"]:
				var out := []
				var hits := 0
				var casts := 0
				for sd: int in SEEDS:
					var r := await one(suite, id, mode, slot, st[1], st[2], target, sd)
					out.append(r[0])
					hits += r[1]
					casts += r[2]
				print("[card-dmg] hero=%s mode=%d slot=%s state=%s target=%s hits=%.2f casts=%d dmg=%s" % [id, mode, slot, st[0], target,
					float(hits) / (CASTS * SEEDS.size()), casts, ",".join(out.map(func(v: float) -> String: return "%.2f" % v))])


## 반환 [한 번에 준 피해, 맞은 수, 시전 수].
## form: 비어 있지 않으면 변형 패 (완성은 apply가 바탕으로 먼저 얹는다), base = true면 변형 없이 완성 바탕만 (변형 견줌, 12-28).
static func one(suite: Node, id: String, mode: int, slot: String, wide: int, many: int, target: String, sd: int, form := &"", base := false, secs := 0.0) -> Array:
	var rig = await Bal.make(suite, id, {"level": 1, "stacks": {}}, sd, 0.2)
	SkillGrowthData.mode = mode
	SkillGrowthData.top_open = mode > 0
	CardFree.cap_all = SkillGrowthData.get_default().cap_normal
	for k in 2:
		for i in [wide, many][k]:
			rig.build.apply(BossRush.find(rig.build.hero, StringName(ROWS[id][slot][k])))
	if form != &"":
		rig.build.apply(BossRush.find(rig.build.hero, form))
	elif base:  # 완성 = 그 칸에서 저절로 붙던 장(auto)의 mods만 (고른 변형의 chosen_mods 빼고, 12-28 메인). 바탕 전용 패가 있는 영웅은 그 패.
		var b0 := FormSides.base_of(rig.build.hero, StringName(slot))
		if b0 == null:
			for u: UpgradeDef in rig.build.hero.major_pool.upgrades:
				if u and u.auto and u.form_of == StringName(slot):
					b0 = u.duplicate() as UpgradeDef
					b0.side = &""  # 변형 몫(chosen_mods)·고르기 규칙 없이 mods만 한 번
					break
		if b0 != null:
			rig.build.apply(b0)
	var started := [0]
	var hits := [0]
	rig.caster.skill_started.connect(func(s: int, _d: SkillDef) -> void:
		if s == SLOTS[slot]:
			started[0] += 1)
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	if secs > 0.0:  # 12-28 메인: 대장은 서 있는 하나, 떼는 다가오는 졸병 물결(가까이 오면 앞쪽 먼 데서 다시 걸어옴)로 secs초 동안 쓸 수 있을 때마다 (쿨 그대로)
		for e: Enemy in _foes(rig, target, rng):
			e.health.damaged.connect(func(_a: Node, _b: int, _c: int, _d: int, _e: float, _f: int) -> void: hits[0] += 1)
			rig.list.append(e)
		var waves := func() -> void:
			if target == "대장":
				return
			for e in rig.list:
				if is_instance_valid(e) and e.global_position.distance_to(rig.p.global_position) < 70.0:
					e.global_position = Vector2.from_angle(-PI * 0.5 + rng.randf_range(-1.2, 1.2)) * rng.randf_range(300.0, 380.0)
		var left := secs
		while left > 0.0:
			if rig.caster.cooldown_left(SLOTS[slot]) <= 0.0:
				rig.solo(SLOTS[slot], 0.1)
			else:
				rig.run(0.1, waves)
			left -= 0.1
		var got2 := float(rig.total())
		rig.teardown()
		return [got2, hits[0], started[0]]
	for c in CASTS:
		for e in rig.list:
			if is_instance_valid(e):
				e.free()
		rig.list.clear()
		rig.p.global_position = Vector2.ZERO
		rig.p.velocity = Vector2.ZERO
		for e: Enemy in _foes(rig, target, rng):
			e.health.damaged.connect(func(_a: Node, _b: int, _c: int, _d: int, _e: float, _f: int) -> void:
				hits[0] += 1
				var dd := e.global_position.distance_to(rig.p.global_position)  # 맞은 때 거리 구간 (0~150 / 150~300 / 300~)
				BINS[0 if dd < 150.0 else (1 if dd < 300.0 else 2)] += 1)
			rig.list.append(e)
		rig.caster.reset_cooldown(SLOTS[slot])
		rig.solo(SLOTS[slot], EACH)
	var got := float(rig.total()) / CASTS
	rig.teardown()
	return [got, hits[0], started[0]]


static func _foes(rig, target: String, rng: RandomNumberGenerator) -> Array:
	if target == "대장":
		var b := UnframedBoss.of(BOSS).duplicate() as EnemyData
		b.max_hp = HP
		b.move_speed = 0.0
		b.attack = null
		var e: Enemy = rig.enemy(b, Vector2.from_angle(-PI * 0.5 + rng.randf_range(-0.5, 0.5)) * rng.randf_range(60.0, 130.0))
		e.phase_invuln = 0.0
		return [e]
	if target == "앞떼":  # 12-27: 순신 앞 ±50도, 80~360px에 졸병 12
		var f := rig._soldier.duplicate() as EnemyData
		f.max_hp = HP
		f.attack = null
		var front := []
		for i in 12:
			front.append(rig.enemy(f, Vector2.from_angle(-PI * 0.5 + rng.randf_range(-0.87, 0.87)) * rng.randf_range(80.0, 360.0)))
		return front
	var d := rig._soldier.duplicate() as EnemyData
	d.max_hp = HP
	d.attack = null
	var out := []
	for i in 12:  # 앞쪽에 몰린 떼 (한 놈이 늘 앞 가까이)
		var at := Vector2.from_angle(-PI * 0.5 + (0.0 if i == 0 else rng.randf_range(-1.7, 1.7))) * (55.0 if i == 0 else rng.randf_range(60.0, 260.0))
		out.append(rig.enemy(d, at))
	return out
