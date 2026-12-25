extends SceneTree
## 패 검토 (30, 사용자 "패가 진짜 적용되는 게 맞아?"): 진짜 main 장면에서 진짜 패 화면(SealChoice → UpgradeCards.card_picked → RunOffers)으로 고르고,
## 고르기 앞뒤에 같은 자리에서 그 기술을 한 번 써서 견준다. 값만이 아니라 맞은 수·맞은 적 수·가장 먼 적·피해·마지막 타까지 걸린 시간.
## 적은 두 벌: 떼 (졸병 30, 40~430px) · 한 놈 (중장 하나, 110px). 적은 걷지도 치지도 않는다.
## godot --headless --fixed-fps 60 --path . -s res://tools/audit/card_real_probe.gd
## duel = 대장 바로의 진짜 대장 (박자·털기·공격 그대로)에게 같은 패로 DUEL초 (영웅은 무적, 110px 옆에 붙어 있음, 정한 기술만 되풀이).
## HH_CARD_HERO=gwanggaeto|shin_saimdang · HH_CARD_MODE=normal|endless|rush · HH_CARD_DIFF=normal|hard|hell · HH_CARD_ONLY=cards|majors|after|pairs|bugs|duel (- 로 여럿)

const SLOTS := {&"tap": SkillCaster.Slot.TAP, &"dash": SkillCaster.Slot.DASH, &"charge": SkillCaster.Slot.CHARGE, &"counter": SkillCaster.Slot.COUNTER}
const SOLDIER := "res://data/enemies/waegun_soldier.tres"
const MID := "res://data/enemies/waegun_commander.tres"
const CROWD := 30
const SECS := {&"tap": 13.0, &"dash": 7.0, &"charge": 5.0, &"counter": 5.0}

var hero := &""
var main: Node
var player: Player
var caster: SkillCaster
var spot := Vector2.ZERO
var _clock := 0.0


func _initialize() -> void:
	_run()


func _run() -> void:
	GameSettings.settings_path = OS.get_user_data_dir() + "/card_probe_%d.cfg" % OS.get_process_id()
	hero = StringName(_env("HH_CARD_HERO", "gwanggaeto"))
	GameTime.clock = func() -> int: return int(_clock)
	var only := _env("HH_CARD_ONLY", "cards-majors-after-pairs").split("-")
	if "duel" in only:
		await _duels()
		quit()
		return
	if _env("HH_CARD_MODE", "normal") == "rush":
		for st: String in [(load("res://data/heroes/%s.tres" % hero) as HeroData).home_stage]:
			await _open()
			print("[card-rush] ", JSON.stringify(main.progress.stacks), " 표 ", JSON.stringify(BossRush.table().row(hero, main.run_config.stage.id).get("stacks", {})))
			print("[card-rush] 입은 뒤 ", _values())
			await _shut()
		quit()
		return
	var h := load("res://data/heroes/%s.tres" % hero) as HeroData
	var small := {}
	var big := {}
	for s: StringName in SLOTS:
		small[s] = h.upgrade_pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.weight > 0.0 and u.mods[0].target == s)
		big[s] = h.major_pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.weight > 0.0 and u.form_of == s)
	for s: StringName in SLOTS:
		if "cards" in only:
			for u: UpgradeDef in small[s]:
				await _case(s, [u.id], ["m", u.id, "m", u.id, u.id, "m"])
		var both: Array = small[s].map(func(u: UpgradeDef) -> StringName: return u.id)
		if "majors" in only:
			for u: UpgradeDef in big[s]:
				await _case(s, [u.id], [both[0], both[1], "m", u.id, "m"])
				await _case(s, [u.id, &"deep"], [both[0], both[0], both[0], both[1], both[1], "m", u.id, "m"])
		if "after" in only:  # 변형을 먼저 가진 뒤 고른 보통 패
			for u: UpgradeDef in big[s]:
				for id: StringName in both:
					await _case(s, [id, u.id], [u.id, "m", id, id, id, "m"])
	if "bugs" in only and hero == &"shin_saimdang":  # 큰 나비: 풀벌레를 부르고 0.7초 뒤 매화 (벌레 패가 센 적에게 돌려주는 몫)
		for id: StringName in [&"", &"critter_more", &"critter_long", &"major_focus", &"major_butterflies"]:
			for k: int in ([1] if id == &"" or String(id).begins_with("major") else [1, 2, 3]):
				await _open()
				for i in (k if id != &"" else 0):
					await _pick(id)
				for calls: int in [1, 2]:
					var plan: Array = [[&"tap", 1.0, 0], [&"counter", 1.0, 42]] if calls == 1 else [[&"tap", 1.0, 0], [&"tap", 1.0, 60], [&"counter", 1.0, 102]]
					print("[card-use] 큰나비 %s | %s | 부르기 %d번 뒤 매화 | 한 놈 | %s" % [id if id != &"" else "없음", _worn(), calls, await _measure(plan, true)])
				await _shut()
	if "pairs" in only:
		for syn: SynergyDef in h.upgrade_pool.synergies:
			await _pair(syn)
	if "cards" in only:  # 기본 패: 값과 글만
		for u: UpgradeDef in h.upgrade_pool.upgrades:
			if u.weight > 0.0 and not SLOTS.has(u.mods[0].target):
				await _open()
				for i in u.max_stacks:
					await _pick(u.id)
				await _shut()
	print("[card-done] ", hero)
	quit()


func _env(k: String, d: String) -> String:
	return OS.get_environment(k) if OS.get_environment(k) != "" else d


func _frame(n: int = 1) -> void:
	for i in n:
		_clock += 1000.0 / 60.0
		await process_frame


func _open() -> void:
	seed(4)
	GameSettings.hero_stages = {}
	GameSettings.difficulty_id = StringName(_env("HH_CARD_DIFF", "normal"))
	var mode := _env("HH_CARD_MODE", "normal")
	var h := load("res://data/heroes/%s.tres" % hero) as HeroData
	var stage := h.home_stage
	BossRush.armed = mode == "rush"
	RushPath.ask = false
	if mode == "endless":
		print("[card-mode] ", SideMode.start(&"endless", h))
		stage = GameSettings.stage_id
	main = await ShotStage.open(self, stage, hero)
	for n in main.find_children("*", "Node", true, false):
		if n is StageHazards or n is BattleEvent or n is AllyShow:
			n.process_mode = Node.PROCESS_MODE_DISABLED
	player = main.get_node("Player") as Player
	player.grant_invulnerability(99999.0)
	caster = player.get_node("SkillCaster") as SkillCaster
	caster.hit_stop_enabled = false
	caster.auto_finish_on = false
	(player.get_node("AutoAttack") as AutoAttack).set_physics_process(false)
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	sp.max_alive = 999
	if mode != "rush":
		sp.waves.phase = WaveRunner.Phase.BOSS
	await _frame(60)
	spot = ShotStage.brazier_spot(main) + Vector2(0, 220)
	if mode == "endless":
		spot = player.global_position
	_clear()
	await _frame(2)


func _shut() -> void:
	main.free()
	await _frame(2)


func _clear() -> void:
	for e in get_nodes_in_group(Enemy.GROUP):
		e.free()
	for n in main.find_children("*", "Node2D", true, false):
		if is_instance_valid(n) and (n is DamageZone or n is SummonCritter or n is WaveRake or n is PlumBuds):
			n.queue_free()


## 진짜 고르는 길: 패 화면을 열고 (글을 적고) 누른다. 반환: 값이 바뀐 칸들.
func _pick(id: StringName) -> void:
	var b := main.build as RunBuild
	var u := BossRush.find(b.hero, id)
	var major := u.form_of != &""
	var seal := main.seal_choice as SealChoice
	var capped := b.card_capped(u, 1)
	seal.open([u] as Array[UpgradeDef], player.global_position, major, main.progress.stacks, 1)
	var vals := []
	for l: Dictionary in UpgradeReadout.lines(u, b, 1):
		vals.append("%s %s" % [l["label"], l["text"] if l.has("text") else "%s→%s" % [l["from"], l["to"]]])
	print("[card-text] %s %d장째 | %s | %s | %s | %s%s" % [id, int(main.progress.stacks.get(id, 0)) + 1, u.title, u.description.replace("\n", " / "), "; ".join(vals),
		"; ".join(UpgradeCardHints.lines(u, b, main.progress.stacks, 1, major)), " | 이 난이도엔 안 나옴" if capped else ""])
	var before := _values()
	main.break_picks = 1
	main.levels.gains = [1] as Array[int]  # 숨 고르기 한 번 = 한 장 (비면 물결 자료의 두 장으로 친다)
	if major:
		main.major_pending = 1
	seal.cards.card_picked.emit(0)
	var after := _values()
	var diff := []
	for k: String in after:
		if str(before.get(k)) != str(after[k]):
			diff.append("%s %s→%s" % [k, before.get(k), after[k]])
	print("[card-value] %s %d장 | %s" % [id, int(main.progress.stacks.get(id, 0)), "; ".join(diff)])
	if seal.is_open():
		print("[card-warn] 패 화면이 다시 열림 ", id)
		seal.close()
	await _frame(2)


## 지금 정말 쓰는 값: 시전기가 내는 기술(단계 배율·끝 상한 뒤), 손·영웅 값.
func _values() -> Dictionary:
	var out := {}
	var g := SkillGrowthData.get_default()
	for s: StringName in SLOTS:
		var raw := caster.def_of(SLOTS[s])
		var d := g.scaled_def(raw)
		out["%s.단계" % s] = g.stage_of(raw.vfx_level)
		_dump(out, String(s), d)
	_dump(out, "attack", (player.get_node("AutoAttack") as AutoAttack).data)
	_dump(out, "hero", player.hero)
	_dump(out, "kit", caster.kit)
	out["모으는 시간"] = caster.input.full_charge_time
	return out


func _dump(out: Dictionary, name: String, o: Object) -> void:
	for p in o.get_property_list():
		if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE and int(p["type"]) in [TYPE_INT, TYPE_FLOAT, TYPE_PACKED_INT32_ARRAY] and p["name"] != "vfx_level":
			out["%s.%s" % [name, p["name"]]] = snappedf(o.get(p["name"]), 0.01) if int(p["type"]) != TYPE_PACKED_INT32_ARRAY else o.get(p["name"])


func _case(slot: StringName, tag: Array, steps: Array) -> void:
	await _open()
	for st: Variant in steps:
		if st is String and st == "m":
			for c: float in ([0.0, 0.4, 0.7, 1.0] if slot == &"charge" else [1.0]):
				for boss: bool in [false, true]:
					var r := await _measure([[slot, c, 0]], boss)
					print("[card-use] %s | %s | %s%s | %s | %s" % ["+".join(tag), _worn(), slot, " %d%%" % roundi(c * 100.0) if slot == &"charge" else "", "한 놈" if boss else "떼", r])
		else:
			await _pick(StringName(st))
	await _shut()


func _worn() -> String:
	var out := []
	for id in main.progress.stacks:
		out.append("%s%d" % [id, main.progress.stacks[id]])
	return ",".join(out) if not out.is_empty() else "0장"


## 짝: 두 패를 입고, 켠 채와 끈 채를 같은 쓰기로 견준다.
func _pair(syn: SynergyDef) -> void:
	await _open()
	for id in syn.needs:
		await _pick(id)
	print("[card-pair] %s %s 켜짐 %s | %s" % [syn.id, syn.title, SynergyState.is_active(syn.id), syn.description.replace("\n", " / ")])
	var plans := {
		&"gw_shock": {"돌파 뒤 낙뢰": [[&"dash", 1.0, 0], [&"charge", 1.0, 100]], "낙뢰만": [[&"charge", 1.0, 0]]},
		&"gw_rumble": {"뇌진격 두 번": [[&"tap", 1.0, 0], [&"tap", 1.0, 40]], "뇌진격 1.7초 간격": [[&"tap", 1.0, 0], [&"tap", 1.0, 100]], "정복자 뒤 뇌진격": [[&"counter", 1.0, 0], [&"tap", 1.0, 40]], "정복자 1.3초 뒤": [[&"counter", 1.0, 0], [&"tap", 1.0, 80]], "뇌진격만": [[&"tap", 1.0, 0]]},
		&"sd_inked": {"발묵 뒤 풀벌레": [[&"dash", 1.0, 0], [&"tap", 1.0, 60]], "풀벌레만": [[&"tap", 1.0, 0]]},
		&"sd_ink_trap": {"화폭": [[&"charge", 1.0, 0]], "약한 화폭": [[&"charge", 0.4, 0]]}}
	for name: String in plans.get(syn.id, {}):
		for boss: bool in [false, true]:
			for on: bool in [true, false]:
				if on and not SynergyState.active.has(syn):
					SynergyState.active.append(syn)
				elif not on:
					SynergyState.active.erase(syn)
				print("[card-use] 짝 %s | %s | %s | %s | %s" % [syn.id, "켬" if on else "끔", name, "한 놈" if boss else "떼", await _measure(plans[syn.id][name], boss)])
	await _shut()


## casts = [[칸, 모은 정도, 틀], …]
func _measure(casts: Array, boss: bool) -> String:
	_clear()
	await _frame(30)
	ShotStage.move_hero(main, spot)
	player.facing = Vector2.RIGHT
	seed(21)
	VfxRng.seed_for_test(21)
	FightRng.seed_run(5)
	for s in caster._cd:
		caster._cd[s] = 0.0
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var foes: Array[Enemy] = []
	var log := {"n": 0, "dmg": 0, "last": 0.0, "first": -1.0, "who": {}}
	var t := [0.0]
	for i in (1 if boss else CROWD):
		var d := (load(MID if boss else SOLDIER) as EnemyData).duplicate() as EnemyData
		d.max_hp = 9999999
		d.move_speed = 0.0
		d.attack = null
		var off := Vector2(110, 0) if boss else Vector2.from_angle(i * 2.39996) * (40.0 + 390.0 * i / CROWD)
		var e := sp.spawn_at(d, spot + off)
		if e == null:
			continue
		e.target = null
		var far := off.length()
		e.health.damaged.connect(func(_e: Node, _k: int, a: int, _i: int, _m: float, _p: int) -> void:
			log["n"] += 1
			log["dmg"] += a
			log["last"] = t[0]
			if log["first"] < 0.0:
				log["first"] = t[0]
			log["who"][i] = far)
		foes.append(e)
	await _frame(20)
	var left := casts.duplicate()
	var bugs := 0
	var slow := 0.0
	var tied := 0.0
	for f in roundi(float(SECS[casts[-1][0]]) * 60.0) + int(casts[-1][2]):
		while not left.is_empty() and f >= int(left[0][2]):
			var c: Array = left.pop_front()
			if c[0] == &"dash":
				player.set("_dash_start_pos", player.global_position + Vector2(-260, 60))
			caster.cast(SLOTS[c[0]], c[1] if c[0] == &"charge" else 0.0, 1.0, 0.0)
		await _frame()
		t[0] = f / 60.0
		bugs = maxi(bugs, get_nodes_in_group(CritterSkill.GROUP).size())
		for e in foes:
			if is_instance_valid(e):
				slow += (1.0 - e.speed_scale()) / 60.0
				tied += (1.0 if e._stun_left > 0.0 else 0.0) / 60.0
	return "타 %d 적 %d 끝 %d 피해 %d 처음 %.2f 마지막 %.2f 묶임 %.1f 느림 %.1f%s" % [log["n"], log["who"].size(), roundi(log["who"].values().max()) if not log["who"].is_empty() else 0, log["dmg"],
		log["first"], log["last"], tied, slow, " 벌레 %d" % bugs if bugs > 0 else ""]


const DUEL := 60.0
## 이름: [[기술, 되풀이 초, 첫 초], …], 묶음들 (패 id → 장)
const DUELS := {
	&"gwanggaeto": {
		"낙뢰": [[[&"charge", 6.0, 1.0]], [{}, {&"bolt_more": 3}, {&"bolt_more": 3, &"major_pillar": 1}, {&"bolt_power": 3}, {&"bolt_power": 3, &"major_pillar": 1}, {&"bolt_more": 3, &"bolt_power": 2}, {&"bolt_more": 3, &"bolt_power": 2, &"major_pillar": 1}, {&"bolt_more": 3, &"bolt_power": 2, &"major_chain": 1}]],
		"돌파": [[[&"dash", 4.0, 1.0]], [{&"trail_wide": 1, &"trail_power": 1}, {&"trail_wide": 1, &"trail_power": 1, &"major_field": 1}]],
		"정복자 뒤 뇌진격": [[[&"counter", 8.0, 1.0], [&"tap", 1.7, 2.0]], [{&"quake_heavy": 1}, {&"quake_heavy": 1, &"conq_power": 1}]]},
	&"shin_saimdang": {
		"풀벌레만": [[[&"tap", 1.7, 1.0]], [{}, {&"critter_long": 1}, {&"critter_long": 2}, {&"critter_long": 3}, {&"critter_more": 3}, {&"critter_more": 1, &"critter_long": 1}, {&"critter_more": 1, &"critter_long": 1, &"major_focus": 1}, {&"critter_more": 3, &"critter_long": 2}, {&"critter_more": 3, &"critter_long": 2, &"major_focus": 1}, {&"critter_more": 3, &"critter_long": 2, &"major_butterflies": 1}]],
		"풀벌레와 매화": [[[&"tap", 1.7, 1.0], [&"counter", 6.0, 5.0]], [{}, {&"critter_long": 1}, {&"critter_long": 2}, {&"critter_long": 3}, {&"critter_more": 3}, {&"critter_more": 1, &"critter_long": 1}, {&"critter_more": 1, &"critter_long": 1, &"major_focus": 1}, {&"critter_more": 3, &"critter_long": 2}, {&"critter_more": 3, &"critter_long": 2, &"major_focus": 1}]]}}


func _duels() -> void:
	OS.set_environment("HH_CARD_MODE", "rush")
	var stage: StringName = (load("res://data/heroes/%s.tres" % hero) as HeroData).home_stage
	BossRush.table().rows["%s/%s" % [hero, stage]] = {"level": 1, "cards": 0, "seeds": 1, "stacks": {}}
	for name: String in DUELS[hero]:
		for deck: Dictionary in DUELS[hero][name][1]:
			for sd: int in [5, 6, 7]:
				print("[card-duel] %s | %s | 씨 %d | %s" % [name, deck, sd, await _duel(DUELS[hero][name][0], deck, sd)])


func _duel(plan: Array, deck: Dictionary, sd: int) -> String:
	await _open()
	main.get_node("EnemySpawner").active = true
	for id: StringName in deck:
		for i in int(deck[id]):
			await _pick(id)
	var boss: Enemy = null
	for i in 3600:
		await _frame()
		for e: Enemy in get_nodes_in_group(Enemy.GROUP):
			if e.data and e.data.is_boss:
				boss = e
		if boss != null and not paused:
			break
	if boss == null:
		await _shut()
		return "대장이 안 나옴"
	seed(sd)
	VfxRng.seed_for_test(sd)
	FightRng.seed_run(sd)
	boss.health.max = 99999999
	boss.health.current = 99999999
	var log := {"n": 0, "dmg": 0, "big": 0}
	boss.health.damaged.connect(func(_e: Node, _k: int, a: int, _i: int, _m: float, _p: int) -> void:
		log["n"] += 1
		log["dmg"] += a
		log["big"] = maxi(log["big"], a))
	var next := plan.map(func(p: Array) -> float: return p[2])
	var breaks := 0
	var was := false
	for f in roundi(DUEL * 60.0):
		await _frame()
		if not is_instance_valid(boss):
			return "대장이 사라짐 %d틀" % f
		player.grant_invulnerability(9999.0)
		if player.global_position.distance_to(boss.global_position) > 130.0:
			player.global_position = boss.global_position + Vector2(-110, 0)
		player.facing = (boss.global_position - player.global_position).normalized()
		var b := BossBreak.broken(boss)
		breaks += 1 if b and not was else 0
		was = b
		for i in plan.size():
			if f / 60.0 >= next[i]:
				next[i] += float(plan[i][1])
				if plan[i][0] == &"dash":
					player.set("_dash_start_pos", player.global_position + Vector2(-260, 60))
				caster.cast(SLOTS[plan[i][0]], 1.0 if plan[i][0] == &"charge" else 0.0, 1.0, 0.0)
	await _shut()
	return "피해 %d 타 %d 가장 큰 %d 무력화 %d" % [log["dmg"], log["n"], log["big"], breaks]
