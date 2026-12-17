class_name StripLightData
extends Resource
## 그림 띠의 빛 (12-17 효과 전면 손질, 광개토 벽력돌파 '새로'; 사용자: 빛·번쩍 허용, 사임당이 기준): 길 기술의 띠(SkillVfxData.strip)에
##   그을린 길(먹, 띠 밑·오래) → 길 양옆 빛 번짐(가산, 띠 밑) → 띠 → 가운데 흰 심(가산, 띠 위),
##   쾅 때 길 위 벼락(단계마다 수) + 길 끝 큰 벼락. 모두 그림만 (판정·피해·시간 그대로). 그리기: 띠 하나에 사각 2~3장 (같은 그림끼리 묶임).
## 배열 칸 = 성장 단계 0~4 (GrowthStep), 비면 1·0.

@export_group("가운데 흰 심 (가산, 띠 위)")
## 알파 0이면 없음. 폭 = 띠 폭 × core_k. 띠가 펴지는 동안 같이 펴지고, 남은 수명^core_fade로 사그라든다.
@export var core: Color = Color(1, 1, 1, 0)
@export var core_k: float = 0.32
@export var core_fade: float = 1.6
@export var core_by_stage: PackedFloat32Array = PackedFloat32Array()
@export_group("길 양옆 빛 번짐 (가산, 띠 밑)")
## 알파 0이면 없음. 폭 = 띠 폭 × bleed_k (붓 번짐 그림을 길이로 늘임).
@export var bleed: Color = Color(1, 0.85, 0.45, 0)
@export var bleed_k: float = 2.6
@export var bleed_by_stage: PackedFloat32Array = PackedFloat32Array()
@export_group("그을린 길 (먹 그림자 층, 띠 밑)")
## 알파 0이면 없음. scorch_tex가 비면 띠 그림 모양 그대로.
@export var scorch: Color = Color(0.05, 0.035, 0.02, 0)
@export var scorch_tex: Texture2D
@export var scorch_k: float = 1.15
@export var scorch_time: float = 1.2
@export_group("띠 폭 (그림만, 판정 폭에 곱함)")
@export var band_by_stage: PackedFloat32Array = PackedFloat32Array()
@export_group("쾅 때 길 위 벼락 (그림만)")
## 단계마다 길 위 벼락 수 (길을 고르게 나눈 자리, bolt_beat초 간격으로 꼬리 → 머리). 굵기·시간·높이·색은 SkillVfxData bolt_* 값.
@export var bolts_by_stage: PackedInt32Array = PackedInt32Array()
@export var bolt_beat: float = 0.05
@export var bolt_k: float = 0.7
## 이 단계부터 길 끝(머리)에 큰 벼락 (굵기 × end_k), -1이면 없음.
@export var end_bolt_from_stage: int = -1
@export var end_k: float = 1.8


func core_alpha(level: int) -> float:
	return core.a * GrowthStep.k(core_by_stage, level)


func bleed_alpha(level: int) -> float:
	return bleed.a * GrowthStep.k(bleed_by_stage, level)


func band_k(level: int) -> float:
	return GrowthStep.k(band_by_stage, level)


func bolt_count(level: int) -> int:
	return GrowthStep.n(bolts_by_stage, level, 0)
