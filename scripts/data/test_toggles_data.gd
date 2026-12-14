class_name TestTogglesData
extends Resource
## 손맛 비교 스위치 후보 목록 (18.1, 시험판 설정 '시험' 화면만 — Play 빌드는 안 보이고 적용도 안 됨). TestToggles가 판 시작에 적용.
## 후보 하나 = items 한 줄 (Dictionary):
##   {"id": &"고유 이름", "label": "화면 이름(우리말)", "res": "res://고칠 자원.tres", "prop": "칸:칸:칸", "values": [값 2~3개], "default": 기본 값 차례, "pct": 참이면 값을 %로 보임(선택)}
##   묶음: res·prop 대신 "parts": [{"res", "prop", "values"}…] — 차례 하나로 여러 칸을 함께 (칸 values는 후보 values와 같은 차례).
## prop은 자원에서 ':'로 따라 내려가는 속성 길 (예: 광개토 정복자 반경 "kit:counter:radius").
## 기본 값을 고르면 자원을 건드리지 않는다 (자원 파일 값이 그대로 — default는 그 값의 차례로 맞춰 둔다).

@export var items: Array[Dictionary] = []
