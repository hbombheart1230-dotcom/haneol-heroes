class_name SafeConfig
extends RefCounted
## 저장 파일(ConfigFile)을 안전하게 쓰고 읽는다 (엔진 기본 ConfigFile·DirAccess만 씀).
## 쓰기: 확인 글(값 전부의 sha256, [meta] checksum)을 붙여 임시 파일(path.tmp)에 쓰고 → 다시 읽어 확인 글이 맞는지 보고 →
##   지금 파일이 멀쩡하면 백업(path.bak)으로 복사하고 → 임시 파일을 제자리로 옮긴다 (안드로이드 rename은 한 번에 바뀐다).
##   옮기기가 안 되면(윈도에서 잠긴 파일 등) 본 파일을 지우지 않고 임시 파일을 그 위에 복사한다.
## 읽기: 본 파일 → 깨졌으면(문법 오류·확인 글 다름) 백업을 본 파일 자리로 되돌려 쓴다 → 둘 다 깨졌으면 깨진 본 파일을
##   path.corrupt로 옮겨 두고 빈 설정. 본 파일이 없으면(처음 깐 앱) 새로 시작, 단 확인을 마친 임시 파일이 남았으면 그것을 쓴다.
## ConfigFile은 아무 글이나 오류 없이 읽기도 해서("garbage [[[" → 빈 설정) 확인 글로 거른다. 확인 글이 없는 옛 저장은
##   값이 하나라도 있으면 받아들인다 (이 판 전 저장).

enum Loaded { OK, MISSING, FROM_BACKUP, CORRUPT }

const META := "meta"
const SUM_KEY := "checksum"


static func backup_path(path: String) -> String:
	return path + ".bak"


static func tmp_path(path: String) -> String:
	return path + ".tmp"


static func corrupt_path(path: String) -> String:
	return path + ".corrupt"


## cfg를 path에 안전하게 쓴다 (cfg에 확인 글을 적는다).
## [meta]를 맨 앞, 확인 글을 그 첫 줄로 쓴다: 잘린 파일은 확인 글이 남아 틀리거나(→ 깨짐) [meta] 밖 값이 없어(→ 깨짐),
## 확인 글 없는 옛 저장으로 잘못 받아들여지지 않는다.
static func save(cfg: ConfigFile, path: String) -> Error:
	var out := _meta_first(cfg)
	var probe := ConfigFile.new()  # 파일에 적힌 모양(실수 자릿수 등)으로 다시 읽은 값의 확인 글: 읽을 때와 같게
	probe.parse(out.encode_to_text())
	out.set_value(META, SUM_KEY, checksum(probe))
	cfg.set_value(META, SUM_KEY, out.get_value(META, SUM_KEY))
	var tmp := tmp_path(path)
	var err := out.save(tmp)
	if err == OK and _parse(tmp, false) == null:
		err = ERR_FILE_CORRUPT  # 다 써지지 않았다 (공간 부족 등)
	if err != OK:
		DirAccess.remove_absolute(tmp)
		return err
	var backed := _parse(path) == null  # 본 파일이 없거나 깨졌으면 지킬 것이 없다
	if not backed:  # 직전 정상본만 백업으로 (깨진 것으로 좋은 백업을 덮지 않게)
		backed = DirAccess.copy_absolute(path, backup_path(path)) == OK and _parse(backup_path(path)) != null
	err = DirAccess.rename_absolute(tmp, path)
	if err != OK:  # 옮기기가 안 됨: 백업이 확실할 때만 본 파일 위에 복사 (아니면 옛 본을 그대로 두고 실패)
		err = DirAccess.copy_absolute(tmp, path) if backed else err
		if err == OK and _parse(path) == null:
			err = ERR_FILE_CORRUPT
		DirAccess.remove_absolute(tmp)
	return err


## path를 읽는다: [ConfigFile, Loaded]. 실패해도 빈 ConfigFile을 돌려준다. 백업·임시 파일에서 살렸으면 본 파일 자리로 되돌린다.
## restore = false: 백업을 본 파일 자리로 복사하지 않는다 (구매처럼 백업을 그대로 믿으면 안 되는 것. 부르는 쪽이 고친 것을 새로 쓴다).
static func read(path: String, restore: bool = true) -> Array:
	var main := _parse(path)
	if main != null:
		return [main, Loaded.OK]
	if not FileAccess.file_exists(path):
		var half := _parse(tmp_path(path), false)  # 옮기는 도중 꺼짐 (확인 글까지 다 쓴 임시 파일만)
		if half != null:
			DirAccess.rename_absolute(tmp_path(path), path)
			return [half, Loaded.FROM_BACKUP]
		var kept := _parse(backup_path(path))  # 지난번에 깨진 본을 치우고 백업을 되돌려 놓지 못한 채 꺼짐
		if kept != null and FileAccess.file_exists(corrupt_path(path)):
			if restore:
				DirAccess.copy_absolute(backup_path(path), path)
			return [kept, Loaded.FROM_BACKUP]
		return [ConfigFile.new(), Loaded.MISSING]
	DirAccess.remove_absolute(corrupt_path(path))
	DirAccess.rename_absolute(path, corrupt_path(path))  # 깨진 본 파일은 따로 둔다 (다음 저장이 덮어쓰지 않게)
	var bak := _parse(backup_path(path))
	if bak != null:
		if restore:
			DirAccess.copy_absolute(backup_path(path), path)  # 다음 실행도 이 백업을 본 파일로 읽게
		return [bak, Loaded.FROM_BACKUP]
	return [ConfigFile.new(), Loaded.CORRUPT]


## 시험 정리: 본·임시·백업·깨진 파일 모두 지운다.
static func remove_all(path: String) -> void:
	for p in [path, tmp_path(path), backup_path(path), corrupt_path(path)]:
		DirAccess.remove_absolute(p)


## [meta](확인 글 먼저)를 맨 앞으로 옮긴 사본 (확인 글 칸은 비워 두고 자리만 잡는다).
static func _meta_first(cfg: ConfigFile) -> ConfigFile:
	var out := ConfigFile.new()
	out.set_value(META, SUM_KEY, "")
	if cfg.has_section(META):
		for key in cfg.get_section_keys(META):
			if key != SUM_KEY:
				out.set_value(META, key, cfg.get_value(META, key))
	for sec in cfg.get_sections():
		if sec == META:
			continue
		for key in cfg.get_section_keys(sec):
			out.set_value(sec, key, cfg.get_value(sec, key))
	return out


## 확인 글: [meta] checksum을 뺀 모든 칸·값 (순서대로)의 sha256.
static func checksum(cfg: ConfigFile) -> String:
	var parts := PackedStringArray()
	for sec in cfg.get_sections():
		for key in cfg.get_section_keys(sec):
			if sec == META and key == SUM_KEY:
				continue
			parts.append("%s/%s=%s" % [sec, key, var_to_str(cfg.get_value(sec, key))])
	return "\n".join(parts).sha256_text()


## 읽어서 멀쩡하면 ConfigFile, 아니면 null (없음·문법 오류·확인 글 다름·확인 글 없는 빈 파일).
## legacy: 확인 글 없는 옛 저장을 받을지 (본·백업만. 임시 파일은 늘 이 판이 쓴 것이라 확인 글이 있어야 한다).
static func _parse(path: String, legacy: bool = true) -> ConfigFile:
	if not FileAccess.file_exists(path):
		return null
	var c := ConfigFile.new()
	if c.load(path) != OK:
		return null
	if not c.has_section_key(META, SUM_KEY):
		if not legacy:
			return null
		for sec in c.get_sections():
			if sec == META:
				continue  # 옛 저장 (확인 글 전): [meta] 밖 값이 하나라도 있어야 (아무 글이나 빈 설정으로 읽히는 것, 버전 칸만 남은 잘린 파일을 거른다)
			if not c.get_section_keys(sec).is_empty():
				return c
		return null
	return c if str(c.get_value(META, SUM_KEY)) == checksum(c) else null
