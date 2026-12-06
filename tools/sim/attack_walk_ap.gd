extends "res://tools/sim/skill_share_ap.gd"
## 공격 중 걷기 속도 짝 (18.1 손맛 비교 스위치 <영웅>_attack_walk와 같은 칸, 메인 12-07). 측정 전용, 게임 코드는 그대로.
## 같은 씨앗·같은 러너에서 값만 바꿔 판을 돈다 (씨앗마다 값 차례대로). 칸은 스위치와 같다: 세종 attack.throw_move_mult, 나머지
## attack.swing_move_mult. 스위치 후보 밖 값(세종 90·100%)도 재려고 자원에 바로 넣고, 스위치 목록은 비워 판 시작에 되돌리지 않게 한다.
## 맞은 기록은 게임 것(HitRecordLog)을 force로 켜서 그대로 — 한 건의 ctr(lead)·state(slow)는 HitRecord가 정한 그대로.
##   HH_AP_WALK=0.35_0.55_0.75 (기본 이 셋). 나머지 env는 game_autopilot 그대로 (HH_AP_STAGE·HH_AP_HERO·HH_AP_MISS·씨앗).
## 붙잡힘 몫 (판 도는 틱 중): hold_slow(공격 느림 걸림) · hold_lock(기 모으기 걷기 잠금) · hold_still(틱 이동 0.5px 아래).
## 줄 (판마다, 영웅 칸에 @w<값%>):
##   [vs-game] <전장>/<영웅>@w55 ... (miss50용, VsTally.line 그대로)
##   [feel] ... (부모 탐침 줄, 바로 뒤 [walk] 줄과 같은 판)
##   [walk] <전장>/<영웅>@w55 miss <m>% seed <s>: result <r> w1 <피해> w2 <피해> hurt <피해> n <맞은 수> lead <수>/<피해> slow <수>/<피해> both <수>
##     hold <slow> <lock> <still> val <실제 넣은 값>

const VALUES := [0.35, 0.55, 0.75]

var _w := {}
var _hold := {}
var _held: Resource
var _last_pos := Vector2.INF


func _initialize() -> void:
	HitRecordLog.force = true
	HitRecordLog.dir = "user://hitlog_ap"
	TestToggles.data_override = TestTogglesData.new()  # 스위치는 아무것도 안 고침 (값은 _pick이 자원에 바로)
	physics_frame.connect(_hold_tick)
	super._initialize()


func _hold_tick() -> void:
	var m: Node = current_scene
	if _p == null or not is_instance_valid(_p) or m == null or not ("state" in m) or m.state == null:
		return
	if not m.state.is_playing() or m.is_choosing() or paused:
		return
	_hold["t"] = int(_hold.get("t", 0)) + 1
	if _p._swing_left > 0.0 and _p._swing_mult < 0.95:
		_hold["slow"] = int(_hold.get("slow", 0)) + 1
	if _p.walk_locked:
		_hold["lock"] = int(_hold.get("lock", 0)) + 1
	if _last_pos != Vector2.INF and _p.global_position.distance_to(_last_pos) < 0.5:
		_hold["still"] = int(_hold.get("still", 0)) + 1
	_last_pos = _p.global_position


func _on_added(n: Node) -> void:
	super._on_added(n)
	if n is HitRecordLog:
		(n as HitRecordLog).recorded.connect(_on_recorded)


func _on_recorded(h: Dictionary) -> void:
	var d := int(h.get("dmg", 0))
	var wave := String(h.get("wave", "-"))
	if wave == "w1" or wave == "w2":
		_w[wave] = int(_w.get(wave, 0)) + d
	_w["hurt"] = int(_w.get("hurt", 0)) + d
	_w["n"] = int(_w.get("n", 0)) + 1
	var lead := String(h.get("ctr", "-")).contains("lead")
	var slow := String(h.get("state", "-")).contains("slow")
	if lead:
		_w["lead"] = int(_w.get("lead", 0)) + 1
		_w["lead_d"] = int(_w.get("lead_d", 0)) + d
	if slow:
		_w["slow"] = int(_w.get("slow", 0)) + 1
		_w["slow_d"] = int(_w.get("slow_d", 0)) + d
	if lead and slow:
		_w["both"] = int(_w.get("both", 0)) + 1


func _walks() -> Array:
	var e := OS.get_environment("HH_AP_WALK")
	if e == "":
		return VALUES
	var out := []
	for v in e.split("_", false):
		out.append(float(v))
	return out


static func _prop(hero: String) -> StringName:
	return &"throw_move_mult" if hero.get_file().get_basename() == "sejong" else &"swing_move_mult"


## 영웅 자원에 값을 바로 넣는다 (붙잡아 둬서 판이 load해도 같은 자원).
func _pick(hero: String, v: float) -> void:
	_held = load(hero)
	_held.get("attack").set(_prop(hero), v)


func _hero_runs(st: StageTheme, hero: String, seeds: Array, misses: Array) -> void:
	var base := "%s/%s" % [_stage, hero.get_file().get_basename()]
	print("[vs-game] start stage %s hero %s walks %s seeds %s miss %s difficulty %s" % [_stage, hero.get_file(), str(_walks()), str(seeds),
		str(misses), plan().get("difficulty", "normal")])
	for m in misses:
		for s in seeds:
			for v in _walks():
				_pick(hero, float(v))
				var lab := "%s@w%d" % [base, roundi(float(v) * 100.0)]
				_w = {}
				_hold = {}
				_last_pos = Vector2.INF
				var r: Dictionary = await _one(st, hero, int(s), float(m))
				print(VsTally.line("game", lab, float(m), int(s), r))
				print("[walk] %s miss %d%% seed %d: result %s w1 %d w2 %d hurt %d n %d lead %d/%d slow %d/%d both %d hold %.3f %.3f %.3f val %.2f" % [lab, roundi(float(m) * 100.0), int(s),
					str(r.get("result", "?")), int(_w.get("w1", 0)), int(_w.get("w2", 0)), int(_w.get("hurt", 0)), int(_w.get("n", 0)),
					int(_w.get("lead", 0)), int(_w.get("lead_d", 0)), int(_w.get("slow", 0)), int(_w.get("slow_d", 0)), int(_w.get("both", 0)),
					_frac("slow"), _frac("lock"), _frac("still"), float(_held.get("attack").get(_prop(hero)))])


func _frac(k: String) -> float:
	return float(_hold.get(k, 0)) / maxf(float(_hold.get("t", 0)), 1.0)
