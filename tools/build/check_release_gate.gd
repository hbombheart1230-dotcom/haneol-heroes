extends SceneTree
## 출시 AAB 관문: ReleaseGate.problems가 비어야 0으로 끝난다 (아니면 문제를 찍고 1).
##   godot --headless --path . --script tools/build/check_release_gate.gd
## tools/build/export_aab*.ps1이 내보내기 전에 부른다 (-Trial이면 건너뜀: 시험판 AAB).


func _init() -> void:
	var rules := load("res://data/monetization/full_unlock_rules.tres") as FullUnlockRules
	var probs := ReleaseGate.problems(rules)
	for p in probs:
		printerr("[release-gate] " + p)
	if probs.is_empty():
		print("[release-gate] OK")
	quit(1 if not probs.is_empty() else 0)
