class_name PilsalTell
extends RefCounted
## 필살의 두 얼굴을 한 곳에서 (PilsalTellData, 열두 대장 공통): BossPilsalAnswer.start가 걸릴 때 부른다.
##   꺾을 수 있는 필살 (답 창이 선 큰 것) → big: 하늘·둘레 어두워짐 (BossPilsalSky) + 몸 가장자리 금빛 테 (PilsalBodyGold) + 띠 글 '꺾어라!' (+ 할 일 글).
##   그냥 필살 (작은 것) → small: 어두워지지 않음 · 이름 외침 없음 · 띠 글 '피하라!'만. 셈·범위는 PilsalRange 그대로.
## 겉모습만 (판정·횟수·피해·시간은 안 바뀜). PLAIN은 사슬이 끝날 때까지 남아 마지막 칼 예고에도 하늘이 안 오른다.

const PLAIN := &"pilsal_plain"
const DATA: PilsalTellData = preload("res://data/feel/pilsal_tell.tres")


static func plain(e: Enemy) -> bool:
	return e != null and is_instance_valid(e) and e.has_meta(PLAIN)


static func small(e: Enemy) -> void:
	e.set_meta(PLAIN, true)
	BigBeatCueView.stagger(e, DATA.dodge_word, DATA.dodge_secs, DATA.word_px, 0.2)


## 이미 '꺾어라!' 띠가 떠 있으면 (창을 열며 할 일 글과 같이) 그대로 둔다.
static func big(e: Enemy) -> void:
	e.remove_meta(PLAIN)
	BossPilsalSky.rise(e)
	PilsalBodyGold.make(e)
	var v := BigBeatCueView.of(e)
	if v == null or not v.gold_first:
		word(e, PackedStringArray(), DATA.word_secs, DATA.word_px)


## 띠 글: 금빛 '꺾어라!' + 그 아래 줄들 (할 일 글·남은 수).
static func word(e: Enemy, parts: PackedStringArray, secs: float, px: int) -> void:
	BigBeatCueView.stagger(e, lines(parts), secs, px, 0.2, true)


## 순수: 첫 줄 '꺾어라!' + 옮긴 줄들 (빈 줄은 뺌).
static func lines(parts: PackedStringArray) -> String:
	var out := PackedStringArray([Loc.t(DATA.break_word)])
	for s in parts:
		if s != "":
			out.append(Loc.t(s))
	return "\n".join(out)


## 사슬 끝·접힘 (BossPilsalAnswer.clear).
static func clear(e: Enemy) -> void:
	e.remove_meta(PLAIN)
