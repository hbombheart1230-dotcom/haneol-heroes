extends "res://tools/sim/game_autopilot.gd"
## 광개토 '가 버티기' 난이도 짝 (사용자 12-08, 메인: ×0.7·×0.85 짝, 사람 봇·dash_first 봇 × 만주·한산 보통 36씨앗). 측정 전용.
## 같은 씨앗·같은 러너에서 광개토 swing_guard 자원만 바꿔 판을 돈다 (씨앗마다 끔 → ×0.85 → ×0.7). 체력 110 그대로.
## 순신 등 swing_guard 없는 영웅은 값 하나(off)만 — 같은 봇·같은 전장의 비교 기준.
##   HH_GUARD=off_085_07 (기본), 봇 = HH_HUMAN=1 (+ HH_HUMAN_PROFILE=dash_first면 빠지고 치기형, SimDashFirst).
## 줄 (판마다, 영웅 칸에 @g<값>): [vs-game] ... (miss50), [vs-dash] ... (맞은 수·그중 내닫기 0)

const FILES := {"off": "res://data/heroes/guard/gwanggaeto.tres", "085": "res://data/heroes/guard/gwanggaeto_brace_085.tres",
	"07": "res://data/heroes/guard/gwanggaeto_brace_07.tres"}

var _held: HeroData


func _values(hero: String) -> Array:
	if (load(hero) as HeroData).swing_guard == null:
		return ["off"]
	var e := OS.get_environment("HH_GUARD")
	return Array(e.split("_", false)) if e != "" else ["off", "085", "07"]


func _hero_runs(st: StageTheme, hero: String, seeds: Array, misses: Array) -> void:
	var base := "%s/%s" % [_stage, hero.get_file().get_basename()]
	var prof := "dash_first" if SimDashFirst.ON else "human"
	print("[vs-game] start stage %s hero %s guards %s bot %s seeds %s miss %s difficulty %s" % [_stage, hero.get_file(), str(_values(hero)), prof,
		str(seeds), str(misses), plan().get("difficulty", "normal")])
	_held = load(hero) as HeroData
	for m in misses:
		for s in seeds:
			for v in _values(hero):
				if _held.swing_guard != null:
					_held.swing_guard = load(FILES[v])
				var lab := "%s@g%s" % [base, v]
				var r: Dictionary = await _one(st, hero, int(s), float(m))
				print(VsTally.line("game", lab, float(m), int(s), r))
				var ty: VsTally = r.get("_tally")
				if ty:
					print(ty.dash_line("game", lab, float(m), int(s)))
