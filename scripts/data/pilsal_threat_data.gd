class_name PilsalThreatData
extends Resource
## 대장 필살 마지막 칼 '위협' 시간표 (12-17 밤 연구, 메인: 모으기·어둠·소리 오름·피할 수 없는 순간; 조사 game_research_12-17 1절·10가지 1·3).
## 겉모습·소리만: 판정·시간·피해·답은 그대로 (규칙은 boss-rush-match). 시험 스위치 '필살 위협' (test_toggles.tres → enabled) 새로/지금.
## 마지막 칼 예고(BossPilsalDodge.on_windup, 1.6~2.0초) 동안:
##   모음 (0 → 끝 − hush): 한지빛 기운 방울이 대장에게 빨려 들고, 붓 고리가 좁혀 든다. 북이 점점 빨리·높게 (바람 오름 대신 우리 소리).
##   정적 (끝 − hush → 끝): 방울·고리 멈춤, 북 그침, 음악 크게 낮춤 (있는 Feedback.duck_music) — 앞뒤를 비운다.
##   터짐 (끝): 낮은 '쿵' 한 겹. 흔들림·당김은 있는 PilsalCam 그대로.
## 하늘(BossPilsalSky)은 마지막 칼 동안만 sky_max를 이 값까지 더 어둡게 (그 노드의 data를 사본으로 바꿈, 파일은 안 건드림).

const PATH := "res://data/feel/pilsal_threat.tres"

@export var enabled: bool = true

@export_group("하늘")
## 마지막 칼 예고 동안 하늘 가장 어두울 때 (지금 BossPilsalLookData.sky_max 0.38).
@export var sky_max: float = 0.7

@export_group("모음 (그림)")
@export var mote_art: Texture2D
@export var ring_art: Texture2D
## 한지빛 (금·빨강·보라 아님: 어둠 위에서 읽히게).
@export var color: Color = Color(0.93, 0.89, 0.8, 1.0)
## 방울 수 (한 번에 보이는) · 크기 (몸 반지름 배수) · 시작 거리 (몸 반지름 배수).
@export var motes: int = 12
## 줄기 길이 · 굵기 (몸 반지름 배수): 붓 획이 대장 쪽으로 빨려 든다 (둥근 점 아님).
@export var mote_size: float = 1.3
@export var mote_thick: float = 0.32
@export var mote_from: float = 3.6
## 방울 하나가 빨려 드는 초.
@export var mote_life: float = 0.55
## 고리: 시작 → 끝 반지름 (몸 반지름 배수), 가장 짙을 때 알파.
@export var ring_from: float = 3.2
@export var ring_to: float = 1.1
@export var ring_alpha: float = 0.85
## 정적 직전에 그림이 가장 짙은 몫 (0~1 시간 대비 곡선 지수).
@export var build_pow: float = 1.6

@export_group("소리")
## 모음 동안 북 (이름 · 처음·끝 간격 초 · 처음·끝 높이).
@export var roll: StringName = &"gugak_buk"
@export var roll_gap: Vector2 = Vector2(0.42, 0.09)
@export var roll_pitch: Vector2 = Vector2(0.85, 1.3)
## 터지기 전 정적 (초) · 음악 낮춤 (dB, 있는 duck_music) · 되돌림 (초).
@export var hush: float = 0.25
@export var hush_db: float = 18.0
@export var hush_out: float = 0.5
## 터짐 '쿵' (낮게).
@export var boom: StringName = &"e_heavy"
@export var boom_pitch: float = 0.62
