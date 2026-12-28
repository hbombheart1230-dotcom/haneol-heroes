extends RefCounted
## 스토어 촬영에서만: 편집기로 돌려도 출시 빌드와 같은 모습으로 (시험판 단추·글·시험 스위치 없음).
## 출시 빌드는 OS.is_debug_build()가 거짓이라 HitRecordLog.enabled()가 거짓이고, TestToggles·StageSelectRush가 모두 그 값을 본다.
## 게임 파일은 그대로 두고, 이 프로세스 안에서만 그 한 줄을 거짓으로 읽는다. 게임 장면을 만들기 전에 부른다.


static func apply() -> void:
	var s := load("res://scripts/game/hit_record_log.gd") as GDScript
	s.source_code = s.source_code.replace("OS.is_debug_build()", "false")
	var err := s.reload(true)
	var r := (load(FullUnlock.RULES_PATH) as FullUnlockRules).duplicate() as FullUnlockRules
	r.enabled = true  # 정식 출시 판의 잠금
	FullUnlock.rules_override = r
	print("[store] release look: err %d, test toggles %s" % [err, TestToggles.enabled()])
