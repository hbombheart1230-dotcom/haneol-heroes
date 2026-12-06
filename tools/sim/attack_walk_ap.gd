extends "res://tools/sim/skill_share_ap.gd"
## 공격 중 걷기 속도 짝 (18.1 손맛 비교 스위치 <영웅>_attack_walk 35/55/75%, 메인 12-07). 측정 전용, 게임 코드는 그대로.
## 같은 씨앗·같은 러너에서 스위치 값만 바꿔 판을 돈다 (씨앗마다 값 차례대로). 스위치·맞은 기록은 게임 것(TestToggles·HitRecordLog)을
## force로 켜서 그대로 쓴다 — 맞은 한 건의 ctr(lead)·state(slow)는 HitRecord가 정한 그대로.
##   HH_AP_WALK=0.35_0.55_0.75 (기본 이 셋). 나머지 env는 game_autopilot 그대로 (HH_AP_STAGE·HH_AP_HERO·HH_AP_MISS·씨앗).
## 줄 (판마다, 영웅 칸에 @w<값%>):
##   [vs-game] <전장>/<영웅>@w55 ... (miss50용, VsTally.line 그대로)
##   [feel] ... (부모 탐침 줄, 바로 뒤 [walk] 줄과 같은 판)
##   [walk] <전장>/<영웅>@w55 miss <m>% seed <s>: result <r> w1 <피해> w2 <피해> hurt <피해> n <맞은 수> lead <수>/<피해> slow <수>/<피해> both <수>

const VALUES := [0.35, 0.55, 0.75]

var _w := {}


func _initialize() -> void:
	HitRecordLog.force = true
	HitRecordLog.dir = "user://hitlog_ap"
	super._initialize()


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


## 영웅 스위치 차례를 고른다 (_settings의 save 전에 — 판이 설정을 다시 읽어도 같은 값).
func _pick(hero: String, v: float) -> void:
	var id := "%s_attack_walk" % hero.get_file().get_basename()
	var i := VALUES.find(v)
	assert(i >= 0, "HH_AP_WALK 값은 0.35·0.55·0.75 중")
	GameSettings.test_toggles = {id: i}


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
				var r: Dictionary = await _one(st, hero, int(s), float(m))
				print(VsTally.line("game", lab, float(m), int(s), r) + " | toggles %s" % TestToggles.applied_summary)
				print("[walk] %s miss %d%% seed %d: result %s w1 %d w2 %d hurt %d n %d lead %d/%d slow %d/%d both %d" % [lab, roundi(float(m) * 100.0), int(s),
					str(r.get("result", "?")), int(_w.get("w1", 0)), int(_w.get("w2", 0)), int(_w.get("hurt", 0)), int(_w.get("n", 0)),
					int(_w.get("lead", 0)), int(_w.get("lead_d", 0)), int(_w.get("slow", 0)), int(_w.get("slow_d", 0)), int(_w.get("both", 0))])
