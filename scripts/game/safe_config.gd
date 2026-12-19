class_name SafeConfig
extends RefCounted
## 저장 파일(ConfigFile)을 안전하게 쓰고 읽는다 (엔진 기본 ConfigFile·DirAccess만 씀).
## 쓰기: 임시 파일(path.tmp)에 쓰고 → 다시 읽어 같은지 확인하고 → 지금 파일이 멀쩡하면 그것을 백업(path.bak)으로 복사하고 →
##   임시 파일을 제자리로 옮긴다 (안드로이드 rename은 한 번에 바뀐다). 도중에 꺼져도 본 파일은 옛것 아니면 새것이다.
## 읽기: 본 파일 → 깨졌으면 백업 → 둘 다 깨졌으면 깨진 본 파일을 path.corrupt로 옮겨 두고 빈 설정 (덮어써 잃지 않게).
##   본 파일이 없으면(처음 깐 앱) 새로 시작한다. 단, 윈도에서 옮기는 도중(지우고 옮기기 사이)에 꺼진 경우 남은 임시 파일을 쓴다.

enum Loaded { OK, MISSING, FROM_BACKUP, CORRUPT }


static func backup_path(path: String) -> String:
	return path + ".bak"


static func tmp_path(path: String) -> String:
	return path + ".tmp"


static func corrupt_path(path: String) -> String:
	return path + ".corrupt"


## cfg를 path에 안전하게 쓴다.
static func save(cfg: ConfigFile, path: String) -> Error:
	var tmp := tmp_path(path)
	var err := cfg.save(tmp)
	if err == OK and not _same(cfg, _parse(tmp)):
		err = ERR_FILE_CORRUPT  # 다 써지지 않았다 (공간 부족 등)
	if err != OK:
		DirAccess.remove_absolute(tmp)
		return err
	if _parse(path) != null:  # 직전 정상본만 백업으로 (깨진 것으로 좋은 백업을 덮지 않게)
		DirAccess.copy_absolute(path, backup_path(path))
	err = DirAccess.rename_absolute(tmp, path)
	if err != OK and FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
		err = DirAccess.rename_absolute(tmp, path)
	return err


## path를 읽는다: [ConfigFile, Loaded]. 실패해도 빈 ConfigFile을 돌려준다.
static func read(path: String) -> Array:
	var main := _parse(path)
	if main != null:
		return [main, Loaded.OK]
	if not FileAccess.file_exists(path):
		var half := _parse(tmp_path(path))  # 옮기는 도중 꺼짐 (확인을 마친 임시 파일만 남음)
		if half != null:
			return [half, Loaded.FROM_BACKUP]
		return [ConfigFile.new(), Loaded.MISSING]
	var bak := _parse(backup_path(path))
	DirAccess.rename_absolute(path, corrupt_path(path))  # 깨진 본 파일은 따로 둔다 (다음 저장이 덮어쓰지 않게)
	if bak != null:
		return [bak, Loaded.FROM_BACKUP]
	return [ConfigFile.new(), Loaded.CORRUPT]


## 시험 정리: 본·임시·백업·깨진 파일 모두 지운다.
static func remove_all(path: String) -> void:
	for p in [path, tmp_path(path), backup_path(path), corrupt_path(path)]:
		DirAccess.remove_absolute(p)


static func _parse(path: String) -> ConfigFile:
	if not FileAccess.file_exists(path):
		return null
	var c := ConfigFile.new()
	return c if c.load(path) == OK else null


## 다시 읽은 파일이 쓴 것과 같은 칸을 다 가졌는지 (잘려서 문법은 맞는 파일을 걸러낸다).
static func _same(a: ConfigFile, b: ConfigFile) -> bool:
	if b == null:
		return false
	for sec in a.get_sections():
		if not b.has_section(sec) or b.get_section_keys(sec).size() != a.get_section_keys(sec).size():
			return false
	return a.get_sections().size() == b.get_sections().size()
