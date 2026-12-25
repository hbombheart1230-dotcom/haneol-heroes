class_name HitImpactData
extends Resource
## 한 타의 충격 (사용자: "평타와 연타 스킬 1번의 타격감이 너무 없는데"): 무기가 닿는 자리의 밝은 섬광(심) + 영웅색 고리 +
## 먹 외곽선을 두른 튐 줄기, 낮은 "퍽" 소리, 짧은 진동. 배열은 연타 1·2·3타 순서 (기술 명중은 skill_step).
## 기준: GDQuest juicy-attack (번쩍임 2번·넉백 약 30px·입자 6개), 하데스 (매 타 경직, 3타 크게). docs/research/open_data_benchmark.md

@export_group("섬광 · 줄기 (px, 초)")
## 밝은 심 반지름 (타마다).
@export var core_radius: PackedFloat32Array = PackedFloat32Array([34.0, 44.0, 60.0])
## 영웅색 고리 반지름 = 심 × 이 값, 두께.
@export var ring_mult: float = 1.9
## 붓 고리 먹 테·영웅색 진하기 (거친 원상의 끊김이 보이게; 예전 0.5·0.75는 옅어 매끈한 원처럼 읽힘, 그림 검사 2026-12-03).
@export_range(0.0, 1.0) var ring_ink_alpha: float = 0.75
@export_range(0.0, 1.0) var ring_color_alpha: float = 0.9
@export var ring_width: float = 5.0
## 튐 줄기 수·길이·두께 (먹 외곽선은 두께 + outline).
@export var streak_count: PackedInt32Array = PackedInt32Array([3, 3, 9])
@export var streak_length: PackedFloat32Array = PackedFloat32Array([100.0, 120.0, 220.0])
@export var streak_width: float = 9.0
@export var outline: float = 3.0
## 붓 획 굵기 = streak_width(시간에 따라 줄어듦) × 이 값 (그림은 시작이 굵고 끝이 가늘다).
## 3타·큰 기술은 조금 더 굵게.
@export var brush_thick_heavy: float = 1.5
@export var brush_thick_mult: float = 1.12
## 같은 색 작은 방울: 타마다 개수, 퍼지는 거리(줄기 길이 배율), 크기(줄기 두께 배율).
@export var drop_count: PackedInt32Array = PackedInt32Array([3, 4, 6])
@export var drop_reach: float = 1.15
@export var drop_size: float = 0.3
## 줄기가 퍼지는 각도(도, 맞은 방향 기준).
@export var streak_spread_deg: float = 110.0
## 보이는 시간 (심은 앞 core_share만큼 밝다).
@export var duration: float = 0.18
@export var core_share: float = 0.45
@export var core_color: Color = Color(1.0, 0.98, 0.9, 1.0)
## 심을 영웅색 쪽으로 물들이는 비율 (검기의 흰빛 심과 묻히지 않게).
@export var core_tint: float = 0.3
## 그리는 높이 (절대 z): 검기·영웅·적 위.
@export var draw_z: int = 20
## 심 둘레 빛 번짐 (더하기 섞기): 반지름 = 심 × glow_mult, 진하기. 어두운 바닥에서 읽히는 만큼만.
@export var glow_mult: float = 1.8
@export var glow_alpha: float = 0.35
## 닿기 직전 칼끝 흰 불꽃: 닿기 spark_lead초 전, 크기(px), 보이는 시간.
@export var spark_lead: float = 0.06
@export var spark_size: float = 12.0
@export var spark_time: float = 0.08
@export var ink_color: Color = Color(0.08, 0.06, 0.05, 0.85)
## 영웅색을 이만큼 밝혀 줄기·고리에 쓴다 (어두운 바닥에서 묻히지 않게).
@export var color_lighten: float = 0.45
## 먹 방울 수 (KillFx.drops, 타마다).
@export var drops: PackedInt32Array = PackedInt32Array([5, 6, 10])
## 동시에 그리는 최대 수 (넘으면 가장 오래된 것을 덮어쓴다).
@export var max_active: int = 24
## 한 번에 이만큼 넘게 떠 있으면 가장 최근 crowd_full개만 온전히 그리고, 더 오래된 것은 줄기 crowd_streaks개·먹 테·방울·고리 없이 (적 28마리 한꺼번에: 그리기 호출 급증 → 끊김).
## 3 (시험판 12 "스킬 효과 때문에 적이 안 보여"): 기술이 적 여럿을 한꺼번에 맞히면 3타급 물결 줄기 아홉 가닥이 맞은 적마다 떠 적 떼를 덮었다.
@export var crowd_full: int = 3
@export var crowd_streaks: int = 1
## 간단히 그리는 충격의 크기 배율 (밝은 심·줄기 길이·굵기; 빛 번짐 원은 그리지 않는다): 맞은 적마다 큰 물결 줄기·흰 심이 떠 적 떼를 덮지 않게.
@export var crowd_scale: float = 0.5
## 몸 접점 높이: 적 sprite_offset의 이 비율만큼 위 (가슴께).
@export var body_height_ratio: float = 0.6

## 칼끝 불꽃 자리: 사거리의 몇 배 앞, 몇 px 위.
@export var spark_reach: float = 0.55
@export var spark_lift: float = 40.0

## 모양별 닿는 자리 심·빛 번짐·물결 굵기 배율 (Style 순서: ink, water, thunder, gold, petal; 비면 1).
## 12-09 Codex: 순신(물)·사임당(붓) 심과 빛이 커서 칼 닿는 자리를 가림 → 줄인다.
@export var style_core_scale: PackedFloat32Array = PackedFloat32Array()
@export var style_glow_scale: PackedFloat32Array = PackedFloat32Array()
## 모양별 붓 고리와 밝은 심 (먹 방울) 진하기 배율 (비면 1). 0이면 둘 다 안 그린다 — 줄기 뿌리 자리 (core_radius)는 그대로.
@export var style_core_alpha: PackedFloat32Array = PackedFloat32Array()
## 모양별 붓 불꽃 색 (밝은 심 자리, 31): 영웅 색의 불꽃 안에 밝은 심 한 줄 (core_color)만 가늘게. 비면 영웅색.
@export var flame_colors: PackedColorArray = PackedColorArray()
## 3타·기술 명중의 붓 획 터짐 (HitImpactLayer._draw_burst): 사는 초, 획 수, 길이·굵기(px), 퍼짐(도), 모양별 끝 색 (알파 0이거나 비면 예전 줄기).
@export_range(0.05, 0.18) var burst_time: float = 0.13
@export var burst_strokes: int = 4
@export var burst_len: float = 82.0
@export var burst_thick: float = 34.0
@export var burst_spread_deg: float = 120.0
@export var burst_edges: PackedColorArray = PackedColorArray()
## 가운데 붓 불꽃을 안 그리는 모양 (줄기만, 모든 타: 칼바람 잔 타격은 1타 그림을 쓴다). 순신: 뾰족한 푸른 조각도, 예전의 뜬 공도 없이 물결 줄기만 (12-26).
@export var no_flame: PackedInt32Array = PackedInt32Array()
@export var water_thick: float = 2.6

@export_group("3타·큰 기술 줄기 색")
@export var water_color: Color = Color(0.75, 0.92, 1.0)
@export var water_drop_color: Color = Color(0.85, 0.96, 1.0)
@export var gold_color: Color = Color(1.0, 0.82, 0.32)
@export var petal_stroke_color: Color = Color(0.1, 0.07, 0.08)
@export var petal_color: Color = Color(1.0, 0.62, 0.72)
@export var thunder_color: Color = Color(1.0, 0.93, 0.6)
@export var earth_color: Color = Color(0.38, 0.26, 0.16)

@export_group("소리 · 진동")
## 낮은 "퍽" 층 (SoundBank 종류)과 타마다 음높이 배율 (1 → 2 → 3타로 올라감).
@export var thud_sfx: StringName = &"thud"
@export var pitch: PackedFloat32Array = PackedFloat32Array([1.0, 1.06, 1.14])
## 진동(ms)·세기 (설정의 진동 끄기와 CombatFeelData.haptic_min_gap을 따른다).
@export var haptic_ms: PackedInt32Array = PackedInt32Array([12, 12, 30])
@export var haptic_amp: PackedFloat32Array = PackedFloat32Array([0.35, 0.35, 0.7])

@export_group("기술 명중")
## 기술 명중(해룡참 등)이 쓰는 타 번호 (1~3).
@export var skill_step: int = 3


## 타 번호(1~3)의 값 (배열이 짧으면 마지막 값).
## 모양(Style)별 배율, 없으면 1.
static func style_k(arr: PackedFloat32Array, style: int) -> float:
	return arr[style] if style >= 0 and style < arr.size() else 1.0


static func at_f(arr: PackedFloat32Array, step: int, fallback: float) -> float:
	if arr.is_empty():
		return fallback
	return arr[clampi(step - 1, 0, arr.size() - 1)]


static func at_i(arr: PackedInt32Array, step: int, fallback: int) -> int:
	if arr.is_empty():
		return fallback
	return arr[clampi(step - 1, 0, arr.size() - 1)]
