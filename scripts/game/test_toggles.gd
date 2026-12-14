class_name TestToggles
extends RefCounted
## 손맛 비교 스위치 (18.1, 시험판만): data/feel/test_toggles.tres의 후보마다 고른 값을 판 시작에 자원에 넣는다.
## 후보에 parts(칸 목록)가 있으면 묶음: 차례 하나로 여러 자원 칸을 함께 바꾼다 (칸마다 values가 후보 values와 같은 차례).
## 고른 차례는 GameSettings.test_toggles(id → 차례)에 저장. 기본 차례면 처음 값(자원 파일 값)으로 되돌린다.
## Play 빌드(디버그 아님)·headless는 enabled()가 거짓 → 화면에 없고 apply도 아무것도 안 한다.

const PATH := "res://data/feel/test_toggles.tres"

## 시험용: 다른 목록.
static var data_override: TestTogglesData = null
## (자원 경로, prop) → 처음 값 — 기본으로 되돌릴 때.
static var _orig := {}
## 고친 자원을 붙잡아 둔다: 아무도 안 쥔 자원은 풀려서 다음 load가 파일 값으로 새로 읽는다 (아직 안 고른 영웅의 자원 등).
static var _held := {}
## 이번 판에 실제로 넣은 값 (apply 때 찍음 — 판 중에 바꿔도 기록 머리 줄은 이 판 값).
static var applied_summary := "-"


static func enabled() -> bool:
	return HitRecordLog.enabled()


static func data() -> TestTogglesData:
	if data_override:
		return data_override
	return load(PATH) as TestTogglesData if ResourceLoader.exists(PATH) else null


static func items() -> Array[Dictionary]:
	var d := data()
	return d.items if d else ([] as Array[Dictionary])


## 고른 차례 (저장 없으면 기본).
static func chosen(it: Dictionary) -> int:
	var n: int = (it.get("values", []) as Array).size()
	return clampi(int(GameSettings.test_toggles.get(String(it.get("id", "")), int(it.get("default", 0)))), 0, maxi(n - 1, 0))


static func cycle(it: Dictionary) -> void:
	var n: int = (it.get("values", []) as Array).size()
	if n == 0:
		return
	GameSettings.test_toggles[String(it["id"])] = (chosen(it) + 1) % n
	GameSettings.save_settings()


## 값 글자 (기본이면 ' 기본').
static func value_text(it: Dictionary, i: int) -> String:
	var v: Variant = (it["values"] as Array)[i]
	if it.has("names"):  # 값마다 보일 이름 (예: 대장 크기 '지금 / 1배')
		return String((it["names"] as Array)[i]) + (" 기본" if i == int(it.get("default", 0)) else "")
	var s := str(roundi(v)) if v is float and is_equal_approx(v, roundf(v)) else short(v)
	if bool(it.get("pct", false)) and (v is float or v is int):
		s = "%d%%" % roundi(float(v) * 100.0)
	return s + (" 기본" if i == int(it.get("default", 0)) else "")


## 값 하나를 짧게: 비면 '끔', 자원이면 resource_name(없으면 파일 이름) — 자원을 통째로 갈아 끼우는 후보 (예: 칼 박힘 자원).
static func short(v: Variant) -> String:
	if v == null:
		return "끔"
	if v is bool:
		return "켬" if v else "끔"
	if v is Resource:
		var r := v as Resource
		return r.resource_name if r.resource_name != "" else r.resource_path.get_file().get_basename()
	return str(v)


## 판 시작 (MainWiring): 꺼져 있으면 아무것도 안 한다.
static func apply() -> void:
	if not enabled():
		return
	for it in items():
		_apply_one(it)
	applied_summary = summary()


static func _apply_one(it: Dictionary) -> void:
	var i := chosen(it)
	var is_default := i == int(it.get("default", 0))
	if it.has("parts"):  # 묶음 스위치 (예: 광개토 18.9 손맛): 값 차례마다 여러 자원 칸을 함께 바꾼다
		for part: Dictionary in it["parts"]:
			_set_one(part, is_default, i)
		return
	_set_one(it, is_default, i)


## 칸 하나 (res·prop·values): 기본이면 처음 값, 아니면 values[i].
static func _set_one(it: Dictionary, is_default: bool, i: int) -> void:
	var target_prop := _resolve(String(it.get("res", "")), String(it.get("prop", "")))
	if target_prop.is_empty():
		push_warning("TestToggles: 못 찾음 %s %s" % [it.get("res"), it.get("prop")])
		return
	var obj: Object = target_prop[0]
	var prop: StringName = target_prop[1]
	var key := "%s|%s" % [it.get("res"), it.get("prop")]
	if not _orig.has(key):
		_orig[key] = obj.get(prop)
	obj.set(prop, _orig[key] if is_default else (it["values"] as Array)[i])


## 시뮬·촬영용 (headless라 enabled()가 거짓이어도): id 후보를 차례 i로 넣는다. 고른 차례는 메모리에만 (저장은 부른 쪽이),
## 처음 값은 _orig에 남아 restore_all·기본 차례가 되돌린다 (시험은 after_test에서 restore_all + test_toggles 비움).
static func force(id: StringName, i: int) -> bool:
	for it in items():
		if StringName(it.get("id", &"")) == id:
			GameSettings.test_toggles[String(id)] = i
			_apply_one(it)
			return true
	return false


## [마지막 객체, 마지막 속성 이름] 또는 [] (길이 틀리면).
static func _resolve(res: String, prop: String) -> Array:
	if res == "" or prop == "" or not ResourceLoader.exists(res):
		return []
	var obj: Object = load(res)
	_held[res] = obj
	var parts := prop.split(":", false)
	for k in parts.size() - 1:
		obj = MetaRef.valid(obj.get(parts[k])) if obj else null  # 칸 속 자원 (풀렸을 수 있는 값은 as 대신 MetaRef)
	if obj == null or not (parts[-1] in obj):
		return []
	return [obj, StringName(parts[-1])]


## 기록 머리 줄용: 후보마다 id=값 (기본이면 값 뒤 *). 비교 판을 기록만 보고 가를 수 있게 전부 적는다.
static func summary() -> String:
	if not enabled():
		return "-"
	var out: PackedStringArray = []
	for it in items():
		var i := chosen(it)
		var v: Variant = (it["values"] as Array)[i]
		if it.has("parts") and it.has("names"):  # 묶음은 값(참·거짓) 대신 이름 (예: 18.9 / 지금)
			v = String((it["names"] as Array)[i])
		out.append("%s=%s%s" % [it["id"], v.resource_path.get_file().get_basename() if v is Resource else ("off" if v == null else str(v)),
			"*" if i == int(it.get("default", 0)) else ""])
	return ";".join(out) if not out.is_empty() else "-"


## 시험용: 모든 자원을 처음 값으로.
static func restore_all() -> void:
	for key: String in _orig:
		var p := key.split("|")
		var tp := _resolve(p[0], p[1])
		var o := MetaRef.valid(tp[0]) if not tp.is_empty() else null
		if o:
			o.set(tp[1], _orig[key])
	_orig.clear()
	_held.clear()
