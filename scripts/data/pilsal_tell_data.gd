class_name PilsalTellData
extends Resource
## 필살의 두 얼굴 (PilsalTell · PilsalBodyGold, 사용자 12-24 "그냥 필살하고 기꺾 필살하고 어떻게 구분하는거야?"):
## 꺾을 수 있는 것은 시작부터 어두워지고 몸 가장자리가 금빛으로 달아오르고 + '꺾어라!', 그냥 것은 어두워지지 않고 '피하라!'만. 겉모습뿐 (판정·시간 그대로).

## 꺾을 수 있는 필살의 띠 글 첫 줄 (금빛) — 그 아래에 대장의 할 일 글.
@export var break_word: String = "꺾어라!"
## 그냥 필살의 띠 글 (한지빛, 짧게).
@export var dodge_word: String = "피하라!"
@export var dodge_secs: float = 0.9
## '꺾어라!'가 혼자 크게 떠 있는 초 — 그 뒤 그 자리에 할 일 글만 (거인 몸을 세 줄이 덮던 것, 메인 12-24).
@export var head_secs: float = 0.7
@export var word_px: int = 84

@export_group("몸 금빛 테")
## 답 창 동안 몸 그림 바깥 윤곽 (PilsalBodyGold · 몸 그림 셰이더의 먹 테두리 값). 갑옷 안쪽 색은 그대로.
@export var color: Color = Color(1.0, 0.8, 0.28)
@export var line_px: float = 6.0  ## 금빛 선 굵기 (우두머리 먹 테두리 3의 두 배 — 폰에서 한눈에)
## 선 바로 바깥의 옅은 빛 한 겹 (알파 = 세기), 그 폭, 더 바깥 번짐.
@export var light: Color = Color(1.0, 0.9, 0.55, 0.6)
@export var halo_px: float = 4.0
@export_range(0.0, 1.0) var halo_far: float = 0.3
@export var gold_in: float = 0.15  ## 켜지는 초 (시작부터 읽히게)
@export_range(0.0, 1.0) var gold_low: float = 0.45  ## 맥박의 낮은 쪽 세기
@export var pulse_hz: float = 0.8  ## 숨 쉬듯
@export var pulse_fast_hz: float = 3.2  ## 끝이 가까우면
@export var pulse_fast_secs: float = 1.2  ## 남은 초가 이 아래면 빨라지기 시작
@export var break_time: float = 0.45  ## 풀었다: 금빛이 굵어지며 깨져 흩어짐
@export var break_grow: float = 1.5
@export var out_time: float = 0.25  ## 놓쳤다: 그냥 꺼짐
@export var shards: int = 6  ## 풀었을 때 밖으로 튀는 금빛 붓 획
@export var shard_px: float = 7.0
