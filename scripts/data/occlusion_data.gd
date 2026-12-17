class_name OcclusionData
extends Resource
## 영웅 가림 처리 값 (HeroOcclusion, 사용자 12-17 '영웅이 뒤로 들어가면 흐려지던 투명해지던'):
## 큰 적(크기 기준표 look_size 이상·우두머리급)의 발이 영웅 발보다 아래(화면 앞)이고 그림이 겹치면 그 적 몸을 영웅 위에 그린다.
## 그때 영웅이 어디 있는지 보이게 하는 방법 둘 (스위치 '가림 처리'):
##   1 가 = 가린 부분에만 영웅 실루엣(옅은 영웅 색 + 한지색 붓 윤곽)을 적 몸 위로 비춘다 (적은 불투명 그대로).
##   2 나 = 영웅 둘레 타원만 적 몸을 붓결 가장자리로 옅게 (적 몸 국소 비침 — 메모 '적은 불투명'과 부딪힘, 보고서에 적음).
## 0 = 끔: 지금 그대로 (영웅이 늘 모든 적 위에 그려진다). 12-18: 3 가림만(표시 없음)·4 붓 윤곽만 더함.

const PATH := "res://data/feel/occlusion.tres"

## 방법 (사용자 12-18 '안 보이게 하는 게 현실적': 뒤면 실제로 가리고, 위치를 잃지 않을 최소 표시를 비교).
## 숫자는 처음 시안 순서를 지킨다 (1·2가 먼저 나와 있었다).
enum Mode { NOW = 0, FILL = 1, HOLE = 2, COVER = 3, OUTLINE = 4 }
## NOW 지금(영웅이 늘 위) · COVER 가림만(표시 없음) · FILL 흐린 몸 · OUTLINE 붓 윤곽만 · HOLE 우두머리 둘레 흐림.
@export_enum("지금:0", "흐린 몸:1", "둘레 흐림:2", "가림만:3", "붓 윤곽:4") var mode: int = Mode.NOW
## 이 크기(크기 기준표, 영웅 = 100) 이상이거나 우두머리급이면 가림 대상. 정예·중장 105~110.
@export var min_look_size: float = 105.0
## 적 발이 영웅 발보다 이만큼(세계 px) 더 아래여야 앞으로 친다 (나란히 설 때 깜박임 막기).
@export var front_margin: float = 6.0
## 앞으로 칠 때 적 그림(스프라이트) z (적 노드 기준 상대값). 영웅 0 위, 기술 그림 층(5) 아래.
@export var front_z: int = 1

@export_group("가: 실루엣 비침")
## 실루엣 채움 색 (한지), 영웅 원래 색과 섞는 비율 (1 = 채움 색만), 불투명도.
@export var xray_fill: Color = Color(0.93, 0.89, 0.8, 1.0)
@export_range(0.0, 1.0) var xray_fill_mix: float = 0.35
@export_range(0.0, 1.0) var xray_alpha: float = 0.6
## 붓 윤곽 (텍스처 px 두께)과 색: 적 몸(대개 어둡다) 위라 밝은 한지색.
@export var xray_edge_px: float = 3.0
@export var xray_edge: Color = Color(0.95, 0.92, 0.84, 0.95)

## 붓 윤곽만(OUTLINE)일 때 윤곽 두께 (텍스처 px). 색은 xray_edge.
@export var outline_px: float = 4.5

@export_group("나: 둘레 옅게")
## 옅게 하는 타원 반지름 (세계 px, 가로·세로). 영웅 키 약 164.
@export var hole_rx: float = 64.0
@export var hole_ry: float = 96.0
## 타원 가운데 남는 적 몸 불투명도 (1 = 그대로).
@export_range(0.0, 1.0) var hole_alpha: float = 0.28
## 가장자리 번짐 폭 (반지름 비율), 붓결 거칠기.
@export_range(0.0, 1.0) var hole_soft: float = 0.45
@export_range(0.0, 1.0) var hole_grain: float = 0.3

static var _default: OcclusionData


static func get_default() -> OcclusionData:
	if _default == null:
		_default = load(PATH) as OcclusionData if ResourceLoader.exists(PATH) else OcclusionData.new()
	return _default
