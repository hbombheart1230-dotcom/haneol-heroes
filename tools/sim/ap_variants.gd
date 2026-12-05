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
	_hero(load(hero_path) as HeroData, hero_path, v)
	_stage(st, v)
	if v.begins_with("hl_"):
		_hell_probe(st, v)
	if v.begins_with("gb_"):
		_gb_probe(st, v)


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


## 지옥 방향 탐침 (메인 12-07 아침 선택지, 측정 전용): hl_base 그대로 · hl_dmg 정예·중간·우두머리 피해 ×1.3 · hl_w3 3물결 정예 +1·동시 +4 · hl_hp 우두머리 체력 ×1.3.
## 캐시된 적 자료(EnemyData·공격)를 판마다 고친다 (우두머리 체력 배율 BossHpScale은 원본에서 복사하므로 원본을 고치면 걸림). 다음 판 앞에 원래대로.
static var _hl_base := {}


static func _hell_probe(st: StageTheme, v: String) -> void:
	if _hl_base.is_empty():
		for f in DirAccess.get_files_at("res://data/enemies"):
			if not f.ends_with(".tres"):
				continue
			var d := load("res://data/enemies/" + f) as EnemyData
			if d == null or not (d.is_elite or d.is_boss):
				continue
			_hl_base[d] = {"hp": d.max_hp, "contact": d.contact_damage, "boss": d.is_boss}
			_collect_attacks(d, {})
		if st and st.waves and st.waves.waves.size() >= 3:
			var w3: WaveData = st.waves.waves[2]
			_hl_base["w3"] = {"wave": w3, "group": w3.elite_group.duplicate(), "alive": w3.max_alive, "set_alive": st.waves.max_alive}
	var dm := _hl_num(v, "d", 1.3 if v == "hl_dmg" else 1.0)
	var hm := _hl_num(v, "h", 1.3 if v == "hl_hp" else 1.0)
	for k in _hl_base:
		if k is EnemyData:
			var b: Dictionary = _hl_base[k]
			(k as EnemyData).max_hp = roundi(b["hp"] * (hm if b["boss"] else 1.0))
			(k as EnemyData).contact_damage = roundi(b["contact"] * dm)
		elif k is EnemyAttackData:
			(k as EnemyAttackData).damage = roundi(int(_hl_base[k]) * dm)
	print("[vs-variant] hell %s dmg x%.2f boss_hp x%.2f" % [v, dm, hm])
	if _hl_base.has("w3"):
		var b3: Dictionary = _hl_base["w3"]
		var w: WaveData = b3["wave"]
		w.elite_group = b3["group"].duplicate()
		w.max_alive = b3["alive"]
		if (v == "hl_w3" or v.ends_with("w3")) and not w.elite_group.is_empty():
			w.elite_group.append(w.elite_group[0])
			w.max_alive = (b3["alive"] if b3["alive"] > 0 else b3["set_alive"]) + 4
		print("[vs-variant] hell %s w3 elites %d alive %d" % [v, w.elite_group.size(), w.max_alive])


## 이름 안 배율 읽기: hl_d15h13 → d 1.5, h 1.3 (두 자리 = ×0.1). 없으면 기본값.
static func _hl_num(v: String, key: String, def: float) -> float:
	var m := RegEx.create_from_string(key + "([0-9][0-9])").search(v.substr(3))
	return int(m.get_string(1)) / 10.0 if m else def


## 자료 안의 공격(EnemyAttackData)을 모두 찾아 원래 피해를 적어 둔다 (패턴·단계·이어치기·하위 자원).
static func _collect_attacks(r: Resource, seen: Dictionary) -> void:
	if r == null or seen.has(r):
		return
	seen[r] = true
	if r is EnemyAttackData and not _hl_base.has(r):
		_hl_base[r] = (r as EnemyAttackData).damage
	for prop in r.get_property_list():
		if not (int(prop["usage"]) & PROPERTY_USAGE_STORAGE):
			continue
		var val = r.get(prop["name"])
		if val is Resource:
			_collect_attacks(val, seen)
		elif val is Array:
			for x in val:
				if x is Resource:
					_collect_attacks(x, seen)


## 경복궁 보통 되돌리기 짝 (메인 12-07, 보통 = 압박·박자만): gb_base 그대로 · …s12 우두머리 주기 부르기 15→12초 (첫 8→6)
## · …w3 3물결 중간 무리 +1 (첫 정예 하나 더). 예: gb_s12w3 = 둘 다. 판마다 원래 값으로 되돌린 뒤 건다.
static var _gb_base := {}
static func _gb_probe(st: StageTheme, v: String) -> void:
	if st == null or st.boss == null or st.boss.boss_feel == null or st.waves == null or st.waves.waves.size() < 3:
		return
	var f: Resource = st.boss.boss_feel
	var w3: WaveData = st.waves.waves[2]
	if _gb_base.is_empty():
		_gb_base = {"every": f.get("summon_every"), "first": f.get("summon_first"), "group": w3.elite_group.duplicate()}
	f.set("summon_every", _gb_base["every"])
	f.set("summon_first", _gb_base["first"])
	w3.elite_group = _gb_base["group"].duplicate()
	if v.contains("s12"):
		f.set("summon_every", 12.0)
		f.set("summon_first", 6.0)
	if v.contains("w3") and not w3.elite_group.is_empty():
		w3.elite_group.append(w3.elite_group[0])
	print("[vs-variant] gb %s summon %.1f/%.1f w3 group %d" % [v, f.get("summon_every"), f.get("summon_first"), w3.elite_group.size()])
