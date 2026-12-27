class_name TextWarmCache
extends RefCounted
## 판 시작 글 목록 (TextWarm.texts)을 처음 한 번 센 뒤 user:// 파일에 적어 두고 다음 판부터 읽는다 (32 시작 멈칫:
## 패 카드 글 폭 세기가 순수 계산인데 PC에서 0.8~1.0초, 늘 같은 결과). 목록 = [글꼴, 글, px, 테두리 px].
## 열쇠 = 영웅 + 전장 + 화면 폭 + 언어 + 영웅 자료·프로젝트 파일 지문. 파일이 없거나 깨졌거나 열쇠가 다르거나 글꼴이 둘 밖이면 그냥 센다.
## 틀린 목록이 남아도 예열 글자가 모자라 첫 글자 그릴 때 잠깐 멈칫할 뿐이다 (그림·동작은 목록에 안 기댄다).

const FILE := "user://text_warm_cache.dat"
## 목록 모양이 바뀌면 올린다.
const SCHEMA := 1
static var path: String = FILE
static var enabled: bool = true
static var hits: int = 0


## 열쇠 (같은 판·영웅·폭·언어면 늘 같다).
static func key_of(hero: HeroData, stage: StageTheme, view_w: float) -> String:
	var hp: String = hero.resource_path if hero else ""
	return "%d|%s|%s|%d|%s|%s|%s" % [SCHEMA, hero.id if hero else "", stage.id if stage else "", int(view_w), TranslationServer.get_locale(), FileAccess.get_md5(hp) if hp != "" else "", FileAccess.get_md5("res://project.binary")]


## 저장된 목록 (없으면 null).
static func load_rows(key: String) -> Variant:
	if not enabled or not FileAccess.file_exists(path):
		return null
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	var d: Variant = f.get_var(false)
	if not (d is Dictionary) or not (d as Dictionary).has(key):
		return null
	var rows: Variant = (d as Dictionary)[key]
	if not (rows is Array):
		return null
	var out: Array = []
	for r: Variant in rows:
		if not (r is Array) or (r as Array).size() != 4 or not ((r as Array)[0] is int) or not ((r as Array)[1] is String):
			return null
		var font: Font = UiStyle.TITLE_FONT if int((r as Array)[0]) == 0 else UiStyle.BODY_FONT
		out.append([font, (r as Array)[1], (r as Array)[2], (r as Array)[3]])
	return out


## 목록을 적는다. 글꼴이 TITLE·BODY가 아닌 줄이 있으면 적지 않는다 (false).
static func save_rows(key: String, rows: Array) -> bool:
	if not enabled:
		return false
	var packed: Array = []
	for r: Array in rows:
		if r[0] != UiStyle.TITLE_FONT and r[0] != UiStyle.BODY_FONT:
			return false
		packed.append([0 if r[0] == UiStyle.TITLE_FONT else 1, r[1], r[2], r[3]])
	var all: Dictionary = {}
	if FileAccess.file_exists(path):
		var rf := FileAccess.open(path, FileAccess.READ)
		var old: Variant = rf.get_var(false) if rf else null
		if old is Dictionary:
			all = old
	if all.size() > 24:  # 판·영웅 조합이 쌓이면 비우고 다시 (파일이 커지지 않게)
		all.clear()
	all[key] = packed
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_var(all, false)
	return true


## 읽거나, 없으면 세고 적는다.
static func texts(hero: HeroData, stage: StageTheme, view_w: float) -> Array:
	if not enabled or hero == null or stage == null:
		return TextWarm.texts(hero, stage, view_w)
	var key := key_of(hero, stage, view_w)
	var got: Variant = load_rows(key)
	if got is Array:
		hits += 1
		return got
	var rows := TextWarm.texts(hero, stage, view_w)
	save_rows(key, rows)
	return rows
