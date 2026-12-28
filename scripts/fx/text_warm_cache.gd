class_name TextWarmCache
extends RefCounted
## 판 시작 글 목록 (TextWarm.texts)을 처음 한 번 센 뒤 user:// 파일에 적어 두고 다음 판부터 읽는다 (32 시작 멈칫:
## 패 카드 글 폭·우두머리 글 세기가 순수 계산인데 PC에서 합쳐 ~1초, 늘 같은 결과). 목록 = [글꼴, 글, px, 테두리 px].
## 열쇠 = 스키마 + 영웅 + 전장 + 화면 폭 + 언어 + 앱 버전 + 패 글 내용 지문 + 느린 몫(패 카드·우두머리 글)을 뺀 나머지 글(기술 이름·물결 제목·크기)의 지문 + 우두머리 이름 목록
## (내보낸 판은 .tres가 .remap이라 파일 지문은 빈 값). 파일 이름은 영웅·전장·폭·언어만이라 새 판이 같은 파일을 덮어쓴다.
## 파일이 없거나 깨졌거나 열쇠가 다르거나 글꼴이 둘 밖이면 그냥 센다. 패 카드 글 폭이 기대는 카드 크기·글꼴 상수만 바뀌면 열쇠가 안 변하니 그때는 SCHEMA를 올린다.
## 우두머리 기술 글만 바뀐 새 빌드는 열쇠가 안 변한다: 빌드마다 application/config/version을 올리거나 SCHEMA를 올릴 것.
## 틀린 목록이 남아도 예열 글자가 모자라 첫 글자 그릴 때 잠깐 멈칫할 뿐이다 (그림·동작은 목록에 안 기댄다).

const DIR := "user://text_warm"
## 목록 모양이 바뀌면 올린다.
const SCHEMA := 1
static var dir: String = DIR
static var enabled: bool = true
static var hits: int = 0


## 열쇠 (같은 판·영웅·폭·언어·글이면 늘 같다).
static func key_of(hero: HeroData, stage: StageTheme, view_w: float) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for pool: UpgradePool in [hero.major_pool, hero.upgrade_pool]:
		if pool == null:
			continue
		for u in pool.upgrades:
			parts.append("%s|%s|%s|%s|%s|%s|%s|%s" % [u.id, u.title, u.description, u.line, u.word, u.top_word, u.top_description, u.who])
	var rest := TextWarm.texts(hero, stage, view_w, true)  # 느린 몫(패 카드·우두머리 글)만 뺀 나머지(기술 이름·물결 제목·글자 크기 등, ~30ms)의 지문
	var rest_ids := PackedStringArray()
	for b: Variant in TextWarm.bosses(stage):  # 우두머리는 이름 목록만 (그 글 자체를 세면 캐시 이득이 사라진다)
		rest_ids.append(String((b as Object).get(&"id")) if b is Object else "")
	for t: Array in rest:
		rest_ids.append("%s|%s|%s" % [t[1], t[2], t[3]])
	return "%d|%s|%s|%d|%s|%s|%d" % [SCHEMA, hero.id, stage.id, int(view_w), TranslationServer.get_locale(),
		ProjectSettings.get_setting("application/config/version", ""), "\n".join(parts).hash() ^ "\n".join(rest_ids).hash()]


static func file_of(key: String) -> String:
	var p := key.split("|")  # 파일 이름은 영웅·전장·폭·언어만: 새 판·새 글 지문은 같은 파일을 덮어쓴다 (옛 파일이 폰에 쌓이지 않게). 버전·지문은 안의 "key"로 견준다.
	return "%s/%s_%s_%s_%s.dat" % [dir, p[1], p[2], p[3], p[4]]


## 저장된 목록 (없거나 깨졌으면 null).
static func load_rows(key: String) -> Variant:
	var path := file_of(key)
	if not enabled or not FileAccess.file_exists(path):
		return null
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null or f.get_length() < 8 or f.get_32() != f.get_length() - 4:  # store_var는 길이 4바이트를 앞에 붙인다: 안 맞으면 깨진 파일 (get_var가 오류 줄을 찍지 않게)
		return null
	f.seek(0)
	var d: Variant = f.get_var(false)
	if not (d is Dictionary) or String((d as Dictionary).get("key", "")) != key:
		return null
	var rows: Variant = (d as Dictionary).get("rows")
	if not (rows is Array):
		return null
	var out: Array = []
	for r: Variant in rows:
		if not (r is Array) or (r as Array).size() != 4 or not ((r as Array)[0] is int) or not ((r as Array)[1] is String):
			return null
		var font: Font = UiStyle.TITLE_FONT if int((r as Array)[0]) == 0 else UiStyle.BODY_FONT
		out.append([font, (r as Array)[1], (r as Array)[2], (r as Array)[3]])
	return out


## 목록을 적는다 (임시 파일에 쓰고 바꿔 끼운다: 쓰다 끊겨도 깨진 파일이 남지 않는다). 글꼴이 TITLE·BODY가 아닌 줄이 있으면 적지 않는다 (false).
static func save_rows(key: String, rows: Array) -> bool:
	if not enabled:
		return false
	var packed: Array = []
	for r: Array in rows:
		if r[0] != UiStyle.TITLE_FONT and r[0] != UiStyle.BODY_FONT:
			return false
		packed.append([0 if r[0] == UiStyle.TITLE_FONT else 1, r[1], r[2], r[3]])
	DirAccess.make_dir_recursive_absolute(dir)
	var path := file_of(key)
	var f := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if f == null:
		return false
	f.store_var({"key": key, "rows": packed}, false)
	f.close()
	return DirAccess.rename_absolute(path + ".tmp", path) == OK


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
