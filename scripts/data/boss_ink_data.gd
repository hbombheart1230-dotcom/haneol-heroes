class_name BossInkData
extends Resource
## 우두머리·중간 우두머리가 배경·잡몹보다 두드러지게 (알파 시험 의견, 0.4.3): 몸 둘레 짙은 먹 테두리 + 발밑 진한 먹 고리.
## 테두리는 구운 그림(enemy_rim.gdshader)과 실시간 3D(enemy_live.gdshader)가 같은 값을 쓴다. 색은 먹 하나 (붉은 인주는
## 적 위험 표시 몫이라 쓰지 않는다). 고리는 발밑 먹 그림자(CombatFeelData.enemy_shadow_*) 둘레에, 예고 채움 아래에 그린다.
## 우두머리 > 중간 우두머리 (BossInk.tier).

## 먹 테두리 색 (먹, 붉은 기 없음).
@export var outline_color: Color = Color(0.07, 0.06, 0.07, 1.0)

@export_group("우두머리")
## 몸 바로 바깥 먹 테두리 두께 (화면 px, 구운 칸 기준)와 진하기 (0~1). 망령 빛 테두리는 이 바깥에 남는다.
@export var boss_outline_px: float = 3.0
@export var boss_outline_alpha: float = 0.9
## 발밑 먹 고리: 그림자 반지름 배율, 진하기, 붓 두께(px).
@export var boss_ring_scale: float = 1.2
@export var boss_ring_alpha: float = 0.6
@export var boss_ring_width: float = 5.0

@export_group("중간 우두머리")
@export var mid_outline_px: float = 2.0
@export var mid_outline_alpha: float = 0.7
@export var mid_ring_scale: float = 1.15
@export var mid_ring_alpha: float = 0.42
@export var mid_ring_width: float = 3.5

@export_group("졸병 (2026-12-03 사용자 OK: 기술 효과 속에서도 적이 떠 보이게)")
## 모든 일반 적의 얇은 먹 윤곽 (같은 셰이더 갈래, 그리기 호출 그대로 — 적 화소마다 주변 8점 더 읽음). 0이면 끔.
## 영웅에는 없다 (영웅과 구분). 망령 빛 테두리는 그 바깥에 그대로.
@export var grunt_outline_px: float = 0.0
@export var grunt_outline_alpha: float = 0.0

@export_group("대비색 (전장 바닥 보색)")
## 사용자 0.4.3 "대비색": 우두머리·중간 우두머리의 테두리빛을 전장의 대비색(StageTheme.boss_contrast_color)
## 쪽으로 이만큼 바꾸고, 바깥 번짐·몸 채도·밝기를 조금 올린다. 일반 적은 그대로. 대비색 알파 0이면 끔.
@export var boss_contrast_mix: float = 0.85
@export var mid_contrast_mix: float = 0.6
## 테두리빛 진하기 아래 한도 (적 데이터 rim_color 알파가 이보다 낮으면 올린다).
@export var contrast_rim_alpha: float = 0.9
## 테두리 두께 더하기 (텍스처 px).
@export var boss_contrast_width_add: float = 1.0
@export var mid_contrast_width_add: float = 0.5
## 테두리 바깥 번짐 진하기 아래 한도 (EnemyData.rim_halo와 큰 쪽).
@export var boss_contrast_halo: float = 0.55
@export var mid_contrast_halo: float = 0.35
## 몸 채도 배율 (1 = 그대로)과 밝기 더하기.
@export var boss_contrast_sat: float = 1.25
@export var mid_contrast_sat: float = 1.12

@export_group("거인 테두리 보정 (12-20)")
## 초거대 그림(EnemyData.look_size ≥ giant_look_size, 또는 거인 변신 뒤)은 테두리 폭이 그림 배율(sprite_scale × 그림 배율)만큼 화면에서 두꺼워진다
## (소다 회색 조사 12-20: 대마도 대비 테두리가 몸을 회백 띠로 감쌈). 그림 배율이 giant_rim_ref_look보다 크면 테두리 폭·번짐을 ref/배율로 줄여
## 화면 두께를 사람 대장(와키 sprite 1.35 × 우두머리 몸 1.6 × 그림 1.123 ≈ 2.43)과 맞춘다. 0이면 끔.
@export var giant_rim_ref_look: float = 2.43
@export var giant_look_size: float = 250.0
@export var boss_contrast_lift: float = 0.04
@export var mid_contrast_lift: float = 0.02

@export_group("몸 비침 (망령 반투명, 사용자 12-08 '비침은 다 없게, 진짜 떠다니는 것만')")
## 모든 적의 몸 비침 배율 (1 = 예전: 발쪽이 망령 세기만큼 비침, 0 = 불투명. 발쪽 망령 색 물듦·테두리 일렁임은 그대로).
## 떠다니는 귀신형만 EnemyData.see_through로 따로 (지금은 없음). 사라지기·등장·물러남 같은 순간 비침은 modulate라 이 값과 따로.
@export var see: float = 0.0

@export_group("우두머리 가리지 않기 (BossClearView, 12-10)")
## 우두머리가 살아 있는 동안 가운데 안내 띠 자리 (화면 높이 비율, 체력 막대 바로 아래)와 진하기 배율.
@export var band_boss_y_ratio: float = 0.17
@export var band_boss_alpha: float = 0.6
## 발밑 먹 고리를 덮은 기술 그림: 이 초 뒤부터 foot_clear_fade초에 걸쳐 진하기를 foot_clear_alpha로.
@export var foot_clear_time: float = 0.15
@export var foot_clear_fade: float = 0.08
@export var foot_clear_alpha: float = 0.25
## 몸 원 (반지름 = 몸 반지름 × size_mult × body_clear_k)과 겹친 영웅 타격·기술 그림: body_clear_time초 뒤 body_clear_fade초에
## 걸쳐 body_clear_alpha로, 몸보다 큰 그림은 처음부터 body_big_alpha (HitImpactLayer·SkillVfx·VfxDecals).
@export var body_clear_k: float = 1.5
@export var body_clear_time: float = 0.1
@export var body_clear_fade: float = 0.06
@export var body_clear_alpha: float = 0.35
@export var body_big_alpha: float = 0.6

@export_group("예고 중")
## 그 적이 공격 예고 중일 때 고리 진하기 배율 (예고 채움·테두리를 가리지 않게).
@export var ring_windup_mult: float = 0.4
## 발밑 붓 그늘 (선 고리 대신, 12-24): 고리 반지름에 곱하는 넓이와 고리 진하기에 곱하는 진하기.
@export var shade_scale: float = 1.25
@export var shade_alpha: float = 0.6


## tier: 2 우두머리, 1 중간 우두머리, 0 나머지 → [테두리 px, 진하기]. 0이면 [0, 0].
func outline(tier: int) -> Vector2:
	match tier:
		2: return Vector2(boss_outline_px, boss_outline_alpha)
		1: return Vector2(mid_outline_px, mid_outline_alpha)
	return Vector2(grunt_outline_px, grunt_outline_alpha)


## tier → {mix, width_add, halo, sat, lift}. 0이면 빈 사전 (대비 없음).
func contrast(tier: int) -> Dictionary:
	match tier:
		2: return {"mix": boss_contrast_mix, "width_add": boss_contrast_width_add, "halo": boss_contrast_halo,
			"sat": boss_contrast_sat, "lift": boss_contrast_lift}
		1: return {"mix": mid_contrast_mix, "width_add": mid_contrast_width_add, "halo": mid_contrast_halo,
			"sat": mid_contrast_sat, "lift": mid_contrast_lift}
	return {}


## tier → [반지름 배율, 진하기, 붓 두께]. 0이면 진하기 0.
func ring(tier: int) -> Vector3:
	match tier:
		2: return Vector3(boss_ring_scale, boss_ring_alpha, boss_ring_width)
		1: return Vector3(mid_ring_scale, mid_ring_alpha, mid_ring_width)
	return Vector3.ZERO
