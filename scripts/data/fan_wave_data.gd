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
## 금 가르기 (광개토 뇌진격, 사용자 12-09 '1번·3번 둘 다 제자리 원'): 켜면 그림이 부채 둘레에 서지 않고 몸에서 바깥으로 뻗어
## 앞으로 갈라져 나간다 (그림 오른쪽 = 나아가는 쪽, 닿는 끝까지 드러남). crest_size.y = 굵기, crest_size.x는 안 씀.
@export var radial: bool = false
## 금 밑 먹 (radial만): 알파가 0보다 크면 같은 그림을 이 색·ink_width배 굵기로 먼저 깔아 모래 바닥에서도 금이 읽힌다.
@export var ink_under: Color = Color(0, 0, 0, 0)
@export var ink_width: float = 1.7
## 들쭉날쭉 금 (radial만, 사용자 12-15 '원으로 느리게 빽빽해서 멋없어' → A+B: 고리 대신 땅이 쩍 갈라진 굵은 금 몇 줄).
## crack_max > 0이면 갈래 수를 이만큼으로 묶는다 (기술 모습 단계 +도 이 안에서). 0 = 예전 (crests + 단계).
@export var crack_max: int = 0
## 갈래 자리 흔들기 (0~0.5, 고른 칸 너비 대비): 0보다 크면 판마다 전체를 아무 각도로 돌리고 갈래마다 이만큼 어긋나게 둔다.
@export var crack_jitter: float = 0.0
## 갈래 길이 (닿는 끝 대비) 가장 짧은 몫: 갈래마다 이 몫 ~ 1 사이 (1 = 모두 끝까지). 가장 긴 하나는 늘 끝까지.
@export var crack_len_min: float = 1.0
## 갈래 굵기 흔들기: 갈래마다 1 ± 이 값. 갈래 반은 그림을 위아래로 뒤집는다 (같은 그림이라 그리기 묶음 그대로).
@export var crack_width_spread: float = 0.0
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


## 부채 안 적 (닿는 끝 reach + 적 몸, 각도는 반각 + 0.15 여유 — 반격 부채와 같음). 해룡참·뇌진격이 같이 쓴다.
func targets(ctx: SkillContext, center: Vector2, dir: Vector2, reach: float, wide_deg: float = 0.0) -> Array[Enemy]:
	var out: Array[Enemy] = []
	var half := deg_to_rad(wide_deg if wide_deg > 0.0 else deg) * 0.5
	for en in ctx.enemies_in_radius(center, reach):
		if absf(dir.angle_to(en.global_position - center)) <= half + 0.15:
			out.append(en)
	return out
## 가운데 금 하나에 겹치는 가는 덧색 금 (알파 0 = 끔): 광개토 금빛 금 사이 푸른 잔번개 (사용자 12-09). 같은 그림이라 그리기 그대로.
## 1보다 큰 값은 그림을 밝게 물들인다 (금빛 갈색 그림 → 푸른 흰빛).
@export var accent_tint: Color = Color(0, 0, 0, 0)
@export var accent_width: float = 0.3
