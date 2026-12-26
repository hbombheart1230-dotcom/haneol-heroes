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
## 맞은 피해 몫 (12-22 메인 '봇이 무엇에 맞아 지나'): 우두머리 전/뒤, "등급:적:공격" → 피해. 우두머리 나올 때 영웅 체력.
static var _hits := {}
static var _boss_on := false
static var _meet_hp := -1
## 난이도 목록을 쥐고 있는다 (12-24 boss-element): game_autopilot이 켠 all_open을 아무도 안 쥐어 자원이 풀렸다 다시 읽히면서
## 프로세스 첫 판이 보통으로 돌았다 (어려움 표의 씨앗 셋 가운데 하나). HH_AP_DIFF_HOLD=0이면 예전대로 (고치기 전 보이기용).
static var _diff_hold: DifficultyList
static var _diff_got := -1
## 청한 난이도와 다르게 돈 판의 수 (0이 아니면 game_autopilot이 실패로 끝난다, 12-25) · 방금 끝난 판의 실제 난이도.
static var wrong_diff := 0
static var last_ran := -1


static func apply_if_asked(tree: SceneTree, game_seed: int) -> void:
	BotRng.game_seed = game_seed  # 손 봇 난수 (HH_BOT, 판 씨앗에서 따로)
	BotHop.reset()
	BotHands._bound = 0  # 판마다 봇 상태를 꼭 비운다 (새 봇이 앞 판 봇과 같은 인스턴스 id를 받으면 bind가 건너뛰던 틈, 12-22)
	WakiRelief.reset(tree, game_seed)  # 와키 군기 완화 후보 HH_AP_WAKI_RELIEF (12-22 제안용)
	_seed = game_seed
	_meet_build = ""
	_diff_got = -1
	last_ran = -1
	if OS.get_environment("HH_AP_DIFF_HOLD") != "0":  # 본편 재기도 (12-25: 예전엔 아래에서 먼저 돌아가 첫 판이 보통)
		_diff_hold = DifficultyList.get_default()
		_diff_hold.all_open = true
	var rush := OS.get_environment("HH_AP_RUSH") == "1"
	var state := OS.get_environment("HH_AP_STATE") == "1"
	if not rush and not state:
		return
	HitRecordLog.force = true
	BossRush.armed = rush
	RushPath.extra = OS.get_environment("HH_AP_RUSH_EXTRA") == "1"
	RushPath.picked = path_of(OS.get_environment("HH_AP_RUSH_PATH"), GameSettings.hero_id)
	_ring_dmg()
	if rush:
		_force_row()
		_force_cards()
		RushSwap.apply(BossRush.table() if _table_hold == null else _table_hold, game_seed)
	_seed = game_seed
	_hits = {}
	_boss_on = false
	_meet_hp = -1
	if _tree == null:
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
	if n is HitRecordLog:
		(n as HitRecordLog).recorded.connect(_hit)
	if n is Enemy:
		(func() -> void: _maybe(n as Enemy)).call_deferred()  # data는 붙인 뒤 정해질 수 있어 한 틀 뒤


static func _maybe(e: Enemy) -> void:
	if not is_instance_valid(e) or e.data == null or not e.data.is_boss or _tree == null:
		return
	WakiRelief.on_boss(e)
	var m := _tree.current_scene
	if m == null or not ("build" in m) or m.get(&"progress") == null or bool(m.get_meta(&"rush_state_done", false)):
		return
	m.set_meta(&"rush_state_done", true)
	_boss_on = true
	_diff_got = e.difficulty_mode
	BossDmgSlots.start(m, e, _seed)  # 칸별 피해·기술 수 [boss-dmg] (12-22)
	var pl: Player = m.player
	if BossRush.on():
		RushSwap.on_meet(pl)
	_meet_hp = pl.health.current if pl and pl.health else -1
	_meet_build = _build_of(m)
	if OS.get_environment("HH_AP_STATE") != "1":
		return
	BossMeetLog.start(_tree, m, e, "rush" if BossRush.on() else "real", _seed)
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


static func _hit(h: Dictionary) -> void:
	var k := "%s|%s:%s:%s" % ["boss" if _boss_on else "wave", str(h.get("rank", "")), str(h.get("enemy", "")), str(h.get("kind", h.get("cause", "")))]
	_hits[k] = int(_hits.get(k, 0)) + int(h.get("dmg", 0))


## 판 끝 (game_autopilot): [hit-share] 한 줄 — 우두머리 만날 때 체력·맞은 피해 몫.
static func flush(label: String) -> void:
	BossMeetLog.end()
	BossDmgSlots.flush()
	if BotHands.ON:  # 손 봇 [bot] 줄 (12-22): 봇·켠 부분·시작 체력·패 한 벌
		print(BotMetrics.line(label, _seed, ("rush-full-hp" if BossRush.armed else "wave-run") + " meet_hp=%d" % _meet_hp, _meet_build))
	if _tree == null:
		return
	print("[hit-share] %s seed %d: %s" % [label, _seed, JSON.stringify({"meet_hp": _meet_hp, "hits": _hits})])
	_records(label)


## 게임이 스스로 적은 맞은 기록 (HitRecordLog — 사용자 폰의 run_*.csv와 같은 코드·같은 칸)을 그대로 [vs-rec] 줄로 (12-24).
## 사람 기록과 같은 자로 견주기 위한 것: tools/sim/record_compare.py.
static func _records(label: String) -> void:
	var log := _tree.current_scene.get_node_or_null("HitRecordLog") as HitRecordLog if _tree.current_scene else null
	if log == null:
		return
	for l in log.header() + log.lines:
		print("[vs-rec] %s seed %d: %s" % [label.replace(" ", "_"), _seed, l])



## 우두머리 만날 때 패 한 벌 ([bot] 줄): "경지 L 줄 R {패:단계}".
static var _meet_build := ""
## HH_AP_RUSH_ROW=<전장 id> (12-22 2×2): 대장 바로의 패 한 벌을 그 전장 줄로 고정 — 같은 영웅의 모든 전장 줄을 메모리에서만 바꿈
## (표 파일은 그대로, BossRush.table()이 같은 캐시 자원을 돌려받게 잡아 둔다). 시험 판만.
static var _table_hold: BossRushTable


static func _force_row() -> void:
	var want := OS.get_environment("HH_AP_RUSH_ROW")
	if want == "" or _table_hold != null:
		return
	_table_hold = BossRush.table()
	for k in _table_hold.rows.keys():
		if String(k).ends_with("/" + want):
			var hero := String(k).get_slice("/", 0)
			for k2 in _table_hold.rows.keys():
				if String(k2).begins_with(hero + "/"):
					_table_hold.rows[k2] = _table_hold.rows[k]
			return
	push_error("[bot] HH_AP_RUSH_ROW %s: 줄 없음" % want)


## HH_AP_RUSH_CARDS=speed3 (12-23 메인: 순신·세종 대장은 표를 두 번 — 고정 패와 '빠른 평타 세 장' 패): 대장 바로의 패 한 벌을
## tools/sim/rush_speed3.json의 줄로 바꾼다 (메모리만, 표 파일 그대로). 그 줄 = 고정 패에서 빠른 평타를 3장으로 올리고 그만큼
## 막기 → 발놀림 → (평타 빠르기·4타 기술·큰 패가 아닌 것 가운데 단계가 많은 것) 차례로 뺀 것 — 장 수와 경지는 같다. 줄이 없는 영웅·전장은 그대로.
## HH_AP_RUSH_CARDS=speedonly (12-23 짝 실험): 고정 패 그대로에 빠른 평타만 3장 (rush_speedonly.json — 뺀 패 없음, 장 수가 는다).
const CARDS_PATH := "res://tools/sim/rush_%s.json"


static func _force_cards() -> void:
	var want := OS.get_environment("HH_AP_RUSH_CARDS")
	if want == "":
		return
	var f := FileAccess.open(CARDS_PATH % want, FileAccess.READ)
	var all: Variant = JSON.parse_string(f.get_as_text()) if f else null
	if not (all is Dictionary):
		push_error("[bot] HH_AP_RUSH_CARDS %s: 파일 못 읽음" % want)
		return
	if _table_hold == null:
		_table_hold = BossRush.table()
	for k: String in (all as Dictionary):
		if _table_hold.rows.has(k):
			_table_hold.rows[k] = {"level": int(all[k]["level"]), "stacks": all[k]["stacks"], "seeds": 0}


## HH_AP_RING_DMG=<수> (12-23 메인 '초대형의 고리 탓인가'): 광폭 고리의 영웅 피해만 바꾼다 (FrenzyRing.data_override — 게임 코드·자료 그대로, 0이면 안 다침).
static func _ring_dmg() -> void:
	var v := OS.get_environment("HH_AP_RING_DMG")
	if v == "" or FrenzyRing.data_override != null:
		return
	var d := FrenzyRing.ring_data().duplicate() as FrenzyRingData
	d.hero_damage = int(v)
	FrenzyRing.data_override = d


static func _build_of(m: Node) -> String:
	var pr: RunProgress = m.progress
	var row := OS.get_environment("HH_AP_RUSH_ROW")
	if OS.get_environment("HH_AP_RUSH_CARDS") != "":
		row = (row if row != "" else "own") + "+" + OS.get_environment("HH_AP_RUSH_CARDS")
	return "L%d row=%s %s" % [pr.level, row if row != "" else "own", JSON.stringify(_sorted(pr.stacks))]


## 적장 사냥 재기: 난이도를 차례가 정한다 (마지막 싸움의 것과 견준다).
static var course := false


## 고른 난이도의 단계 (0 보통 · 1 어려움 · 2 지옥). 없는 이름이면 -1 (목록은 조용히 보통을 주므로, 그 판도 WRONGDIFF가 되게).
static func diff_want() -> int:
	if course:
		return int(FoeHunt.rung(FoeHunt.stage_index)["level"]) if FoeHunt.on() else last_ran
	var e := DifficultyList.get_default().entry(GameSettings.difficulty_id)
	return e.level if e and e.id == GameSettings.difficulty_id else -1


## 순수: 대장이 실제로 받은 난이도가 고른 것과 다르면 그 판은 실패 (WRONGDIFF). 대장을 못 만난 판(got < 0)은 그대로.
static func verdict(result: String, got: int, want: int) -> String:
	return "WRONGDIFF" if got >= 0 and got != want else result


## 판 끝 결과 (game_autopilot): 난이도를 확인하고, 결과 줄 옆에 실제 난이도를 한 줄로. ran = 생성기가 적에게 준 난이도 (대장을 못 만난 판도 본다).
static func checked(result: String, game_seed: int, ran: int) -> String:
	var out := verdict(verdict(result, _diff_got, diff_want()), ran, diff_want())
	last_ran = ran
	wrong_diff += 1 if out == "WRONGDIFF" else 0
	print("[vs-game] diff seed %d: ran=%d boss_mode=%d want=%d %s" % [game_seed, ran, _diff_got, diff_want(), "ok" if out == result else "WRONGDIFF (was %s)" % result])
	return out

