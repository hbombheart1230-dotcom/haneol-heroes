class_name SjLetterData
extends Resource
## 정음진 작은 글자 줄의 그림 수치 (SjBand, 28): 색과 박자만. 글자 크기·띠·겹·회전·지속은 사용자가 정한 JeongeumSkill 값 그대로.

## 색: 박자에 진해진 글자의 심 · 몸의 금 · 마를 때의 어두운 금 · 먹 테.
@export var hot: Color = Color(1.0, 0.96, 0.78)
@export var gold: Color = Color(0.98, 0.78, 0.27)
@export var deep: Color = Color(0.62, 0.38, 0.09)
@export var ink: Color = Color(0.075, 0.05, 0.035)
## 획 반 굵기(칸 몫, 작아도 읽히게 굵게) · 박자에 진해졌다 식는 빠르기 · 끝에서 꼬리부터 마르는 시간(초).
@export var band_thick: float = 0.115
@export var band_cool: float = 4.5
@export var band_dry: float = 0.7
## 패를 고른 고리(SjBand.BOLD, 0장은 아님)에서 이보다 작은 글자(px)는 밝은 바닥에서 옅었다: 획 굵기의 배와 가장 옅은 줄의 진하기 (33, 크기는 그대로).
@export var small_px: float = 31.0
@export var small_thick: float = 1.15
@export_range(0.0, 1.0) var small_show: float = 0.95
## 칠 때 (37): 맞은 적 쪽의 글자가 이만큼 커지고 밝아졌다가 hit_time초에 제 크기로. hit_arc = 그쪽으로 보는 반 너비 (라디안).
@export var hit_big: float = 0.4
@export var hit_time: float = 0.14
@export var hit_rest: float = 0.1  ## 식은 글자가 이 초 동안은 다시 안 켜진다 (떼에서 내내 켜져 있지 않게)
@export var hit_arc: float = 0.6
## 줄이 써지는 데 걸리는 시간의 몫 (1 = 예전): 치는 첫 순간부터 글자가 보이게 빨리 쓰고, 나머지 시간은 그대로 머문다.
@export_range(0.1, 1.0) var band_quick: float = 0.35
## 판 시작에 미리 만들 글자 묶음 (줄마다 하나: JeongeumSkill.glyphs, 4단계에 더하는 글자까지, echo_glyphs).
@export var warm_rows: PackedStringArray = PackedStringArray(["ㄱㄴㄷㅁㅅㅇ", "ㄱㄴㄷㅁㅅㅇㅈ", "ㅏㅓㅗㅜㅡㅣ", "ㅋㅌㅍㅎㅊㅈ", "ㄱㅋㆁㄷㅌㄴㅂㅍㅁㅈㅊㅅㆆㅎㅇㄹㅿㆍㅡㅣㅗㅏㅜㅓㅛㅑㅠㅕ"])
