class_name FrenzyElementData
extends Resource
## 광폭 둘레 원소 그림 (사용자 12-22 '가'): 대장 원소 벌(BossElementSet.frenzy)이 있으면 광폭 몸 둘레 먹 번짐·외침 붓 획·퍼지는 고리를
## 그 대장 원소 그림으로 (BossFrenzyAura, FrenzyRing). 몸 둘레 금빛 고리는 없앤다 (체력 막대 금빛 테·'광폭' 글자는 그대로).
## 판정·박자·피해·고리 퍼짐은 그대로 — 그림만. 빨강은 예고에만, 보라 금지. 비면 예전 그림.

@export_group("몸 둘레")
## 몸 뒤 원소 고리 그림 (천천히 돈다). 지름 = 예전 금빛 고리 반지름(ring_scale) × 2 × aura_size, 진하기 aura_alpha.
@export var aura_tex: Texture2D
@export var aura_size: float = 1.3
@export var aura_alpha: float = 0.75
## 도는 빠르기 (rad/초, 0 = 멈춤).
@export var aura_spin: float = 0.6
## 그림 밑 먹 번짐 한 겹 (예전 세 겹 대신, 바닥에서 몸을 띄움). 알파 몫 (0 = 없음).
@export var under_alpha: float = 0.5

## 몸 뒤에서 크게 일렁이는 원소 기운 (FrenzyAuraFx, 12-23 사용자). 비면 없음.
@export var aura: FrenzyAuraData

## 광폭 동안 몸에 올라오는 원소 불빛 (12-22 사용자 '광폭 후에 원소색 입히는 것도', 알파 = 세기, 0 = 없음): 발치·가장자리에서만,
## 얼굴·갑옷 원래 색은 남긴다. body_glow_from = 빛이 시작되는 높이 (0 머리 ~ 1 발). 적 색을 안 바꾼다는 규칙의 예외는 광폭 대장뿐.
@export var body_glow: Color = Color(0, 0, 0, 0)
@export_range(0.0, 1.0) var body_glow_from: float = 0.45

## 광폭 몸빛 (FrenzyBodyLight, 12-24 사용자 "모용희가 제일 좋아"): 몸 윤곽 안쪽을 핥아 오르는 원소 빛, 갑옷의 어두운 골에 스미는 불씨 (0 = 없음).
## 색은 aura (main·light). body_rim_px = 빛이 드는 깊이 (구운 칸 px, 몸 너비 ~95).
@export_range(0.0, 1.5) var body_rim: float = 0.0
@export_range(0.0, 1.5) var body_gap: float = 0.0
@export var body_rim_px: float = 5.0
## 꺾을 수 있는 필살의 금빛 테 (PilsalBodyGold)가 켜진 동안 남는 몸빛의 몫: 금빛 신호가 원소색에 흐려지지 않게.
@export_range(0.0, 1.0) var body_quiet: float = 0.15
## 몸빛만 다른 색으로 (알파 0 = aura.main).
@export var body_main: Color = Color(0, 0, 0, 0)

@export_group("외침 붓 획")
## 외침 동안 몸에서 바깥으로 튀는 획 그림 (가로로 길고 오른쪽이 앞). null = 예전 먹 획.
@export var burst_tex: Texture2D
@export var burst_tint: Color = Color(1, 1, 1, 0.95)
## 획 두께 = 길이 × 이 몫.
@export var burst_thick: float = 0.3
