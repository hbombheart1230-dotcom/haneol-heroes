extends "res://tools/sim/game_autopilot.gd"
## 손맛·제어·피해 몫 탐침 — 하나로 합친 것 (수치표 세션 + 손맛 연구 FeelProbe 15d92a4e, 2026-12-07). 보고용, 게임 코드는 그대로.
## game_autopilot.gd만 있으면 돈다 (test/18 e598161e 그대로, HH_AP_FEEL 고침 필요 없음). 판 폴더 밖에 두고 -s로 주거나 tools/sim/에 복사.
##   HH_HUMAN=1 HH_AP_PORTRAIT=1 HH_AP_STAGE=chochungdo HH_AP_HERO=shin_saimdang HH_AP_SEEDS=11_23 HH_AP_MISS=0.2 \
##   godot --headless --fixed-fps 240 --path <판 폴더> -s <이 파일>
## 결과 줄 (판마다):
##  [share] <전장>/<영웅> miss <m> seed <s> result <r> <trash|elite|mid|boss> total <피해> | <기술id> <피해> <몫%> ; ...
##    SkillContext.hit을 거친 피해를 기술 id로 (SynergyState.active 끝에 세기만 하는 짝), 나머지(평타·기술 탄 등) = other.
##  [feel] game <전장>/<영웅> miss <m> seed <s>: key=val ... | by <제어 출처>
##    FeelProbe 칸 그대로: t tw still slow spd hits combo stops stop_s shakes sounds dashes kw freed c_<칸> cc_<종류>=횟수/초
##    더한 칸: result, dmg_hits(적에게 피해 들어간 횟수, 여러 적 = 여러 번), stop_pct(히트스톱 틱 몫), kills(잡몹 처치),
##    unseen=화면 밖 적에게 맞은 피해 몫 [추정: 가장 가까운 적], ad_<칸>=내닫기 중이거나 끝난 뒤 0.5초 안 그 칸 발동 수.
##  [counter-cast] <전장>/<영웅> miss <m> seed <s>: t w st r cov dmg hits tel_on tel_in — 3번 반격 발동마다 (CounterRec 머리글)
##  [counter-time] <전장>/<영웅> miss <m> seed <s>: result <r> id <기술> | <물결> <머문 초> <덮는 몫 ≥0.5 반격이 떠 있던 초>, ...
## 셈 시각은 FeelProbe처럼 판이 돌고(고르기·멈춤 아님) 영웅이 산 틱, 1틱 = 게임 1/60초.

const AFTER_DASH := 0.5

class Tag extends SynergyEffect:
	var probe: Object

	func adjust(ctx: SkillContext, en: Enemy, dmg: int) -> int:
		probe.pending_en = en.get_instance_id() if en else 0
		probe.pending_id = String(ctx.skill.id) if ctx and ctx.skill else "ctx?"
		return dmg


## 손맛 연구 FeelProbe (research/feel-ab-18 15d92a4e) 그대로 + 위 '더한 칸'.
class Feel extends RefCounted:
	const STILL_PX := 12.0
	var _t := 0.0
	var _t_wave := 0.0
	var _still := 0.0
	var _slow := 0.0
	var _dist := 0.0
	var _hit0 := -1
	var _hits := 0
	var _combo := 0
	var _stops := 0
	var _stop_s := 0.0
	var _stop_t := 0.0
	var _shakes := 0
	var _sounds := 0
	var _last_snd := {}
	var _trauma := 0.0
	var _casts := {}
	var _after := {}
	var _dashes := 0
	var _was_dash := false
	var _dash_end := -1000.0
	var _kills_wave := 0
	var _cc_left := 0.0
	var _cc_src := 0
	var _cc := {}
	var _cc_by := {}
	var _cc_kind := ""
	var _root_freed := 0
	var _was_root := false
	var x := {}  # 더한 칸: dmg_hits, kills, hurt, hurt_unseen

	func attach(c: SkillCaster) -> void:
		GameTime.tracing = true
		GameTime.trace.clear()
		c.skill_cast.connect(func(slot: SkillCaster.Slot, _h: int) -> void:
			var k: String = SkillCaster.Slot.keys()[slot]
			_casts[k] = int(_casts.get(k, 0)) + 1
			if _was_dash or _t - _dash_end <= AFTER_DASH:
				_after[k] = int(_after.get(k, 0)) + 1)
		c.combo_count.connect(func(_n: int) -> void: _combo += 1)

	func add(k: String, v: float) -> void:
		x[k] = float(x.get(k, 0.0)) + v

	func tick(m: Node, p: Player, dt: float, wave: String) -> void:
		if p == null or not is_instance_valid(p) or p.is_dead():
			return
		_t += dt
		if wave != "boss":
			_t_wave += dt
			_kills_wave = m.state.kills
		var d := p.is_dashing()
		if d and not _was_dash:
			_dashes += 1
		if _was_dash and not d:
			_dash_end = _t
		_was_dash = d
		if not d and p.velocity.length() < STILL_PX:
			_still += dt
		_dist += p.velocity.length() * dt
		if p._swing_left > 0.0 and p._swing_mult < 1.0:
			_slow += dt
		if GameTime.is_stopped():
			_stop_t += dt
		if _hit0 < 0:
			_hit0 = Feedback.hit_serial
		_hits = Feedback.hit_serial - _hit0
		for e: Array in GameTime.trace:
			if not bool(e[4]):
				_stops += 1
				_stop_s += float(e[1])
		GameTime.trace.clear()
		var f := Feedback.instance
		if f:
			if f.trauma > _trauma + 0.01:
				_shakes += 1
			_trauma = f.trauma
			for k in f._last_played:
				if _last_snd.get(k) != f._last_played[k]:
					_sounds += 1
					_last_snd[k] = f._last_played[k]
		_cc_tick(p, dt)

	func _cc_tick(p: Player, dt: float) -> void:
		var g := p.cc_guard
		var rooted := g.rooted()
		if _was_root and not rooted and p.is_dashing():
			_root_freed += 1
		_was_root = rooted
		var started := g._left > _cc_left + 0.001 or (g._left > 0.0 and g._source != _cc_src)
		_cc_left = g._left
		if started:
			_cc_src = g._source
			var src := instance_from_id(g._source) if g._source != 0 else null
			var en := src as Enemy
			var who := String(en.data.id) if en and en.data else "?"
			if rooted:
				_cc_kind = "root"
			elif g._pull_left > 0.0:
				var toward := en.global_position - p.global_position if en else Vector2.ZERO
				_cc_kind = "pull" if g._pull_vel.dot(toward) > 0.0 else "push"
			else:
				_cc_kind = "slow"
			_add(_cc_kind, 1, 0.0)
			_cc_by["%s %s" % [_cc_kind, who]] = int(_cc_by.get("%s %s" % [_cc_kind, who], 0)) + 1
		if rooted:
			_add("root", 0, dt)
		if g._pull_left > 0.0:
			_add("move", 0, dt)
		if _cc_kind == "slow" and p._swing_left > 0.0 and p._swing_mult < 1.0 and g._left > 0.0:
			_add("slow", 0, dt)

	func _add(k: String, n: int, s: float) -> void:
		var a: Array = _cc.get(k, [0, 0.0])
		_cc[k] = [int(a[0]) + n, float(a[1]) + s]

	func line(kind: String, lab: String, miss: float, s: int, result: String) -> String:
		var t := maxf(_t, 0.001)
		var parts := PackedStringArray([
			"t=%.1f" % _t, "tw=%.1f" % _t_wave, "still=%.3f" % (_still / t), "slow=%.3f" % (_slow / t), "spd=%.0f" % (_dist / t),
			"hits=%d" % _hits, "combo=%d" % _combo, "stops=%d" % _stops, "stop_s=%.2f" % _stop_s, "shakes=%d" % _shakes,
			"sounds=%d" % _sounds, "dashes=%d" % _dashes, "kw=%d" % _kills_wave, "freed=%d" % _root_freed,
			"result=%s" % result, "dmg_hits=%d" % int(x.get("dmg_hits", 0)), "stop_pct=%.3f" % (_stop_t / t),
			"kills=%d" % int(x.get("kills", 0)), "unseen=%.3f" % (float(x.get("hurt_unseen", 0)) / maxf(float(x.get("hurt", 0)), 1.0))])
		for k in _casts:
			parts.append("c_%s=%d" % [k, _casts[k]])
		for k in _after:
			parts.append("ad_%s=%d" % [k, _after[k]])
		for k in _cc:
			parts.append("cc_%s=%d/%.2f" % [k, _cc[k][0], _cc[k][1]])
		var by := PackedStringArray()
		for k in _cc_by:
			by.append("%s:%d" % [k.replace(" ", "@"), _cc_by[k]])
		return "[feel] %s %s miss %d%% seed %d: %s | by %s" % [kind, lab, roundi(miss * 100.0), s, " ".join(parts), ",".join(by)]


## 3번 반격 기록 (메인 12-08: 판 뒤쪽에 반격이 화면을 얼마나 자주 덮나, 그때 적 예고가 가려지나).
## 발동마다: 시각·물결·모습 단계·판정 반경(단계 크기 곱)·화면 덮는 몫·그 발동 피해/맞힌 수·덮는 동안 화면 안 예고 수와 원 안 예고 수.
## 덮는 시간 = 반격 그림 life 끝값(0.45~0.9초)과 장판 field_time 중 긴 것 [추정]. 화면 = VsTally.VIEW를 영웅 중심에 [추정: 카메라 앞당김 뺌].
## 예고 = 공격 WINDUP 중인 적 (근접 띠·원거리 겨눔 모두), 자리는 적 몸 [추정: 띠 끝 아님].
class CounterRec extends RefCounted:
	const DT := 1.0 / 60.0
	var skill_id := "~"
	var _t := 0.0
	var _wave := ""
	var _p: Player
	var _casts: Array = []
	var _phase_t := {}
	var _cov_t := {}  # 물결 → 덮는 몫 0.5 이상인 반격이 화면에 있는 시간

	func on_cast(slot: SkillCaster.Slot, _hits: int, c: SkillCaster) -> void:
		if slot != SkillCaster.Slot.COUNTER or _p == null or not is_instance_valid(_p):
			return
		var d := c.def_of(slot)
		if d == null:
			return
		skill_id = String(d.id)
		var gd := SkillGrowthData.get_default()
		var k := gd.size_at(d.vfx_level) if d.growth else 1.0
		var r := float(d.get("radius")) * k if "radius" in d else 0.0
		var life := 0.6
		if d.vfx_impact and d.vfx_impact.get("life") is Vector2:
			life = (d.vfx_impact.get("life") as Vector2).y
		var ft := float(d.get("field_time")) if "field_time" in d else 0.0
		_casts.append({"t": _t, "w": _wave, "st": gd.stage_of(d.vfx_level), "r": r, "cov": cover(r), "dmg": 0, "hits": 0,
			"end": _t + maxf(life, ft), "c": _p.global_position, "on": {}, "in": {}})

	## 영웅 중심 원(반경 r)이 화면(VIEW)을 덮는 몫 (격자 표본).
	static func cover(r: float) -> float:
		var v := VsTally.VIEW
		var n := 0
		for i in 24:
			for j in 42:
				if (Vector2((i + 0.5) / 24.0 - 0.5, (j + 0.5) / 42.0 - 0.5) * v).length() <= r:
					n += 1
		return n / (24.0 * 42.0)

	func on_hit(amount: int) -> void:
		if not _casts.is_empty() and _t - float(_casts[-1]["t"]) <= 1.5:
			_casts[-1]["dmg"] += amount
			_casts[-1]["hits"] += 1

	func tick(p: Player, wave: String) -> void:
		_p = p
		_wave = wave
		_t += DT
		_phase_t[wave] = float(_phase_t.get(wave, 0.0)) + DT
		var act: Array = []
		for i in range(_casts.size() - 1, -1, -1):
			var cs: Dictionary = _casts[i]
			if float(cs["t"]) < _t - 4.0:
				break
			if float(cs["end"]) >= _t:
				act.append(cs)
		if act.is_empty():
			return
		if act.any(func(cs: Dictionary) -> bool: return float(cs["cov"]) >= 0.5):
			_cov_t[wave] = float(_cov_t.get(wave, 0.0)) + DT
		for e in p.get_tree().get_nodes_in_group(Enemy.GROUP):
			var en := e as Enemy
			if en == null or not is_instance_valid(en) or en.attack == null or en.attack.state != EnemyAttack.State.WINDUP:
				continue
			if not VsTally.on_screen(en.global_position, p.global_position):
				continue
			for cs: Dictionary in act:
				cs["on"][en.get_instance_id()] = 1
				if en.global_position.distance_to(cs["c"]) <= float(cs["r"]):
					cs["in"][en.get_instance_id()] = 1

	func lines(lab: String, miss: float, s: int, res: String) -> PackedStringArray:
		var head := "%s miss %d%% seed %d" % [lab, roundi(miss * 100.0), s]
		var out := PackedStringArray()
		for cs: Dictionary in _casts:
			out.append("[counter-cast] %s: t %.1f w %s st %d r %.0f cov %.2f dmg %d hits %d tel_on %d tel_in %d" % [head, cs["t"], cs["w"],
				cs["st"], cs["r"], cs["cov"], cs["dmg"], cs["hits"], cs["on"].size(), cs["in"].size()])
		var parts := PackedStringArray()
		for w in _phase_t:
			parts.append("%s %.1f %.1f" % [w, _phase_t[w], float(_cov_t.get(w, 0.0))])
		out.append("[counter-time] %s: result %s id %s | %s" % [head, res, skill_id, ", ".join(parts)])
		return out


var pending_en := 0
var pending_id := ""
var _tag_def: SynergyDef
var _acc := {}  # 등급 → {기술 id: 피해, "_total": 합}
var _p: Player
var _feel: Feel
var _ctr := CounterRec.new()
## HH_PROBE_FAVOR=<칸> (예: counter): 패 고르기에서 그 칸 패를 먼저 (기본: 첫 장 — 다른 봇 측정과 같음).
var _favor := OS.get_environment("HH_PROBE_FAVOR")
var _boss_seen := false


func _initialize() -> void:
	_tag_def = SynergyDef.new()
	_tag_def.id = &"_probe_tag"
	var t := Tag.new()
	t.probe = self
	_tag_def.effect = t
	node_added.connect(_on_added)
	physics_frame.connect(_probe_tick)
	super._initialize()


func _on_added(n: Node) -> void:
	if n is Health and n.get_parent() is Enemy:
		(n as Health).damaged.connect(_on_damaged.bind(n.get_parent()))
		(n as Health).died.connect(_on_died.bind(n.get_parent()))
	elif n is Player:
		_p = n as Player
		(func() -> void:
			if is_instance_valid(_p) and _p.health:
				_p.health.damaged.connect(_on_hurt)).call_deferred()
	elif n is SkillCaster and _feel:
		_feel.attach(n as SkillCaster)
		(n as SkillCaster).skill_cast.connect(_ctr.on_cast.bind(n))
	elif n is Enemy and (n as Enemy).data and (n as Enemy).data.is_boss:
		_boss_seen = true


func _probe_tick() -> void:
	var a := SynergyState.active
	if a.is_empty() or a[a.size() - 1] != _tag_def:  # 늘 맨 끝 (다른 짝이 고친 뒤의 피해를 본다)
		a.erase(_tag_def)
		a.append(_tag_def)
	var m: Node = current_scene
	if _favor != "" and m and "seal_choice" in m and m.is_choosing():  # 몰아주기: 그 칸을 고치는 패가 있으면 그 장 (부모 루프의 첫 장보다 먼저)
		var ch: Array = m.seal_choice.choices
		for i in ch.size():
			if (ch[i] as UpgradeDef).mods.any(func(sm: StatMod) -> bool: return String(sm.target) == _favor):
				m.seal_choice.pick(i)
				break
	if _feel == null or _p == null or not is_instance_valid(_p) or m == null or not ("state" in m) or m.state == null:
		return
	if m.state.is_playing() and not m.is_choosing() and not paused:
		_feel.tick(m, _p, 1.0 / 60.0, "boss" if _boss_seen else "")
		var w: WaveRunner = m.spawner.waves
		var wn := "boss" if m.spawner.boss_spawned_once or (w and w.phase in [WaveRunner.Phase.BOSS_WAIT, WaveRunner.Phase.BOSS]) \
			else "w%d" % (maxi(w.index, 0) + 1 if w else 0)
		if not _p.is_dead():
			_ctr.tick(_p, wn)


func _on_hurt(_entity: Node, _type: int, _amount: int, _inc: int, _mult: float, applied: int) -> void:
	if applied == 0 or _p == null or _feel == null:
		return
	_feel.add("hurt", absi(applied))
	var best: Enemy = null
	var bd := INF
	for e in _p.get_tree().get_nodes_in_group(Enemy.GROUP):
		var en := e as Enemy
		if en and is_instance_valid(en) and en.global_position.distance_to(_p.global_position) < bd:
			bd = en.global_position.distance_to(_p.global_position)
			best = en
	if best and not VsTally.on_screen(best.global_position, _p.global_position):
		_feel.add("hurt_unseen", absi(applied))


func _tier(e: Enemy) -> String:
	if e.data == null:
		return "trash"
	if e.data.is_boss:
		return "boss"
	if e.data.boss_feel != null:
		return "mid"
	if e.data.is_elite:
		return "elite"
	return "trash"


func _on_damaged(_entity: Node, _type: int, _amount: int, _inc: int, _mult: float, applied: int, e: Enemy) -> void:
	if not is_instance_valid(e):
		return
	var src := "other"
	if pending_en != 0 and pending_en == e.get_instance_id():
		src = pending_id
	pending_en = 0
	if src == _ctr.skill_id:
		_ctr.on_hit(absi(applied))
	var d: Dictionary = _acc.get_or_add(_tier(e), {})
	d[src] = int(d.get(src, 0)) + absi(applied)
	d["_total"] = int(d.get("_total", 0)) + absi(applied)
	if applied != 0 and _feel:
		_feel.add("dmg_hits", 1)


func _on_died(_entity: Node, e: Enemy) -> void:
	if is_instance_valid(e) and _tier(e) == "trash" and _feel:
		_feel.add("kills", 1)


func _one(st: StageTheme, hero_path: String, s: int, miss: float) -> Dictionary:
	_acc = {}
	_feel = Feel.new()
	_ctr = CounterRec.new()
	_boss_seen = false
	var r: Dictionary = await super._one(st, hero_path, s, miss)
	var res := str(r.get("result", "?"))
	var lab := "%s/%s" % [_stage, hero_path.get_file().get_basename()]
	for tier in ["trash", "elite", "mid", "boss"]:
		if not _acc.has(tier):
			continue
		var d: Dictionary = _acc[tier]
		var tot := maxi(int(d["_total"]), 1)
		var parts := []
		for k in d.keys():
			if k != "_total":
				parts.append("%s %d %.1f%%" % [k, d[k], 100.0 * d[k] / tot])
		print("[share] %s miss %d%% seed %d result %s %s total %d | %s" % [lab, roundi(miss * 100.0), s, res, tier, tot, " ; ".join(parts)])
	print(_feel.line("game", lab, miss, s, res))
	for ln in _ctr.lines(lab, miss, s, res):
		print(ln)
	GameTime.tracing = false
	return r
