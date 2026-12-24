extends RefCounted
## 영웅 균형 재기 (12-23, 보고용): 손 틀(tests/hero_dps_rig.gd)로 영웅 넷을 같은 조건에 줄 세운다. 결과는 로그 [bal-*] 줄.
## 부분 (HH_BAL_PART, 점으로 이음: builds.cards): builds (짜임 × 큰 몸·떼) · cards (패 한 장씩) · reach (기술 닿는 끝·한 번에 맞는 수) · flags (군기 셋 꺾기) · info.
## 씨앗 수 HH_BAL_SEEDS (기본 3). 손 탭 간격 0.2초 (builds의 12장 짜임은 0.3초도).

const Rig := preload("res://tests/hero_dps_rig.gd")
const ValueLib := preload("res://tests/hero_value_lib.gd")
const Builds := preload("res://tests/hero_balance_builds.gd")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const SOLDIER_PATH := "res://data/enemies/waegun_soldier.tres"
const FLAG_PATH := "res://data/enemies/waegun_flag.tres"
const TIME := 30.0
const SLOTS := [SkillCaster.Slot.TAP, SkillCaster.Slot.DASH, SkillCaster.Slot.COUNTER, SkillCaster.Slot.CHARGE]
const SEED_LIST := [11, 23, 37, 41]
const CARD_BASE_LEVEL := 7


static func hero_of(id: String) -> HeroData:
	return ResourceLoader.load("res://data/heroes/%s.tres" % id, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as HeroData


static func seeds() -> Array:
	var n := int(OS.get_environment("HH_BAL_SEEDS")) if OS.get_environment("HH_BAL_SEEDS") != "" else 3
	return SEED_LIST.slice(0, clampi(n, 1, SEED_LIST.size()))


static func run_part(suite: Node, id: String) -> void:
	var parts := OS.get_environment("HH_BAL_PART").replace(".", ",").split(",", false) if OS.get_environment("HH_BAL_PART") != "" else PackedStringArray(["builds"])
	print("[bal] start hero=%s parts=%s seeds=%s" % [id, ",".join(parts), str(seeds())])
	if parts.has("info"):
		info(id)
	if parts.has("builds"):
		await builds(suite, id)
	if parts.has("vary"):
		await vary(suite, id)
	if parts.has("reach"):
		await reach(suite, id)
	if parts.has("flags"):
		await flags(suite, id)
	if parts.has("blade"):
		await blade(suite, id)
	if parts.has("wide"):
		await ValueLib.wide(suite, id)
	if parts.has("cards"):
		await cards(suite, id)
	if parts.has("rewards"):
		await cards(suite, id, true)
	print("[bal] done hero=%s" % id)


## 판 하나를 꾸린다: 영웅 + 경지·패 (row) + 덧붙일 패 (extra {id: 장수}, 상한 안 봄).
static func make(suite: Node, id: String, row: Dictionary, sd: int, gap: float, extra: Dictionary = {}) -> Object:
	BossSim.reset_globals()
	await suite.get_tree().physics_frame
	var rig = Rig.new(suite)
	rig.tap_gap = gap
	rig.all_skills = OS.get_environment("HH_BAL_SOLO") == ""  # 1이면 1번(탭)만: 한 바퀴 초를 깨끗하게
	rig.taps = gap > 0.0  # 간격 0 = 자동 평타만 (12-23 빠른 칼 재기)
	rig.setup(hero_of(id), row)
	FightRng.seed_run(sd)
	VfxRng.seed_for_test(sd)
	for cid in extra:
		var u := BossRush.find(rig.build.hero, StringName(cid))
		if u == null:
			print("[bal-warn] card not found %s" % cid)
			continue
		for i in int(extra[cid]):
			rig.build.apply(u)
	return rig


## 30초: target boss (큰 허수아비 하나) 또는 crowd (졸병 여섯이 계속 나옴). 반환: {dps, kills, tally, uses, hp, picked}.
static func fight(suite: Node, id: String, row: Dictionary, target: String, sd: int, gap: float, extra: Dictionary = {}) -> Dictionary:
	var rig = await make(suite, id, row, sd, gap, extra)
	var uses := {}
	var casts: Array = []
	rig.caster.skill_started.connect(func(slot: int, def: SkillDef) -> void:
		var k := "%d:%s" % [int(Rig.SLOT_NUM.get(slot, 0)), String(def.id) if def else "?"]
		uses[k] = int(uses.get(k, 0)) + 1
		if int(Rig.SLOT_NUM.get(slot, 0)) == 1:
			casts.append(rig.t))
	var out := {}
	if target == "boss":
		var d: Enemy = rig.dummy()
		rig.run(TIME)
		out["dps"] = float(d.health.max - d.health.current) / TIME
		out["kills"] = 0.0
	elif target == "clear" or target == "mixed":  # 12-24: 다 쓰러뜨리는 데 걸린 초 (dps 칸 = 초, 30 상한), kills 칸 = 그때까지 쓰러뜨린 수
		clear_pack(rig, target == "mixed")
		var t0: float = rig.t
		var want: int = rig.list.size()
		rig.stop = func() -> bool: return rig.list.all(func(e: Variant) -> bool: return not is_instance_valid(e) or e.health.is_dead())
		rig.run(TIME)
		out["dps"] = minf(rig.t - t0, TIME)
		out["kills"] = float(rig.list.filter(func(e: Variant) -> bool: return not is_instance_valid(e) or e.health.is_dead()).size()) / float(want)
	elif target == "spread":
		spread_pack(rig)
		rig.run(TIME, func() -> void: spread_refill(rig))
		out["dps"] = float(rig.total()) / TIME
		out["kills"] = float(rig.kills) / TIME
	else:
		rig.pack()
		rig.run(TIME, rig.refill_pack)
		out["dps"] = float(rig.total()) / TIME
		out["kills"] = float(rig.kills) / TIME
	out["casts"] = casts
	out["tally"] = rig.tally.duplicate()
	out["uses"] = uses
	out["hp"] = rig.p.health.max
	out["picked"] = rig.build.picked.size() if rig.build else -1
	out["atk"] = int(rig.atk.data.melee_damage) if rig.atk.data else -1
	var nc := 0
	if rig.build:
		for k in rig.build.picked:
			nc += int(rig.build.picked[k])
	out["ncards"] = nc
	rig.teardown()
	return out


## 흩어진 떼: 졸병 열둘이 영웅에서 100~450px 사이 (둘레 160px에 모인 떼와 견주기).
static func spread_pos(rig, k: int) -> Vector2:
	return rig.p.global_position + Vector2.from_angle(TAU * float(k) / 12.0 + 0.3 * float(k % 3)) * (100.0 + 350.0 * float(k % 12) / 11.0)


static func spread_pack(rig) -> void:
	for k in 12:
		rig.list.append(rig.enemy(rig._soldier, spread_pos(rig, k)))


## 다 쓰러뜨리기 틀 (12-24): 열둘 흩어진 단단한 졸병 (체력 150, 4·5번째 물결쯤). mixed = 거기에 정예급 하나 (체력 2000, 안 움직임)가 가운데.
static func clear_pack(rig, with_elite: bool) -> void:
	var tough: EnemyData = rig._soldier.duplicate()
	tough.max_hp = 150
	var n := 8 if with_elite else 12
	for k in n:
		rig.list.append(rig.enemy(tough, spread_pos(rig, k)))
	if with_elite:
		var big: EnemyData = rig._soldier.duplicate()
		big.max_hp = 2000
		big.move_speed = 0.0
		big.attack = null
		big.knockback_scale = 0.0
		rig.list.append(rig.enemy(big, Vector2(0, -90)))


static func spread_refill(rig) -> void:
	for i in rig.list.size():
		var e: Enemy = rig.list[i]
		if not is_instance_valid(e) or e.health.is_dead():
			rig.kills += 1
			if is_instance_valid(e):
				e.free()
			rig.list[i] = rig.enemy(rig._soldier, spread_pos(rig, i + rig.kills * 5))


## 빠른 칼 0~3장 × 손 간격 0.13·0.2초·자동 평타 (대장). 한 바퀴 초 ≈ 30 ÷ (1번 기술 쓴 수), 해룡참 수는 uses의 1번.
static func blade(suite: Node, id: String) -> void:
	var base := {"level": CARD_BASE_LEVEL, "stacks": {}}
	var deck := {}  # HH_BAL_DECK="card-n.card-n": 모든 짜임에 깔아 두는 패 (겹물결·거듭 베기)
	for tok in OS.get_environment("HH_BAL_DECK").split(".", false):
		var kv := tok.rsplit("-", true, 1)
		deck[kv[0]] = int(kv[1])
	for gap: float in [0.13, 0.2, 0.0]:
		for n in 4:
			for sd: int in seeds():
				var extra := deck.duplicate()
				if n > 0:
					extra["blade"] = n
				var r: Dictionary = await fight(suite, id, base, "boss", sd, gap, extra)
				line("blade", id, "blade_x%d" % n, "boss", sd, gap, r)
				print("[bal-draw] gap=%.2f n=%d seed=%d share=%.3f" % [gap, n, sd, draw_share(r["casts"], int(deck.get("haeryong_deep", 0)) + 1)])


## 해룡참 그림(먹 용 무리)이 떠 있는 시간의 몫: 한 번 = 첫 용 0.45초 + 덧타 용(번호 n·0.10초 뒤 시작, 모두 0.45초 안에 끝남) → 합집합 ÷ 30초.
static func draw_share(casts: Array, beats: int) -> float:
	var spans: Array = []
	for t0: float in casts:
		spans.append([t0, t0 + 0.45])
		for k in range(1, beats):
			spans.append([t0 + 0.1 * k, t0 + 0.45])
	spans.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var tot := 0.0
	var end := -1.0
	for sp: Array in spans:
		var lo := maxf(float(sp[0]), end)
		if float(sp[1]) > lo:
			tot += float(sp[1]) - lo
		end = maxf(end, float(sp[1]))
	return tot / TIME


static func src_text(t: Dictionary) -> String:
	var tot := 0.0
	for k in t:
		tot += float(t[k])
	var keys := t.keys()
	keys.sort_custom(func(a: Variant, b: Variant) -> bool: return float(t[a]) > float(t[b]))
	var parts := PackedStringArray()
	for k in keys:
		if float(t[k]) > 0.0:
			parts.append("%s=%.1f" % [str(k).replace(" ", "_"), 100.0 * float(t[k]) / maxf(tot, 1.0)])
	return ";".join(parts)


static func uses_text(u: Dictionary) -> String:
	var parts := PackedStringArray()
	for k in u:
		parts.append("%s=%d" % [k, int(u[k])])
	return ";".join(parts)


static func line(part: String, id: String, label: String, target: String, sd: int, gap: float, r: Dictionary) -> void:
	print("[bal-%s] hero=%s build=%s target=%s gap=%.2f seed=%d dps=%.2f kills=%.3f hp=%d picked=%d cards=%d atk=%d src=%s uses=%s" % [part, id, label, target, gap, sd,
		float(r["dps"]), float(r["kills"]), int(r["hp"]), int(r["picked"]), int(r["ncards"]), int(r["atk"]), src_text(r["tally"]), uses_text(r["uses"])])


static func info(id: String) -> void:
	var h := hero_of(id)
	print("[bal-info] hero=%s max_hp=%d move=%.0f dash_dist=%.0f dash_charges=%d dash_recharge=%.2f hurt_invuln=%.2f stand=%.0f" % [id, h.max_hp, h.move_speed,
		h.dash_distance, h.max_dash_charges, h.dash_recharge_time, h.hurt_invuln_time, float(Builds.STAND[id])])


## 짜임 × (큰 몸, 떼) × 씨앗. 0장·6장·12장 (갈래 둘 + 몰아주기), 12장은 손 간격 0.3초도.
static func builds(suite: Node, id: String) -> void:
	var cases: Array = [["c0", Builds.row(id, "", 0), 0.2]]
	for n in [6, 12]:
		for name: String in Builds.BUILDS[id]:
			cases.append(["%s_c%d" % [name, n], Builds.row(id, name, n), 0.2])
	for name: String in Builds.BUILDS[id]:
		cases.append(["%s_c12" % name, Builds.row(id, name, 12), 0.3])
	for c: Array in cases:
		for target: String in ["boss", "crowd", "spread", "clear", "mixed"]:
			if c[2] == 0.3 and target != "boss":
				continue
			for sd: int in seeds():
				line("build", id, c[0], target, sd, c[2], await fight(suite, id, c[1], target, sd, c[2]))


## 손 간격이 달라지면 얼마나 흔들리나 (큰 몸, 12장 첫 갈래 · 몰아주기): 탭 간격 0.15~0.35초.
static func vary(suite: Node, id: String) -> void:
	for name: String in [Builds.BUILDS[id].keys()[0], Builds.BUILDS[id].keys()[2]]:
		for gap in [0.15, 0.18, 0.2, 0.22, 0.25, 0.3, 0.35]:
			line("vary", id, "%s_c12" % name, "boss", 0, gap, await fight(suite, id, Builds.row(id, name, 12), "boss", 11, gap))


## 패 한 장씩 (경지 7 맨몸 위에 한 장 · 최대 장수): 큰 몸·떼 초당 피해. 맨몸 줄은 card=none.
static func cards(suite: Node, id: String, rewards_only: bool = false) -> void:
	var h := hero_of(id)
	var base := {"level": CARD_BASE_LEVEL, "stacks": {}}
	var list: Array = [["none", 0]]
	for pool: UpgradePool in [h.upgrade_pool, h.major_pool]:
		if pool == null:
			continue
		if not rewards_only:
			for u in pool.upgrades:
				list.append([String(u.id), 1])
				if u.max_stacks > 1:
					list.append([String(u.id), u.max_stacks])
		for br in pool.branches:  # 갈래 변형 (큰 패, 한 판 한 번): 일반 더미에 없다
			if br and br.reward:
				list.append([String(br.reward.id), 1])
	var only := OS.get_environment("HH_BAL_ONLY").split(".", false)  # 카드 id 거르개 (12-23 헛패 재기): 비면 전부, 있으면 none과 그 id만
	for pr: Array in list:
		if not only.is_empty() and pr[0] != "none" and not only.has(String(pr[0])):
			continue
		var extra := {} if pr[0] == "none" else {pr[0]: pr[1]}
		for target: String in ["boss", "crowd"]:
			for sd: int in seeds():
				line("card", id, "%s_x%d" % [pr[0], int(pr[1])], target, sd, 0.2, await fight(suite, id, base, target, sd, 0.2, extra))


# ---- 닿는 끝 · 한 번에 맞는 수 ----

static func still(rig, at: Vector2, path: String = SOLDIER_PATH, hp: int = 1000000) -> Enemy:
	var d := (ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData).duplicate() as EnemyData
	d.max_hp = hp
	d.move_speed = 0.0
	d.attack = null
	d.knockback_scale = 0.0
	var e := rig.enemy(d, at) as Enemy
	rig.list.append(e)
	return e


## 영웅 모습 단계 보정 (vfx 6 = 3단계 1.3배, 9 = 4단계 1.45배, 3 = 2단계 1.0배). -1이면 그대로.
static func force_stage(rig, vfx: int) -> void:
	if vfx < 0:
		return
	SkillGrowthData.top_open = vfx >= 9
	SkillGrowthData.mode = 1 if vfx >= 9 else 0
	for sk: SkillDef in [rig.caster.kit.tap, rig.caster.kit.dash, rig.caster.kit.counter, rig.caster.kit.charge]:
		if sk:
			sk.vfx_level = vfx


## 기술 하나를 한 번: 앞 한 줄 (20px 간격, 20~1400px) 허수아비 → 맨 끝에 닿은 거리, 둘레 (졸병 열둘 160px + 열둘 280px) → 맞은 수.
static func reach_one(suite: Node, id: String, cfg: Dictionary, slot: SkillCaster.Slot) -> Array:
	var far := 0.0
	var hit_line := 0
	for mode in ["line", "crowd"]:
		var rig = await make(suite, id, {"level": int(cfg["level"]), "stacks": {}}, 11, 0.2, cfg["cards"])
		force_stage(rig, int(cfg["vfx"]))
		if cfg.get("cap", false):
			CardFree.cap_all = true  # 게임처럼 맞는 범위 끝 340/700 (보통 전장도, SkillGrowthData.cap_normal)
		if cfg.get("mode", -1) >= 0:
			SkillGrowthData.mode = int(cfg["mode"])
		var dummies: Array = []
		if mode == "line":
			for i in range(1, 71):
				dummies.append(still(rig, Vector2(0, -20.0 * i)))
		else:
			for i in 24:
				var ring := 160.0 if i < 12 else 280.0
				dummies.append(still(rig, Vector2.from_angle(TAU * float(i % 12) / 12.0 + (0.26 if i >= 12 else 0.0)) * ring))
		rig.solo(slot, 3.0)
		var n := 0
		for d: Enemy in dummies:
			if d.health.current < d.health.max:
				n += 1
				if mode == "line":
					far = maxf(far, d.global_position.length())
		if mode == "line":
			hit_line = n
		else:
			rig.teardown()
			return [far, hit_line, n]
		rig.teardown()
	return [far, hit_line, 0]


static func reach(suite: Node, id: String) -> void:
	var rc: Dictionary = Builds.RANGE_CARDS[id]
	var cfgs := [["s0_bare", {"level": 1, "vfx": -1, "cards": {}}], ["s2_bare", {"level": 1, "vfx": 3, "cards": {}}],
		["s3_bare", {"level": 1, "vfx": 6, "cards": {}}], ["s3_range", {"level": 7, "vfx": 6, "cards": rc}], ["s4_range", {"level": 15, "vfx": 9, "cards": rc}]]
	for c: Array in cfgs:
		for slot in SLOTS:
			var r: Array = await reach_one(suite, id, c[1], slot)
			print("[bal-reach] hero=%s cfg=%s slot=%d far=%.0f line_hits=%d crowd_hits=%d" % [id, c[0], int(Rig.SLOT_NUM[slot]), float(r[0]), int(r[1]), int(r[2])])


# ---- 군기 셋 (와키자카 마무리의 답) ----

static func flags(suite: Node, id: String) -> void:
	var stand: float = Builds.STAND[id]
	for name: String in ["c6", "c12"]:
		var n := 6 if name == "c6" else 12
		var bname: String = Builds.BUILDS[id].keys()[0]
		for sd: int in seeds():
			var rig = await make(suite, id, Builds.row(id, bname, n), sd, 0.2)
			rig.dash_home = false
			var fl: Array = []
			var hp := roundi((load(FLAG_PATH) as EnemyData).max_hp * 0.6)
			for i in 3:
				fl.append(still(rig, Vector2.from_angle(-PI * 0.5 + TAU * float(i) / 3.0) * 560.0, FLAG_PATH, hp))
			var alive := func() -> Array:
				return fl.filter(func(f: Enemy) -> bool: return is_instance_valid(f) and not f.health.is_dead())
			rig.stop = func() -> bool: return alive.call().is_empty()
			rig.refresh = func() -> void:
				var best: Enemy = null
				var bd := INF
				for f: Enemy in alive.call():
					var dd := f.global_position.distance_to(rig.p.global_position)
					if dd < bd:
						bd = dd
						best = f
				if best:
					var to: Vector2 = best.global_position - rig.p.global_position
					rig.p.set_move_input(to.normalized() if to.length() > stand else Vector2.ZERO)
			var t0: float = rig.t
			rig.run(120.0)
			var done: bool = alive.call().is_empty()
			print("[bal-flags] hero=%s build=%s_%s seed=%d secs=%.2f done=%s left=%d" % [id, bname, name, sd, float(rig.t) - t0, str(done), alive.call().size()])
			rig.teardown()
