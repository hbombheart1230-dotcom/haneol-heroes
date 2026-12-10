class_name FormationRoutData
extends Resource
## 다 모은 한 방이 대형을 꿰뚫으면 줄이 한꺼번에 무너진다 (0.4.5 C3, FormationRout).
## "멀리서 대형에 길게" 쓰는 보상: 짧게 놓은 한 방에는 없다. min_hits 0이면 꺼짐.

## 한 번 다 모아 놓은 한 방이 같은 대형의 구성원을 몇 명 이상 맞혀야 무너지나.
@export var min_hits: int = 2
## 일제 사격 대형(구성원 공격이 사격)에만. 끄면 모든 대형.
@export var ranged_only: bool = true
## 맞지 않은 구성원까지 줄 전체가 넘어진다 (예고·일제 사격이 끊긴다). 끄면 글·박자만.
@export var topple_all: bool = true
## 대형 위에 뜨는 글 (외래어 없이).
@export var label: String = "멀리 꿰뚫음"
## 글 색 (붉은색은 적 위험에만 쓴다).
@export var label_color: Color = Color(0.78, 0.6, 0.18)
## 글 크기 (반격 글 30보다 크게: 다 모은 한 방의 물결·번쩍임에 묻히지 않게), 머무는 시간 배율, 줄 위로 띄우는 높이 px.
@export var label_size: int = 46
@export var label_dur_mult: float = 1.6
@export var label_rise: float = 70.0
## 줄을 가로지르는 붓 획 (FxLayer 붓 획 검기, 0.5초 남는 큰 자국으로 "한 번에 몇 명"을 보인다 — Ronin 큰 타 칼자국 응용).
## slash_time 0이면 없음. 양 끝 구성원 너머로 slash_extend px 더 뻗는다.
@export var slash_time: float = 0.5
@export var slash_width: float = 30.0
@export var slash_extend: float = 90.0
@export var slash_color: Color = Color(0.09, 0.09, 0.11)
## 무너지는 순간 한 박자 판 시각 멈춤 (초, 0이면 없음). 같이 싸우기 도우미처럼 멈춤이 꺼진 시전은 건너뛴다.
@export var beat_stop: float = 0.06
## 무너지는 순간 소리 (빈 값이면 없음; 다 모아 놓기 저음과 같은 순간이라 기본은 없음).
@export var sfx: StringName = &""
