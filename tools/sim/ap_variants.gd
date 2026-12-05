class_name ApVariants
extends RefCounted
## 자동 조작 같은 러너 짝 비교 (메인 12-05 측정 틀): 한 빌드 안에서 캐시된 영웅·전장 자원을 판마다 고쳐 같은 씨앗을 번갈아 돈다.
## 판 시작에 영웅은 deep 복사, 전장은 그대로 쓰므로 판 앞에 고치면 그 판에만 걸린다 (다음 판 앞에 원래대로 되돌림).
## 측정 전용 (게임 값 파일은 안 바꿈). HH_AP_VARIANTS = a-b-c (빈 칸 = 하나도 안 바꿈).
##   영웅: on (그대로) · off (손맛 v3 전) · rhythm · heavy · midstop (광개토 몫 빼기)
##   광폭: fz_now · fz_f2 (보통 광폭 이어치기·쿨타임)
##   전장: base (그대로) · form2 (4물결 떼 대형 3→2) · cap12 (4물결 동시 수 14→12) — 묵포도 4물결 덜어 내기 안

static var _hero_base := {}
static var _wave_base := {}


static func list() -> PackedStringArray:
	var v := str(OS.get_environment("HH_AP_VARIANTS")).split("-", false)
	return v if not v.is_empty() else PackedStringArray([""])


static func apply(hero_path: String, st: StageTheme, v: String) -> void:
	if v == "":
		return
	_hero(load(hero_path) as HeroData, hero_path, v)
	_stage(st, v)
	_frenzy(v)


## 광폭 보통 (메인 12-05 f2 확인): fz_now = 이어치기 모든 난이도·보통 쿨 0.85 (지금 게임), fz_f2 = 이어치기 어려움부터·보통 쿨 0.7.
## 그 밖 칸은 이 빌드의 boss_frenzy.tres 값 그대로.
static func _frenzy(v: String) -> void:
	if not v.begins_with("fz_"):
		return
	var f: Resource = load("res://data/combat/boss_frenzy.tres")
	f.set("summon_every", 6.0)  # 이 빌드 값 (보통 광폭 부르기 간격)
	f.set("gap_min", 1.2)  # 이 빌드 값 (광폭 쿨 바닥 — 측정은 보통만이라 공용 칸을 바꿔도 됨)
	if v == "fz_now":
		f.set("chain_min_mode", 0)
		f.set("cooldown_mult_normal", -1.0)
	elif v.begins_with("fz_g"):  # fz_g90 = f2 + 바닥 0.9 · fz_g90c55 = 이어치기 어려움부터 + 보통 쿨 0.55 + 바닥 0.9
		var parts := v.substr(4).split("c")
		f.set("chain_min_mode", 1)
		f.set("cooldown_mult_normal", float(parts[1]) / 100.0 if parts.size() > 1 else 0.7)
		f.set("gap_min", float(parts[0]) / 100.0)
	elif v.begins_with("fz_s"):  # fz_s50 = f2 + 보통 광폭 부르기 5.0초
		f.set("chain_min_mode", 1)
		f.set("cooldown_mult_normal", 0.7)
		f.set("summon_every", float(v.substr(4)) / 10.0)
	elif v == "fz_f2":
		f.set("chain_min_mode", 1)
		f.set("cooldown_mult_normal", 0.7)
	elif v.begins_with("fz_c"):  # fz_c60 = 이어치기 어려움부터 + 보통 쿨 0.60
		f.set("chain_min_mode", 1)
		f.set("cooldown_mult_normal", float(v.substr(4)) / 100.0)
	print("[vs-variant] frenzy %s chain_min_mode %s cooldown_mult_normal %s summon_every %s gap_min %s" % [v, str(f.get("chain_min_mode")), str(f.get("cooldown_mult_normal")), str(f.get("summon_every")), str(f.get("gap_min"))])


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
