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


static func remove(path: String) -> void:
	if FileAccess.file_exists(path_of(path)):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path_of(path)))
