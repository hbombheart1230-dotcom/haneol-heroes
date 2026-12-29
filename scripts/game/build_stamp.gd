class_name BuildStamp
extends RefCounted
## 기록 파일 머리의 빌드 이름 (12-28): 굽을 때 tools/build/stamp_version.ps1이 config/version에 "<판>.<vc>.test-<sha>"를 찍어 둔다. 순수.


## "vc=83 sha=14796bf54 build=33.83.test-14796bf54". 찍지 않은 개발 판은 vc=- sha=-.
static func text(version := String(ProjectSettings.get_setting("application/config/version", ""))) -> String:
	var m := RegEx.create_from_string("\\.(\\d+)(?:\\.test-([0-9a-f]+))?$").search(version)
	var sha := m.get_string(2) if m else ""
	return "vc=%s sha=%s build=%s" % [m.get_string(1) if m else "-", sha if sha != "" else "-", version.replace(" ", "_") if version != "" else "-"]
