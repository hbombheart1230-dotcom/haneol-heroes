class_name Josa
extends RefCounted
## 한국어 조사 고르기 (앞 낱말 끝 글자 받침): 을/를, 으로/로. 한글이 아닌 끝 글자는 받침 없음으로 본다. 영어 화면이면 빈 글.


static func _final(word: String) -> int:
	if word.is_empty():
		return 0
	var c := word.unicode_at(word.length() - 1)
	if c < 0xAC00 or c > 0xD7A3:
		return 0
	return (c - 0xAC00) % 28  # 0 = 받침 없음, 8 = ㄹ


## 은/는.
static func eun(word: String) -> String:
	if Loc.english:
		return ""
	return "은" if _final(word) != 0 else "는"


static func reul(word: String) -> String:
	if Loc.english:
		return ""  # 영어엔 조사가 없다
	return "을" if _final(word) != 0 else "를"


## 으로/로: 받침이 없거나 ㄹ이면 '로'.
static func ro(word: String) -> String:
	if Loc.english:
		return ""
	var f := _final(word)
	return "로" if f == 0 or f == 8 else "으로"
