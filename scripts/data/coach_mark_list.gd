class_name CoachMarkList
extends Resource
## 조작 안내 화면 목록 (data/coach/first_run.tres): 처음 한 번 + 설정 "조작 안내 다시 보기".

const PATH := "res://data/coach/first_run.tres"

@export var marks: Array[CoachMarkData] = []
## 아래쪽 안내 글 (누르면 닫힘).
@export var footer: String = "화면을 누르면 시작합니다"
## 너무 많으면 읽지 않으므로 상한 (시험이 지킨다).
const MAX_MARKS := 6


static func get_default() -> CoachMarkList:
	return load(PATH) as CoachMarkList
