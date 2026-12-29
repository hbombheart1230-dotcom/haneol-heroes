class_name EdgeBankData
extends Resource
## 전장 끝 둑 (2026-12-03 가장자리·큰 소품 시안 A): 걷는 영역 테두리를 따라 풀숲 둑을 붓 획으로 세우고
## 안쪽 발치에 먹 그림자 띠를 깐다 — 판 끝이 '벽'으로 읽히게. 한 번만 그려 두는 정지 그림 (EdgeBank, 그리기 호출 하나).

## 풀포기 사이 (테두리를 따라, px).
@export var tuft_spacing: float = 22.0
## 포기마다 풀잎 수.
@export var blades: int = 5
## 풀잎 길이 범위 (px). 아래 테두리의 풀은 전장 안으로 이만큼 솟아 앞 둑이 된다.
@export var blade_min: float = 46.0
@export var blade_max: float = 92.0
@export var blade_width: float = 5.0
## 풀잎이 바깥으로 눕는 정도 (0 곧게).
@export var lean: float = 0.35
## 뒤 줄(어둡고 길게)·앞 줄(밝고 짧게) 색.
@export var back_color: Color = Color(0.2, 0.24, 0.13, 0.85)
@export var front_color: Color = Color(0.36, 0.42, 0.22, 0.8)
## 풀포기를 테두리 바깥으로 미는 거리 (px, 음수면 안쪽).
@export var outset: float = 6.0
## 발치 그림자 띠: 테두리 안쪽 폭·진하기 (먹 덩어리를 겹쳐 번지게).
@export var shadow_width: float = 70.0
@export var shadow_color: Color = Color(0.16, 0.12, 0.07, 0.16)
## 포기를 테두리 안팎으로 흩는 폭 (px) — 곧은 줄로 보이지 않게.
@export var jitter: float = 0.0
## 포기를 건너뛸 확률 (0~1) — 지도 한가운데를 지나는 테두리(2·3장 걷는 영역 끝)가 울타리처럼 이어 보이지 않게.
@export_range(0.0, 1.0) var skip_chance: float = 0.0
## 무더기 (37, 만주·신라의 풀 줄이 꺾인 밧줄처럼 보였다): 0보다 크면 이 길이(px)마다 풀이 몰렸다 비었다 하고, 키도 무더기를 따라 다르다.
## 발치 그림자 띠는 빠짐없이 이어져 걷는 끝은 그대로 읽힌다. 0 = 예전처럼 고르게.
@export var clump_px: float = 0.0
## 비는 자리의 몫 (0~1).
@export_range(0.0, 1.0) var clump_gap: float = 0.45
## 꺾이는 데서 이 거리(px) 안은 풀이 성기어지고 안팎으로 흩어진다.
@export var corner_px: float = 150.0
## 세로로 선 테두리는 풀이 위아래로 겹쳐 새끼줄이 된다: 이 몫만큼 더 성기게.
@export_range(0.0, 1.0) var side_thin: float = 0.6
@export var seed: int = 3
