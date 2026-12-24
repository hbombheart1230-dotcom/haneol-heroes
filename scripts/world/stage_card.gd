class_name StageCard
extends StageTheme
## 전장 고르기에 쓰는 가벼운 전장 (이름·연도·한 줄·카드 그림·대장 이름만, 메모리 다이어트 12-24).
## 전에는 판 장면이 열두 전장을 통째로 물어, 어느 판이든 다른 열한 전장의 효과·대장 소개 그림 약 500MB가 메모리에 있었다.
## 진짜 전장(full_path)은 판을 시작할 때 하나만 읽는다 (StageShelf). 글·그림은 진짜 전장과 같아야 한다 (test_stage_shelf가 지킨다).

@export_file("*.tres") var full_path: String = ""
@export_file("*.tres") var song_path: String = ""
