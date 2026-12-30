extends RefCounted
## 전장 자료를 훑어 찍을 목록을 만든다 (enemy_film.gd): 나오는 적 전부 × 가진 공격 전부, 그리고 대형·협공.

var film
var theme: StageTheme
var foes := {}  # id → [EnemyData, 난이도, 객귀]
var forms := {}  # 자료 길 → [FormationData, 난이도]
var _seen := {}
var _boss := false  # 대장이 부르는 것 (대장전 대형)


func _init(p_film, p_theme: StageTheme) -> void:
	film = p_film
	theme = p_theme


func build() -> void:
	if theme.waves and theme.waves.guests:
		for r: StageGuestRow in theme.waves.guests.rows:
			for m in 3:
				if r.chance_for(m) > 0.0:
					foes[r.shown_enemy().id] = [r.shown_enemy(), m, true]
					break
	_walk(theme.waves, 0)
	_walk(theme, 0)
	for f: Array in foes.values():  # 객귀가 부르는 졸병
		if f[2]:
			_walk(f[0], f[1])
	var by := {"중장": [], "정예": [], "무사": [], "졸병": []}
	for id in foes:
		by[tier(foes[id][0])].append(id)
	for t: String in by:
		for id in by[t]:
			_moves(t, foes[id])
	for q: Dictionary in film.plan:  # 같은 이름의 느린 짝이 없으면 (빠르게)를 뗀다
		var slow := String(q.move).replace(" (빠르게)", "")
		if slow != q.move and not film.plan.any(func(o: Dictionary) -> bool: return o.id == q.id and o.move == slow):
			q.move = slow
	_scenes(by)


static func tier(d: EnemyData) -> String:
	return "중장" if d.boss_feel else "정예" if d.is_elite else "무사" if d.big_body else "졸병"


func _walk(o: Variant, mode: int) -> void:
	if o is Array:
		for x in o:
			_walk(x, mode)
		return
	if not (o is Resource):
		return
	var r := o as Resource
	if r.get_script() == null or _seen.has(r):
		return
	_seen[r] = true
	if r is EnemyData and not (r as EnemyData).is_boss and not foes.has((r as EnemyData).id):
		foes[(r as EnemyData).id] = [r, mode, false]
	if r is FormationData:
		var key := r.resource_path
		if not forms.has(key):
			forms[key] = [r, mode, _boss]
	if r is StageGuestData:
		return
	var was := _boss
	_boss = _boss or r is EnemyData and (r as EnemyData).is_boss
	for q in r.get_property_list():
		if q.usage & PROPERTY_USAGE_STORAGE and (q.type == TYPE_OBJECT or q.type == TYPE_ARRAY):
			_walk(r.get(q.name), 1 if String(q.name).begins_with("smarts_") else mode)
	_boss = was


static func label(a: EnemyAttackData) -> String:
	if a.draw_name != "":
		return a.draw_name
	if a.has_meta(CommanderKit.READ):
		return "피한 자리 다시 치기"
	if a.move_name != "":
		return a.move_name + (" (빠르게)" if a.has_meta(CommanderKit.SMALL) else "")
	return film_kind(a) + (" (빠르게)" if a.has_meta(CommanderKit.SMALL) else "")


static func film_kind(a: EnemyAttackData) -> String:
	return ["내려치기", "쏘기", "밀쳐 내는 울림", "부채꼴 베기", "돌진", "끌어당기기", "찌르기"][a.kind]


static func key(a: EnemyAttackData) -> String:
	return "%s|%d|%d|%d|%.2f" % [label(a), a.kind, int(a.radius), int(a.length), a.windup]


static func moves_of(e: Enemy) -> Array:
	return e.attack.patterns if not e.attack.patterns.is_empty() else [e.attack.data] if e.attack.data else []


static func find(e: Enemy, k: String) -> EnemyAttackData:
	if e.attack == null:
		return null
	for a: EnemyAttackData in moves_of(e):
		if key(a) == k:
			return a
	var near: EnemyAttackData = null  # 난이도에 따라 예고 길이가 달라진 같은 기술
	var want := k.split("|")
	for a: EnemyAttackData in moves_of(e):
		if label(a) == want[0] and a.kind == int(want[1]) and (near == null or absi(int(a.radius) - int(want[2])) + absi(int(a.length) - int(want[3])) < absi(int(near.radius) - int(want[2])) + absi(int(near.length) - int(want[3]))):
			near = a
	if near:
		return near
	for t in e.data.traits:  # 잔매 같은 성질이 가진 공격
		if t and t.jab and key(t.jab) == k:
			return t.jab
	return null


func _with(d: EnemyData, list: Array) -> EnemyData:
	var c := d.duplicate() as EnemyData
	var l: Array[EnemyAttackData] = []
	l.assign(list)
	c.patterns = l
	c.phases = [] as Array[BossPhaseData]
	return c


func _add(t: String, f: Array, d: EnemyData, a: EnemyAttackData, mode: int, extra := "") -> void:
	var one := "twice" if t == "졸병" else "attack"
	film.plan.append({"tier": ("객귀 " if f[2] else "") + t, "id": d.id, "name": d.display_name, "move": label(a) + extra, "mode": mode, "how": one, "data": d, "key": key(a)})


## 적 하나의 공격: 처음 목록 → 단계가 바꾸는 목록 → 뽑기 기술 → 성질의 공격. 몸을 세워 게임이 다시 짠 목록(CommanderKit)에서 읽는다.
func _moves(t: String, f: Array) -> void:
	var d: EnemyData = f[0]
	var had := {}
	var base: Array = d.patterns if not d.patterns.is_empty() else [d.attack] if d.attack else []
	if base.is_empty():
		print("[none] %s %s 공격 없음" % [d.id, d.display_name])
		return
	var lists: Array = [[d, f[1], ""]]
	for ph in d.phases:
		if ph and not ph.patterns.is_empty():
			lists.append([_with(d, ph.patterns), f[1], " · 체력 %d%% 아래" % int(ph.hp_frac * 100.0)])
	for one: Array in lists:
		_read(t, f, one, had)
	var pool: BossDrawPool = d.boss_feel.draw_pool if d.boss_feel else null
	if pool:
		for m in 3:
			film.set_mode(m)
			if BossDraw.draws_on(pool, film.sp.difficulty_level, m) <= 0:
				continue
			for s: EnemyAttackData in pool.skills:
				_read(t, f, [_with(d, base + [s]), maxi(m, f[1]), "", s.draw_name], had)
			break
	for tr in d.traits:
		if tr and tr.jab:
			_add(t, f, d, tr.jab, maxi(1 if tr.min_mode == 0 else tr.min_mode, f[1]), " (%s)" % tr.label)


func _read(t: String, f: Array, one: Array, had: Dictionary) -> void:
	film.set_mode(one[1])
	var e: Enemy = film.sp.spawn_at(one[0], film.home + Vector2(0, -300))
	for a: EnemyAttackData in moves_of(e):
		var name := label(a)
		if had.has(key(a)) or (one.size() > 3 and a.draw_name != one[3]):
			continue
		had[key(a)] = true
		had[name] = int(had.get(name, 0)) + 1
		_add(t, f, one[0], a, one[1], one[2] if one[2] != "" or had[name] < 2 else " %d" % had[name])
	if one.size() > 3 and not had.has(one[3]):
		print("[fail] draw %s of %s lost" % [one[3], one[0].id])
	e.free()


func _scenes(by: Dictionary) -> void:
	var done := {}
	for w: WaveData in theme.waves.waves:
		var key := str(w.elite_group.map(func(d: EnemyData) -> String: return String(d.id)))
		if w.elite_group.size() > 1 and not done.has(key):
			done[key] = true
			_scene("group", "중장 무리", "함께 싸우기와 협공" + (" (협공은 어려움부터)" if FoePairs.table().calm(theme.id, 0) else ""), 2, w.elite_group, 24.0, 0)
	for k in forms:
		var d: FormationData = forms[k][0]
		film.plan.append({"tier": "대형", "id": k.get_file().get_basename(), "name": "%s %d명 대형%s" % [d.member.display_name, d.count, " (대장전)" if forms[k][2] else ""], "move": ["줄", "반달", "고리", "흩어진 꼴", "십자"][d.shape], "mode": forms[k][1], "how": "form", "many": [], "form": d, "secs": 13.0})
	var small: Array = by["졸병"].map(func(id: Variant) -> EnemyData: return foes[id][0])
	for id in foes:
		var d: EnemyData = foes[id][0]
		var trick := "북에 맞춰 일제히" if d.drum_volley else "함성 돌격" if d.group_charge else "분신" if d.clones else "내닫기 따라 하기" if d.dash_copy else "영웅 그림자 사본" if d.mirror_copy else ""
		if trick != "":
			var many: Array = [d]
			for i in 7:
				many.append(small[i % mini(small.size(), 2)])
			_scene("trick", d.display_name, trick, foes[id][1], many, 9.0, 0)
	var last: WaveData = theme.waves.waves[-1]
	var mob: Array = []
	var kinds := {}
	for d: EnemyData in last.enemies:
		kinds[d.id] = int(kinds.get(d.id, 0)) + 1
		if kinds[d.id] <= 6:
			mob.append(d)
	_scene("mob", "마지막 물결 졸병", "떼로 몰려들기 (지옥 버릇)", 2, mob.slice(0, 16), 10.0, 2)


func _scene(how: String, name: String, move: String, run_mode: int, many: Array, secs: float, from: int) -> void:
	film.plan.append({"tier": "협공", "id": how, "name": name, "move": move, "mode": from, "run": run_mode, "how": how, "many": many, "secs": secs})


## 중장 버릇 여덟 (어려움부터 무작위, 모든 전장이 같이 씀). 한산 중장 셋으로: 근접 와타나베 · 조총 마나베 · 북잡이 와키자카.
func traits() -> void:
	var pool := MidBossTraitPool.get_default()
	var en := func(id: String) -> EnemyData: return load("res://data/enemies/%s.tres" % id) as EnemyData
	var g: EnemyData = en.call("waegun_gunner")
	var s: EnemyData = en.call("waegun_soldier")
	var who := {"melee": en.call("waegun_elite"), "ranged": en.call("waegun_gunner_captain"), "summoner": en.call("waegun_drummer")}
	var chief := {}
	for f in DirAccess.get_files_at("res://data/enemies"):  # 어느 중장이 고리(발 걸기·한 발 더)를 정말 내나
		var d := load("res://data/enemies/" + f.trim_suffix(".remap")) as EnemyData if f.trim_suffix(".remap").ends_with(".tres") else null
		if d == null or d.is_boss or d.boss_feel == null or MidBossTraits.role_of(d, pool) != &"melee":
			continue
		film.set_mode(1)
		for t in pool.melee:
			if t.follow_up == null:
				continue
			var one: Array[MidBossTraitData] = [t]
			var e: Enemy = film.sp.spawn_at(MidBossTraits.apply(d, one), film.home + Vector2(0, -300))
			var with := moves_of(e).filter(func(x: EnemyAttackData) -> bool: return film._shows(x, t))
			print("[carry] %s %s %s: %d of %d" % [t.label, d.id, d.display_name, with.size(), moves_of(e).size()])
			if not with.is_empty() and not (not chief.has(t.label) or d.id == &"waegun_elite"):
				chief[t.label] = d
			e.free()
	for side: String in who:
		for t: MidBossTraitData in pool.get(side):
			var boss: EnemyData = chief.get(t.label, who[side])
			var many: Array = [boss]
			if t.volley:
				many.append_array([g, g, g, g])
			if t.drum_volley:
				many.append_array([g, s, g, s, g, s])
			var q := {"tier": "중장 버릇", "id": side, "name": t.label, "move": boss.display_name, "mode": 1, "how": "trait", "many": many, "has": t, "both": t.follow_up != null or t.hit_slow < 1.0,
				"secs": 14.0 if t.follow_up else 24.0 if t.summon_every_mult != 1.0 else 8.0 if t.hit_slow < 1.0 else 12.0, "walk": t.hit_slow < 1.0, "hit": t.poise_mult != 1.0}
			if t.poise_mult != 1.0:
				var bare := q.duplicate()
				bare.merge({"has": null, "name": "버티기 없을 때 (견줌)"}, true)
				film.plan.append(bare)
			film.plan.append(q)
