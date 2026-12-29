extends RefCounted
## 판 안에서 뜨는 화면들 (전투 판을 띄우지 않고 그 화면만): 패 고르기, 조작 연습, 조작 안내 화면, 물음, 결과, 대장 소개.
## id: cards_<영웅>_<쪽> · major_<영웅>_<쪽> · pair_<영웅> · tutorial_<영웅>:<단계> · intro:<적 자료> …

const State := preload("res://tools/ui/menu_state.gd")

const PREFIX := ["cards_", "major_", "pair_", "tutorial_", "coach", "lesson", "rushask_", "worn_", "result_", "intro:"]
const TUTORIAL := "res://data/tutorial/controls.tres"


## 촬영에 쓰는 대표들 (시험은 all_ids로 전부 본다).
static func ids() -> Array[String]:
	var out: Array[String] = []
	for h: String in State.HEROES:
		out.append("cards_%s_0" % h)
		out.append("major_%s_0" % h)
		out.append("pair_%s" % h)
	for i in (load(TUTORIAL) as TutorialData).steps.size():
		out.append("tutorial_yi_sun_sin:%d" % i)
	out.append_array(["tutorial_shin_saimdang:1", "tutorial_sejong:2", "coach", "lesson_1", "lesson_3", "rushask_sejong", "worn_yi_sun_sin",
		"result_win", "result_carve", "result_carved", "result_look", "result_retreat", "result_lose", "result_endless_new", "result_endless",
		"result_hunt_locked", "result_hunt", "result_rush", "result_title", "result_title_rows", "result_lose_goal"])
	var foes := intro_foes()
	for i in [0, foes.size() / 2, foes.size() - 1]:
		out.append("intro:" + foes[i])
	return out


## 시험용: 모든 패 쪽·영웅마다 모든 안내 단계·모든 등장 소개까지.
static func all_ids() -> Array[String]:
	var out := ids()
	for h: String in State.HEROES:
		var d := State.hero(h)
		for i in ceili(d.upgrade_pool.upgrades.size() / 3.0):
			out.append("cards_%s_%d" % [h, i])
		for i in ceili(d.major_pool.upgrades.size() / 3.0):
			out.append("major_%s_%d" % [h, i])
		for i in (load(TUTORIAL) as TutorialData).steps.size():
			out.append("tutorial_%s:%d" % [h, i])
		out.append("rushask_%s" % h)
		out.append("worn_%s" % h)
	for f in intro_foes():
		out.append("intro:" + f)
	var once: Array[String] = []
	for id in out:
		if not once.has(id):
			once.append(id)
	return once


## 등장 소개가 있는 적 자료 이름들 (data/enemies/*.tres).
static func intro_foes() -> PackedStringArray:
	var out := PackedStringArray()
	for f in DirAccess.get_files_at("res://data/enemies/intro"):
		var n := f.get_basename()
		if f.ends_with(".tres") and ResourceLoader.exists("res://data/enemies/%s.tres" % n):
			var e := load("res://data/enemies/%s.tres" % n) as EnemyData
			if e and e.intro:
				out.append(n)
	return out


static func has(id: String) -> bool:
	return PREFIX.any(func(p: String) -> bool: return id.begins_with(p))


static func add_full(sv: Node, c: Control) -> void:
	c.size = Vector2((sv as SubViewport).size)
	sv.add_child(c)
	c.size = Vector2((sv as SubViewport).size)


static func make(id: String, sv: Node) -> Control:
	var part := id.split("_", true, 1)
	match part[0]:
		"cards", "major", "pair":
			return _cards(part[0], part[1], sv)
		"tutorial":
			return _tutorial(part[1].get_slice(":", 0), int(part[1].get_slice(":", 1)), sv)
		"lesson":
			return _ask(LessonAsk.new(), sv, func(a: LessonAsk) -> void: a.open(int(part[1])))
		"rushask":
			var h := State.hero(part[1])
			var row: Dictionary = BossRush.table().row(h.id, h.campaign.ids()[0]) if BossRush.table() else {}
			return _ask(RushPathAsk.new(), sv, func(a: RushPathAsk) -> void: a.ask(h, row))
		"worn":
			return _worn(part[1], sv)
		"result":
			return _result(part[1], sv)
	if id == "coach":
		var c := CoachScreen.new()
		add_full(sv, c)
		c.button_enabled = false
		_unpaused(sv, func() -> void: c.open())
		return c
	return _intro(id.trim_prefix("intro:"), sv)


## 열면서 나무를 멈추는 화면: 멈춤을 되돌려 놓는다 (촬영·시험 나무가 멎지 않게).
static func _unpaused(sv: Node, f: Callable) -> void:
	var was := sv.get_tree().paused
	f.call()
	sv.get_tree().paused = was


static func _build(h: HeroData) -> RunBuild:
	var b := RunBuild.new()
	b.hero = h.duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL)
	return b


static func _cards(kind: String, rest: String, sv: Node) -> Control:
	var who := rest
	var page := 0
	if kind != "pair":
		var cut := rest.rfind("_")
		who = rest.substr(0, cut)
		page = int(rest.substr(cut + 1))
	var b := _build(State.hero(who))
	var ups: Array = (b.hero.major_pool if kind == "major" else b.hero.upgrade_pool).upgrades.filter(func(u: UpgradeDef) -> bool: return u.weight > 0.0 or FormPairArt.special(u))  # 실제로 뜨는 패만 (무게 0인 옛 패 빼고, 변형·짝패는 무게 없이 뜬다)
	var pick: Array[UpgradeDef] = []
	var stacks := {}
	if kind == "pair":  # 짝의 앞 반쪽을 이미 가졌고 뒷 반쪽이 나온 판
		for syn in b.hero.upgrade_pool.synergies:
			if syn and syn.open() and syn.needs.size() > 1:
				for k in syn.needs.size() - 1:
					stacks[syn.needs[k]] = 1
				for u: UpgradeDef in ups:
					if u.id == syn.needs[-1] and pick.size() < 2:
						pick.append(u)
			if pick.size() >= 2:
				break
	if kind == "major" and not b.hero.upgrade_pool.branches.is_empty():  # 갈래가 잠긴 판 (갈래 칸이 가장 길다)
		var pool := b.hero.upgrade_pool
		for u in pool.upgrades:
			if u.branch == pool.branches[-1].id and BranchLock.locked(pool, stacks) == &"":
				stacks[u.id] = 1
	var i := page * 3
	while pick.size() < 3:
		if not pick.has(ups[i % ups.size()]):
			pick.append(ups[i % ups.size()])
		i += 1
	var c := UpgradeCards.new()
	add_full(sv, c)
	c.build = b
	c.headline = DefeatLesson.HEADLINE if kind == "pair" else ""
	c.open(pick, kind == "major", stacks)
	c._age = 1.0
	return c


static func _tutorial(who: String, step: int, sv: Node) -> Control:
	var h := State.hero(who)
	var o := TutorialOverlay.new()
	add_full(sv, o)
	o.hero_id = h.id
	o.waves = true
	o.skill_names = {&"skill_tap": h.kit.tap.display_name, &"skill_dash": h.kit.dash.display_name, &"skill_charge": h.kit.charge.display_name,
		&"skill_counter": h.kit.counter.display_name}
	var p := TutorialProgress.new(load(TUTORIAL))
	p.index = step
	o.open(p)
	o._t = 0.55
	return o


static func _ask(a: LessonAsk, sv: Node, f: Callable) -> Control:
	add_full(sv, a)
	_unpaused(sv, func() -> void: f.call(a))
	a._age = 1.0
	return a


static func _worn(who: String, sv: Node) -> Control:
	var h := State.hero(who)
	var stacks := {}
	for u in h.upgrade_pool.upgrades.slice(0, 11) + h.major_pool.upgrades.slice(0, 3):
		stacks[u.id] = 2
	var brs := h.upgrade_pool.branches  # 12-25 패 v4: 갈래가 비었을 수 있다
	RushWorn.remember(h, brs[0].title if not brs.is_empty() else "", stacks)
	var w := RushWorn.new()
	add_full(sv, w)
	_unpaused(sv, func() -> void: w.open())
	w._age = 1.0
	return w


static func _result(which: String, sv: Node) -> Control:
	var h := State.hero("yi_sun_sin")
	var sid: StringName = h.campaign.ids()[0]
	var hud := Hud.new()
	add_full(sv, hud)
	var st := GameState.new()
	st.result = GameState.Result.VICTORY
	st.boss_killed = true
	st.elapsed = 754.0
	st.kills = 1187
	hud.stage = load("res://data/stages/%s.tres" % sid)
	hud.progress = RunProgress.new(load("res://data/runs/default_run.tres"))
	var side := which.begins_with("endless") or which.begins_with("hunt")
	hud.next_opened = which == "win"
	match which:
		"carve", "carved":
			State.fill_board(h, sid, 0)
			var r := RunRecords.submit(h.id, sid, 0, 700.0, 0, 0)
			r["stage"] = sid
			r["level"] = 0
			r["nofall"] = true
			hud.run_record = r
			var c := InitialsCarve.make(hud, r)
			hud.add_child(c)
			c.size = hud.size
			if which == "carved":
				c.carved = true
				c._carve_t = InitialsCarve.STAMP_TIME
		"look":
			hud.unlock_line = HeroUnlock.call_line(State.hero("gwanggaeto"))
			hud.look_line = Loc.t("%s의 기술 모습 %d단계 — %s") % [Loc.t(h.display_name), 3, Loc.t(LookTier.NAMES[3])]
		"retreat":
			st.boss_retreated = true
			hud.stage = load("res://data/stages/noryang_1598.tres")
		"title", "title_rows":
			hud.run_record = {"title": "지옥을 건넌 자", "goal": "한 영웅 열두 전장", "level": 2, "t": 700.0, "f": 0, "x": 0, "nofall": true, "nohit": true, "new_best": true}
			if which == "title_rows":
				hud.unlock_line = HeroUnlock.call_line(State.hero("shin_saimdang"))
				hud.look_line = Loc.t("%s의 기술 모습 %d단계 — %s") % [Loc.t(h.display_name), 3, Loc.t(LookTier.NAMES[3])]
		"lose", "lose_goal":
			st.result = GameState.Result.DEFEAT
			hud.lesson_line = DefeatHint.lesson_line(3)
			if which == "lose_goal":
				hud.run_record = {"goal": "한 영웅 열두 전장"}
		"endless_new", "endless":
			var v := {"t": 1754.0, "k": 11140, "r": 12}
			hud.side_result = {"mode": SideMode.ENDLESS, "values": v, "new": which == "endless_new", "best": {"t": 2402.0, "k": 21140, "r": 16}, "before": {}}
		"hunt", "hunt_locked":
			var v := {"n": 19, "t": 1512.0, "difficulty": 0, "locked": which == "hunt_locked"}
			hud.side_result = {"mode": SideMode.HUNT, "values": v, "new": false, "best": {"n": 22, "t": 1612.0}, "before": {}}
	if side:
		st.result = GameState.Result.DEFEAT
	hud.state = st
	return hud


static func _intro(foe: String, sv: Node) -> Control:
	var c := BossIntroCard.new()
	c.apply_effects = false
	add_full(sv, c)
	c.entries = [load("res://data/enemies/%s.tres" % foe)]
	c._len = c.feel.total()
	c._elapsed = c._len - c.feel.fold_time - 0.05  # 대사가 다 써진 때
	c._start_ms = 1
	c.set_process(false)
	return c
