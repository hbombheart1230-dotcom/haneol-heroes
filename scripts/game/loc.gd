class_name Loc
extends RefCounted
## 화면 글 언어 (엔진 기본 TranslationServer + gettext PO, 새 애드온 없음).
## 한국어 원문이 곧 열쇠(msgid)다: 한국어일 때는 번역을 아예 거치지 않아 화면 글이 원문과 한 글자도 다르지 않다.
## 영어일 때만 data/i18n/en/*.po를 엔진에 얹고 locale을 en으로 둔다. 번역이 없는 글은 원문 그대로 나온다.
## 화면 글은 UiStyle.text·SteppedText 등 그리는 길목에서 t()를 한 번 지난다.
## 조립하는 글("처치 %d" % n)은 조립 전에 틀을 t()로 옮긴다 (조립된 글은 열쇠가 아니다).

const KO := "ko"
const EN := "en"
## 패의 큰 말 (UpgradeDef.word): 칭호 "한 번 더"(Faster Still)와 패 "한 번 더"(Once more)는 다른 말이다.
const CARD := &"card"
const EN_DIR := "res://data/i18n/en"

## 촬영·시험용: 환경 변수 HH_LANG=en이면 처음부터 영어 (폰에서는 비어 있음).
const ENV := "HH_LANG"
## 지금 영어인지 (한국어면 t()가 받은 글을 그대로 돌려준다).
static var english: bool = OS.get_environment(ENV) == EN
static var _added: Array[Translation] = []


## 화면에 그릴 글. 한국어면 그대로, 영어면 번역 (없으면 그대로).
## ctx = 뜻이 갈리는 자리 (PO의 msgctxt, 예: CARD). 그 자리 번역이 따로 없으면 보통 번역.
static func t(s: String, ctx: StringName = &"") -> String:
	if not english or s == "":
		return s
	if _added.is_empty():
		apply(EN)  # HH_LANG=en으로 시작했을 때 처음 한 번 번역을 얹는다
	if ctx != &"":
		var own := String(TranslationServer.translate(s, ctx))
		if own != s:
			return own
	return String(TranslationServer.translate(s))


## 언어를 바꾼다 ("ko"·"en"; 그 밖은 한국어).
static func apply(code: String) -> void:
	if OS.get_environment(ENV) != "":
		code = OS.get_environment(ENV)  # 촬영·시험이 정한 언어가 저장된 설정보다 앞선다
	english = code == EN
	if english and _added.is_empty():
		for p in po_files():
			var tr := load(p) as Translation
			if tr:
				TranslationServer.add_translation(tr)
				_added.append(tr)
	elif not english:
		for tr in _added:
			TranslationServer.remove_translation(tr)
		_added.clear()
	TranslationServer.set_locale(EN if english else KO)


## 처음 켤 때 미리 골라 둘 언어: 기기 언어가 한국어면 한국어, 아니면 English.
static func default_for(os_language: String) -> String:
	return KO if os_language.to_lower().begins_with(KO) else EN


static func po_files() -> PackedStringArray:
	var out := PackedStringArray()
	for f in DirAccess.get_files_at(EN_DIR):
		if f.ends_with(".po"):
			out.append(EN_DIR.path_join(f))
	out.sort()
	return out
