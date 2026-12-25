extends SceneTree
## 만든 AAB·APK 안의 전체판 규칙이 출시 값인지 (메인 12-25): 관문(check_release_gate.gd)은 저장소 파일만 보므로, 묵은 내보내기 캐시로
## 옛 값(enabled=false)이 판에 들어가도 몰랐다. 묶음을 열어 규칙 자료를 꺼내 읽고, ReleaseGate와 저장소 파일의 모든 값과 견준다.
##   godot --headless --path . --script tools/build/check_built_rules.gd -- build/android/haneol-heroes.aab
## export_aab*.ps1이 만든 뒤 부른다 (-Trial이면 건너뜀). 통과 0, 아니면 문제를 찍고 1.


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var probs := BuiltRules.problems(args[0]) if not args.is_empty() else PackedStringArray(["묶음 경로를 주지 않음"])
	for p in probs:
		printerr("[built-rules] " + p)
	if probs.is_empty():
		print("[built-rules] OK %s" % args[0])
	quit(0 if probs.is_empty() else 1)
