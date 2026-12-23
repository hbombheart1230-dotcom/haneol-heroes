class_name RushAp
extends RefCounted
## 대장 바로 견주기 (12-15, 사용자 "대장 바로가 실제 판보다 약하다"): 진짜 게임 판 자동 조작(game_autopilot)에서
##  - HH_AP_RUSH=1: 판마다 대장 바로를 켠다 (BossRush.armed, 시험판처럼 TestToggles 켬) → 물결 없이 우두머리 싸움.
##  - HH_AP_STATE=1: 우두머리가 나오는 순간 영웅 판 안 상태를 [rush-state] 한 줄(JSON)로 — 실제 판과 대장 바로를 같은 줄로 견준다.
##  - HH_AP_RUSH_PATH=갈래: 대장 바로의 패 길 (RushPath) — 갈래 id (예: wave) 또는 1·2 = 그 영웅의 첫째·둘째 갈래. 비우면 섞어서 (표 그대로).
##  - HH_AP_RUSH_EXTRA=1: 대장 바로에 대장 직전 한 장을 더한다 (사람이 단추로 여는 판과 같게). 비우면 표 그대로.
##  - 둘 중 하나라도 켜면 시험판 스위치(HitRecordLog.force)를 켠다 (실제 판도 같은 시험판 조건이 되게).
## 시험 판만 (게임 코드는 그대로).

static var _tree: SceneTree
static var _seed := 0


static func apply_if_asked(tree: SceneTree, game_seed: int) -> void:
	var rush := OS.get_environment("HH_AP_RUSH") == "1"
	var state := OS.get_environment("HH_AP_STATE") == "1"
	if not rush and not state:
		return
	HitRecordLog.force = true
	BossRush.armed = rush
	RushPath.extra = OS.get_environment("HH_AP_RUSH_EXTRA") == "1"
	RushPath.picked = path_of(OS.get_environment("HH_AP_RUSH_PATH"), GameSettings.hero_id)
	_seed = game_seed
	if state and _tree == null:
		_tree = tree
		tree.node_added.connect(_on_added)


## 환경 값 → 길 이름 (1·2는 그 영웅의 갈래 차례). 모르는 값이면 멈추게 크게 알린다.
static func path_of(v: String, hero_id: StringName) -> StringName:
	if v == "":
		return &""
	var h := load("res://data/heroes/%s.tres" % hero_id) as HeroData
	var ways := RushPath.ways(h)
	var way: StringName = ways[int(v) - 1] if v in ["1", "2"] else StringName(v)
	if way == RushPath.HAND or not ways.has(way):
		push_error("[rush-path] %s: 없는 길 %s" % [hero_id, v])
		return &""
	return way


static func _on_added(n: Node) -> void:
	if n is Enemy:
		(func() -> void: _maybe(n as Enemy)).call_deferred()  # data는 붙인 뒤 정해질 수 있어 한 틀 뒤


static func _maybe(e: Enemy) -> void:
	if not is_instance_valid(e) or e.data == null or not e.data.is_boss or _tree == null:
		return
	var m := _tree.current_scene
	if m == null or not ("build" in m) or m.get(&"progress") == null or bool(m.get_meta(&"rush_state_done", false)):
		return
	m.set_meta(&"rush_state_done", true)
	print("[rush-state] %s seed %d: %s" % ["rush" if BossRush.on() else "real", _seed, JSON.stringify(snapshot(m), "", true)])


## 판 안 상태 (게임 Main): 경지·패·기술 모습 단계·갈래 잠금·규칙·짝·체력·막기·내닫기·주인 영웅 부르기.
static func snapshot(m: Node) -> Dictionary:
	var b: RunBuild = m.build
	var pr: RunProgress = m.progress
	var p: Player = m.player
	var pool: UpgradePool = b.hero.upgrade_pool if b and b.hero else null
	var d := {"level": pr.level, "xp": pr.xp, "pending": pr.pending, "major_pending": m.major_pending, "break_picks": m.break_picks,
		"stacks": _sorted(pr.stacks), "picked": _sorted(b.picked), "level_vfx": b.level_vfx, "top_open": SkillGrowthData.top_open,
		"lock": String(BranchLock.locked(pool, pr.stacks)), "lock_picked": String(BranchLock.locked(pool, b.picked))}
	var act := []
	for s in SynergyState.active:
		act.append(s.resource_path.get_file() if s.resource_path != "" else String(s.resource_name))
	act.sort()
	d["active"] = act
	var lv := {}
	for br in (pool.branches if pool else []):
		if br and br.rule and br.rule.effect:
			lv[String(br.id)] = BranchRules.level_of(br.rule.effect)
	d["rule_levels"] = lv
	if BossRush.on() and BossRush.table() and b.hero:  # 대장 바로: 표 줄 (입힌 것과 견줌)
		d["row"] = BossRush.table().row(b.hero.id, m.run_config.stage.id if m.run_config and m.run_config.stage else &"")
	var kit := {}
	for slot in [&"tap", &"dash", &"charge", &"counter"]:
		var sk := b.hero.kit.get(slot) as SkillDef if b.hero.kit else null
		if sk:
			kit[String(slot)] = {"vfx": sk.vfx_level, "raw": RunBuild.raw_of(sk), "cards": RunBuild.cards_of(sk), "nums": _nums(sk)}
	d["kit"] = kit
	d["attack"] = _nums(b.hero.attack) if b.hero.attack else {}
	d["hero"] = _nums(b.hero)
	if p:
		d["hp"] = [p.health.current, p.health.max]
		var g := p.get_node_or_null(PlayerGuard.NODE_NAME) as PlayerGuard
		d["guard"] = g.left if g else -1
		d["dash"] = [p.dash.charges, p.dash.max_charges] if p.dash else []
		d["move_speed"] = p.move_speed
	var hs: Variant = m.get(&"home_summon")
	if hs is HomeSummonRules:
		d["summon"] = [(hs as HomeSummonRules).charges, (hs as HomeSummonRules).progress]
	return d


static func _sorted(x: Dictionary) -> Dictionary:
	var out := {}
	var ks := x.keys().map(func(k: Variant) -> String: return String(k))
	ks.sort()
	for k in ks:
		out[k] = x.get(StringName(k), x.get(k))
	return out


## 저장되는 수 칸 (int·float)만.
static func _nums(o: Object) -> Dictionary:
	var out := {}
	for pd in o.get_property_list():
		if pd["usage"] & PROPERTY_USAGE_STORAGE and (pd["type"] == TYPE_INT or pd["type"] == TYPE_FLOAT):
			out[pd["name"]] = o.get(pd["name"])
	return out
