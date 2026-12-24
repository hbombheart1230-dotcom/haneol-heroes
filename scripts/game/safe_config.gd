class_name SafeConfig
extends RefCounted
## 저장 파일(ConfigFile)을 안전하게 쓰고 읽는다 (엔진 기본 ConfigFile·DirAccess만 씀). 설계 purchase_design_20-17.md 5절.
## 쓰기: [meta]와 확인 글(값 전부의 sha256)을 맨 앞에 두고 임시 파일(path.tmp)에 쓰고 → 다시 읽어 확인 → 지금 본 파일이
##   멀쩡하면 백업(path.bak)으로 복사 → 임시 파일을 제자리로 옮긴다 (안드로이드 rename은 한 번에 바뀐다).
##   옮기기가 안 되면 백업이 확실할 때만 임시 파일을 본 파일 위에 복사한다. 본 파일을 읽을 수 없으면(열기 오류) 쓰지 않는다.
## 읽기: 파일 상태를 넷으로 가른다 — 없음 · 멀쩡 · 깨짐(문법 오류·확인 글 다름·빈 것) · 못 읽음(열기 오류 등, 내용은 모름).
##   못 읽음은 아무것도 옮기거나 지우지 않고 IO_ERROR (부르는 쪽은 이번 실행에 저장을 막는다).
##   깨짐만 .corrupt로 치운다 (이미 있으면 그것은 두고 .corrupt.1로). 본 파일이 없거나 깨졌으면 확인된 임시 파일 → 백업 순서로 살린다.
## 셋째 벌(path.old, 12-24): 쓰고 SETTLE_SEC가 지난 본 파일은 다음 저장 때 이름만 바꿔 여기 둔다. 본·백업은 저장 한 번에 함께 새로
##   쓰여, 전원이 갑자기 끊기면 (디스크에 내려가기 전) 둘 다 빌 수 있다. 셋째 벌은 내용을 다시 쓰지 않아 그때도 남는다.
## ConfigFile은 아무 글이나 오류 없이 읽기도 해서("garbage [[[" → 빈 설정) 확인 글로 거른다. 확인 글이 없는 옛 저장은
##   legacy를 허락한 파일(진행)에서만, [meta] 밖 값이 있을 때만 받는다. 구매 파일은 처음부터 확인 글을 썼으므로 허락하지 않는다.

enum Loaded { OK, MISSING, FROM_BACKUP, CORRUPT, FROM_TMP, IO_ERROR }
enum Probe { ABSENT, GOOD, BAD, UNREADABLE }

const META := "meta"
const SUM_KEY := "checksum"
## 이만큼(초) 지난 파일은 디스크에 다 내려간 것으로 본다 (리눅스의 늦은 쓰기는 보통 30초 안).
const SETTLE_SEC := 60


static func backup_path(path: String) -> String:
	return path + ".bak"


static func tmp_path(path: String) -> String:
	return path + ".tmp"


static func old_path(path: String) -> String:
	return path + ".old"


static func corrupt_path(path: String) -> String:
	return path + ".corrupt"


static func corrupt_path2(path: String) -> String:
	return path + ".corrupt.1"


## cfg를 path에 안전하게 쓴다 (cfg에 확인 글을 적는다).
## [meta]를 맨 앞, 확인 글을 그 첫 줄로 쓴다: 잘린 파일은 확인 글이 남아 틀리거나(→ 깨짐) [meta] 밖 값이 없어(→ 깨짐),
## 확인 글 없는 옛 저장으로 잘못 받아들여지지 않는다.
static func save(cfg: ConfigFile, path: String) -> Error:
	var out := _meta_first(cfg)
	var probe := ConfigFile.new()  # 파일에 적힌 모양(실수 자릿수 등)으로 다시 읽은 값의 확인 글: 읽을 때와 같게
	probe.parse(out.encode_to_text())
	out.set_value(META, SUM_KEY, checksum(probe))
	cfg.set_value(META, SUM_KEY, out.get_value(META, SUM_KEY))
	if _probe(path)[0] == Probe.UNREADABLE:
		return ERR_FILE_CANT_READ  # 읽지 못한 것을 모르고 덮어쓰지 않는다
	var tmp := tmp_path(path)
	if _probe(path)[0] == Probe.ABSENT and _probe(tmp, false)[0] == Probe.GOOD:
		# 본 파일 없이 확인된 임시 파일만 있다 (지난번 옮기기 실패): 유일본이니 덮기 전에 백업으로 옮겨 둔다
		if DirAccess.copy_absolute(tmp, backup_path(path)) != OK or _probe(backup_path(path))[0] != Probe.GOOD:
			return ERR_FILE_CANT_WRITE
	var err := out.save(tmp)
	if err == OK and _parse(tmp, false) == null:
		err = ERR_FILE_CORRUPT  # 다 써지지 않았다 (공간 부족 등)
	if err != OK:
		DirAccess.remove_absolute(tmp)
		return err
	var backed := _parse(path) == null  # 본 파일이 없거나 깨졌으면 지킬 것이 없다
	if not backed:  # 직전 정상본만 백업으로 (깨진 것으로 좋은 백업을 덮지 않게)
		backed = DirAccess.copy_absolute(path, backup_path(path)) == OK and _parse(backup_path(path)) != null
	var aside := _settled(path) and DirAccess.rename_absolute(path, old_path(path)) == OK  # 셋째 벌 (새로 쓰지 않고 이름만)
	err = DirAccess.rename_absolute(tmp, path)
	if err != OK and aside:
		DirAccess.rename_absolute(old_path(path), path)  # 옛 본을 제자리로
	if err != OK:  # 옮기기가 안 됨: 백업이 확실할 때만 본 파일 위에 복사 (아니면 옛 본을 그대로 두고 실패)
		err = DirAccess.copy_absolute(tmp, path) if backed else err
		if err == OK and _parse(path) == null:
			err = ERR_FILE_CORRUPT
		if err == OK:
			DirAccess.remove_absolute(tmp)
		# 옮기기·복사 다 실패: 확인된 임시 파일을 남긴다 (본 파일이 없으면 다음 시작 때 복구 후보, astra 20.17 빌드)
	return err


## 멀쩡한 본 파일이 쓰인 지 오래됐나 (시계를 뒤로 돌린 폰은 오래된 것으로).
static func _settled(path: String) -> bool:
	if _parse(path) == null:
		return false
	var age := int(Time.get_unix_time_from_system()) - int(FileAccess.get_modified_time(path))
	return age < 0 or age >= SETTLE_SEC


## path를 읽는다: [ConfigFile, Loaded]. 실패해도 빈 ConfigFile을 돌려준다.
## restore = false: 백업을 본 파일 자리로 복사하지 않는다 (구매처럼 백업을 그대로 믿으면 안 되는 것. 부르는 쪽이 고친 것을 새로 쓴다).
## legacy = false: 확인 글 없는 파일을 받지 않는다.
static func read(path: String, restore: bool = true, legacy: bool = true) -> Array:
	var main: Array = _probe(path, legacy)
	match main[0]:
		Probe.GOOD:
			return [main[1], Loaded.OK]
		Probe.UNREADABLE:
			return [ConfigFile.new(), Loaded.IO_ERROR]
	# 확인된 임시 파일이 가장 새것 (옮기는 도중·본 파일 위 복사 도중 꺼짐): 백업보다 먼저, 백업을 못 읽어도 쓴다
	var half: Array = _probe(tmp_path(path), false)
	if half[0] == Probe.UNREADABLE:
		return [ConfigFile.new(), Loaded.IO_ERROR]  # 더 새것일 수 있다: 아무것도 옮기지 않는다
	if half[0] == Probe.GOOD:
		if main[0] == Probe.BAD:
			_set_aside(path)
		DirAccess.rename_absolute(tmp_path(path), path)  # 못 옮겨도 그 내용을 쓴다 (다음 저장이 새로 쓴다)
		return [half[1], Loaded.FROM_TMP]
	var from := backup_path(path)
	var bak: Array = _probe(from, legacy)
	if bak[0] == Probe.ABSENT or bak[0] == Probe.BAD:  # 백업도 없거나 비었다 (전원 끊김): 한참 전의 셋째 벌
		from = old_path(path)
		bak = _probe(from, legacy)
	if bak[0] == Probe.UNREADABLE:
		return [ConfigFile.new(), Loaded.IO_ERROR]  # 살릴 수 있는지 모른다: 아무것도 옮기지 않는다
	if main[0] == Probe.ABSENT:
		if bak[0] == Probe.GOOD:  # 본 파일만 없어짐 (지난번에 깨진 본을 치운 뒤 꺼짐 등)
			if restore:
				DirAccess.copy_absolute(from, path)
			return [bak[1], Loaded.FROM_BACKUP]
		return [ConfigFile.new(), Loaded.MISSING]
	_set_aside(path)  # 깨진 본 파일은 따로 둔다 (다음 저장이 덮어쓰지 않게)
	if bak[0] == Probe.GOOD:
		if restore:
			DirAccess.copy_absolute(from, path)  # 다음 실행도 이 백업을 본 파일로 읽게
		return [bak[1], Loaded.FROM_BACKUP]
	return [ConfigFile.new(), Loaded.CORRUPT]


## 깨진 본 파일을 .corrupt로 (이미 있으면 그 첫 것은 두고 .corrupt.1로).
static func _set_aside(path: String) -> void:
	var to := corrupt_path(path)
	if FileAccess.file_exists(to):
		to = corrupt_path2(path)
		DirAccess.remove_absolute(to)
	DirAccess.rename_absolute(path, to)


## 시험 정리: 본·임시·백업·깨진 파일 모두 지운다.
static func remove_all(path: String) -> void:
	for p in [path, tmp_path(path), backup_path(path), old_path(path), corrupt_path(path), corrupt_path2(path)]:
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


## 읽어서 멀쩡하면 ConfigFile, 아니면 null.
static func _parse(path: String, legacy: bool = true) -> ConfigFile:
	return _probe(path, legacy)[1]


## 파일 상태: [Probe, ConfigFile 또는 null]. 깨짐 = 문법 오류·확인 글 다름·확인 글 없는 빈 것(·legacy 아님).
## 못 읽음 = 있는데 열지 못함 (권한·입출력 오류·폴더 등): 내용이 깨졌는지 모른다.
static func _probe(path: String, legacy: bool = true) -> Array:
	if DirAccess.dir_exists_absolute(path):
		return [Probe.UNREADABLE, null]
	if not FileAccess.file_exists(path):
		return [Probe.ABSENT, null]
	var c := ConfigFile.new()
	if c.load(path) != OK:  # 열리는데 못 읽었으면 내용이 깨진 것, 열리지도 않으면 못 읽음
		return [Probe.BAD if FileAccess.open(path, FileAccess.READ) != null else Probe.UNREADABLE, null]
	if not c.has_section_key(META, SUM_KEY):
		if legacy and _legacy_whole(c):
			return [Probe.GOOD, c]  # 옛 저장 (확인 글 전)
		return [Probe.BAD, null]
	if str(c.get_value(META, SUM_KEY)) != checksum(c):
		return [Probe.BAD, null]
	return [Probe.GOOD, c]


## 옛 저장 (확인 글 전, 20.16까지)이 잘리지 않았나: 진행 핵심 칸이 다 있어야 (astra 20.17 빌드 — 설정 한 줄만 남은 잘린 파일을 받지 않음).
## 0.4.1(첫 배포, 11-26)부터 저장은 이 칸들을 늘 함께 썼다. legacy로 읽는 것은 진행 파일뿐 (구매 파일은 legacy = false).
const LEGACY_NEED := [["game", "cleared_stages"], ["game", "hero_clears"], ["game", "stage_records"]]


static func _legacy_whole(c: ConfigFile) -> bool:
	for k: Array in LEGACY_NEED:
		if not c.has_section_key(k[0], k[1]):
			return false
	return true
