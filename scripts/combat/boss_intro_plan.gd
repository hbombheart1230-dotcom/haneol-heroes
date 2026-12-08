class_name BossIntroPlan
extends RefCounted
## 등장 소개를 띄울지·얼마나 길게 (순수 계산, BossIntroCard가 쓴다).
## 처음 보는 적이면 원화·칭호·대사 전부 (first_time), 본 적 있으면 이름만 짧게 (seen_time).
## 시뮬·headless 시험은 건너뛴다 (판 시각 시계가 걸려 있거나 그리는 화면이 없을 때): 봇 판이 달라지지 않게.

## 본 기록 열쇠 (GameSettings.tips_seen에 같이 둔다: 저장 칸을 새로 만들지 않으려고).
static func seen_key(id: StringName) -> String:
	return "intro:%s" % id


## 소개 자료가 있으면 띄운다 (우두머리·중간 우두머리, 어려움·지옥 '떠도는 적장' 손님 정예 — 손님은 생성 때 meta &"stage_guest").
static func has_intro(d: EnemyData) -> bool:
	return d != null and d.intro != null


## 띄울 수 있는 판인가: 시뮬(GameTime.clock)·headless에서는 끈다.
static func live() -> bool:
	return not GameTime.clock.is_valid() and DisplayServer.get_name() != "headless"


static func is_seen(id: StringName, seen: PackedStringArray) -> bool:
	return seen.has(seen_key(id))


## 카드 길이(실제 초): 무리 가운데 하나라도 처음이면 처음 길이.
static func length(ids: Array, seen: PackedStringArray, feel: BossIntroFeel) -> float:
	for id in ids:
		if not is_seen(StringName(id), seen):
			return feel.first_time
	return feel.seen_time


## 카드 동안 영웅 무적 (게임 초): 느린 시간 동안 흐르는 게임 시간 + 여유.
static func invuln(real_len: float, feel: BossIntroFeel) -> float:
	return real_len * feel.slow_scale + feel.invuln_pad


## 무리 대사: 대사가 있는 첫 소개.
static func group_line(intros: Array) -> String:
	for i in intros:
		var bi := i as BossIntroData
		if bi and bi.line != "":
			return bi.line
	return ""
