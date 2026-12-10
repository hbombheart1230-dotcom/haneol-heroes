class_name DefeatLesson
extends RefCounted
## 지난 판의 가르침 (사용자 결정 2026-12-01, build/plan/progression_design.md 4장): 판에서 지면 다음 판 맨 처음
## (첫 물결 전)에 강화 패를 고른다. 2026-12-04 사용자 "유저가 고르게 — 안 받고 깨고 싶을 수도, 계속 죽으면 몇 장까지":
## - 연달아 질수록 장 수가 는다 (RunConfig.lesson_cards: 1패 1장, 2연패 2장, 3연패 이상 3장). 이기면 0으로.
## - 영웅·전장·난이도마다 따로 센다 (key). 받아도 연패 수는 그대로 (다음에 또 지면 하나 더).
## - 판 시작 전에 묻는다 (LessonAsk, 사용자 "패를 받으시겠습니까? 몇 장 받을지도"): '받지 않기'·'1장'…'받을 수 있는 수장'.
##   안 받고 이긴 key는 GameSettings.lesson_skip_wins에 기록만 (지금 화면엔 안 띄움).
## - 조작 안내 판은 세지도 주지도 않는다. 시뮬·자동 플레이는 늘 다 받는다 (LessonAsk.auto_take_all).
## 저장: GameSettings.lesson_heroes에 "영웅|전장|난이도=연패 수" 줄 (예전 저장의 영웅 id만 있는 줄 = 다음 판에 1장만 주고, 연패로 잇지 않음).
## 시험·도구가 lesson_heroes를 비우면 모두 사라진다 (예전과 같은 손잡이).

## 패 화면·물음 위 한 줄, 물음, 안 받기 단추 글.
const HEADLINE := "지난 판의 가르침"
const QUESTION := "패를 받으시겠습니까?"
const NO_LABEL := "받지 않기"


static func key(hero: StringName, stage: StringName, difficulty: int) -> String:
	return "%s|%s|%d" % [hero, stage, maxi(difficulty, 0)]


## 그 key의 연패 수 (없으면 0).
static func streak(k: String) -> int:
	var i := _find(k)
	return int(GameSettings.lesson_heroes[i].get_slice("=", 1)) if i >= 0 else 0


## 판 끝: 지면 연패 +1, 이기면 지움 (안 받고 이겼으면 기록). 조작 안내 판은 건드리지 않는다.
static func record(k: String, won: bool, tutorial_run: bool, skipped: bool = false) -> void:
	if k == "" or k.begins_with("|") or tutorial_run:
		return
	# 예전 저장 줄(영웅 id만, 어느 전장·난이도의 패인지 모름)은 이어 세지 않고 지운다 — 연패 = 이 전장·난이도에서 죽은 수
	# (사용자 15판 "2번 죽었는데 3장": 14에서 남은 1패가 15의 연패에 더해져 하나 많던 것).
	var s := streak(k)
	_drop(k)
	if won:
		if skipped and s > 0 and not GameSettings.lesson_skip_wins.has(k):
			GameSettings.lesson_skip_wins.append(k)
		return
	GameSettings.lesson_heroes.append("%s=%d" % [k, s + 1])


## 판 시작에 줄 패 수: 연패 수에 맞는 table 칸 (넘으면 마지막 칸 = 상한, 비면 1장). 조작 안내 판이면 0 (기록은 남김).
static func cards(k: String, tutorial_run: bool, table: PackedInt32Array) -> int:
	if k == "" or tutorial_run:
		return 0
	var s := maxi(streak(k), 1 if _legacy(k) >= 0 else 0)
	if s <= 0:
		return 0
	return 1 if table.is_empty() else maxi(table[mini(s, table.size()) - 1], 0)


static func _find(k: String) -> int:
	var head := k + "="
	for i in GameSettings.lesson_heroes.size():
		if GameSettings.lesson_heroes[i].begins_with(head):
			return i
	return -1


## 예전 저장 줄 (영웅 id만): 그 영웅의 key면 1패로 본다.
static func _legacy(k: String) -> int:
	return GameSettings.lesson_heroes.find(k.get_slice("|", 0))


static func _drop(k: String) -> void:
	var i := _find(k)
	if i >= 0:
		GameSettings.lesson_heroes.remove_at(i)
	var j := _legacy(k)
	if j >= 0:
		GameSettings.lesson_heroes.remove_at(j)
