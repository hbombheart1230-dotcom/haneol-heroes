class_name InkDragonData
extends Resource
## 해룡참 먹 용 (사용자 12-08 "평타랑 비슷하고 비루하다" → 칼끝에서 먹으로 그린 바다 용이 솟아 앞으로 휘감고 지나간다).
## HaeryongSkill.dragon에 붙인다 (비면 예전 부채 파도). 부채 판정·범위·피해 그대로 — 그림과 맞는 차례(용이 지나가는 각도 순)만.
## 그림은 붓 그림 둘 (머리 sea_dragon_head, 몸 wave_band를 활처럼 휜 띠): 그리기 호출 2.

@export_group("그림")
@export var head_tex: Texture2D
## 머리 그림 크기(px)·목(그림 왼쪽)에서 앞쪽 비율·그림 속 주둥이 각도(라디안, 오른쪽 0에서 아래로 +).
@export var head_size: Vector2 = Vector2(176, 137)
@export var head_min_w: float = 0.0  ## 머리 가로 바닥(px): 몸을 가늘게 해도 이목구비가 읽히게 (순신 해룡참 12-27)
@export var head_neck: float = 0.3
@export var head_angle: float = 0.25
@export var body_tex: Texture2D
## 몸 띠 폭(px)·길이(지나가는 길의 비율 0~1).
@export var body_width: float = 104.0
@export var body_len: float = 0.6
@export var tint: Color = Color(0.8, 0.92, 0.96, 0.97)
## 머리 먹 테두리 (안 D, 12-15 Gemini '짙은 먹 명암을 용머리 테두리에'): a > 0이면 머리를 head_rim_size배로 이 색으로 먼저 (그리기 +1).
@export var head_rim: Color = Color(0, 0, 0, 0)
@export var head_rim_size: float = 1.12
## 부채 파도의 물보라(FanWaveData.burst_vfx)도 낼지. 끄면 용만 (흰 물보라가 용을 가리지 않게, 그리기도 덜).
@export var keep_burst: bool = false
## 성장 단계(0~4)마다 머리·몸 크기 배율 (사용자 12-10 '단계 발전이 안 보여, 초반에도'). 비면 1.
@export var size_by_stage: PackedFloat32Array = PackedFloat32Array()
## 이 단계부터 용 뒤로 부채 물마루(FanWaveFx, 단계마다 마루 수 +)·물보라도 함께 (-1 = 끔).
@export var crests_from_stage: int = -1
@export var burst_from_stage: int = -1
## 단계마다 덧붙는 용 수 (번갈아 반대쪽으로 휘감고, 하나 붙을 때마다 twin_size배·조금 짧게). 그림만. 비면 0.
@export var extra_by_stage: PackedInt32Array = PackedInt32Array()
@export var twin_size: float = 0.8

@export_group("길 (부채 안 활)")
## 활 반지름 = 부채 닿는 끝 × radius_k. 솟는 구간(길 앞쪽 rise 비율)은 칼끝(rise_from × 반지름)에서 바깥으로.
@export var radius_k: float = 0.8
@export var rise: float = 0.18
@export var rise_from: float = 0.3
## 몸이 구불거리는 폭(px)·물결 수. 끝을 지나면 앞(적 쪽)으로 꺾여 나가며 사라진다:
## 반지름 coil_k배까지·coil_turn(부채 각 비율)만큼 더 돌며, 그동안 옅어진다. 되돌아 꺾으면(음수) 몸이 접혀 겹치니 0 이상.
@export var wobble_px: float = 14.0
@export var wobble_waves: float = 1.5
@export var coil_k: float = 1.4
@export var coil_turn: float = 0.0

@export_group("박자 (게임 시간)")
## 머리가 부채 한쪽 끝에서 다른 끝까지 지나가는 시간 = 판정 차례 (부채 wave_time 대신). 그 뒤 꼬리가 빠지고 fade_time에 옅어진다.
@export var sweep_time: float = 0.34
@export var fade_time: float = 0.08
## 다 휘감고 문 뒤에만 그림의 시간이 느려진다 (37, 사용자 12-29 "이전거로 사라지는 속도만 조금 늘려주면"): 모습은 그대로, 사라지는 데 걸리는 시간만 길다.
## after_slow = 꼬리부터 줄어드는 동안의 배, end_slow = 마지막 end_span초(느려지기 전 시간)에 머리가 흩어지는 동안의 배. 1 = 그대로.
@export var after_slow: float = 1.0
@export var end_slow: float = 1.0
@export var end_span: float = 0.09
## 사라지기 직전 이만큼(초, 실제 시간) 동안 붓 결을 따라 고르게 흩어진다 (12-29: 끝 한 칸에 몰려 확 꺼지던 것). 0 = 예전 마름.
@export var scatter: float = 0.0
## 한 마리(0장)는 수명이 끝나기 이만큼(초) 앞에서 다 흩어진다 (예전에 옅어져 안 보이던 때와 같게).
@export var scatter_early: float = 0.05

@export_group("새 판")
## 있으면 이 그림판으로 그린다 (손그림 해룡, 12-17 '순신 효과'). 길·박자는 이 판 것 그대로 써야 판정이 같다.
@export var fresh_look: InkDragonData


func live() -> InkDragonData:
	return fresh_look if fresh_look else self
