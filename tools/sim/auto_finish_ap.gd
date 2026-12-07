extends "res://tools/sim/game_autopilot.gd"
## 4타 자동 난이도 짝 (사용자 12-08 안 가, 메인: 사람 봇·dash_first 봇 × 1장 네 전장 보통 36씨앗, 졸병 구간 쉬워지는 만큼 우두머리 구간 그대로인지). 측정 전용.
## 같은 씨앗·같은 러너에서 AutoFinishData.on만 끔 → 켬 (씨앗마다). 봇 = HH_HUMAN=1 (+ HH_HUMAN_PROFILE=dash_first).
## 줄 (판마다, 영웅 칸에 @af0 / @af1): [vs-game] (miss50·boss_at·boss), [vs-waves] (물결별), [vs-dash], [af] 마무리 수

var _fin := 0


func _hero_runs(st: StageTheme, hero: String, seeds: Array, misses: Array) -> void:
	var base := "%s/%s" % [_stage, hero.get_file().get_basename()]
	print("[vs-game] start stage %s hero %s auto_finish 0_1 bot %s seeds %s miss %s difficulty %s" % [_stage, hero.get_file(),
		"dash_first" if SimDashFirst.ON else "human", str(seeds), str(misses), plan().get("difficulty", "normal")])
	var af := AutoFinishData.get_default()
	for m in misses:
		for s in seeds:
			for v in [false, true]:
				af.on = v
				var lab := "%s@af%d" % [base, int(v)]
				_fin = 0
				var r: Dictionary = await _one(st, hero, int(s), float(m))
				print(VsTally.line("game", lab, float(m), int(s), r))
				var ty: VsTally = r.get("_tally")
				if ty:
					print(ty.waves_line("game", lab, float(m), int(s)))
					print(ty.dash_line("game", lab, float(m), int(s)))
				print("[af] %s miss %d%% seed %d: finishers %d" % [lab, roundi(float(m) * 100.0), int(s), _fin])


func _on_node_added(n: Node) -> void:
	super._on_node_added(n)
	if n is SkillCaster:
		(n as SkillCaster).skill_started.connect(func(sl: SkillCaster.Slot, _d: SkillDef) -> void:
			if sl == SkillCaster.Slot.TAP:
				_fin += 1)
