extends "res://tools/sim/game_autopilot.gd"
## 탐침 12-18 (해룡참 '계속 나오고 계속 때려'): 순신 실제 판에서 기술 시작·해룡참 시전·생긴 그림·적 피해를 틱 시각으로 적는다.

var _f0 := -1
var _casts: Array = []  # {t, def, level, beats, ...}
var _tap_n := 0
var _alive := {}  # class -> count
var _peak := {}
var _spawns := {}
var _life := {}  # class -> [sum, n, max]
var _born := {}
var _hits: Array = []  # ticks of enemy damage
var _others: Array = []
var _gate: FxLookGate
var _sw: FlipbookSwitch


func plan() -> Dictionary:
	return {"stage": OS.get_environment("HH_P_STAGE") if OS.get_environment("HH_P_STAGE") != "" else "hansan_1592", "hero": "yi_sun_sin",
		"difficulty": "normal", "seeds": [int(OS.get_environment("HH_P_SEED")) if OS.get_environment("HH_P_SEED") != "" else 11], "miss": [0.2], "speed": 4}


func _initialize() -> void:
	if OS.get_environment("HH_YI_NOW") == "1":
		_gate = load("res://data/feel/yi_fx_gate.tres") as FxLookGate
		_gate.fresh = false
		FlipbookSwitch._d = load(FlipbookSwitch.PATH) as FlipbookSwitch
		FlipbookSwitch._d.on = false
	super()


func _t() -> float:
	return (Engine.get_physics_frames() - _f0) / 60.0


func _cls(n: Node) -> String:
	for c in ["InkDragonFx", "FlipbookFx", "FanWaveFx", "SkillVfx", "DamageZone", "StrokeReveal"]:
		if n.get_script() and (n.get_script() as Script).get_global_name() == c:
			return c
	return ""


func _on_node_added(n: Node) -> void:
	super(n)
	if _f0 < 0:
		_f0 = Engine.get_physics_frames()
	if n is SkillCaster:
		(n as SkillCaster).skill_started.connect(func(slot: int, d: SkillDef) -> void: _on_start(n as SkillCaster, slot, d))
		(n as SkillCaster).skill_cast.connect(func(slot: int, hits: int) -> void:
			if _casts.size() > 0 and slot == SkillCaster.Slot.TAP and _casts[-1].get("hits", -1) < 0 and _t() - float(_casts[-1]["t"]) < 2.0:
				_casts[-1]["hits"] = hits)
	elif n.get_parent() and n.name == "Health" and n.get_parent() is Enemy:
		n.damaged.connect(func(_e: Node, _ty: int, _a: int, _i: int, _m: float, applied: int) -> void: _hits.append(_t()))
	var c: String = _cls(n)
	if c != "":
		_spawns[c] = int(_spawns.get(c, 0)) + 1
		_alive[c] = int(_alive.get(c, 0)) + 1
		_peak[c] = maxi(int(_peak.get(c, 0)), int(_alive[c]))
		var id: int = n.get_instance_id()
		_born[id] = _t()
		n.tree_exiting.connect(func() -> void:
			_alive[c] = int(_alive[c]) - 1
			var l: Array = _life.get(c, [0.0, 0, 0.0])
			var age: float = _t() - float(_born.get(id, _t()))
			_life[c] = [float(l[0]) + age, int(l[1]) + 1, maxf(float(l[2]), age)])


func _on_start(c: SkillCaster, slot: int, d: SkillDef) -> void:
	if slot == SkillCaster.Slot.TAP:
		_tap_n += 1
	var name: String = d.get_script().get_global_name() if d and d.get_script() else "?"
	if d is HaeryongSkill:
		var h := d as HaeryongSkill
		_casts.append({"t": _t(), "tap_n": _tap_n, "lvl": h.vfx_level, "beats": h.beats, "whirl": h.whirl_time, "follow": h.counter_follow_ratio,
			"blades": h.finish_blades, "radius": h.radius, "dragons0": int(_spawns.get("InkDragonFx", 0)), "flips0": int(_spawns.get("FlipbookFx", 0)),
			"vfx0": int(_spawns.get("SkillVfx", 0)), "hits": -1, "slot": slot})
	else:
		_others.append([_t(), slot, name])



func _finalize() -> void:
	_report()


func _report() -> void:
	print("[hp] taps %d haeryong %d" % [_tap_n, _casts.size()])
	var prev := -99.0
	for i in _casts.size():
		var k: Dictionary = _casts[i]
		var nx: Dictionary = _casts[i + 1] if i + 1 < _casts.size() else {"dragons0": _spawns.get("InkDragonFx", 0), "flips0": _spawns.get("FlipbookFx", 0), "vfx0": _spawns.get("SkillVfx", 0)}
		var t: float = k["t"]
		var hw: int = _hits.filter(func(x: float) -> bool: return x >= t and x < t + 1.5).size()
		var oth: int = _others.filter(func(o: Array) -> bool: return o[0] >= t and o[0] < t + 1.5).size()
		print("[hp-cast] t %.2f gap %.2f tapN %d lvl %d beats %d whirl %.1f follow %.2f blades %d r %.0f | dragons %d flips %d vfx %d | dmg-events1.5s %d tap-hits %d other-skills %d" % [
			t, t - prev, k["tap_n"], k["lvl"], k["beats"], k["whirl"], k["follow"], k["blades"], k["radius"],
			int(nx["dragons0"]) - int(k["dragons0"]), int(nx["flips0"]) - int(k["flips0"]), int(nx["vfx0"]) - int(k["vfx0"]), hw, int(k["hits"]), oth])
		prev = t
	for c in _spawns:
		var l: Array = _life.get(c, [0.0, 0, 0.0])
		print("[hp-fx] %s spawned %d peak-alive %d life avg %.2f max %.2f still %d" % [c, _spawns[c], _peak.get(c, 0), float(l[0]) / maxf(float(l[1]), 1.0), l[2], _alive.get(c, 0)])
