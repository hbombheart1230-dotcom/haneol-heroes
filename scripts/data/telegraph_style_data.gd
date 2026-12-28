class_name TelegraphStyleData
extends Resource
## 적 공격 예고(바닥 원·부채·띠·돌진 길·포격선·사격 조준선)의 그림새 (data/ui/telegraph_style.tres, 사용자 2026-11-26:
## "안의 색이 문제가 아니라 테두리가 쨍한 게 더 문제 — 그냥 직설적인 도형에 색도 진해서").
## 테두리를 붓으로 그은 먹 선으로 (굵기 들쭉날쭉·군데군데 끊기는 마른 붓 획, InkPaint 붓 획 그림), 채움 가장자리도 번짐 결로.
## 공정함: 가장 또렷한 선(가는 속심)은 정확히 판정 경계 위에 — 보이는 가장자리 = 맞는 가장자리. 예고 시간·판정은 안 건드린다.
## 치기 직전 신호: 영역 전체가 번쩍이지 않고, 가장자리 먹 선이 한 번 짙어지고 낙관(도장)이 찍힌다.
## 채움은 먹 번짐 (사용자: "안의 내용물은 먹 번짐 — 먹 붓 테랑 먹 번짐이 좋을 것 같은데"): 원은 가운데서, 부채는 적 쪽에서,
## 띠는 뒤에서 차오르고 영역 전체에 한지색 밑칠. 인주는 치기 직전 낙관 정도로만.
## 그림새(look): 0 = (가) 지금 (쨍한 인주 채움 + 인주 테),
## 1 = (바) 먹 붓 테 + 먹 번짐. 인주는 테(rim_tint)와 채움(fill_tint)에 따로 섞는다 (사용자: "안쪽 채움 인주 70%").
## 어두운 바닥(무대 floor_base 밝기 < dark_below, Arena가 floor_luma를 알려 준다)에선 한지색 밑획·속심을 키워 붓 테를 띄운다.
## 붉은 인주색은 적 위험 전용 (색 규칙) — seal_*도 그 계열.

const PATH := "res://data/ui/telegraph_style.tres"
const NOW := 0
const BRUSH_WASH := 1
static var _cached: TelegraphStyleData
## 지금 무대 바닥 밝기 (0~1, Arena.apply_theme이 StageTheme.floor_base로 정한다).
static var floor_luma: float = 1.0
## 지금 무대의 예고 채움 진하기·조준 획 굵기 배율 (StageTheme.telegraph_*_mult, Arena가 알려 준다).
static var stage_fill_mult: float = 1.0
static var stage_line_mult: float = 1.0

@export_range(0, 1) var look: int = BRUSH_WASH
## (가)의 쨍한 인주 (Ink.SEAL과 같게). (바)의 탁한 인주 (배어남·채움·낙관·사격 조준선·포격 줄).
@export var seal_bright: Color = Color(0.72, 0.13, 0.1)
@export var seal_dull: Color = Color(0.6, 0.2, 0.15)

@export_group("붓 테 (바)")
## 먹 색, 붓 획 굵기(px)·진하기, 굵기 흔들림(0~1), 끊김 비율(0~1, 마른 붓), 한 획 길이(px).
@export var ink_color: Color = Color(0.09, 0.09, 0.11)
@export var brush_width: float = 13.0
@export var brush_alpha: float = 0.9
@export_range(0.0, 1.0) var brush_jitter: float = 0.7
@export_range(0.0, 0.6) var gap_rate: float = 0.22
@export var seg_px: float = 18.0
## 어두운 바닥용 한지색 밑획 (붓 획보다 이만큼 굵게, 진하기). 판정선 위 또렷한 속심 (굵기, 진하기).
@export var under_extra: float = 4.0
@export var under_alpha: float = 0.3
@export var core_width: float = 1.2
@export var core_alpha: float = 0.5

@export_group("어두운 바닥")
## 바닥 밝기가 이보다 낮으면: 한지색 밑획 진하기·굵기 더함, 속심 진하기·굵기.
@export var dark_below: float = 0.55
@export var dark_under_alpha: float = 0.6
@export var dark_under_extra: float = 10.0
@export var dark_core_alpha: float = 0.5
@export var dark_core_width: float = 1.4

@export_group("인주 배어남")
## 먹에서 탁한 인주(seal_dull) 쪽으로 섞는 비율. 테: 0.08 거의 먹 / 0.3 붉은 갈색. 채움: 0 먹 번짐 / 0.7 붉은 번짐
## (불투명도는 ink_alpha 그대로라 화면을 덮지 않는다).
@export_range(0.0, 1.0) var rim_tint: float = 0.3
@export_range(0.0, 1.0) var fill_tint: float = 0.7

@export_group("먹 번짐 채움")
## 먹 채움 색은 ink_color, 진하기 (예고 처음 → 마지막), 영역 전체 한지색 밑칠, 번짐이 처음부터 차 있는 비율.
@export var ink_alpha: Vector2 = Vector2(0.22, 0.5)
@export var paper_under_alpha: float = 0.15
@export_range(0.0, 1.0) var bleed_start: float = 0.25

@export_group("낙관 (도장)")
## 한 변(px), 평소 진하기 (0 = 치기 직전에만 찍힌다), 찍힐 때 진하기·크기 배율.
@export var stamp_px: float = 15.0
@export var stamp_idle: float = 0.0
@export var stamp_flash_alpha: float = 0.95
@export var stamp_flash_scale: float = 1.3

@export_group("기술 위 또렷함 (라, 2026-12-02)")
## 붓 테를 '밝은 종이 테 + 진한 먹 심' 두 겹으로: 기술 효과(밝은 물마루·금빛·어두운 먹) 어느 위에서도 테가 읽히게.
## 0이면 지금 그대로 (밑획은 under_*/dark_under_*). 모두 같은 삼각형 묶음 안이라 그리기 호출은 늘지 않는다.
## 종이 테 진하기 (바닥 밝기와 상관없이), 먹 획보다 넓은 몫(px).
@export_range(0.0, 1.0) var halo_alpha: float = 0.0
@export var halo_extra: float = 0.0
## 종이 테와 먹 획 사이 인주 띠 (먹 획보다 넓은 몫 px, 0 = 없음)와 진하기 — 채움이 기술 그림 밑에 깔려도 예고 빨강이 테에 남게.
@export var seal_band_width: float = 0.0
@export_range(0.0, 1.0) var seal_band_alpha: float = 0.6

@export_group("겹친 졸병 띠 (TelegraphOverlap, 2026-12-04)")
## 겹친 근접 졸병 띠는 먼저 칠 하나만 채우고 나머지는 가는 붉은 붓 테 (끄면 모두 그대로).
@export var overlap_thin: bool = true
## 가는 테 굵기 (brush_width의 몫)·진하기, 가운데 줄이 반폭 합의 이 몫보다 가까우면 겹친 것.
@export_range(0.1, 1.0) var thin_width: float = 0.55
@export_range(0.0, 1.0) var thin_alpha: float = 0.95
@export_range(0.1, 1.0) var overlap_share: float = 0.8

@export_group("적장 예고 (메인 12-10, 적장 위협 고치기)")
## 큰 공격(CommanderKit.BIG): 붓 획 굵기 배율, 끊김 배율 (작을수록 길게 이어진 획). 작은 공격은 기본 획 그대로.
@export var big_width_mult: float = 2.2
@export_range(0.0, 1.0) var big_gap_mult: float = 0.1
## 주인 테: 붉은 예고 테 바깥에 등급 색 붓 띠 (정예 보라·중간 우두머리 짙은 먹흰빛) — 누구 공격인지.
## 빨강(예고)·금빛(무력화·반격, 우두머리 틀 규칙) 아닌 색만. 옥색은 한산 갑판에 묻혀 뺌 (12-10 gif). 한지 밑획 바깥 가장자리에 (어두운 바닥 위).
## 12-24: 정예 보라 → 한지빛 (보라는 사임당 몫, 메인). 중간 우두머리와는 굵기·먹 선으로 가른다.
@export var elite_rim: Color = Color(0.97, 0.93, 0.84)
@export var mid_rim: Color = Color(0.98, 0.97, 0.93)
@export var owner_rim_width: float = 10.0
## 정예 테는 중간 우두머리 테의 이만큼 (12-24 메인: 색이 같아져 굵기로 가른다)
@export_range(0.2, 1.0) var elite_rim_width_mult: float = 0.6
## 원·고리 예고 세로 눌림 (1 = 둥글게). 맞는 판정(EnemyAttackHit)은 둥근 원이라 1이면 그림 경계 = 판정 경계 (12-22 "바닥 예고와 효과가 안 맞음" 고침 가). 기본 0.6 = 지금.
@export_range(0.3, 1.0) var circle_squash: float = 0.6
## 주인 테 바깥 가는 먹 선 (밝은 바닥·기술 효과 위에서도 테가 뜨게, Codex 12-10 '테가 너무 옅다').
@export var owner_edge_width: float = 3.0
@export_range(0.0, 1.0) var owner_rim_alpha: float = 1.0
## 속 빈 고리 채움(TelegraphRing)의 가장자리: 반지름 출렁임 (반지름 비율, 0이면 매끈한 타원 = 20.9) · 번져 사라지는 폭(px, 0이면 날카로운 끝).
## 판정 경계는 그대로 (출렁임은 채움 그림만, 붓 테가 경계). 메인 12-17 '매끈한 타원 = 기본 도형'.
@export_range(0.0, 0.3) var ring_wobble: float = 0.16
@export var ring_feather: float = 30.0

@export_group("곧 맞을 예고 (TellFirst, 12-28)")
## 켜고 끄는 숫자 하나: 겹친 예고 가운데 영웅이 밟고 있고 가장 먼저 칠 것의 붓 획 굵기 배율 (안쪽으로만 굵어진다). 1.0 = 모두 끔 (예전 그대로).
@export var first_width: float = 1.7
## 먼저 칠 졸병 예고의, 영웅 가까운 채움 진하기 (평소 EnemyAIData.tell_near_fill_alpha), 가장 세게 그리는 마지막 시간(초).
@export_range(0.0, 1.0) var first_fill: float = 0.6
@export var first_soon: float = 0.25
## 굵어지는 몫의 상한 (모양 짧은 쪽의 몫): 좁은 띠의 속이 메워지지 않게.
@export_range(0.0, 0.5) var first_grow_cap: float = 0.1
## 다른 졸병 예고의 진하기: 영웅이 안에 들었지만 나중에 칠 것 / 영웅에게 안 닿을 것 (뛰어들면 맞으니 사라지지 않게).
@export_range(0.0, 1.0) var first_later: float = 0.5
@export_range(0.0, 1.0) var first_outside: float = 0.45
## 진하기가 바뀌는 시간 (게임 초).
@export var first_blend: float = 0.08

@export_group("치는 적의 몸 자리 (TellOwnBody, 12-29)")
## 예고가 그 적 자신의 몸 위에 겹치는 곳의 진하기 (1.0 = 끔, 졸병만), 스며드는 몫.
@export_range(0.0, 1.0) var own_alpha: float = 0.2
## 원·고리 예고는 테가 피할 자리의 전부라 이 아래로 옅어지지 않고, 어깨(own_shoulder: 그림 자리의 몫)보다 위에서만 옅어진다.
@export_range(0.0, 1.0) var own_circle_alpha: float = 0.6
@export var own_shoulder: float = 1.5
@export_range(0.05, 1.0) var own_soft: float = 0.35
## 몸 타원의 가운데 높이·반지름 (그림 자리 sprite_offset.y의 몫, 치켜든 무기까지).
@export var own_center: float = 0.8
@export var own_radius: Vector2 = Vector2(0.65, 1.25)
## 영웅에게서 이 거리(px) 안은 그대로, 뒤 값부터 온전히 옅어진다.
@export var own_hero_keep: Vector2 = Vector2(45.0, 80.0)

@export_group("치기 직전 (먹 선 짙어짐)")
## 붓 획 굵기 배율, 진하기.
@export var flash_width_mult: float = 1.5
@export var flash_alpha: float = 1.0


static func default() -> TelegraphStyleData:
	if _cached == null:
		_cached = load(PATH) as TelegraphStyleData
		if _cached == null:
			_cached = TelegraphStyleData.new()
	return _cached


func dark_floor() -> bool:
	return floor_luma < dark_below


## 채움 번짐 색 (먹 → 탁한 인주 fill_tint).
func fill_color() -> Color:
	return ink_color.lerp(seal_dull, fill_tint)


## 예고 테·조준선의 인주색 (그림새에 따라).
func seal() -> Color:
	return seal_bright if look == NOW else seal_dull
