class_name DefeatLesson
extends RefCounted
## 지난 판의 가르침 (사용자 결정 2026-12-01, build/plan/progression_design.md 4장): 판에서 지면 그 영웅의 다음 판 맨 처음
## (첫 물결 전)에 강화 패를 한 번 더 고른다. 다시 하기든 전장 목록에서 새로 시작하든, 전장은 상관없다.
## 쌓이지 않는다 (여러 번 져도 다음 판에 한 장), 이기면 사라진다.
## 조작 안내 판에서 져도 센다 (2026-12-03 사용자 "왜 첫 판에는 안 나와?"). 주는 것은 조작 안내가 돌지 않는 판에서만 (안내와 겹치지 않게).
## 진 표시는 GameSettings.lesson_heroes (영웅 id 목록, 저장 — 예전 저장엔 없어 빈 목록).

## 패 화면 위 한 줄.
const HEADLINE := "지난 판의 가르침"


## 판 끝: 지면 그 영웅에 진 표시 (이미 있으면 그대로 = 쌓이지 않음), 이기면 지움.
static func record(hero: StringName, won: bool) -> void:
	if hero == &"":
		return
	var i := GameSettings.lesson_heroes.find(String(hero))
	if won and i >= 0:
		GameSettings.lesson_heroes.remove_at(i)
	elif not won and i < 0:
		GameSettings.lesson_heroes.append(String(hero))


## 판 시작: 그 영웅에 진 표시가 있으면 지우고 true (패 한 장을 준다). 조작 안내 판이면 주지 않고 표시도 남긴다.
static func take(hero: StringName, tutorial_run: bool) -> bool:
	if hero == &"" or tutorial_run:
		return false
	var i := GameSettings.lesson_heroes.find(String(hero))
	if i < 0:
		return false
	GameSettings.lesson_heroes.remove_at(i)
	return true
