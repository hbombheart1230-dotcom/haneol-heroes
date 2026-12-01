class_name SaveMigration
extends RefCounted
## 저장 파일(user://settings.cfg)의 버전 칸과 옮기기 자리.
## 파일 안 [meta] save_version: 없으면 0 (이 칸을 넣기 전의 모든 저장). 읽을 때와 쓸 때 migrate가 한 칸씩 올린다.
##
## 저장 모양을 바꿀 때 (0.5에서 전장 번호를 바꾸는 일 등):
##   1. CURRENT를 1 올린다.
##   2. _step의 match에 `옛 버전: 옮기는 함수` 한 줄을 더한다 (전장 이름이 바뀌면 rename_stages에 새 표를 넘긴다).
##   3. tests/test_save_migration.gd에 그 버전의 옛 파일 시험을 더한다.
## 옮기기는 같은 일을 두 번 해도 결과가 같게 (중복 이름 합치기 포함) 짠다.

const CURRENT := 1
const META := "meta"
const KEY := "save_version"

## 0 → 1에서 바꿀 전장 이름 (옛 id → 새 id). 지금은 바뀐 이름이 없다 (0.5 새 전장은 이긴 적 없는 칸이라 저장에 없다).
const V1_STAGE_RENAMES := {}


## 이 파일이 가진 버전 (칸이 없으면 0, 망가진 값은 0).
static func version_of(cfg: ConfigFile) -> int:
	return maxi(0, int(cfg.get_value(META, KEY, 0)))


## 저장을 CURRENT까지 옮기고 버전 칸을 적는다. 돌려주는 값은 옮긴 뒤 버전.
## 더 새 버전의 저장(이 판보다 나중 것)은 건드리지 않는다: 옛 판이 새 저장을 읽을 때 망가뜨리지 않으려고.
static func migrate(cfg: ConfigFile) -> int:
	var v := version_of(cfg)
	if v > CURRENT:
		return v
	while v < CURRENT:
		_step(cfg, v)
		v += 1
	cfg.set_value(META, KEY, CURRENT)
	return v


## 버전 from → from + 1.
static func _step(cfg: ConfigFile, from: int) -> void:
	match from:
		0:
			rename_stages(cfg, V1_STAGE_RENAMES)


## 저장 안의 전장 id를 표(옛 → 새)대로 바꾼다. 이긴 전장 목록, 영웅별 이긴 전장, 난이도별 이긴 전장, 기록, 고른 전장.
static func rename_stages(cfg: ConfigFile, renames: Dictionary) -> void:
	if renames.is_empty():
		return
	cfg.set_value("game", "stage_id", _renamed(str(cfg.get_value("game", "stage_id", "")), renames))
	cfg.set_value("game", "cleared_stages", _rename_list(cfg.get_value("game", "cleared_stages", PackedStringArray()), renames))
	for key in ["hero_cleared", "level_cleared"]:
		var d: Dictionary = cfg.get_value("game", key, {})
		for k in d.keys():
			d[k] = _rename_list(d[k], renames)
		cfg.set_value("game", key, d)
	var records: Dictionary = cfg.get_value("game", "stage_records", {})
	var out := {}
	for k in records.keys():
		var parts := str(k).split("/", true, 1)
		var nk: String = str(k) if parts.size() < 2 else "%s/%s" % [parts[0], _renamed(parts[1], renames)]
		out[nk] = _merge_record(out[nk], records[k]) if out.has(nk) else records[k]
	cfg.set_value("game", "stage_records", out)


static func _renamed(id: String, renames: Dictionary) -> String:
	return str(renames.get(id, id))


## 이름을 바꾼 뒤 같은 전장이 두 번 나오면 하나로 (순서는 처음 나온 대로).
static func _rename_list(list: Variant, renames: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for id in PackedStringArray(list):
		var n := _renamed(id, renames)
		if not out.has(n):
			out.append(n)
	return out


## 기록 합치기: 더 높은 경지, 더 빠른 이긴 시간 (0 = 아직 못 이김).
static func _merge_record(a: Dictionary, b: Dictionary) -> Dictionary:
	var ta := float(a.get("time", 0.0))
	var tb := float(b.get("time", 0.0))
	var t := ta if tb <= 0.0 else (tb if ta <= 0.0 else minf(ta, tb))
	return {"level": maxi(int(a.get("level", 0)), int(b.get("level", 0))), "time": t}
