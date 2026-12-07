extends "res://tools/sim/game_autopilot.gd"
## 광개토 3타 끌어당기기 난이도 짝 (사용자 12-08 '오케이', 메인: 만주·한산 보통 36씨앗, 사람 봇 + dash_first). 측정 전용.
## 같은 씨앗·같은 러너에서 광개토 attack.melee_pull만 바꿔 판을 돈다 (씨앗마다 끔 → 켬). 순신 등 끌기 없는 영웅은 off 하나 (기준).
##   HH_PULL=off_on (기본), 봇 = HH_HUMAN=1 (+ HH_HUMAN_PROFILE=dash_first).
## 줄 (판마다, 영웅 칸에 @pull<값>): [vs-game] ... (miss50), [vs-dash] ...

var _held: HeroData
var _pull: MeleePullData


func _values(hero: String) -> Array:
	if (load(hero) as HeroData).attack.melee_pull == null:
		return ["off"]
	var e := OS.get_environment("HH_PULL")
	return Array(e.split("_", false)) if e != "" else ["off", "on"]


func _hero_runs(st: StageTheme, hero: String, seeds: Array, misses: Array) -> void:
	var base := "%s/%s" % [_stage, hero.get_file().get_basename()]
	var prof := "dash_first" if SimDashFirst.ON else "human"
	print("[vs-game] start stage %s hero %s pulls %s bot %s seeds %s miss %s difficulty %s" % [_stage, hero.get_file(), str(_values(hero)), prof,
		str(seeds), str(misses), plan().get("difficulty", "normal")])
	_held = load(hero) as HeroData
	_pull = _held.attack.melee_pull
	for m in misses:
		for s in seeds:
			for v in _values(hero):
				_held.attack.melee_pull = _pull if v == "on" else null
				var lab := "%s@pull%s" % [base, v]
				var r: Dictionary = await _one(st, hero, int(s), float(m))
				print(VsTally.line("game", lab, float(m), int(s), r))
				var ty: VsTally = r.get("_tally")
				if ty:
					print(ty.dash_line("game", lab, float(m), int(s)))
	_held.attack.melee_pull = _pull
