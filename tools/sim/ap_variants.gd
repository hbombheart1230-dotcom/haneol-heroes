class_name ApVariants
extends RefCounted
## 자동 조작 같은 러너 짝 비교 (메인 12-05 측정 틀): 한 빌드 안에서 캐시된 영웅·전장 자원을 판마다 고쳐 같은 씨앗을 번갈아 돈다.
## 판 시작에 영웅은 deep 복사, 전장은 그대로 쓰므로 판 앞에 고치면 그 판에만 걸린다 (다음 판 앞에 원래대로 되돌림).
## 측정 전용 (게임 값 파일은 안 바꿈). HH_AP_VARIANTS = a-b-c (빈 칸 = 하나도 안 바꿈).
##   영웅: on (그대로) · off (손맛 v3 전) · rhythm · heavy · midstop (광개토 몫 빼기)
##   전장: base (그대로) · form2 (4물결 떼 대형 3→2) · cap12 (4물결 동시 수 14→12) — 묵포도 4물결 덜어 내기 안

static var _hero_base := {}
static var _wave_base := {}


static func list() -> PackedStringArray:
	var v := str(OS.get_environment("HH_AP_VARIANTS")).split("-", false)
	return v if not v.is_empty() else PackedStringArray([""])


static func apply(hero_path: String, st: StageTheme, v: String) -> void:
	if v == "":
		return
	if v.begins_with("mg"):  # 명량 보통 구루시마 공격 사이 틈 짝 (mgb 그대로 · mg80 쿨 ×0.8 · mg65 ×0.65)
		_gap(v)
		return
	if v.begins_with("s"):  # 지옥 우두머리 리듬 부르기 짝 (sb 그대로 · s66 부르기 간격 ×0.66 · s50 ×0.5) — 지옥 측정에서만 씀
		_summon(v)
		return
	if v.begins_with("t"):  # 지옥 합 짝 (toff 합 끔 · tb 합 그대로 · tboss 우두머리와 그 판 모든 적도 합)
		_team(st, v)
		return
	if v.begins_with("h"):  # 지옥 우두머리 수 짝 (hb 그대로 · hpin 호위 합 넓게 · hlow 약점 노리기 일찍 · hall 둘 다)
		_hell(v)
		return
	_hero(load(hero_path) as HeroData, hero_path, v)
	_stage(st, v)


static func _stage(st: StageTheme, v: String) -> void:
	var ws: WaveSetData = st.waves if st else null
	if ws == null or ws.waves.size() < 4:
		return
	var w: WaveData = ws.waves[3]  # 4물결
	var key := st.resource_path
	if not _wave_base.has(key):
		_wave_base[key] = {"forms": w.formations.duplicate(), "after": w.formation_after.duplicate(), "alive": w.max_alive}
	var b: Dictionary = _wave_base[key]
	w.formations = b["forms"].duplicate()
	w.formation_after = b["after"].duplicate()
	w.max_alive = b["alive"]
	if v == "form2" and w.formations.size() > 2:
		w.formations.resize(2)
		w.formation_after = w.formation_after.slice(0, 2)
	elif v == "cap12" and w.max_alive > 12:
		w.max_alive = 12
	print("[vs-variant] stage %s %s w4 forms %d after %s alive %d" % [st.id, v, w.formations.size(), str(w.formation_after), w.max_alive])


static func _hero(h: HeroData, hero_path: String, v: String) -> void:
	# 이름으로 읽고 쓴다 (hard_hit·heavy_pool_time은 손맛 v3 가지에만 있음 — 없는 빌드에서도 컴파일되게).
	var a: Resource = h.attack
	var ch: Resource = h.kit.charge if h.kit else null
	if not _hero_base.has(hero_path):
		_hero_base[hero_path] = {"interval": a.get("melee_interval"), "hard": h.get("hard_hit"), "launch": a.get("heavy_launch_px"),
			"pool": a.get("heavy_pool_time"), "gaps": a.get("step_gap_mults"), "delay": ch.get("delay") if ch else null}
	var b: Dictionary = _hero_base[hero_path]
	for k in [["melee_interval", "interval"], ["heavy_launch_px", "launch"], ["heavy_pool_time", "pool"], ["step_gap_mults", "gaps"]]:
		if b[k[1]] != null:
			a.set(k[0], b[k[1]].duplicate() if b[k[1]] is PackedFloat32Array else b[k[1]])
	if "hard_hit" in h:
		h.set("hard_hit", b["hard"])
	if ch and b["delay"] != null:
		ch.set("delay", b["delay"])
	if v not in ["off", "rhythm", "heavy", "midstop"]:
		return
	if h.id == &"shin_saimdang":
		if v == "off":  # v3 전 (af133082): 3타 날림 110, 먹 웅덩이 없음, 1타 앞 0.909, 화폭 박자 = 스크립트 기본값
			a.set("heavy_launch_px", 110.0)
			a.set("heavy_pool_time", 0.0)
			var g: PackedFloat32Array = (a.get("step_gap_mults") as PackedFloat32Array).duplicate()
			g[0] = 0.909
			a.set("step_gap_mults", g)
			if ch:
				ch.set("delay", ch.get_script().get_property_default_value("delay"))
		return
	var hh: Resource = b["hard"]
	if v == "off" or v == "rhythm":
		a.set("melee_interval", 0.76)  # v3 전 값 (ee925234: 0.76→0.70)
	if v == "off":
		h.set("hard_hit", null)
	elif hh and v == "heavy":
		var c: Resource = hh.duplicate()
		c.set("stop", 0.0)
		c.set("push_px", 0.0)
		h.set("hard_hit", c)
	elif hh and v == "midstop":
		var c2: Resource = hh.duplicate()
		c2.set("mid_freeze_scale", -1.0)
		h.set("hard_hit", c2)


const HELL_BOSSES := ["res://data/enemies/myeongnyang_kurushima.tres", "res://data/enemies/noryang_shimazu.tres",
	"res://data/enemies/yodong_murongxi.tres", "res://data/enemies/tsushima_pirate_chief.tres"]
static var _hell_base := {}


static func _hell(v: String) -> void:
	for path in HELL_BOSSES:
		var e := load(path) as EnemyData
		if not _hell_base.has(path):
			var tb := []
			for t in e.traits:
				tb.append([t.pin_back, t.pin_cos, t.pin_wait, t.low_hp_frac, t.low_rest_mult])
			_hell_base[path] = {"t": tb}
		var b: Dictionary = _hell_base[path]
		for i in e.traits.size():
			var t: EnemyTraitData = e.traits[i]
			var x: Array = b["t"][i]
			t.pin_back = x[0]; t.pin_cos = x[1]; t.pin_wait = x[2]; t.low_hp_frac = x[3]; t.low_rest_mult = x[4]
			if v in ["hpin", "hall"]:
				t.pin_back = 240.0; t.pin_cos = 0.0; t.pin_wait = 0.1
			if v in ["hlow", "hall"]:
				t.low_hp_frac = 0.5; t.low_rest_mult = 0.5
	print("[vs-variant] hell %s" % v)


static var _gap_base := {}


static func _gap(v: String) -> void:
	var e := load("res://data/enemies/myeongnyang_kurushima.tres") as EnemyData
	var all: Array[EnemyAttackData] = []
	var stack: Array = []
	stack.append_array(e.patterns)
	if e.attack:
		stack.append(e.attack)
	for ph in e.phases:
		if ph:
			stack.append_array(ph.patterns)
	while not stack.is_empty():
		var a := stack.pop_back() as EnemyAttackData
		if a == null or all.has(a):
			continue
		all.append(a)
		if a.follow_up:
			stack.append(a.follow_up)
	var m := 0.8 if v in ["mg80", "mgcs"] else (0.65 if v == "mg65" else 1.0)
	var f := e.boss_feel
	if not _gap_base.has(f):
		_gap_base[f] = [f.chase_speed, f.summon_every, f.summon_first, f.chase_dash.trigger_dist, f.chase_dash.cooldown]
	var fb: Array = _gap_base[f]
	f.chase_speed = fb[0]; f.summon_every = fb[1]; f.summon_first = fb[2]; f.chase_dash.trigger_dist = fb[3]; f.chase_dash.cooldown = fb[4]
	if v in ["mgc", "mgcs"]:  # 더 붙어서 쫓기
		f.chase_speed = 230.0; f.chase_dash.trigger_dist = 480.0; f.chase_dash.cooldown = 1.8
	if v in ["mgs", "mgcs"]:  # 부하 부르기 잦게
		f.summon_every = 12.0; f.summon_first = 5.0
	elif v == "ms15":
		f.summon_every = 15.0; f.summon_first = 6.0
	for a in all:
		if not _gap_base.has(a):
			_gap_base[a] = a.cooldown
		a.cooldown = float(_gap_base[a]) * m
	print("[vs-variant] gap %s attacks %d mult %.2f" % [v, all.size(), m])


static var _team_base := {}


static func _team(st: StageTheme, v: String) -> void:
	MidTeam.enabled = v != "toff"
	var all: Array[EnemyData] = []
	if st and st.waves:
		for w: WaveData in st.waves.waves:
			for e in w.enemies + w.elite_group:
				if e and not all.has(e):
					all.append(e)
			for f in w.formations:
				if f and f.member and not all.has(f.member):
					all.append(f.member)
	for path in HELL_BOSSES:
		var b := load(path) as EnemyData
		all.append(b)
		for ph in b.phases:
			if ph:
				for e in ph.summon:
					if e and not all.has(e):
						all.append(e)
		var x: BossPhaseData = b.boss_feel.extra_phase if b.boss_feel else null
		if x:
			for e in x.summon:
				if e and not all.has(e):
					all.append(e)
	var n := 0
	for e in all:
		if not _team_base.has(e):
			_team_base[e] = e.team_play
		e.team_play = true if v == "tboss" else bool(_team_base[e])
		n += int(e.team_play)
	print("[vs-variant] team %s enabled %s team_play %d/%d" % [v, MidTeam.enabled, n, all.size()])


static var _summon_base := {}


static func _summon(v: String) -> void:
	var m := 0.66 if v == "s66" else (0.5 if v == "s50" else 1.0)
	for path in HELL_BOSSES:
		var f := (load(path) as EnemyData).boss_feel
		if not _summon_base.has(f):
			_summon_base[f] = [f.summon_every, f.summon_first]
		var b: Array = _summon_base[f]
		f.summon_every = float(b[0]) * m
		f.summon_first = float(b[1]) * m if float(b[1]) > 0.0 else float(b[1])
	print("[vs-variant] summon %s mult %.2f" % [v, m])
