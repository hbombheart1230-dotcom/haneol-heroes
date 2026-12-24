class_name DefeatHint
extends RefCounted
## 쓰러졌을 때 결과 화면 안내 줄 (순수 규칙). 무엇에 맞았나, 다시 하면 먼저 받는 패, 그리고 "같이 싸우기를 한 번도 안 불렀다":
## 원정에서 주인 영웅을 부를 수 있었는데 안 부르고 쓰러졌으면 다시 데려오는 두 줄.


## offered: 이 판에 같이 싸우기 단추가 있었나 (원정), used: 한 번이라도 불렀나, home_name: 주인 영웅 이름.
static func summon_lines(offered: bool, used: bool, home_name: String) -> PackedStringArray:
	if not offered or used or home_name == "":
		return PackedStringArray()
	return PackedStringArray([Loc.t("이번엔 %s%s 부르지 못했습니다") % [Loc.t(home_name), object_particle(home_name)], "오른쪽 아래 둥근 단추를 누르면 같이 싸웁니다"])


## 진 판 한 줄: 다시 하면 첫 물결 전에 고르는 패 수 (DefeatLesson). 0장이면 빈 글.
static func lesson_line(cards: int) -> String:
	return Loc.t("다시 하면 패 %d장을 먼저 받을 수 있습니다") % cards if cards > 0 else ""


## 진 판 안내 줄들의 글자 크기와 아랫줄 자리 (결과 판 위 끝부터 px): 단추(370)에 닿지 않게, 셋이면 좁힌다 (많아야 셋).
static func row_y(i: int, n: int) -> float:
	return 292.0 + 36.0 * i if n <= 2 else 282.0 + (60.0 / (n - 1)) * i


const CAUSE_LABELS := {&"contact": "몸으로 부딪힌 적", &"arrow": "날아온 화살", &"attack": "적의 예고된 공격",
	&"mark": "우두머리가 깐 예고", &"lane": "함포 띠", &"fire": "불길", &"poison": "독 늪"}


## "가장 많이 맞은 것" 한 줄 (한 번도 안 맞았거나 모르는 원인이면 빈 글).
static func cause_line(log: HitLog) -> String:
	if log == null or log.total <= 0:
		return ""
	var top := log.top()
	if not CAUSE_LABELS.has(top):
		return ""
	return Loc.t("가장 많이 맞은 것: %s (%d회)") % [Loc.t(CAUSE_LABELS[top]), log.counts[top]]


## "마지막 한 방" 한 줄 (쓰러뜨린 원인, 16.1 "죽는 게 연결이 안 돼"). 모르는 원인이면 빈 글.
static func final_line(log: HitLog) -> String:
	if log == null or not CAUSE_LABELS.has(log.final_cause):
		return ""
	return Loc.t("마지막 한 방: %s") % Loc.t(CAUSE_LABELS[log.final_cause])


## 목적격 조사: 마지막 글자에 받침이 있으면 을, 없으면 를 (한글이 아니면 를).
static func object_particle(word: String) -> String:
	if Loc.english:
		return ""
	if word == "":
		return "를"
	var code := word.unicode_at(word.length() - 1)
	if code < 0xAC00 or code > 0xD7A3:
		return "를"
	return "을" if (code - 0xAC00) % 28 != 0 else "를"
