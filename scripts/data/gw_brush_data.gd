class_name GwBrushData
extends Resource
## 광개토 효과 사임당식 (12-20 사용자 '응', GwBrush): 그림 종류·자리·판정은 그대로, 그리는 방식만 사임당 —
## 붓이 draw초(0.24)에 칠함 곡선(1-(1-k)²)으로 그어지며 붓끝 머리가 달리고, 치는 순간 가장 굵고 진하며(1.0 → grow 1.35),
## 꼬리부터 마름. 차례 = 먹(밑 먹 윤곽, ink_lead초 먼저) → 색(띠) → 빛(정점 밝기 swing.ink_peak).
## 그림 조각(VfxDecals)은 StrokeReveal 칠함 값 "gwanggaeto" (data/vfx/stroke_reveal.tres)가 같은 규칙으로 칠한다.

const PATH := "res://data/heroes/look/gw_brush.tres"

## 모든 광개토 띠 (번개 길·벼락·사슬·끌림 먹선): 사임당 띠 값. 비면 예전 그대로 (스위치 대신 데이터로 끔).
@export var swing: SwingStripData
## 번개·벼락 붓 그림 (꺾인 줄 대신 그린 붓 번개 띠).
@export var bolt_tex: Texture2D
## 곧은 먹 획 (끌림 먹선·예고 길).
@export var line_tex: Texture2D
## 밑 먹 윤곽: 색, 띠 폭 배율, 색 띠보다 먼저 (초).
@export var ink: Color = Color(0.05, 0.04, 0.03, 0.6)
@export var ink_k: float = 1.3
@export var ink_lead: float = 0.03
## 벼락 띠 폭 = 예전 꺾인 줄 폭 × bolt_w_k (붓 그림은 가장자리가 옅어 같은 폭이면 가늘게 보인다).
@export var bolt_w_k: float = 1.6
## 벼락 띠 밝기 배율: 칠하는 동안 노랑·주황(광개토 색 차례 가운데), 정점(swing.ink_peak 더함)에서만 노란 흰빛 — 빛은 아껴.
@export var bolt_bright: float = 0.7
## 번개 그림이 이미 광개토 색 차례로 물들어 있음 (gw_brush_bolt.png): 그림 색 그대로 그린다 (색 차례 셰이더는 흰 그림 밝기로 색을 골라
## 흰 번개가 흰빛 끝으로만 나왔다). 끄면 기술 그림의 색 차례로.
@export var bolt_baked: bool = true
## 기술 id → 쾅 자리 하늘 벼락이 나오는 성장 단계 (예전 vfx_impact.bolt_from_stage 값; 그 값은 99로 꺼 SkillContext.impact가
## 꺾인 줄을 긋지 않게 하고, 이 단계부터 GwBrush.impact_sky가 붓 벼락으로). 없는 기술은 하늘 벼락 없음.
@export var sky_from: Dictionary = {"lightning": 0, "thunder_trail": 0, "conqueror": 3}
## 노드 그림(땅 갈라짐·금)이 draw초 동안 1.0 → grow로 부푼다.
@export var draw: float = 0.24
@export var grow: float = 1.35
## 정복자 도장: 쾅 때 끊김(때림 멈춤·화면 흔들림)만큼 늦게 시작해 마지막 획이 쾅에 닫히게 (astra 12-20, 정지판 0.07초 이름)
@export var stamp_late: float = 0.07

static var _d: GwBrushData


static func get_default() -> GwBrushData:
	if _d == null:
		_d = load(PATH) as GwBrushData if ResourceLoader.exists(PATH) else GwBrushData.new()
	return _d
