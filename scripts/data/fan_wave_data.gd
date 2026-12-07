class_name FanWaveData
extends Resource
## 앞으로 펴지는 부채 파도 (사용자 2026-12-08 '응 그러자': 순신 4타 해룡참을 원에서 부채로 — 원은 광개토 뇌진격만).
## 몸 가까이에서 시작해 앞으로 갈수록 넓어진다. 짧고 넓게 (3번 해일검기는 멀리 날아가는 쪽).
## HaeryongSkill.fan에 붙인다. 비면 예전 원(둘레 한 바퀴). 그림은 FanWaveFx.

## 부채 각도(도). 뒤쪽은 못 맞힌다.
@export var deg: float = 150.0
## 닿는 끝 = 기술 반경(radius, 성장 배율 그대로) × 이 배율.
@export var reach_mult: float = 1.2
## 파도가 끝까지 가는 시간(초). 적은 파도가 닿는 순서(거리)대로 베인다 (SweepRun 시각).
@export var wave_time: float = 0.14
## 몸 앞 이 몫(닿는 끝 대비) 안의 적은 누르는 순간 (휘감기의 시작 방향처럼 — 칼이 바로 닿는 거리).
@export var near_share: float = 0.25
@export_group("그림 (붓 파도 마루)")
## 파도 마루 그림 (오른쪽 = 나아가는 쪽).
@export var art: Texture2D
## 마루 수 (+ 기술 모습 단계 vfx_level), 끝에서의 마루 크기(px), 처음 크기 배율.
@export var crests: int = 5
@export var crest_size: Vector2 = Vector2(150, 56)
@export var crest_start_scale: float = 0.4
## 몸에서 이만큼(px) 앞에서 시작.
@export var start_px: float = 28.0
## 다 펴진 뒤 사라지는 시간(초).
@export var fade_time: float = 0.22
@export var tint: Color = Color(1, 1, 1, 0.95)
## 부채 가운데쯤 터지는 물보라·바닥 물 자국 (판 그림 없음, 입자·바닥만). 비면 없음.
@export var burst_vfx: SkillVfxData
