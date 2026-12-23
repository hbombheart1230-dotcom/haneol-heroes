class_name SaveBackup
extends RefCounted
## 저장 파일 사본 (12-23 메인: 옛 열림 기록 지우기 전에 한 번 남기기). 원본 옆에 "<이름>.before_clear" 한 장 (이미 있으면 덮지 않는다 — 처음 사본이 가장 옛 것).
## 파일이 없으면 아무것도 안 하고 false. 사본 경로는 path_of로.

const SUFFIX := ".before_clear"


static func path_of(path: String) -> String:
	return path + SUFFIX


## 사본을 만들었으면 true (이미 있거나 원본이 없으면 false).
static func make(path: String) -> bool:
	var copy := path_of(path)
	if not FileAccess.file_exists(path) or FileAccess.file_exists(copy):
		return false
	return DirAccess.copy_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(copy)) == OK


## 지워도 되나: 사본이 있거나 방금 만들었으면 true, 원본 파일이 아직 없으면 (잃을 것이 없어) true, 복사에 실패했으면 false — 부른 쪽은 지우기를 멈춘다.
## 저장 파일을 먼저 다시 쓰지 않는다: 사본은 늘 디스크의 지우기 전 그대로여야 한다 (12-23 검토).
static func ensure(path: String) -> bool:
	if not FileAccess.file_exists(path) or FileAccess.file_exists(path_of(path)):
		return true
	return make(path)


static func remove(path: String) -> void:
	if FileAccess.file_exists(path_of(path)):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path_of(path)))
