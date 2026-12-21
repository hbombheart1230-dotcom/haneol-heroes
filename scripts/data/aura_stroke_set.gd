class_name AuraStrokeSet
extends Resource
## 거인 기운 붓 획 한 벌 (GiantAuraData의 B 늘·A 광폭·C 마지막): 사임당식 한 획 = 머리부터 찍혀 그어지고 → 머물고 → 가는 끝부터 마른다.
## 그림은 Codex image_gen 회색 명도 띠 (+x = 굵은 머리 → 바늘 끝), 색은 shaders/aura_ramp가 먹 → 원소색 → 빛으로 물들인다.

## 획 그림 (1024x256 띠).
@export var painted: Texture2D
## 다 켜졌을 때 초당 나는 획 수, 한꺼번에 있는 최대 수.
@export var rate: float = 2.0
@export var max_count: int = 4
## 한 획의 삶 (초), 그어지는 시간 (초, 사임당 0.24), 끝에서 마르는 몫.
@export var life: float = 1.0
@export var draw_on: float = 0.24
@export var dry_frac: float = 0.25
## 띠 폭 (기준 화면 330 px 기준 px; 획 머리 굵기는 그림이 준다)과 길이 흩어짐 (±몫).
@export var width: float = 30.0
@export var len_jitter: float = 0.1
## 머문 뒤 그어진 쪽으로 흐르는 빠르기 (길이의 배수 / 초), 너울 (휨이 흔들리는 몫·초당 바퀴).
@export var drift: float = 0.1
@export var wobble: float = 0.25
@export var wobble_hz: float = 0.9
## 가장 진할 때 불투명도.
@export var opacity: float = 0.85
## 먹·원소색·빛 (그림의 어두운 곳·중간·밝은 곳).
@export var ink: Color = Color("211913")
@export var mid: Color = Color("e87923")
@export var light: Color = Color("ffd58a")
## 원소색이 번지기 시작하는·다 번지는 그림 명도 (0~1). 어두운 전장(소다)에서는 낮춰 그을음 속이 잉걸불처럼 달아오르게 — 먹만으로는 밤 바닥에 묻힌다.
@export var mid_from: float = 0.15
@export var mid_to: float = 0.55
