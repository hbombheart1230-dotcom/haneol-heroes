class_name OcclusionData
extends Resource
## 영웅 가림 값 (HeroOcclusion). 사용자 12-17 '영웅이 뒤로 들어가면 덩그러니 다 보이면 어떡하니' → 12-18 '안 보이게 하는 게 현실적'
## → 12-18 고름 '가림효과는 붓윤곽만': 큰 적(크기 기준표 look_size 이상·우두머리급)의 발이 영웅 발보다 아래(화면 앞)이고 그림이 겹치면
## 그 적 몸이 영웅을 덮고, 가린 곳에는 영웅의 머리·무기·나아가는 쪽 가장자리만 한지색 끊긴 붓획으로 남는다 (채움 없음, 적은 불투명 그대로).
## 다른 표시(흐린 몸·가림만·둘레 흐림)와 시험 스위치는 지웠다 (12-18).

const PATH := "res://data/feel/occlusion.tres"

## 끄면 예전처럼 영웅이 늘 모든 적 위에 그려진다 (전후 촬영·시험용. 설정 화면에는 없다).
@export var on: bool = true
## 이 크기(크기 기준표, 영웅 = 100) 이상이거나 우두머리급이면 가림 대상. 정예·중장 105~110.
@export var min_look_size: float = 105.0
## 적 발이 영웅 발보다 이만큼(세계 px) 더 아래여야 앞으로 친다 (나란히 설 때 깜박임 막기).
@export var front_margin: float = 6.0
## 앞으로 칠 때 적 그림(스프라이트) z (적 노드 기준 상대값). 영웅 0 위, 기술 그림 층(5) 아래.
@export var front_z: int = 1

@export_group("거인 몸이 잡몹을 덮음")
## 사용자 12-21 (20.18 폰, 모용희 광폭: 거인 몸 위로 잡몹 병사가 그려짐) '잡몹들도 처리해 안 보이게, 안 보여도 상관없어':
## 초거대(giant_size 이상·거인 변신)가 있는 동안 그리는 층을 가른다 — 잡몹 0 < 거인 giant_z < 정예·중장·영웅 big_z.
## 잡몹은 테두리 없이 거인 몸에 가려진다. 정예·중장(위협)은 거인 앞에 서면 위에 그대로, 거인 뒤면 영웅처럼 가려지고 끊긴 붓 테두리만
## (사용자 12-21 '정예·중장이 대장을 밟고 둥둥 떠 있잖아, 영웅처럼 하든지'). 영웅이 거인 뒤면 예전처럼 가려지고 붓 윤곽만.
@export var giant_covers_trash: bool = true
@export var giant_z: int = 1
@export var big_z: int = 2

@export_group("붓 윤곽")
## 붓획 색 (적 몸이 대개 어두워 밝은 한지색)과 두께 (영웅 텍스처 px, 자리마다 0.6~1.4배로 흔들림).
@export var edge: Color = Color(0.95, 0.92, 0.84, 0.95)
@export var edge_px: float = 6.0
## 영웅 키 (세계 px, 네 영웅 평균 약 164). 머리·무기·앞쪽을 가르는 잣대.
@export var body_h: float = 164.0
## 머리: 발에서 키의 이 비율 위쪽만.
@export_range(0.0, 1.0) var head_from: float = 0.66
## 무기: 몸 가운데 줄에서 키의 이 비율보다 옆으로 나간 곳 (칼·창·팔 끝).
@export_range(0.0, 1.0) var weapon_reach: float = 0.16
## 앞쪽: 몸 가운데에서 본 방향이 보는 쪽과 이만큼(내적) 이상 맞는 가장자리.
@export_range(-1.0, 1.0) var front_dot: float = 0.05
## 끊김 (12-18 Codex 두 번째: 굵기 4.5→6, 앞쪽 내적 0.15→0.05, 머리 덜 끊김): 붓획 한 토막 길이 (영웅 텍스처 px)와 그 가운데 그려지는 몫.
@export var dash_px: float = 14.0
@export_range(0.0, 1.0) var dash_on: float = 0.72
## 머리는 덜 끊는다 (Codex 12-18: 머리 둘레 65~75%가 이어져 보이게).
@export_range(0.0, 1.0) var head_dash_on: float = 0.9
## 초거대(이 크기 이상) 앞에서는 머리 구간을 이만큼 아래로 넓히고 끊김을 이만큼 줄인다 (Codex 12-18 두 번: 붉은 덩어리 속에서 영웅이 사라짐 → 거의 이어진 획, 0.12→0.25).
@export var giant_size: float = 250.0
@export var giant_head_more: float = 0.1
@export var giant_dash_more: float = 0.25

static var _default: OcclusionData


static func get_default() -> OcclusionData:
	if _default == null:
		_default = load(PATH) as OcclusionData if ResourceLoader.exists(PATH) else OcclusionData.new()
	return _default
