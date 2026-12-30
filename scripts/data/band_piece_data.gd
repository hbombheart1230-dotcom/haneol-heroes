class_name BandPieceData
extends Resource
## 띠가 맞는 순간 띠를 따라 긋는 붓 획 그림 (12-23 '띠가 맞는데 아무것도 안 보임' → 같은 날 '그림 붙이는 거 어색해': 낱장 조각 흩뿌리기를
## 획 하나로). 벌(EnemyFxSet.band_piece)마다 한 가지, 있는 붓 획 그림에서. 시간·굵기는 공용 (BandFillRules). 고리·보라 없음.

@export var tex: Texture2D
## 그림에서 먹이 찬 자리 (UV): 가는 꼬리·빈 테두리를 빼야 획이 띠를 채운다.
@export var crop: Rect2 = Rect2(0, 0, 1, 1)
## 굵은 머리가 왼쪽인 그림이면 켠다 (획은 왼 → 오른, 머리가 앞).
@export var flip: bool = false
## 몸(원소색·군대 색)·테(가는 먹)·밝은 결 (ElementStrokeFx.colour).
@export var body: Color = Color(0.6, 0.6, 0.6, 1)
@export var rim: Color = Color(0.07, 0.08, 0.1, 1)
@export var light: Color = Color(1, 1, 1, 1)
## 있으면 세 색 대신 그림 밝기 → 색 띠로 (39, 한산 은빛: 어두운 골과 흰 빛줄기가 붓결을 따라 산다).
@export var tone: GradientTexture1D
## 그 그림의 밝기 범위 (낮은 값, 높은 값, 굽이): 그림마다 결의 밝기가 달라도 띠의 같은 자리에 걸리게 (39). (0, 1, 1) = 그대로.
@export var tone_range: Vector3 = Vector3(0, 1, 1)
## 네모 띠를 벨 때의 굵기 px: 그림의 길이·굵기 비율에 맞춘다 (가는 붓을 굵게 누르면 털벌레처럼 보였다).
@export var slash_width: float = 110.0
## 있으면 붓 획 대신 길 효과 (RoadFx, 30): 돌진 양옆 띠를 가운데 길과 같은 말로 (이만주 얼음 금).
@export var road: RoadFxData

## 있으면 획 대신 띠를 따라 잇달아 맞는 순간 (갈로한 말발굽, BossHitFx.run).
@export var hit: BossHitData


func uv() -> Rect2:
	return Rect2(crop.end.x, crop.position.y, -crop.size.x, crop.size.y) if flip else crop
